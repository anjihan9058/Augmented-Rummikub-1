-- RUMMY CHAOS | All table edits are private drafts until the server accepts a submission.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local shared = ReplicatedStorage:WaitForChild("Chaos")
local C = require(shared:WaitForChild("Catalog"))
local Rules = require(shared:WaitForChild("Rules"))
local remote = shared:WaitForChild("Match")
local gui = Instance.new("ScreenGui")
gui.Name = "RummyChaos"
gui.ResetOnSpawn = false
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 3
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
local function hex(s)
	return Color3.fromHex(s)
end
local bg, base, layer, line = hex("091519"), hex("102329"), hex("19343B"), hex("29505A")
local ink, muted, mint, gold, red = hex("F1F9F4"), hex("9AB6BA"), hex("63F0C3"), hex("FFD16C"), hex("FF8485")
local grades = { hex("C4D6E8"), gold, hex("C5A1FF"), hex("FF8F94") }
local colors = { hex("CA394D"), hex("195FBC"), hex("087453"), hex("AA6000") }
local shapes = { "●", "◆", "▲", "■" }
local function make(kind, parent, x, y, w, h, color, radius)
	local v = Instance.new(kind)
	v.BorderSizePixel = 0
	v.Position = UDim2.fromOffset(x, y)
	v.Size = UDim2.fromOffset(w, h)
	v.BackgroundColor3 = color or base
	v.BackgroundTransparency = if color then 0 else 1
	v.Parent = parent
	if radius then
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, radius)
		corner.Parent = v
	end
	return v
end
local function panel(parent, x, y, w, h, color, radius)
	return make("Frame", parent, x, y, w, h, color, radius or 12)
end
local function label(parent, x, y, w, h, value, size, color, bold, center)
	local v = make("TextLabel", parent, x, y, w, h)
	v.TextColor3 = color or ink
	v.TextSize = size or 17
	v.Text = tostring(value)
	v.Font = if bold then Enum.Font.GothamBold else Enum.Font.GothamMedium
	v.TextXAlignment = if center then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
	v.TextWrapped = true
	return v
end
local function btn(parent, x, y, w, h, value, back, fg, fn, size)
	local v = make("TextButton", parent, x, y, w, h, back or layer, 9)
	v.Text = value
	v.TextSize = size or 17
	v.TextColor3 = fg or ink
	v.Font = Enum.Font.GothamBold
	v.TextWrapped = true
	v.AutoButtonColor = fn ~= nil
	if fn then
		v.Activated:Connect(fn)
	end
	return v
end
local positions = {}
local function scroll(parent, key, x, y, w, h, height)
	local view = make("ScrollingFrame", parent, x, y, w, h)
	view.ScrollBarThickness = 5
	view.ScrollBarImageColor3 = muted
	view.CanvasSize = UDim2.fromOffset(0, height)
	view.ScrollingDirection = Enum.ScrollingDirection.Y
	view.CanvasPosition = Vector2.new(0, math.clamp(positions[key] or 0, 0, math.max(0, height - h)))
	view:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		positions[key] = view.CanvasPosition.Y
	end)
	return view
end
local backdrop = make("Frame", gui, 0, 0, 1, 1, bg)
backdrop.Size = UDim2.fromScale(1, 1)
local grad = Instance.new("UIGradient")
grad.Color = ColorSequence.new(hex("FFFFFF"), hex("78939E"))
grad.Rotation = 65
grad.Parent = backdrop
local root = panel(backdrop, 0, 0, 1160, 736, nil)
root.AnchorPoint = Vector2.new(0.5, 0.5)
root.Position = UDim2.fromScale(0.5, 0.5)
local scale = Instance.new("UIScale")
scale.Parent = root
local function measure()
	local size = backdrop.AbsoluteSize
	scale.Scale = math.max(0.05, math.min(size.X / 1160, size.Y / 736))
end
measure()
backdrop:GetPropertyChangedSignal("AbsoluteSize"):Connect(measure)
local s, me, tiles, owned, timer
local render
local draft, selected, saved = {}, {}, {}
local modal, inspect, skill, chosen, color, number, target = nil, nil, nil, nil, 1, 1, nil
local note = ""
local function send(op, args)
	local payload = args or {}
	payload.op, payload.rev, payload.ver, payload.session = op, s.rev, s.ver, s.session
	remote:FireServer(payload)
