-- The server owns all game state. Only layout, selection and pending table moves live here.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Input = game:GetService("UserInputService")
-- The four custom seats replace the default player list in this experience.
pcall(function()
	game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
end)
local shared = game:GetService("ReplicatedStorage"):WaitForChild("Chaos")
local C = require(shared:WaitForChild("Catalog"))
local Rules = require(shared:WaitForChild("Rules"))
local remote = shared:WaitForChild("Match")
local K = require(script:WaitForChild("Kit"))
local Layout = require(script:WaitForChild("Layout"))
local c = K.c
local box, text, btn = K.box, K.text, K.button
local hex = Color3.fromHex
-- Cover the area behind Roblox's top bar without putting controls in its safe inset.
local underlay = Instance.new("ScreenGui")
underlay.Name = "ChaosBackground"
underlay.ResetOnSpawn = false
underlay.ScreenInsets = Enum.ScreenInsets.None
underlay.DisplayOrder = 1
local wash = box(underlay, 0, 0, 1, 1, c.bg)
wash.Size = UDim2.fromScale(1, 1)
underlay.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
local gui = Instance.new("ScreenGui")
gui.Name = "RummyChaos"
gui.ResetOnSpawn = false
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 3
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
local backdrop = box(gui, 0, 0, 1, 1, c.bg)
backdrop.Size = UDim2.fromScale(1, 1)
K.grad(backdrop, hex("341653"), hex("10081F"), 63)
local root = box(backdrop, 0, 0, 1, 1, nil)
root.AnchorPoint = Vector2.new(0.5, 0.5)
root.Position = UDim2.fromScale(0.5, 0.5)
local scale = Instance.new("UIScale")
scale.Parent = root
local s, me, tiles, owned
local layout, W, H, P, port, compact
local page, turnBody, popup
local render, redrawBoard, show, clock
local timer, bar, barWidth, dialogTimer
local draft, selected, saved, positions = {}, {}, {}, {}
local effects = {}
local modal, inspect, skill, chosen, color, number, target = nil, nil, nil, nil, 1, 1, nil
local focusRecipe, filter = nil, 0
local note, byNumber, animate = "", false, false
local function send(op, args)
	local payload = args or {}
	payload.op, payload.rev, payload.ver, payload.session = op, s.rev, s.ver, s.session
	remote:FireServer(payload)
end
local function myTurn()
	return s.phase == "turn" and s.seat > 0 and s.active == s.seat
end
local function clearDraft()
	draft, selected, saved = Rules.copy(s.board or {}), {}, {}
	note = ""
end
local function remember()
	table.insert(saved, Rules.copy(draft))
	if #saved > 32 then
		table.remove(saved, 1)
	end
end
local function refresh(message)
	note = message or ""
	redrawBoard()
end
local function undo()
	if #saved > 0 then
		draft = table.remove(saved)
	end
	selected = {}
	refresh()
end
local function toggle(id)
	if not myTurn() then
		return
	end
	if selected[id] then
		selected[id] = nil
	else
		selected[id] = true
	end
	refresh()
end
local function move(dest)
	if not next(selected) then
		refresh("먼저 옮길 타일을 선택하세요.")
		return
	end
	local moved = {}
	for id in pairs(selected) do
		if dest == -1 and not table.find(s.hand, id) then
			refresh("내가 낸 타일만 손패로 돌릴 수 있어요.")
			return
		end
		table.insert(moved, id)
	end
	local size = #moved
	if dest > 0 then
		for _, id in ipairs(draft[dest]) do
			if not selected[id] then
				size += 1
			end
		end
	end
	if dest >= 0 and size > 13 then
		refresh("한 묶음은 최대 13장이에요.")
		return
	end
	table.sort(moved)
	remember()
	for _, group in ipairs(draft) do
		for i = #group, 1, -1 do
			if selected[group[i]] then
				table.remove(group, i)
			end
		end
	end
	if dest == 0 then
		positions.board = math.huge
		table.insert(draft, {})
		dest = #draft
	end
	if dest > 0 then
		for _, id in ipairs(moved) do
			table.insert(draft[dest], id)
		end
		local valid, order = Rules.classify(draft[dest], tiles, owned)
		if valid then
			draft[dest] = order
		end
	end
	for i = #draft, 1, -1 do
		if #draft[i] == 0 then
			table.remove(draft, i)
		end
	end
	selected = {}
	refresh()
end
local function hint()
	local proposal = Rules.hint(s.board, s.hand, tiles, owned, s.curse)
	if not proposal then
		refresh("추천 조합이 없어요. 직접 재배치하거나 한 장 뽑으세요.")
		return
	end
	remember()
	draft, selected = proposal, {}
	positions.board = math.huge
	refresh("추천 배치를 확인하고 제출하세요.")
end
local function submit()
	local result, err = Rules.validate(s.board, s.hand, tiles, draft, owned, s.curse)
	if not result then
		refresh(err)
		return
	end
	send("play", { board = draft })
end
local function openBuild(i)
	inspect = i
	show("build")
end
local function openRecipes(focus)
	focusRecipe, filter = focus, 0
	positions.combos = 0
	show("combos")
end
local function glide(v, i)
	if animate then
		K.arrive(v, 14, (i or 0) * 0.035)
	end
end
local function header()
	local inner = W - P * 2
	if s.phase == "lobby" then
		K.logo(page, P, 9)
		local t = if port then 128 else 144
		btn(page, W - P - 2 * t - 10, 12, t, 43, "콜라보 도감", "quiet", function()
			openRecipes()
		end, 16)
		btn(page, W - P - t, 12, t, 43, "게임 방법", "quiet", function()
			show("help")
		end, 16)
		return
	end
	if not port then
		K.logo(page, P, 8)
	end
	local x = if port then P else 303
	local title = if s.phase == "draft"
		then "증강체 선택"
		elseif s.phase == "shop" then "상점"
		elseif s.phase == "over" then "경기 종료"
		else "라운드 " .. s.round
	text(page, x, 10, if port then 148 else 180, 42, title, if port then 20 else 22, c.white)
	if s.phase == "turn" then
		text(page, x + (if port then 103 else 121), 11, 105, 42, "턴 " .. s.turn, 16, c.dim)
	end
	local ax = if port then 212 else 531
	local tw = if port then 122 else 216
	local active = s.players[s.active]
	local name = if myTurn()
		then "내 차례"
		elseif active then active.name .. " 차례"
		elseif s.phase == "over" then "다음 경기"
		else "남은 시간"
	text(page, ax, 11, tw, 42, name, if port then 17 else 19, if myTurn() then c.accent else c.sub, "right")
	timer = text(page, ax + tw + 8, 7, 90, 49, "", 28, c.accent, "center", "display")
	local bw = if port then 90 else 137
	btn(page, W - P - bw * 2 - 10, 11, bw, 42, if port then "도감" else "콜라보 도감", "quiet", function()
		openRecipes()
	end, 16)
	btn(page, W - P - bw, 11, bw, 42, if port then "도움말" else "게임 방법", "quiet", function()
		show("help")
	end, 16)
	barWidth = inner
	box(page, P, 62, inner, 5, c.tile, 3)
	bar = box(page, P, 62, inner, 5, c.accent, 3)
