-- RUMMY CHAOS v3.0 client visual effects for augments, collabs, attacks, shields, and victory.
-- All elements are strictly non-blocking (Active = false) inside the scaled root UI layer.

local TweenService = game:GetService("TweenService")
local K = require(script.Parent:WaitForChild("Kit"))

local Vfx = {}
local c = K.c
local box, text = K.box, K.text

local TIER_LABELS = { "S", "G", "P", "X" }
local activeCards = {}
local activeCutIn = nil

local function tween(inst, props, dur, style, dir)
	local ok, t = pcall(function()
		return TweenService:Create(
			inst,
			TweenInfo.new(dur or 0.22, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out),
			props
		)
	end)
	if ok and t then
		t:Play()
	end
	return t
end

local function makeNonBlocking(root)
	if root:IsA("GuiObject") then
		root.Active = false
	end
	for _, desc in ipairs(root:GetDescendants()) do
		if desc:IsA("GuiObject") then
			desc.Active = false
		end
	end
end

local function tierAccent(ev, cardDef)
	if ev.isCollab or ev.kind == "collab_unlock" then
		return if (ev.tier or 0) >= 4 then K.grades[4] else c.purple
	end
	if ev.kind == "attack" then
		return c.danger
	elseif ev.kind == "gold" then
		return c.gold
	elseif ev.kind == "block" or ev.kind == "reflect" then
		return c.blue
	elseif ev.kind == "extra" or ev.kind == "round_win" or ev.kind == "match_win" then
		return c.accent
	end
	local t = (ev.tier or (cardDef and cardDef.tier) or 1)
	return K.grades[math.clamp(t, 1, 4)]
end

local function restackCards(W)
	for i, entry in ipairs(activeCards) do
		if entry.frame and entry.frame.Parent then
			local targetY = 82 + (i - 1) * (entry.h + 8)
			tween(entry.frame, { Position = UDim2.fromOffset(W - entry.w - 20, targetY) }, 0.16)
		end
	end
end