end
local function myTurn()
	return s.phase == "turn" and s.seat > 0 and s.active == s.seat
end
local function draftReset()
	draft, selected, saved = Rules.copy(s.board or {}), {}, {}
	note = ""
end
local function remember()
	table.insert(saved, Rules.copy(draft))
	if #saved > 32 then
		table.remove(saved, 1)
	end
end
local function switch(page)
	modal = page
	render()
end
local function tile(parent, x, y, id, small, chosenNow, fn)
	local t = tiles[id]
	local w, h = if small then 46 else 56, if small then 55 else 68
	local shade = if t.n == 0 then hex("7332AB") else colors[t.c]
	local v = btn(
		parent,
		x,
		y,
		w,
		h,
		"",
		if chosenNow then mint elseif t.n == 0 then hex("E7D8FF") else hex("FFFAEA"),
		shade,
		fn
	)
	label(v, 0, 0, w, h - 15, if t.n == 0 then "★" else t.n, if small then 25 else 30, shade, true, true)
	label(
		v,
		0,
		h - 21,
		w,
		18,
		if t.n == 0 then "JOKER" else shapes[t.c] .. " " .. C.colors[t.c],
		if small then 11 else 13,
		shade,
		true,
		true
	)
	if chosenNow then
		panel(v, 6, h - 5, w - 12, 3, bg, 2)
	end
	return v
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
	note = ""
	render()
end
local function move(dest)
	if not next(selected) then
		note = "이동할 타일을 먼저 골라 주세요."
		render()
		return
	end
	local moved = {}
	for id in pairs(selected) do
		if dest == -1 and not table.find(s.hand, id) then
			note = "내 손패만 되돌릴 수 있어요."
			render()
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
		note = "한 묶음에는 최대 13장까지 놓을 수 있어요."
		render()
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
	note = ""
	render()
end
local function hint()
	local proposal = Rules.hint(s.board, s.hand, tiles, owned, s.curse)
	if proposal then
		remember()
		draft, selected = proposal, {}
		positions.board = math.huge
		note = "추천 배치예요. 확인하고 제출하세요."
	else
		note = "추천을 찾지 못했어요. 직접 재배치하거나 한 장 뽑으세요."
	end
	render()
end
local function submit()
	local result, err = Rules.validate(s.board, s.hand, tiles, draft, owned, s.curse)
	if not result then
		note = err
		render()
		return
	end
	send("play", { board = draft })
end
local function header()
	label(root, 26, 10, 270, 48, "RUMMY", 32, ink, true)
	label(root, 156, 10, 198, 48, "CHAOS", 32, mint, true)
	if s.phase ~= "lobby" then
		local title = if s.phase == "draft"
			then "첫 증강체 선택"
			elseif s.phase == "shop" then "판 정산  /  상점"
			elseif s.phase == "over" then "최종 결과"
			else s.round .. "판   ·   " .. s.turn .. "턴   /   " .. s.pile .. "장 남음"
		label(root, 326, 16, 360, 38, title, 19, ink, true)
		timer = label(root, 688, 12, 108, 46, "", 26, gold, true, true)
	end
	btn(root, 821, 15, 141, 40, "콜라보  40", layer, mint, function()
		switch("combos")
	end)
	btn(root, 972, 15, 160, 40, "게임 방법  ?", layer, ink, function()
		switch("help")
	end)
	for i, p in ipairs(s.players) do
		local x = 26 + (i - 1) * 280
		local active = s.active == i
		local self = i == s.seat
		local v = btn(
			root,
			x,
			68,
			269,
			88,
			"",
			if active then mint elseif self then line else base,
			nil,
			if s.phase == "lobby"
				then nil
				else function()
					inspect = i
					switch("build")
				end
		)
		local c = if active then bg else ink
		local sub = if active then bg else muted
		local name = label(v, 14, 7, 177, 28, i .. "  " .. p.name .. (if self then " (나)" else ""), 17, c, true)
		name.TextWrapped = false
		name.TextTruncate = Enum.TextTruncate.AtEnd
		if p.score then
			label(v, 193, 6, 65, 30, p.score .. " / 9", 18, if active then bg else gold, true, true)
			label(
				v,
				14,
				37,
				240,
				22,
				p.count .. "장    " .. p.gold .. " G    방패 " .. p.shield .. "    반사 " .. p.reflect,
				15,
				c,
				true
			)
			local detail = if p.ready
				then "준비 완료"
				elseif active then "지금 플레이 중"
				elseif #p.names > 0 then table.concat(p.names, " · ")
				else "증강체 " .. #p.build .. "개"
			local t = label(v, 14, 60, 240, 21, detail, 14, sub)
			t.TextWrapped = false
			t.TextTruncate = Enum.TextTruncate.AtEnd
		else
			label(
				v,
				14,
				39,
				241,
				32,
				if i <= s.count then "참가 완료" else "빈자리",
				17,
				if self then mint else muted,
				true
			)
		end
	end