end

local function deltas(previous, current)
	effects = {}
	if not previous or current.session ~= previous.session or current.round ~= previous.round then
		return
	end
	if current.phase ~= "turn" or previous.phase ~= "turn" then
		return
	end
	for i, now in ipairs(current.players) do
		local before = previous.players[i]
		local diff = now.count - before.count
		if diff ~= 0 then
			effects[i] = {
				msg = (if diff > 0 then "+" else "") .. diff .. "장",
				tint = if diff > 0 then c.danger else c.accent,
			}
		elseif before.reflect > now.reflect then
			effects[i] = { msg = "반사!", tint = c.purple }
		elseif before.shield > now.shield then
			effects[i] = { msg = "방어!", tint = c.blue }
		elseif now.gold > before.gold then
			effects[i] = { msg = "+" .. (now.gold - before.gold) .. "G", tint = c.gold }
		end
	end
end
local function floatTag(v, x, y, e)
	local a = box(v, x, y, 79, 32, e.tint, 10)
	text(a, 1, 0, 77, 32, e.msg, 16, c.bg, "center", "display")
	K.arrive(a, 10)
	task.delay(1.15, function()
		if a.Parent then
			a:Destroy()
		end
	end)
end
local function scores()
	local columns = if port then 2 else #s.players
	local sw = (W - 2 * P - (columns - 1) * 12) / columns
	local h = if compact then 77 else 91
	for i, p in ipairs(s.players) do
		local x = P + ((i - 1) % columns) * (sw + 12)
		local y = 79 + math.floor((i - 1) / columns) * (h + 10)
		local active = s.active == i
		local v = K.hit(page, x, y, sw, h, function()
			openBuild(i)
		end)
		local face = box(v, 0, 0, sw, h, if active then c.active else c.base, 15)
		K.stroke(face, if active then c.accent else c.edge, if active then 2 else 1, if active then 0.04 else 0.58)
		K.hover(v, face)
		local sz = if compact then 38 else 45
		K.avatar(face, 13, 11, sz, i)
		local tx = sz + 24
		text(
			face,
			tx,
			6,
			sw - tx - 75,
			27,
			i .. ". " .. p.name .. (if i == s.seat then "  · 나" else ""),
			17,
			c.white
		)
		text(
			face,
			sw - 73,
			6,
			59,
			28,
			p.score .. " / 9",
			18,
			if p.score >= 6 then c.gold else c.sub,
			"right",
			"display"
		)
		local stats = if p.ready
			then "준비 완료"
			else p.count .. "장    " .. p.gold .. "G    방패 " .. p.shield .. "    반사 " .. p.reflect
		text(
			face,
			tx,
			if compact then 29 else 34,
			sw - tx - 6,
			23,
			stats,
			14,
			if p.ready or active then c.accent else c.sub
		)
		local unit = (sw - 28 - 8 * 4) / 9
		for j = 1, 9 do
			box(face, 14 + (j - 1) * (unit + 4), h - 20, unit, 7, if j <= p.score then K.seats[i] else c.edge, 3)
		end
		if effects[i] then
			floatTag(face, sw - 87, 3, effects[i])
		end
	end
	return 79 + math.ceil(#s.players / columns) * (h + 10) + 3
end
local function poster(v, w, h)
	local scaleArt = math.min(w / 650, h / 540)
	local art = box(v, (w - 650 * scaleArt) / 2, (h - 540 * scaleArt) / 2, 650, 540, nil)
	local u = Instance.new("UIScale")
	u.Scale = scaleArt
	u.Parent = art
	K.glow(art, 325, 243, 552, hex("9237FF"))
	K.sigil(art, 325, 234, 469, hex("E9AFFF"), 0.57, true)
	K.filigree(art, 143, 221, 364, c.accent)
	for i = 1, 32 do
		local a = i * 2.399
		local r = 175 + (i * 47) % 99
		local x, y = 325 + math.cos(a) * r * 1.11, 270 + math.sin(a) * r * 0.87
		local accent = K.seats[1 + i % 4]
		if y < 205 and x > 103 and x < 547 then
			continue
		end
		if i % 4 == 0 then
			K.spark(art, x, y, 14 + i % 21, accent)
		else
			K.diamond(art, x, y, 4 + i % 7, accent, 0.16)
		end
	end
	local title = box(art, 0, 7, 650, 190, nil)
	K.jewel(art, 325, 0, 31, hex("9E5DFF"))
	for _, dir in ipairs({ -1, 1 }) do
		for i = 1, 3 do
			local len = 74 - i * 15
			local x = 325 + dir * (21 + len / 2)
			local wing = box(art, x - len / 2, -15 + i * 8, len, 5 - i, c.accent, 2)
			wing.Rotation = -dir * (18 - i * 4)
		end
	end
	for i, word in ipairs({ "RUMMY", "CHAOS" }) do
		local y = (i - 1) * 89 - 11
		for _, j in ipairs({ 9, 5, 0 }) do
			text(
				title,
				0,
				y + j,
				650,
				130,
				word,
				106,
				if j == 9
					then c.deep
					elseif j == 5 then (if i == 1 then c.edge else c.bronze)
					elseif i == 1 then hex("FFF4CA")
					else hex("FFC856"),
				"center",
				"royal"
			)
		end
	end
	for j, idx in ipairs({ 1, 4, 2, 3 }) do
		local dy = math.abs(j - 2.5) * 39
		local parent = box(art, 77 + (j - 1) * 116, 221 + dy, 142, 192, nil)
		parent.Rotation = (j - 2.5) * 13
		K.tile(parent, 0, 0, 142, 192, { n = 9, c = idx }, nil)
		glide(parent, j)
	end
	K.twinkle(art, 82, 258, 51, c.accent)
	K.twinkle(art, 584, 368, 38, c.accent)
	K.spark(art, 490, 220, 29, c.purple)
	text(
		art,
		8,
		489,
		634,
		43,
		"2~4인 대전      /      12장 시작      /      18초 턴      /      9점 승리",
		19,
		c.sub,
		"center"
	)
end
local function lobby()
	local w = if port then W - 2 * P else 463
	local h = if port then math.min(H * 0.49, 620) else math.min(600, H - 97)
	local x = if port then P else W - P - w - 16
	local y = if port then H - h - 22 else (H - h + 53) * 0.5
	local left = box(page, P, 66, if port then W - 2 * P else x - P - 20, if port then y - 76 else H - 86, nil)
	poster(left, if port then W - 2 * P else x - P - 20, if port then y - 76 else H - 86)
	local v = box(page, x, y, w, h, c.base, 26)
	K.grad(v, hex("492869"), hex("1C0B35"))
	K.stroke(v, c.accent, 1.7, 0.18)
	K.trim(v, w, h, c.accent)
	K.filigree(v, w / 2 - 112, -1, 224, c.accent)
	glide(v, 1)
	text(v, 28, 19, w - 168, 48, "대기실", 31, c.white)
	K.pill(v, w - 134, 28, 106, 32, s.count .. " / 4명", c.accent, 16)
	text(
		v,
		28,
		67,
		w - 52,
		25,
		"2명부터 방장이 시작해요. 4명이면 자동 시작!",
		17,
		c.sub,
		nil,
		"regular"
	)
	local step = (h - 235) / 4
	for i, p in ipairs(s.players) do
		local yes = i <= s.count
		local row = box(v, 25, 108 + (i - 1) * step, w - 50, step - 9, if yes then c.tile else c.base, 14)
		if yes and i == s.seat then
			K.stroke(row, c.accent, 1, 0.52)
		end
		local sz = math.min(46, step - 24)
		K.avatar(row, 13, (step - 9 - sz) / 2, sz, i, not yes)
		text(
			row,
			sz + 28,
			0,
			w - sz - 180,
			step - 9,
			if yes then p.name else "플레이어 대기 중",
			18,
			if yes then c.white else c.dim
		)
		if yes then
			K.pill(
				row,
				w - 135,
				(step - 37) / 2,
				69,
				28,
				if i == 1 then "방장" elseif i == s.seat then "나" else "참가",
				K.seats[i],
				15
			)
		else
			text(row, w - 122, 0, 54, step - 9, "0" .. i, 17, c.edge, "right", "display")
		end
	end
	btn(
		v,
		25,
		h - 116,
		w - 50,
		63,
		if s.count < 2
			then "친구를 기다리는 중"
			elseif s.seat == 1 then s.count .. "인 경기 시작   →"
			else "방장의 시작을 기다리는 중",
		"primary",
		if s.seat == 1 and s.count >= 2
			then function()
				send("start", { size = s.count })
			end
			else nil,
		21
	)
	text(
		v,
		15,
		h - 45,
		w - 30,
		30,
		"함께할 친구가 모두 들어오면 시작하세요.",
		15,
		c.dim,
		"center",
		"regular"
	)
end

local function drawRail(parent, x, y, w, h)
	local active = myTurn()
	local card = box(parent, x, y, w, h, c.base, 18)
	K.stroke(card, c.edge, 1, 0.52)
	local count = #(s.options or {})
	if port then
		if active then
			text(card, 17, 12, 211, 35, if count > 0 then "한 장 뽑기" else "더미 소진", 20, c.gold)
			text(card, 17, 48, 241, 25, "배치를 취소하고 턴 종료", 16, c.sub)
		else
			text(card, 16, 8, 160, 33, "최근 행동", 17, c.accent)
			text(card, 16, 39, w - 30, 34, s.history[1] or "", 19, c.white)
			return
		end
	else
		text(card, 18, 8, 165, 32, "최근 행동", 16, c.sub)
		text(card, w - 139, 8, 122, 32, "더미  " .. s.pile .. "장", 15, c.dim, "right")
		local room = h - (if active then 192 else 50)
		local num = math.clamp(math.floor(room / 28), 1, 6)
		for i = 1, num do
			if s.history[i] then
				local yy = 40 + 28 * (i - 1)
				box(card, 19, yy + 11, 6, 6, if i == 1 then c.accent else c.edge, 3)
				text(card, 34, yy, w - 44, 28, s.history[i], 15, if i == 1 then c.white else c.dim, nil, "regular")
			end
		end
		if not active then
			return
		end
		box(card, 15, h - 145, w - 30, 1, c.edge)
		text(
			card,
			17,
			h - 139,
			w - 34,
			32,
			if count > 0 then "한 장 뽑고 턴 종료" else "더미 소진",
			18,
			c.gold
		)
		text(card, 17, h - 34, w - 34, 25, "뽑으면 미제출 배치가 취소돼요.", 14, c.dim, nil, "regular")
	end
	local start = if port then 248 else 11
	local step = math.floor((w - start - 10) / 5)
	local tw = step - 5
	local th = math.min(67, math.floor(tw * 1.21))
	local top = if port then (h - th) / 2 else h - 103
	for i, id in ipairs(s.options) do
		K.tile(card, start + (i - 1) * step + 3, top, tw, th, tiles[id], function()
			send("draw", { pick = i })
		end)
	end
	if count == 0 then
		btn(card, start + 4, top, w - start - 17, th, "패스", "secondary", function()
			send("draw")
		end)
	end
end
local function drawFelt(parent, x, y, w, h, check, selection)
	local active = myTurn()
	local v = box(parent, x, y, w, h, c.felt, 19)
	K.grad(v, c.felt, c.feltDark, 80)
	K.stroke(v, hex("B783CA"), 1.5, 0.22)
	local sealSize = math.min(w * 0.54, h - 74)
	K.sigil(v, w * 0.5, h * 0.5 + 21, sealSize, c.purple, 0.87, false)
	for _, dx in ipairs({ 20, w - 20 }) do
		K.diamond(v, dx, h - 15, 6, c.accent, 0.42)
	end
	local status = if not active
		then "상단에서 상대의 빌드를 확인하세요."
		elseif check.count > 0 and not check.valid then check.error
		elseif selection > 0 then selection .. "장 선택  ·  새로 묶거나 기존 조합의 +를 누르세요."
		elseif check.valid then "제출 가능  ·  " .. check.count .. "장"
		else "내 타일을 선택하거나 추천 배치를 눌러보세요."
	local accent = if active
			and check.count > 0
			and not check.valid
		then c.danger
		elseif check.valid then c.accent
		else c.sub
	text(v, 18, 9, 150, 31, "공용 테이블", 18, c.white)
	text(
		v,
		151,
		8,
		w - 169,
		33,
		if note ~= "" then note else status,
		15,
		if note ~= "" then c.gold else accent,
		"right"
	)
	box(v, 15, 46, w - 30, 1, hex("704B89"))
	local usable = w - 35
	local pack, total = Layout.pack(draft, usable, if compact then 46 elseif port then 51 else 54)
	local area = K.scroll(v, 12, 52, w - 22, h - 59, total + 11, positions, "board")
	if #draft == 0 then
		local tw = if h < 250 then 44 else 51
		local cy = (h - 59) * 0.5
		local mid = (w - 22) * 0.5
		for j = 1, 3 do
			local tile = box(area, mid + (j - 2.5) * (tw + 9) + 5, cy - tw * 0.93, tw, tw * 1.2, nil, 9)
			K.stroke(tile, hex("926AAA"), 1.5, 0.22)
			text(tile, 0, 0, tw, tw * 1.2, 5 + j, tw * 0.53, hex("946CAA"), "center", "display")
		end
		text(
			area,
			10,
			cy + tw * 0.51,
			w - 42,
			31,
			if myTurn() then "첫 조합을 놓아보세요" else "첫 조합을 기다리고 있어요",
			18,
			c.sub,
			"center"
		)
		return
	end
	for i, g in ipairs(draft) do
		local pos = pack[i]
		local state = check.states[i]
		local tint = if state == "error" then c.danger elseif state == "new" then c.accent else hex("6E4B8C")
		local group =
			box(area, 4 + pos.x, 5 + pos.y, pos.w, pos.h, if state == "error" then c.red else hex("190C2E"), 12)
		group.BackgroundTransparency = if state == "base" then 0.35 else 0.1
		K.stroke(group, tint, if state == "base" then 1 else 1.7, 0.21)
		for j, id in ipairs(g) do
			K.tile(
				group,
				8 + (j - 1) * pos.step,
				8,
				pos.step - 4,
				pos.h - 16,
				tiles[id],
				if active
					then function()
						toggle(id)
					end
					else nil,
				selected[id],
				check.private[id]
			)
		end
		local sx = pos.w - 51
		if active then
			local add = K.hit(group, sx, 7, 44, pos.h - 14, function()
				move(i)
			end, 9)
			add.BackgroundColor3 = if selection > 0 then c.accent else c.tile
			add.BackgroundTransparency = if selection > 0 then 0.02 else 0.34
			local colorPlus = if selection > 0 then c.night elseif state == "error" then c.danger else c.sub
			box(add, 13, (pos.h - 17) / 2, 18, 3, colorPlus, 2)
			box(add, 20.5, (pos.h - 32) / 2, 3, 18, colorPlus, 2)
		else
			text(group, sx, 0, 44, pos.h, #g .. "장", 14, c.dim, "center")
		end
	end
end
local function rack(parent, x, y, w, h, check, selection)
	local v = box(parent, x, y, w, h, c.base, 18)
	K.stroke(v, c.edge, 1, 0.5)
	local hand = Layout.order(s.hand or {}, check.placed, tiles, byNumber)
	local title = if not me then "관전 중" else "내 타일   " .. #hand .. "장"
	local paused = if s.curse then C.colors[s.curse] .. "색 금지" elseif s.virus then "바이러스 감염" else nil
	text(v, 18, 5, 161, 34, title, 18, c.white)
	if not me then
		text(
			v,
			10,
			42,
			w - 20,
			h - 52,
			"이번 경기가 끝나면 다음 대기실에서 참여할 수 있어요.",
			18,
			c.sub,
			"center"
		)
		return
	end
	local desc = paused
		or (
			if selection > 0
				then selection .. "장 선택"
				elseif check.count > 0 then check.count .. "장 배치"
				elseif #me.names > 0 then me.names[1]
				else "증강체 " .. #me.build .. "개"
		)
	text(v, 151, 5, w - 432, 34, desc, 16, if paused then c.danger else c.accent)
	local sw = if port then 103 else 115
	for j, mode in ipairs({ "색상순", "숫자순" }) do
		local chosenMode = (j == 2) == byNumber
		local tab = K.hit(v, w - 16 - (3 - j) * (sw + 5), 6, sw, 31, function()
			byNumber = j == 2
			positions.hand = 0
			refresh()
		end, 8)
		tab.BackgroundColor3 = if chosenMode then c.raised else c.tile
		tab.BackgroundTransparency = if chosenMode then 0 else 0.65
		text(tab, 0, 0, sw, 31, mode, 15, if chosenMode then c.accent else c.dim, "center")
	end
	local maxHeight = h - 44
	local rows = if port then 2 else 1
	local th = math.min(89, math.floor(maxHeight / rows) - 12)
	local tw = math.floor(th * 0.79)
	local step = tw + (if port then 10 else 12)
	local columns = math.floor((w - 26) / step)
	local stride = th + 12
	local countRows = math.ceil(#hand / columns)
	local list = K.scroll(v, 9, 41, w - 18, maxHeight, countRows * stride + 2, positions, "hand")
	for i, id in ipairs(hand) do
		local row = math.floor((i - 1) / columns)
		local n = math.min(columns, #hand - row * columns)
		local xx = (w - 18 - (n - 1) * step - tw) / 2 + ((i - 1) % columns) * step
		local yy = 8 + row * stride
		if port and countRows == 1 then
			yy += stride * 0.45
		end
		local blocked = tiles[id].c == s.curse
		K.tile(
			list,
			xx,
			yy,
			tw,
			th,
			tiles[id],
			if myTurn() and not blocked
				then function()
					toggle(id)
				end
				else nil,
			selected[id],
			false,
			blocked
		)
	end
	if #hand == 0 then
		text(
			list,
			0,
			6,
			w - 18,
			maxHeight - 10,
			if check.valid
				then "모든 타일을 배치했어요. 제출하면 판이 끝나요!"
				else "조합을 확인하세요.",
			19,
			c.accent,
			"center"
		)
	end
end

redrawBoard = function()
	if turnBody then
		turnBody:Destroy()
	end
	turnBody = box(page, 0, 0, W, H, nil)
	local top = layout.tableTop
	local w = W - P * 2
	local check = Layout.check(s.board, draft, s.hand or {}, tiles, owned, s.curse, Rules)
	local selection, canReturn = 0, true
	for id in pairs(selected) do
		selection += 1
		if not check.private[id] or not check.placed[id] then
			canReturn = false
		end
	end
	local ah = if compact then 50 else 58
	local footer = if port and myTurn() then 2 * ah + 10 else ah
	local bottom = H - (if compact then 10 else 17) - footer
	local rackH = if port then 213 elseif compact then 116 else 145
	local ry = bottom - 12 - rackH
	local h = ry - top - 12
	local sideW = if port then w else 312
	drawFelt(turnBody, P, top, if port then w else w - sideW - 13, if port then h - 105 else h, check, selection)
	drawRail(turnBody, if port then P else W - P - sideW, if port then ry - 105 else top, sideW, if port then 93 else h)
	rack(turnBody, P, ry, w, rackH, check, selection)
	if not myTurn() then
		text(turnBody, P, bottom, w - 201, ah, "다음 차례를 기다리는 중", 18, c.dim)
		if me then
			btn(turnBody, W - P - 194, bottom, 194, ah, "내 빌드 보기", "ability", function()
				openBuild(s.seat)
			end)
		end
		return
	end
	local x = P
	local function action(width, caption, style, fn)
		btn(turnBody, x, bottom, width, ah, caption, style, fn, if port then 18 else 17)
		x += width + 10
	end
	local split = if port then (w - 30) / 4 else (w - 60) * 0.119
	action(
		split,
		if selection > 0 then "묶기  " .. selection .. "장" else "새 조합",
		"secondary",
		if selection > 0
			then function()
				move(0)
			end
			else nil
	)
	action(
		split,
		"손패 복귀",
		"quiet",
		if selection > 0 and canReturn
			then function()
				move(-1)
			end
			else nil
	)
	action(split, "한 단계 전", "quiet", if #saved > 0 then undo else nil)
	action(
		split,
		"초기화",
		"quiet",
		if #saved > 0 or selection > 0
			then function()
				clearDraft()
				refresh()
			end
			else nil
	)
	if port then
		bottom += ah + 10
		x = P
	end
	local rest = W - P - x
	local u = math.floor((rest - 20) * 0.29)
	local have = false
	for _, id in ipairs(me.build) do
		if not s.used[id] and C.byId[id].kind ~= "passive" then
			have = true
			break
		end
	end
	action(u, "추천 배치", "rune", hint)
	action(
		u,
		if s.acted then "사용 완료" elseif have then "능력 사용" else "내 증강체",
		"ability",
		function()
			show("skills")
		end
	)
	action(
		W - P - x,
		if check.valid then check.count .. "장 제출   →" else "제출하기",
		"primary",
		if check.valid then submit else nil
	)
end

local function cardView(v, w, h, o, first)
	local id = o.id
	local card = C.byId[id]
	local accent = K.grades[card.tier]
	local t = card.tier
	local crown = ({ hex("503A80"), hex("683F67"), hex("7035A7"), hex("8B365D") })[t]
	K.grad(v, crown, hex("201039"), 83)
	K.stroke(v, accent, if t >= 3 then 2 else 1.4, 0.08)
	K.trim(v, w, h, accent)
	if not port then
		K.jewel(v, w * 0.5, 0, 15, accent)
	end
	local kind = if card.kind == "passive" then "자동 발동" else "버튼 사용"
	local related = Layout.recipes(C.combos, owned, id)
	local nextRecipe = related[1]
	local tip = if nextRecipe
		then (if nextRecipe.left == 1 then "완성  ·  " else "연계  ·  ") .. nextRecipe.recipe.name
		else nil
	local enough = first or (me.gold >= o.cost and #me.build < C.limit)
	local why = if #me.build >= C.limit then "보유 한도" else tostring(o.cost - me.gold) .. "G 부족"
	if id == "deal" and (me.score < 2 or #me.build > C.limit - 2 or owned["end"] and owned.nuke) then
		enough = false
		why = "계약 조건 미충족"
	end
	local action = if not enough then why elseif first then "선택하기" else o.cost .. " G   ·   구매"
	local buy = if enough
		then function()
			send("buy", { id = id })
		end
		else nil
	local style = ({ "secondary", "primary", "ability", "red" })[t]
	if port then
		local iconSize = math.min(123, h - 45)
		local tx = iconSize + 30
		K.emblem(v, 12, (h - iconSize) / 2, iconSize, card, accent)
		K.pill(v, tx, 15, 88, 28, C.tiers[t], accent, 15)
		text(v, tx + 101, 14, 153, 29, kind, 14, c.sub)
		text(v, tx, 48, w - tx - 168, 36, card.name, 22, c.white)
		text(v, tx, 85, w - tx - 162, h - 95, card.desc, 16, c.sub, nil, "regular", true)
		btn(v, w - 155, h - 69, 141, 53, action, if first then "primary" else style, buy, 16)
		if tip then
			local rel = K.hit(v, w - 174, 5, 166, h - 78, function()
				openRecipes(id)
			end)
			text(
				rel,
				1,
				0,
				164,
				h - 78,
				tip .. "  ›",
				15,
				if nextRecipe.left == 1 then c.accent else accent,
				"center",
				nil,
				true
			)
		end
		return
	end
	local iconSize = math.max(56, math.min(154, h - 245))
	local minY = if h < 325 then 18 else 39
	K.pill(v, 17, 15, 86, 29, C.tiers[t], accent, 15)
	text(v, w - 136, 14, 118, 29, kind, 15, c.sub, "right")
	local emblem = K.emblem(v, (w - iconSize) / 2, minY, iconSize, card, accent)
	if animate then
		K.arrive(emblem, 8, 0.07)
	end
	local titleY = minY + iconSize + 5
	text(v, 10, titleY, w - 20, 39, card.name, if compact then 23 else 26, c.white, "center")
	text(v, 22, titleY + 40, w - 44, math.max(54, h - 150 - titleY), card.desc, 17, c.sub, "center", "regular", true)
	if tip then
		local rel = K.hit(v, 16, h - 110, w - 32, 35, function()
			openRecipes(id)
		end)
		text(rel, 2, 0, w - 36, 35, tip .. "   ›", 16, if nextRecipe.left == 1 then c.accent else accent, "center")
	else
		text(v, 8, h - 110, w - 16, 35, "독립 효과", 15, c.dim, "center", "regular")
	end
	btn(v, 18, h - 70, w - 36, 53, action, if first then "primary" else style, buy, 19)
end
local function resultRows(y, h)
	local w = W - 2 * P
	local columns = if port then 2 else #s.results
	local sw = (w - 12 * (columns - 1)) / columns
	for i, r in ipairs(s.results) do
		local col = if port then (i - 1) % 2 else i - 1
		local row = if port then math.floor((i - 1) / 2) else 0
		local player = s.players[r.seat]
		local v =
			box(page, P + col * (sw + 12), y + row * (h + 10), sw, h, if r.seat == s.seat then c.active else c.base, 15)
		local winner = i == 1
		if winner then
			K.stroke(v, c.gold, 1.5, 0.33)
		end
		K.avatar(v, 12, (h - 41) / 2, 41, r.seat)
		text(
			v,
			65,
			h / 2 - 27,
			sw - 76,
			26,
			i .. "위   " .. player.name .. (if s.phase == "over" then "  ·  " .. player.score .. "점" else ""),
			17,
			if winner then c.gold else c.white
		)
		text(
			v,
			65,
			h / 2 + 1,
			sw - 70,
			27,
			"+" .. r.points .. "점    +" .. r.gold .. "G    이자 " .. r.interest .. "G",
			15,
			c.sub
		)
		glide(v, i)
	end
	return y + (h + 10) * math.ceil(#s.results / columns)
end
local function finishView()
	local p = s.players[s.winner]
	local self = s.seat == s.winner
	local y = H - (if port then 221 else 128)
	resultRows(y, if port then 84 else 83)
	local height = y - 85
	local center = W / 2
	local d = math.min(206, height * 0.39)
	local badge = K.emblem(page, center - d / 2, 93, d, nil, c.gold)
	glide(badge)
	for i = 1, 25 do
		local dx = (if i % 2 == 0 then -1 else 1) * (d * 0.64 + math.abs(math.cos(i * 2.4)) * W * 0.27)
		local dy = math.sin(i * 2.4) * d * 0.44
		local hue = K.seats[i % 4 + 1]
		if i % 4 == 0 then
			K.spark(page, center + dx, 93 + d * 0.58 + dy, 25, hue)
		else
			K.diamond(page, center + dx, 93 + d * 0.58 + dy, 7, hue)
		end
	end
	text(page, P, 98 + d, W - 2 * P, 50, if self then "최종 우승!" else "최종 우승자", 29, c.gold, "center")
	text(
		page,
		P,
		158 + d,
		W - 2 * P,
		76,
		p.name .. "   " .. p.score .. "점",
		if port then 38 else 48,
		c.white,
		"center",
		"display"
	)
	text(
		page,
		P,
		240 + d,
		W - 2 * P,
		54,
		if #p.names > 0 then table.concat(p.names, "   ·   ") else "증강체 " .. #p.build .. "개",
		18,
		c.sub,
		"center",
		nil,
		true
	)
end
local function market()
	local first = s.phase == "draft"
	local w = W - 2 * P
	if s.phase == "over" then
		finishView()
		return
	end
	local y = if first then 90 else resultRows(82, if compact then 59 else 68)
	if not me or me.ready then
		local start = if first then 127 else y + 25
		text(page, P, start, w, 61, if me then "준비 완료" else "경기 관전 중", 36, c.accent, "center")
		text(
			page,
			P,
			start + 62,
			w,
			46,
			"다른 플레이어가 선택을 마치면 시작해요.",
			18,
			c.sub,
			"center"
		)
		for i, p in ipairs(s.players) do
			local tx = W / 2 + (i - (#s.players + 1) / 2) * (if port then 139 else 206)
			local a = K.hit(page, tx - 67, start + 153, 134, 179, function()
				openBuild(i)
			end)
			K.avatar(a, 29, 0, 76, i)
			text(a, 0, 89, 134, 32, p.name, 17, c.white, "center")
			text(
				a,
				0,
				124,
				134,
				32,
				if p.ready then "준비 완료" else "선택 중",
				16,
				if p.ready then c.accent else c.dim,
				"center"
			)
		end
		return
	end
	local head = if first then (if port then 102 else 116) else (if port then 84 else 76)
	if first then
		text(page, P, y, w, 55, "첫 증강체를 선택하세요", if port then 31 else 36, c.white, "center")
		text(
			page,
			P,
			y + 53,
			w,
			38,
			"한 장 무료   ·   시간이 끝나면 첫 카드가 선택돼요",
			18,
			c.dim,
			"center",
			"regular"
		)
	else
		text(page, P, y, w * 0.5, head - 4, "내 상점    " .. me.gold .. " G", 25, c.gold)
		local streak = if me.wins + me.losses == 0
			then ""
			else math.max(me.wins, me.losses) .. (if me.wins > 0 then "연승" else "연패")
		text(
			page,
			P + w * 0.39,
			y,
			w * 0.61,
			head - 4,
			streak .. "     금고 " .. me.bank .. "G     보유 " .. #me.build .. " / " .. C.limit,
			17,
			c.sub,
			"right"
		)
	end
	local foot = if first then 66 else (if compact then 93 else 108)
	local ch = if port then math.floor((H - foot - y - head - 28) / 3) else math.min(508, H - foot - y - head)
	local cw = if port then w else (w - 36) / 3
	local startY = y + head
	for i = 1, 3 do
		local o = s.offer[i]
		local v = box(
			page,
			P + (if port then 0 else (i - 1) * (cw + 18)),
			startY + (if port then (i - 1) * (ch + 14) else 0),
			cw,
			ch,
			c.base,
			20
		)
		if o then
			cardView(v, cw, ch, o, first)
		else
			text(v, 0, 0, cw, ch, "구매 완료", 21, c.dim, "center")
		end
		glide(v, i)
	end
	if first then
		text(
			page,
			P,
			H - 60,
			w,
			49,
			if note ~= ""
				then note
				else "카드의 연계 이름을 누르면 필요한 증강체를 볼 수 있어요.",
			16,
			if note ~= "" then c.danger else c.sub,
			"center"
		)
		return
	end
	local yy = H - foot + 15
	local bw = math.floor((w - 24) * 0.29)
	local rr = if s.free > 0 then "무료 " .. s.free .. "회" else s.reroll .. "G"
	btn(
		page,
		P,
		yy,
		bw,
		55,
		"새로고침  " .. rr,
		"secondary",
		if me.gold >= s.reroll
			then function()
				send("reroll")
			end
			else nil,
		17
	)
	btn(page, P + bw + 12, yy, bw, 55, "강화   6G", "ability", function()
		openBuild(s.seat)
	end, 17)
	btn(page, P + 2 * bw + 24, yy, w - 2 * bw - 24, 55, "준비 완료   →", "primary", function()
		send("ready")
	end, 19)
	text(page, P, yy + 56, w, if compact then 21 else 32, note, 15, c.danger, "center")
end

local tips = {
	{
		"판과 경기",
		"12장으로 시작해 손패를 먼저 비우면 그 판의 1위예요. 1위는 3점, 2위는 1점을 받아요. 누군가 9점 이상이면 최종 우승자를 정해요.",
	},
	{
		"같은 숫자",
		"서로 다른 색의 같은 숫자 3~4장을 묶어요. 조커 없이 손패로만 네 장을 내면 순수 4종 세트예요.",
	},
	{
		"연속 숫자",
		"같은 색의 숫자를 3장 이상 연속으로 놓아요. 13 다음에 1은 올 수 없어요. J 타일은 빈자리를 채우는 조커예요.",
	},
	{
		"타일 옮기기",
		"타일을 누르고 ‘새 조합’이나 기존 묶음의 +를 선택하세요. 테이블의 모든 타일과 내 손패 한 장 이상을 사용해야 해요. 첫 제출에 필요한 점수는 없어요.",
	},
	{
		"턴 종료",
		"18초 안에 제출하거나 한 장을 뽑으세요. 시간이 끝나면 첫 후보를 자동으로 뽑아요. 추천 배치는 직접 제출해야 해요.",
	},
	{
		"능력 사용",
		"버튼 능력은 한 턴에 한 개씩, 각 능력은 판당 한 번 쓸 수 있어요. 사용 시 미제출 배치는 초기화돼요. 상대 이름을 누르면 보유 능력을 볼 수 있어요.",
	},
	{
		"상점과 이자",
		"보유 골드 10G당 이자 1G를 받아요. 기본 한도는 3G예요. 강화 시 자동 능력은 매 판 보호막 +1, 버튼 능력은 사용 시 +2G를 줘요.",
	},
	{
		"남은 순위",
		"남은 장수, 합계가 작은 순으로 정해요. 조커는 30으로 계산해요. 동점이면 선공부터 가까운 순이에요. 80턴이나 더미 소진 후 4턴 연속 패스 시에도 정산해요.",
	},
	{
		"키보드",
		"H 추천 배치    G 새 조합    Z 한 단계 전    R 손패 복귀    A 능력    Enter 제출    Esc 창 닫기 또는 선택 취소",
	},
}
local function startCast(id)
	skill = id
	color, number, target, chosen = 1, 1, nil, nil
	show("cast")
end
local function buildView(v, w, h)
	local use = modal == "skills"
	local seat = if use then s.seat else inspect
	local p = s.players[seat]
	local editable = s.seat == seat and s.phase == "shop" and not p.ready
	local heading = p.name .. "    " .. p.gold .. " G   ·   " .. #p.build .. " / " .. C.limit .. "개"
	text(v, 23, 68, w - 46, 32, heading, 18, c.gold)
	local combo = if #p.names == 0 then "활성 콜라보 없음" else table.concat(p.names, "  ·  ")
	text(v, 23, 98, w - 46, 31, combo, 15, c.accent)
	local rowH = if port then 132 else 95
	local area = K.scroll(v, 17, 136, w - 34, h - 204, rowH * #p.build + 5, positions, "build" .. seat)
	if #p.build == 0 then
		text(area, 15, 20, w - 62, 52, "아직 선택한 증강체가 없어요.", 18, c.sub)
	end
	for i, id in ipairs(p.build) do
		local card = C.byId[id]
		local improved = p.upgraded[id]
		local row = box(area, 4, 4 + (i - 1) * rowH, w - 51, rowH - 10, c.tile, 13)
		local accent = K.grades[card.tier]
		K.emblem(row, 10, 12, 58, card, accent)
		text(row, 80, 10, 226, 32, card.name .. (if improved then "  ★" else ""), 18, accent)
		text(
			row,
			80,
			42,
			205,
			24,
			C.tiers[card.tier] .. "    " .. (if card.kind == "passive" then "자동" else "버튼"),
			15,
			c.dim
		)
		if port then
			text(row, 15, 70, w - 81, 47, card.desc, 16, c.sub, nil, "regular", true)
		else
			text(row, 282, 5, w - 492, 73, card.desc, 16, c.sub, nil, "regular", true)
		end
		if use and card.kind ~= "passive" then
			local can = not s.acted and not s.used[id]
			btn(
				row,
				w - 200,
				14,
				132,
				50,
				if can then "사용" else "사용함",
				"ability",
				if can
					then function()
						startCast(id)
					end
					else nil
			)
		elseif not use and editable and not improved then
			btn(
				row,
				w - 200,
				14,
				132,
				50,
				"강화 6G",
				"rune",
				if p.gold >= 6
					then function()
						send("upgrade", { id = id })
					end
					else nil
			)
		elseif seat == s.seat then
			btn(row, w - 200, 14, 132, 50, "연계 보기", "quiet", function()
				openRecipes(id)
			end, 15)
		end
	end
	text(
		v,
		22,
		h - 64,
		w - 44,
		56,
		if use
			then "능력을 발동하면 미제출 배치가 초기화돼요."
			elseif
				editable
			then "강화 효과    자동은 판 시작 시 방패 +1   ·   버튼은 사용할 때 +2G"
			else "보호막 " .. p.shield .. "   ·   반사 " .. p.reflect .. "   ·   금고 " .. p.bank .. " G",
		16,
		c.sub,
		"center",
		nil,
		true
	)
end
local function recipes(v, w, h)
	local all = Layout.recipes(C.combos, owned, focusRecipe)
	local items = {}
	for _, item in ipairs(all) do
		if filter == 0 or filter == item.recipe.tier then
			table.insert(items, item)
		end
	end
	local tw = (w - 76) / 4
	for i, name in ipairs({ "전체", "일반", "특수", "초월" }) do
		btn(
			v,
			23 + (i - 1) * (tw + 10),
			76,
			tw,
			42,
			name,
			if filter == i - 1 then "primary" else "secondary",
			function()
				filter = i - 1
				positions.combos = 0
				show("combos")
			end,
			16
		)
	end
	local heading = if focusRecipe
		then C.byId[focusRecipe].name .. "와 연결되는 콜라보"
		else "완성까지 남은 증강체가 적은 순서예요."
	text(v, 24, 121, w - 191, 43, heading, 16, c.sub)
	if focusRecipe then
		btn(v, w - 161, 124, 138, 37, "전체 보기", "quiet", function()
			openRecipes()
		end, 15)
	end
	local step = if port then 155 else 107
	local area = K.scroll(v, 18, 168, w - 36, h - 184, #items * step + 4, positions, "combos")
	if #items == 0 then
		text(area, 12, 15, w - 76, 48, "연결되는 콜라보가 없어요.", 18, c.dim)
	end
	for i, item in ipairs(items) do
		local def = item.recipe
		local tint = if item.left == 0 then c.accent else K.grades[def.tier + 1]
		local row = box(area, 5, 4 + (i - 1) * step, w - 56, step - 10, if item.left == 0 then c.active else c.tile, 12)
		local names = {}
		for _, id in ipairs(def.needs) do
			table.insert(names, C.byId[id].name .. (if owned[id] then "(보유)" else ""))
		end
		text(row, 15, 10, 218, 33, def.name, 19, tint)
		text(
			row,
			if port then 242 else 15,
			if port then 10 else 46,
			if port then w - 316 else 189,
			32,
			({ "일반", "특수", "초월" })[def.tier]
				.. "    "
				.. (if item.left == 0 then "완성" else item.have .. " / " .. #def.needs),
			15,
			c.sub,
			if port then "right" else nil
		)
		text(
			row,
			if port then 15 else 219,
			if port then 45 else 6,
			if port then w - 87 else w - 292,
			45,
			table.concat(names, " + "),
			16,
			c.white,
			nil,
			nil,
			true
		)
		text(
			row,
			if port then 15 else 219,
			if port then 91 else 49,
			if port then w - 87 else w - 292,
			44,
			def.desc,
			15,
			c.sub,
			nil,
			"regular",
			true
		)
	end
end
local function castView(v, w, h)
	local card = C.byId[skill]
	local needsTarget = card.kind == "target" or card.kind == "curse"
	local alchemy = card.kind == "alchemy"
	local accent = K.grades[card.tier]
	K.emblem(v, 21, 78, 79, card, accent)
	text(v, 118, 74, w - 143, 36, card.name, 23, accent)
	text(v, 118, 109, w - 143, 55, card.desc, 17, c.sub, nil, "regular", true)
	if needsTarget then
		local tw = (w - 44 - 10 * (#s.players - 2)) / (#s.players - 1)
		local j = 0
		for i, p in ipairs(s.players) do
			if s.seat == i then
				continue
			end
			local a = K.hit(v, 22 + j * (tw + 10), 183, tw, if port then 165 else 125, function()
				target = i
				show("cast")
			end, 14)
			a.BackgroundColor3 = if target == i then c.active else c.tile
			a.BackgroundTransparency = 0
			K.stroke(a, if target == i then c.accent else c.edge, if target == i then 2 else 1)
			K.avatar(a, 12, 11, 35, i)
			text(a, 54, 10, tw - 61, 35, p.name, 16, c.white)
			text(a, 12, 52, tw - 24, 30, p.score .. "점   ·   " .. p.count .. "장", 18, c.gold, "center")
			text(a, 10, 84, tw - 20, 31, "방패 " .. p.shield .. "    반사 " .. p.reflect, 15, c.sub, "center")
			if port then
				text(
					a,
					10,
					117,
					tw - 20,
					35,
					if i == target then "대상 선택됨" else "선택",
					15,
					c.accent,
					"center"
				)
			end
			j += 1
		end
	elseif alchemy then
		local cols = math.floor((w - 58) / 61)
		local hand = K.scroll(
			v,
			22,
			172,
			w - 44,
			if port then 161 else 86,
			math.ceil(#s.hand / cols) * 79 + 3,
			positions,
			"choose"
		)
		for i, id in ipairs(s.hand) do
			K.tile(hand, 4 + (i - 1) % cols * 61, 9 + math.floor((i - 1) / cols) * 79, 52, 65, tiles[id], function()
				chosen = id
				show("cast")
			end, chosen == id)
		end
		local columns = if port then 7 else 13
		local bw = (w - 46) / columns
		for i = 1, 13 do
			btn(
				v,
				23 + (i - 1) % columns * bw,
				(if port then 422 else 328) + math.floor((i - 1) / columns) * 59,
				bw - 5,
				49,
				tostring(i),
				if number == i then "primary" else "secondary",
				function()
					number = i
					show("cast")
				end,
				18
			)
		end
	else
		local d = math.clamp(h - 375, 94, 155)
		K.emblem(v, (w - d) / 2, 176, d, card, accent)
	end
	if alchemy or card.kind == "curse" then
		local bw = (w - 45) / 4
		for i = 1, 4 do
			local y = if port then 358 elseif alchemy then 266 else 325
			local option = K.hit(v, 23 + (i - 1) * bw, y, bw - 8, 48, function()
				color = i
				show("cast")
			end, 12)
			option.BackgroundColor3 = if color == i then c.white else c.tile
			option.BackgroundTransparency = 0
			K.pip(option, 26, 24, 14, i, K.inks[i])
			text(
				option,
				39,
				0,
				bw - 55,
				48,
				({ "빨강", "파랑", "초록", "노랑" })[i],
				17,
				if color == i then c.night else c.sub,
				"center"
			)
		end
	end
	local yes = (not needsTarget or target ~= nil) and (not alchemy or chosen ~= nil)
	local msg = if not yes
		then (if alchemy then "바꿀 타일을 고르세요" else "대상을 선택하세요")
		else "능력 발동"
	text(
		v,
		20,
		h - 135,
		w - 40,
		43,
		if needsTarget
				and target
				and s.players[target].reflect > 0
			then "상대가 반사 능력을 갖고 있어요. 공격이 되돌아옵니다."
			else "발동하면 미제출 배치가 초기화돼요.",
		16,
		c.gold,
		"center",
		nil,
		true
	)
	btn(v, 22, h - 81, 155, 56, "뒤로", "quiet", function()
		show("skills")
	end)
	btn(
		v,
		190,
		h - 81,
		w - 212,
		56,
		msg,
		"ability",
		if yes
			then function()
				show(nil)
				send("use", { id = skill, target = target, color = color, number = number, tile = chosen })
			end
			else nil,
		19
	)
end
show = function(which)
	local entering = not modal
	if popup then
		popup:Destroy()
		popup = nil
	end
	dialogTimer = nil
	modal = which
	if not which then
		return
	end
	popup = K.hit(root, 0, 0, W, H, function()
		show(nil)
	end, 0)
	popup.BackgroundColor3 = c.deep
	popup.BackgroundTransparency = 0.17
	local w = math.min(W - 38, 920)
	local h = math.min(H - 36, if port then 838 else 658)
	local v = box(popup, (W - w) / 2, (H - h) / 2, w, h, c.base, 20)
	v.Active = true
	K.stroke(v, c.accent, 1.4, 0.37)
	K.jewel(v, w / 2, 0, 15, c.purple)
	if entering then
		K.arrive(v, 12)
	end
	local title = ({
		help = "플레이 방법",
		combos = "콜라보 도감",
		skills = "내 증강체",
		cast = "능력 사용",
		build = "보유 증강체",
	})[which]
	text(v, 23, 11, w - 248, 45, title, 24, c.white)
	dialogTimer = text(v, w - 216, 12, 83, 43, "", 20, c.gold, "center")
	btn(v, w - 118, 13, 97, 42, "닫기", "secondary", function()
		show(nil)
	end, 16)
	box(v, 22, 65, w - 44, 1, c.edge)
	if which == "help" then
		local step = if port then 127 else 100
		local area = K.scroll(v, 19, 77, w - 38, h - 94, #tips * step, positions, "help")
		for i, tip in ipairs(tips) do
			local y = (i - 1) * step
			text(area, 7, y, 158, if port then 38 else step - 8, string.format("%02d   %s", i, tip[1]), 17, c.accent)
			text(
				area,
				if port then 7 else 165,
				y + (if port then 34 else 0),
				if port then w - 67 else w - 231,
				if port then step - 41 else step - 8,
				tip[2],
				17,
				c.sub,
				nil,
				"regular",
				true
			)
			box(area, 6, y + step - 3, w - 64, 1, c.edge)
		end
	elseif which == "combos" then
		recipes(v, w, h)
	elseif which == "cast" then
		castView(v, w, h)
	else
		buildView(v, w, h)
	end
	clock()
end

clock = function()
	if not timer or not s or not s.deadline then
		return
	end
	local duration = if s.phase == "shop" then C.shopSeconds elseif s.phase == "draft" then C.draftSeconds else C.seconds
	local remaining = math.max(0, s.deadline - workspace:GetServerTimeNow())
	local caption = math.ceil(remaining) .. "초"
	local tint = if remaining <= 5 then c.danger elseif remaining <= 9 then c.gold else c.accent
	if timer.Text ~= caption then
		timer.Text = caption
		timer.TextColor3 = tint
	end
	if dialogTimer then
		dialogTimer.Text = caption
		dialogTimer.TextColor3 = tint
	end
	bar.BackgroundColor3 = tint
	bar.Size = UDim2.fromOffset(math.clamp(remaining / duration, 0, 1) * barWidth, 5)
end

render = function()
	if page then
		page:Destroy()
	end
	timer, bar, turnBody = nil, nil, nil
	page = box(root, 0, 0, W, H, nil)
	if not s then
		text(page, 0, H / 2 - 28, W, 55, "RUMMY CHAOS   /   서버 연결 중", 22, c.accent, "center")
		return
	end
	if s.phase ~= "turn" then
		for j = 1, 52 do
			local x, y = W * ((j * 37) % 103) / 103, H * ((j * 73) % 113) / 113
			if j % 11 == 0 and y > 76 then
				K.twinkle(page, x, y, 10 + j % 9, c.accent)
			else
				K.diamond(page, x, y, 1 + j % 4, if j % 2 == 0 then c.accent else c.purple, 0.45 + j % 4 * 0.1)
			end
		end
	end
	header()
	if s.phase == "lobby" then
		lobby()
	elseif s.phase == "turn" then
		layout.tableTop = scores()
		redrawBoard()
	else
		market()
	end
	show(modal)
	clock()
	effects = {}
	animate = false
end
local function measure()
	local size = backdrop.AbsoluteSize
	local nextLayout = Layout.screen(size.X, size.Y)
	local rebuild = not layout or layout.w ~= nextLayout.w or layout.h ~= nextLayout.h
	scale.Scale = nextLayout.scale
	if rebuild then
		layout = nextLayout
		W, H, P, port, compact = layout.w, layout.h, layout.pad, layout.portrait, layout.compact
		root.Size = UDim2.fromOffset(W, H)
		positions = {}
		render()
	end
end
measure()
backdrop:GetPropertyChangedSignal("AbsoluteSize"):Connect(measure)
remote.OnClientEvent:Connect(function(update)
	local newStage = not s or s.session ~= update.session or s.rev ~= update.rev or s.phase ~= update.phase
	local actionDone = newStage or s.ver ~= update.ver
	deltas(s, update)
	s = update
	me = s.players[s.seat]
	owned, tiles = {}, {}
	for _, id in ipairs(if me then me.build or {} else {}) do
		owned[id] = true
	end
	for _, t in ipairs(s.visible or {}) do
		tiles[t.id] = t
	end
	if newStage then
		modal = nil
		positions = {}
		animate = true
	end
	if actionDone then
		clearDraft()
	end
	if s.error then
		note = s.error
		modal = nil
	end
	render()
end)
Input.InputBegan:Connect(function(input, processed)
	if processed or not s or Input:GetFocusedTextBox() then
		return
	end
	local key = input.KeyCode
	if key == Enum.KeyCode.Escape then
		if modal then
			show(nil)
		elseif myTurn() then
			selected = {}
			refresh()
		end
	elseif myTurn() and not modal then
		if key == Enum.KeyCode.H then
			hint()
		elseif key == Enum.KeyCode.Z then
			undo()
		elseif key == Enum.KeyCode.G then
			move(0)
		elseif key == Enum.KeyCode.R then
			move(-1)
		elseif key == Enum.KeyCode.A then
			show("skills")
		elseif key == Enum.KeyCode.Return then
			submit()
		end
	end
end)
RunService.Heartbeat:Connect(clock)
remote:FireServer({ op = "hello" })