-- Upper-right animated augment activation card stack (non-blocking, max 4 simultaneous).
function Vfx.showActivation(layer, W, _H, ev, cardDef, playerName, reduceMotion)
	if not layer or not layer.Parent then
		return
	end
	local cw = if W < 800 then 300 else 356
	local ch = if W < 800 then 62 else 68
	local accent = tierAccent(ev, cardDef)
	local tIdx = math.clamp(ev.tier or (cardDef and cardDef.tier) or 1, 1, 4)
	local tierCode = if ev.isCollab or ev.kind == "collab_unlock" then "C" else TIER_LABELS[tIdx]

	while #activeCards >= 4 do
		local oldest = table.remove(activeCards, 1)
		if oldest.frame and oldest.frame.Parent then
			oldest.frame:Destroy()
		end
	end

	local idx = #activeCards + 1
	local targetX = W - cw - 20
	local targetY = 82 + (idx - 1) * (ch + 8)
	local startX = if reduceMotion then targetX else W + 30

	local card = box(layer, startX, targetY, cw, ch, c.base, 14)
	card.BackgroundTransparency = 0.04
	card.ZIndex = 31
	K.grad(card, accent:Lerp(c.bg, 0.72), c.deep, 15)
	K.stroke(card, accent, 2, 0.08)

	-- Accent edge strip on left
	box(card, 0, 8, 5, ch - 16, accent, 3)

	-- Emblem
	local embSize = ch - 20
	K.emblem(card, 12, 10, embSize, cardDef, accent)

	-- Top row: Tier badge + Name + Who
	local tx = embSize + 22
	K.pill(card, tx, 9, 28, 20, tierCode, accent, 12)
	local title = ev.name or (cardDef and cardDef.name) or "증강 발동"
	text(card, tx + 34, 6, cw - tx - 108, 25, title, 15, c.white, "left", "display")
	if playerName and playerName ~= "" then
		text(card, cw - 74, 8, 62, 21, playerName, 12, c.accent, "right")
	end

	-- Bottom row: Effect summary
	local msg = ev.text or ""
	text(card, tx, 33, cw - tx - 14, 24, msg, 13, accent:Lerp(c.white, 0.55), "left", "bold")

	-- Sparkle ornaments
	if not reduceMotion then
		K.spark(card, cw - 12, 10, 14, c.white)
		K.spark(card, tx - 4, ch - 10, 11, accent)
	end

	makeNonBlocking(card)

	local entry = { frame = card, w = cw, h = ch }
	table.insert(activeCards, entry)
	restackCards(W)

	if not reduceMotion then
		tween(card, { Position = UDim2.fromOffset(targetX, targetY) }, 0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	end

	task.delay(1.30, function()
		if card.Parent then
			if not reduceMotion then
				tween(card, { Position = UDim2.fromOffset(W + 40, card.Position.Y.Offset), BackgroundTransparency = 1 }, 0.22)
				task.wait(0.24)
			end
			if card.Parent then
				card:Destroy()
			end
		end
		local pos = table.find(activeCards, entry)
		if pos then
			table.remove(activeCards, pos)
			restackCards(W)
		end
	end)
end

-- Wide sleek cut-in ribbon for Collabs, X-tier augments, and Round/Match Wins.
function Vfx.showCutIn(layer, W, H, ev, cardDef, playerName, reduceMotion)
	if not layer or not layer.Parent then
		return
	end
	if activeCutIn and activeCutIn.Parent then
		activeCutIn:Destroy()
		activeCutIn = nil
	end

	local accent = tierAccent(ev, cardDef)
	local rw = math.min(W - 40, math.floor(W * 0.74))
	local rh = if W < 800 then 84 else 98
	local targetX = (W - rw) / 2
	local targetY = math.clamp(math.floor(H * 0.17), 90, 150)

	local heading
	if ev.kind == "match_win" then
		heading = "최종 우승!"
	elseif ev.kind == "round_win" then
		heading = "판 승리!"
	elseif ev.kind == "collab_unlock" then
		heading = "콜라보 완성!"
	elseif ev.isCollab then
		heading = "콜라보 발동!"
	elseif (ev.tier or 0) >= 4 then
		heading = "초월 발동!"
	else
		heading = "강력 발동!"
	end

	local ribbon = box(layer, targetX, targetY, rw, rh, c.deep, 18)
	ribbon.ZIndex = 34
	ribbon.BackgroundTransparency = 0.05
	K.grad(ribbon, accent:Lerp(c.bg, 0.52), c.deep, 0)
	K.stroke(ribbon, accent, 2.5, 0.02)

	-- Inner highlight border
	local inner = box(ribbon, 5, 5, rw - 10, rh - 10, nil, 14)
	K.stroke(inner, c.white, 1, 0.62)

	-- Sigil + Emblem on left
	local embSize = rh - 24
	if not reduceMotion then
		K.sigil(ribbon, 16 + embSize / 2, rh / 2, embSize + 24, accent, 0.45, false)
	end
	K.emblem(ribbon, 16, 12, embSize, cardDef, accent)

	local tx = embSize + 36
	K.pill(ribbon, tx, 14, 118, 22, heading, accent, 12)
	if playerName and playerName ~= "" then
		text(ribbon, rw - 160, 14, 140, 22, playerName, 14, c.accent, "right", "bold")
	end

	local mainTitle = ev.name or (cardDef and cardDef.name) or ev.text or ""
	text(ribbon, tx, 38, rw - tx - 24, 34, mainTitle, if W < 800 then 22 else 28, c.white, "left", "display")
	local sub = ev.text or ""
	if sub ~= mainTitle then
		text(ribbon, tx, rh - 26, rw - tx - 24, 20, sub, 13, accent:Lerp(c.white, 0.5), "left", "bold")
	end

	if not reduceMotion then
		K.spark(ribbon, rw - 32, rh * 0.48, 24, c.white)
		K.spark(ribbon, rw - 64, rh * 0.25, 14, accent)
	end

	local sc = Instance.new("UIScale")
	sc.Scale = if reduceMotion then 1 else 0.72
	sc.Parent = ribbon

	makeNonBlocking(ribbon)
	activeCutIn = ribbon

	if not reduceMotion then
		tween(sc, { Scale = 1.0 }, 0.20, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		-- Expanding shockwave ring
		local wave = box(layer, targetX, targetY, rw, rh, nil, 18)
		wave.ZIndex = 33
		wave.Active = false
		K.stroke(wave, accent, 3, 0.15)
		local ws = Instance.new("UIScale")
		ws.Parent = wave
		wave.AnchorPoint = Vector2.new(0.5, 0.5)
		wave.Position = UDim2.fromOffset(targetX + rw / 2, targetY + rh / 2)
		tween(ws, { Scale = 1.18 }, 0.36)
		for _, child in ipairs(wave:GetChildren()) do
			if child:IsA("UIStroke") then
				tween(child, { Transparency = 1 }, 0.36)
			end
		end
		task.delay(0.38, function()
			if wave.Parent then wave:Destroy() end
		end)
	end

	task.delay(1.38, function()
		if ribbon.Parent then
			if not reduceMotion then
				tween(sc, { Scale = 1.08 }, 0.20)
				tween(ribbon, { BackgroundTransparency = 1 }, 0.20)
				task.wait(0.22)
			end
			if ribbon.Parent then
				ribbon:Destroy()
			end
		end
		if activeCutIn == ribbon then
			activeCutIn = nil
		end
	end)
end

-- Floating callout badge popping from a player's scorecard rectangle.
function Vfx.playerBurst(layer, rect, label, tint, reduceMotion)
	if not layer or not layer.Parent or not rect then
		return
	end
	local bw = 112
	local bh = 30
	local sx = rect.x + rect.w - bw - 8
	local sy = rect.y + 8
	local badge = box(layer, sx, sy, bw, bh, tint, 10)
	badge.ZIndex = 32
	K.stroke(badge, c.white, 1.2, 0.35)
	text(badge, 4, 0, bw - 8, bh, label, 14, c.deep, "center", "display")
	makeNonBlocking(badge)

	if not reduceMotion then
		local sc = Instance.new("UIScale")
		sc.Scale = 0.65
		sc.Parent = badge
		tween(sc, { Scale = 1.05 }, 0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		tween(badge, { Position = UDim2.fromOffset(sx, sy - 26) }, 0.72)
	end
	task.delay(0.85, function()
		if badge.Parent then
			badge:Destroy()
		end
	end)
end

-- Fast energy orb traveling from attacker scorecard to target scorecard.
function Vfx.attackBeam(layer, fromRect, toRect, tint, reduceMotion)
	if reduceMotion or not layer or not layer.Parent or not fromRect or not toRect then
		return
	end
	local x1 = fromRect.x + fromRect.w / 2
	local y1 = fromRect.y + fromRect.h / 2
	local x2 = toRect.x + toRect.w / 2
	local y2 = toRect.y + toRect.h / 2

	local orb = box(layer, x1 - 12, y1 - 12, 24, 24, tint, 12)
	orb.ZIndex = 35
	orb.Active = false
	K.stroke(orb, c.white, 2, 0.1)
	K.spark(orb, 12, 12, 26, c.white)
	makeNonBlocking(orb)

	tween(orb, { Position = UDim2.fromOffset(x2 - 12, y2 - 12) }, 0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(0.28, function()
		if orb.Parent then
			orb:Destroy()
		end
		if layer.Parent then
			local ring = box(layer, x2 - 20, y2 - 20, 40, 40, nil, 20)
			ring.ZIndex = 35
			ring.Active = false
			K.stroke(ring, tint, 3.5, 0.05)
			local rs = Instance.new("UIScale")
			rs.Parent = ring
			tween(rs, { Scale = 2.2 }, 0.28)
			for _, ch in ipairs(ring:GetChildren()) do
				if ch:IsA("UIStroke") then
					tween(ch, { Transparency = 1 }, 0.28)
				end
			end
			task.delay(0.30, function()
				if ring.Parent then ring:Destroy() end
			end)
		end
	end)
end

-- Light up and punch an owned augment chip inside the always-visible Augment Strip.
function Vfx.pulseChip(chip, tint, reduceMotion)
	if not chip or not chip.Parent then
		return
	end
	local stroke = chip:FindFirstChildOfClass("UIStroke")
	if stroke then
		local prevColor = stroke.Color
		local prevThick = stroke.Thickness
		stroke.Color = tint or c.white
		stroke.Thickness = 3
		task.delay(0.55, function()
			if stroke.Parent then
				tween(stroke, { Color = prevColor, Thickness = prevThick }, 0.25)
			end
		end)
	end
	if not reduceMotion then
		local sc = chip:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
		sc.Parent = chip
		sc.Scale = 1.24
		tween(sc, { Scale = 1.0 }, 0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	end
end

return Vfx