end

local function lobby()
	local v = panel(root, 26, 173, 1108, 535, base)
	label(v, 42, 39, 550, 32, "4인 경쟁  /  승점 9점 선취", 18, mint, true)
	label(v, 42, 85, 630, 130, "먼저 비우고,\n조합을 완성하라", 48, ink, true)
	label(
		v,
		42,
		233,
		620,
		72,
		"4명이 모이면 자동으로 시작해요.\n연습 경기에서는 빈자리를 봇이 맡아요.",
		21,
		muted
	)
	label(v, 42, 335, 530, 40, s.count .. " / 4명 참가 중", 25, gold, true)
	btn(
		v,
		42,
		400,
		404,
		68,
		if s.seat == 1
			then "빈자리 봇으로 채우고 시작  →"
			else "1번 플레이어가 시작할 수 있어요",
		if s.seat == 1 then mint else layer,
		bg,
		if s.seat == 1
			then function()
				send("practice")
			end
			else nil,
		20
	)
	for i = 1, 4 do
		local card = panel(v, 592 + 111 * (i - 1), 148 + math.abs(i - 2.5) * 27, 105, 148, hex("FFFAEA"), 15)
		card.Rotation = (i - 2.5) * 9
		label(card, 0, 13, 105, 82, 9, 59, colors[i], true, true)
		label(card, 0, 96, 105, 33, shapes[i], 27, colors[i], true, true)
	end
	label(v, 600, 380, 437, 40, "12장으로 시작     ·     한 턴 18초", 19, muted, true, true)
end

local function market()
	local first = s.phase == "draft"
	local over = s.phase == "over"
	if not first then
		for rank, r in ipairs(s.results) do
			local v = panel(root, 26 + (rank - 1) * 280, 171, 269, 66, base)
			local name = label(
				v,
				13,
				6,
				243,
				24,
				rank .. "위   " .. s.players[r.seat].name .. "   ·   " .. r.left .. "장",
				17,
				if rank == 1 then gold else ink,
				true
			)
			name.TextWrapped = false
			name.TextTruncate = Enum.TextTruncate.AtEnd
			label(
				v,
				13,
				32,
				245,
				26,
				"+" .. r.points .. "점    +" .. r.gold .. "G   (이자 " .. r.interest .. "G)",
				16,
				mint
			)
		end
	end
	if over then
		local w = s.players[s.winner]
		label(root, 50, 301, 1060, 50, "FINAL  /  최종 우승", 24, gold, true, true)
		label(root, 50, 358, 1060, 96, w.name .. "  ·  " .. w.score .. "점", 48, mint, true, true)
		label(root, 70, 462, 1020, 90, table.concat(w.names, "   ·   "), 22, ink, true, true)
		label(root, 50, 592, 1060, 60, "잠시 후 대기실로 돌아갑니다.", 19, muted, false, true)
		return
	end
	if not me or me.ready then
		label(
			root,
			50,
			308,
			1060,
			85,
			if me then "준비 완료" else "경기를 관전하고 있어요",
			37,
			mint,
			true,
			true
		)
		label(root, 50, 388, 1060, 70, "다른 플레이어가 선택 중이에요.", 20, muted, false, true)
		return
	end
	local y = if first then 274 else 296
	label(
		root,
		26,
		y - 54,
		823,
		43,
		if first
			then "첫 증강체를 선택하세요"
			else "내 상점     " .. me.gold .. " G    ·    보유 " .. #me.build .. " / " .. C.limit,
		26,
		ink,
		true
	)
	label(
		root,
		795,
		y - 54,
		339,
		43,
		if first
			then "한 장 무료  ·  시간 초과 시 첫 카드"
			else "금고 " .. me.bank .. "G    ·    " .. math.max(me.wins, me.losses) .. (if me.wins > 0
				then "연승"
				else "연패"),
		17,
		muted,
		false,
		true
	)
	for i = 1, 3 do
		local o = s.offer[i]
		local v = panel(root, 26 + (i - 1) * 374, y, 360, 302, base)
		if not o then
			label(v, 27, 107, 306, 80, "구매 완료", 23, muted, true, true)
			continue
		end
		local card = C.byId[o.id]
		local accent = grades[card.tier]
		panel(v, 20, 14, 320, 5, accent, 3)
		label(
			v,
			22,
			27,
			308,
			32,
			C.tiers[card.tier] .. "    /    " .. (if card.kind == "passive" then "자동" else "버튼 · 판당 1회"),
			16,
			accent,
			true
		)
		label(v, 22, 61, 320, 49, card.name, 25, ink, true)
		label(v, 22, 111, 312, 91, card.desc, 18, muted)
		local available = first or (me.gold >= o.cost and #me.build < C.limit)
		btn(
			v,
			20,
			226,
			320,
			56,
			if first then "선택하기" else o.cost .. " G   ·   구매하기",
			if available then accent else layer,
			if available then bg else muted,
			function()
				send("buy", { id = card.id })
			end,
			19
		)
	end
	if not first then
		btn(
			root,
			26,
			615,
			317,
			56,
			"새로고침   " .. (if s.free > 0 then "무료 " .. s.free .. "회" else s.reroll .. " G"),
			layer,
			gold,
			function()
				send("reroll")
			end
		)
		btn(root, 355, 615, 331, 56, "내 증강체 강화   6 G", layer, ink, function()
			inspect = s.seat
			switch("build")
		end)
		btn(root, 698, 615, 436, 56, "준비 완료  →", mint, bg, function()
			send("ready")
		end, 19)
	else
		label(
			root,
			26,
			596,
			1108,
			68,
			"선택한 증강체는 다음 판에도 유지돼요. 함께 갖고 있으면 발동하는 콜라보를 찾아보세요.",
			19,
			muted,
			false,
			true
		)
	end
	label(root, 26, 677, 1108, 36, note, 17, red, true, true)
end

local function tableView()
	local active = myTurn()
	local tablePanel = panel(root, 26, 169, 848, 338, base)
	label(tablePanel, 18, 7, 128, 37, "공용 테이블", 18, mint, true)
	local status = if active
		then "내 차례 · 타일을 골라 묶거나 기존 줄의 +를 누르세요."
		else s.players[s.active].name .. "의 차례"
	label(tablePanel, 160, 7, 668, 37, if note ~= "" then note else status, 16, if note ~= "" then gold else muted)
	local board = scroll(tablePanel, "board", 10, 48, 830, 279, math.max(278, #draft * 66))
	if #draft == 0 then
		label(board, 15, 60, 789, 58, "테이블이 비어 있어요", 24, ink, true, true)
		label(
			board,
			15,
			117,
			789,
			64,
			"색이 다른 같은 숫자 3~4장  또는  같은 색의 연속 숫자 3장 이상",
			18,
			muted,
			false,
			true
		)
	end
	local placed = {}
	for i, group in ipairs(draft) do
		local row = panel(board, 4, (i - 1) * 66, 811, 62, layer, 8)
		label(row, 2, 0, 37, 62, i, 14, muted, true, true)
		for j, id in ipairs(group) do
			placed[id] = true
			tile(row, 41 + (j - 1) * 52, 3, id, true, selected[id], function()
				toggle(id)
			end)
		end
		if active then
			btn(row, 743, 5, 60, 52, "＋", line, mint, function()
				move(i)
			end, 25)
		end
	end
	local side = panel(root, 886, 169, 248, 338, base)
	label(side, 14, 7, 220, 37, "경기 기록", 18, ink, true)
	for i = 1, 4 do
		label(side, 14, 37 + (i - 1) * 37, 222, 37, s.history[i] or "", 15, if i == 1 then mint else muted)
	end
	if active then
		label(
			side,
			13,
			188,
			221,
			41,
			if #s.options == 0 then "더 뽑을 타일이 없어요" else "1장 뽑고 턴 종료",
			16,
			gold,
			true
		)
		for i, id in ipairs(s.options) do
			tile(side, (248 - #s.options * 49 + 3) / 2 + (i - 1) * 49, 237, id, true, false, function()
				send("draw", { pick = i })
			end)
		end
		if #s.options == 0 then
			btn(side, 16, 236, 216, 60, "패스", layer, ink, function()
				send("draw")
			end)
		end
		label(side, 13, 304, 220, 26, "뽑으면 미제출 배치는 취소돼요.", 13, muted)
	else
		label(
			side,
			10,
			214,
			228,
			79,
			"상단 플레이어를 누르면\n보유 능력을 볼 수 있어요.",
			16,
			muted,
			false,
			true
		)
	end
	local rack = panel(root, 26, 518, 1108, 106, base)
	local left = {}
	for _, id in ipairs(s.hand or {}) do
		if not placed[id] then
			table.insert(left, id)
		end
	end
	table.sort(left, function(a, b)
		local ta, tb = tiles[a], tiles[b]
		if ta.c == tb.c then
			return ta.n < tb.n
		end
		return ta.c < tb.c
	end)
	label(rack, 7, 10, 108, 38, if me then "내 패  " .. #left else "관전 중", 18, ink, true, true)
	label(
		rack,
		5,
		50,
		112,
		41,
		if s.curse
			then C.colors[s.curse] .. "색 금지"
			elseif s.virus then "감염됨"
			elseif me then me.gold .. " G"
			else "",
		15,
		if s.curse or s.virus then red else gold,
		true,
		true
	)
	local hand = scroll(rack, "hand", 123, 13, 975, 82, math.ceil(#left / 15) * 77)
	for i, id in ipairs(left) do
		tile(hand, 3 + (i - 1) % 15 * 64, 4 + math.floor((i - 1) / 15) * 77, id, false, selected[id], function()
			toggle(id)
		end)
	end
	if not active then
		label(
			root,
			25,
			640,
			1108,
			60,
			if me
				then "내 차례를 기다리는 중  ·  상단에서 다른 플레이어의 빌드를 확인하세요."
				else "관전 중  ·  다음 경기부터 참여할 수 있어요.",
			19,
			muted,
			false,
			true
		)
		return
	end
	local function undo()
		if #saved > 0 then
			draft = table.remove(saved)
		end
		selected = {}
		note = ""
		render()
	end
	local count = 0
	for _ in pairs(selected) do
		count += 1
	end
	btn(root, 26, 637, 152, 61, "묶기  (" .. count .. ")", line, mint, function()
		move(0)
	end, 18)
	btn(root, 187, 637, 126, 61, "패로 복귀", layer, ink, function()
		move(-1)
	end)
	btn(root, 322, 637, 110, 61, "한 단계 전", layer, ink, undo, 16)
	btn(root, 441, 637, 110, 61, "초기화", layer, ink, function()
		draftReset()
		render()
	end)
	btn(root, 560, 637, 137, 61, "추천 배치", layer, gold, hint)
	btn(root, 706, 637, 157, 61, if s.acted then "능력 사용함" else "능력 사용", layer, grades[3], function()
		switch("skills")
	end)
	btn(root, 872, 637, 262, 61, "제출하고 턴 종료  →", mint, bg, submit, 19)
end

local function overlay()
	local shade = panel(root, 0, 0, 1160, 736, bg, 0)
	shade.Active = true
	shade.BackgroundTransparency = 0.15
	local box = panel(shade, 118, 58, 924, 620, base)
	box.Active = true
	local title = ({
		help = "플레이 방법",
		combos = "콜라보 도감",
		skills = "보유 능력  ·  한 턴에 한 번",
		cast = "능력 사용",
		build = "보유 증강체",
	})[modal]
	label(box, 26, 13, 762, 46, title, 23, ink, true)
	btn(box, 808, 14, 94, 42, "닫기", layer, ink, function()
		switch(nil)
	end)
	if modal == "help" then
		local tips = {
			{
				"01   판 승리",
				"손패 12장을 먼저 비우세요. 첫 제출에 점수 제한은 없어요. 1위 +3점, 2위 +1점. 9점 이상이면 경기 종료예요.",
			},
			{
				"02   조합",
				"같은 숫자는 서로 다른 색 3~4장, 연속 숫자는 같은 색 3장 이상이에요. 조커는 빈자리를 채워요. 13 다음은 1로 이어지지 않아요.",
			},
			{
				"03   재배치",
				"손패나 테이블에서 여러 장을 선택하고 ‘묶기’ 또는 줄 오른쪽의 +를 눌러요. 테이블의 기존 타일은 모두 남겨야 하고, 내 타일을 한 장 이상 추가해야 해요.",
			},
			{
				"04   턴 종료",
				"추천 배치는 초안이에요. 직접 제출해야 해요. 내기 어려우면 오른쪽에서 한 장을 뽑으세요. 18초가 지나면 자동으로 한 장을 뽑아요.",
			},
			{
				"05   증강체",
				"버튼 능력은 한 턴에 하나씩, 각 능력은 판당 한 번 쓸 수 있어요. 사용하면 미제출 배치는 초기화돼요. 순수 4종 세트는 조커 없이 손패 4장이 모두 필요해요.",
			},
			{
				"06   상점",
				"골드와 능력은 유지돼요. 기본 이자는 10G당 1G, 최대 3G예요. 강화한 자동 능력은 판 시작 시 방패 +1, 버튼 능력은 사용 시 +2G를 줘요.",
			},
			{
				"07   순위",
				"손패 수, 숫자 합(조커 30), 선공부터 가까운 순으로 순위를 정해요. 80턴 또는 더 뽑을 수 없어 4턴 연속 패스 시에도 정산해요.",
			},
		}
		local v = scroll(box, "help", 24, 74, 878, 524, #tips * 92)
		for i, tip in ipairs(tips) do
			local y = (i - 1) * 92
			label(v, 4, y, 170, 80, tip[1], 18, mint, true)
			label(v, 177, y, 676, 80, tip[2], 17, ink)
			panel(v, 4, y + 85, 845, 1, line, 0)
		end
	elseif modal == "combos" then
		local v = scroll(box, "combos", 23, 72, 880, 527, 95 * #C.combos)
		for i, recipe in ipairs(C.combos) do
			local row = panel(v, 2, (i - 1) * 95, 862, 86, layer)
			local names, have = {}, 0
			for _, id in ipairs(recipe.needs) do
				if owned[id] then
					have += 1
				end
				table.insert(names, (if owned[id] then "✓ " else "") .. C.byId[id].name)
			end
			label(row, 14, 5, 204, 36, recipe.name, 19, if have == #names then mint else grades[recipe.tier], true)
			label(
				row,
				14,
				42,
				208,
				33,
				({ "일반", "특수", "초월" })[recipe.tier] .. "   " .. have .. " / " .. #names,
				15,
				muted
			)
			label(row, 222, 5, 625, 37, table.concat(names, " + "), 16, ink, true)
			label(row, 222, 41, 625, 37, recipe.desc, 15, muted)
		end
	elseif modal == "build" or modal == "skills" then
		local use = modal == "skills"
		local seat = if use then s.seat else inspect
		local p = s.players[seat]
		label(
			box,
			27,
			64,
			870,
			41,
			p.name .. "   ·   " .. #p.build .. " / " .. C.limit .. "개    " .. table.concat(p.names, "  ·  "),
			16,
			gold,
			true
		)
		local v = scroll(box, "build" .. seat, 23, 111, 880, 434, 85 * #p.build)
		if #p.build == 0 then
			label(v, 15, 20, 820, 54, "보유한 증강체가 없어요.", 18, muted)
		end
		for i, id in ipairs(p.build) do
			local card = C.byId[id]
			local row = panel(v, 2, (i - 1) * 85, 862, 78, layer)
			local improved = p.upgraded[id]
			label(row, 15, 7, 204, 38, card.name .. (if improved then " ★" else ""), 18, grades[card.tier], true)
			label(
				row,
				15,
				44,
				205,
				24,
				C.tiers[card.tier] .. "   ·   " .. (if card.kind == "passive" then "자동" else "버튼"),
				14,
				muted
			)
			label(row, 219, 5, 487, 68, card.desc, 16, ink)
			if use and card.kind ~= "passive" then
				local can = not s.acted and not s.used[id]
				btn(
					row,
					711,
					14,
					137,
					50,
					if can then "사용" else "사용함",
					if can then mint else line,
					if can then bg else muted,
					if can
						then function()
							skill = id
							color, number, target, chosen = 1, 1, s.seat % 4 + 1, nil
							switch("cast")
						end
						else nil
				)
			elseif not use and s.seat == seat and s.phase == "shop" and not me.ready and not improved then
				btn(row, 711, 14, 137, 50, "강화 6G", line, gold, function()
					send("upgrade", { id = id })
				end)
			end
		end
		label(
			box,
			26,
			550,
			870,
			60,
			if use
				then "자동 능력은 조건을 채우면 발동해요. 버튼 능력 사용 시 미제출 배치가 초기화돼요."
				else "강화 효과    자동 능력은 매 판 방패 +1   /   버튼 능력은 사용할 때마다 +2G",
			16,
			muted
		)
	elseif modal == "cast" then
		local card = C.byId[skill]
		label(box, 28, 63, 860, 51, card.name, 25, grades[card.tier], true)
		label(box, 28, 110, 860, 54, card.desc, 18, ink)
		if card.kind == "target" or card.kind == "curse" then
			local j = 0
			for i, p in ipairs(s.players) do
				if i == s.seat then
					continue
				end
				btn(
					box,
					27 + j * 291,
					184,
					281,
					68,
					i .. "  " .. p.name .. "  ·  " .. p.score .. "점",
					if i == target then mint else layer,
					if i == target then bg else ink,
					function()
						target = i
						render()
					end
				)
				j += 1
			end
		elseif card.kind == "alchemy" then
			local rack = scroll(box, "choose", 28, 174, 865, 81, math.ceil(#s.hand / 13) * 77)
			for i, id in ipairs(s.hand) do
				tile(rack, (i - 1) % 13 * 65, math.floor((i - 1) / 13) * 77, id, false, id == chosen, function()
					chosen = id
					render()
				end)
			end
			for i = 1, 13 do
				btn(
					box,
					27 + (i - 1) * 67,
					362,
					59,
					53,
					tostring(i),
					if i == number then mint else layer,
					if i == number then bg else ink,
					function()
						number = i
						render()
					end,
					19
				)
			end
		end
		if card.kind == "curse" or card.kind == "alchemy" then
			for i = 1, 4 do
				btn(
					box,
					27 + (i - 1) * 218,
					277,
					208,
					57,
					shapes[i] .. "  " .. C.colors[i] .. "색" .. (if i == color then "   ✓" else ""),
					if i == color then ink else layer,
					if i == color then colors[i] else muted,
					function()
						color = i
						render()
					end
				)
			end
		end
		label(
			box,
			27,
			437,
			865,
			51,
			"이 능력을 쓰면 아직 제출하지 않은 테이블 배치가 초기화돼요.",
			16,
			gold
		)
		btn(box, 26, 512, 224, 68, "돌아가기", layer, ink, function()
			switch("skills")
		end)
		btn(
			box,
			264,
			512,
			630,
			68,
			if card.kind == "alchemy" and not chosen then "바꿀 타일을 선택하세요" else "능력 발동",
			mint,
			bg,
			function()
				if card.kind == "alchemy" and not chosen then
					return
				end
				modal = nil
				send("use", { id = skill, target = target, color = color, number = number, tile = chosen })
			end,
			20
		)
	end
end

local function clock()
	if not timer or not s or not s.deadline then
		return
	end
	local left = math.max(0, math.ceil(s.deadline - workspace:GetServerTimeNow()))
	timer.Text = left .. "초"
	timer.TextColor3 = if left <= 5 then red else gold
end
render = function()
	for _, v in ipairs(root:GetChildren()) do
		if v ~= scale then
			v:Destroy()
		end
	end
	timer = nil
	header()
	if s.phase == "lobby" then
		lobby()
	elseif s.phase == "turn" then
		tableView()
	else
		market()
	end
	if modal then
		overlay()
	end
	clock()
end
remote.OnClientEvent:Connect(function(update)
	local newStage = not s or s.session ~= update.session or s.rev ~= update.rev
	local actionDone = newStage or s.ver ~= update.ver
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
	end
	if actionDone then
		draftReset()
	end
	if s.error then
		note = s.error
		modal = nil
	end
	render()
end)
RunService.Heartbeat:Connect(clock)
label(root, 28, 300, 1100, 72, "RUMMY CHAOS   /   서버 연결 중", 27, mint, true, true)
remote:FireServer({ op = "hello" })
