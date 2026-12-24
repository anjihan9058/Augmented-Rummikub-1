-- Native Roblox widgets. All art is drawn from frames, strokes, text and gradients.
local Tween = game:GetService("TweenService")
local K = {}
local hex = Color3.fromHex
local c = {
	bg = hex("150A29"),
	deep = hex("0B0416"),
	base = hex("27163F"),
	tile = hex("362154"),
	raised = hex("583688"),
	edge = hex("725594"),
	dim = hex("BDAAD7"),
	sub = hex("E1D4F4"),
	white = hex("FFF7E6"),
	accent = hex("FFDC88"),
	bronze = hex("AE681B"),
	active = hex("4E2873"),
	night = hex("331742"),
	gold = hex("FFBE50"),
	purple = hex("C997FF"),
	blue = hex("B69CFF"),
	danger = hex("FF8193"),
	felt = hex("42205D"),
	feltDark = hex("25123E"),
	red = hex("632743"),
}
K.c = c
K.grades = { hex("D8D9FF"), c.gold, c.purple, hex("FF9291") }
K.seats = { c.accent, hex("FF8B9D"), hex("BC99FF"), hex("96C9FF") }
K.inks = { hex("DA3154"), hex("2461CE"), hex("232030"), hex("D66E0A"), hex("8733C8") }
local function make(class, p, x, y, w, h, color, r)
	local v = Instance.new(class)
	v.BorderSizePixel = 0
	v.Position = UDim2.fromOffset(x, y)
	v.Size = UDim2.fromOffset(w, h)
	v.BackgroundTransparency = if color then 0 else 1
	v.BackgroundColor3 = color or c.white
	if r and r > 0 then
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, r)
		corner.Parent = v
	end
	v.Parent = p
	return v
end
K.make = make
local function box(p, x, y, w, h, color, r)
	return make("Frame", p, x, y, w, h, color, r)
end
K.box = box
function K.stroke(v, color, weight, fade)
	local line = Instance.new("UIStroke")
	line.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	line.Color = color
	line.Thickness = weight or 1
	line.Transparency = fade or 0
	line.Parent = v
	return line
end
function K.grad(v, a, b, angle)
	v.BackgroundColor3 = Color3.new(1, 1, 1)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(a, b)
	g.Rotation = angle or 90
	g.Parent = v
	return g
end
local function text(p, x, y, w, h, caption, size, color, align, weight, wrap)
	local v = make("TextLabel", p, x, y, w, h)
	v.Text = tostring(caption)
	v.Font = if weight == "royal"
		then Enum.Font.Fantasy
		elseif weight == "display" then Enum.Font.GothamBlack
		elseif weight == "regular" then Enum.Font.GothamMedium
		else Enum.Font.GothamBold
	v.TextColor3 = color or c.white
	v.TextSize = size
	v.TextXAlignment = if align == "center"
		then Enum.TextXAlignment.Center
		elseif align == "right" then Enum.TextXAlignment.Right
		else Enum.TextXAlignment.Left
	v.TextWrapped = wrap == true
	if not wrap then
		v.TextTruncate = Enum.TextTruncate.AtEnd
	end
	return v
end
K.text = text
function K.tween(v, props, duration)
	local t = Tween:Create(v, TweenInfo.new(duration or 0.13, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
	t:Play()
	return t
end
function K.arrive(v, distance, delay)
	local to = v.Position
	v.Position = UDim2.fromOffset(to.X.Offset, to.Y.Offset + (distance or 9))
	local info = TweenInfo.new(0.25, Enum.EasingStyle.Quart, Enum.EasingDirection.Out, 0, false, delay or 0)
	Tween:Create(v, info, { Position = to }):Play()
end
function K.hit(p, x, y, w, h, callback, r)
	local v = make("TextButton", p, x, y, w, h, nil, r)
	v.Text = ""
	v.AutoButtonColor = false
	v.Selectable = callback ~= nil
	v.Active = callback ~= nil
	if callback then
		v.Activated:Connect(callback)
	end
	return v
end
function K.hover(v, face, offset)
	local origin = face.Position
	local function lift(y)
		K.tween(face, { Position = UDim2.fromOffset(origin.X.Offset, origin.Y.Offset + y) }, 0.11)
	end
	v.MouseEnter:Connect(function()
		lift(-(offset or 2))
	end)
	v.MouseLeave:Connect(function()
		lift(0)
	end)
	v.MouseButton1Down:Connect(function()
		lift(2)
	end)
	v.MouseButton1Up:Connect(function()
		lift(0)
	end)
end

-- Rounded, raised action surfaces share a consistent disabled state.
local styles = {
	primary = { c.accent, hex("F5AD37"), hex("9C4B10"), c.night },
	rune = { hex("A075F3"), hex("713CD2"), hex("40207C"), hex("FFF6E0") },
	ability = { hex("D3ADFF"), hex("AC76FC"), hex("6936B6"), hex("2B104C") },
	quiet = { c.tile, c.tile, c.deep, c.sub },
	secondary = { hex("583779"), hex("432564"), c.deep, c.white },
	off = { hex("2D1C49"), hex("2D1C49"), hex("170D2E"), hex("A591BE") },
	red = { hex("FF92A5"), hex("FF6B84"), hex("A13A60"), hex("401932") },
}
function K.button(p, x, y, w, h, caption, style, fn, size)
	local palette = styles[if fn then style else "off"] or styles.secondary
	local v = K.hit(p, x, y, w, h, fn, 12)
	v.Name = "Action · " .. caption
	local depth = if h >= 50 then 4 else 2
	box(v, 0, depth, w, h - depth, palette[3], 12)
	local face = box(v, 0, 0, w, h - depth, palette[1], 12)
	if palette[1] ~= palette[2] then
		K.grad(face, palette[1], palette[2])
	end
	if fn then
		K.stroke(face, if style == "quiet" or style == "secondary" then c.edge else c.white, 1, 0.58)
		K.hover(v, face)
		if style == "primary" and h >= 50 and w >= 185 then
			local inset = box(face, 4, 4, w - 8, h - depth - 8, nil, 9)
			K.stroke(inset, hex("FFF0B1"), 1.3, 0.18)
			for _, a in ipairs({ 17, w - 17 }) do
				K.diamond(face, a, (h - depth) / 2, 6, c.bronze, 0.15)
			end
		end
	end
	text(face, 3, 0, w - 6, h - depth, caption, size or 18, palette[4], "center")
	return v
end
function K.pill(p, x, y, w, h, caption, tint, size)
	local v = box(p, x, y, w, h, tint:Lerp(c.bg, 0.83), h / 2)
	K.stroke(v, tint, 1, 0.64)
	text(v, 2, 0, w - 4, h, caption, size or 14, tint, "center")
	return v
end
function K.diamond(p, x, y, d, color, fade)
	local a = box(p, x - d / 2, y - d / 2, d, d, color, math.max(1, d * 0.15))
	a.Rotation = 45
	a.BackgroundTransparency = fade or 0
	return a
end
function K.spark(p, x, y, d, color)
	local a = box(p, x - d / 2, y - d / 2, d, d, nil)
	box(a, d * 0.44, 0, d * 0.12, d, color, 4)
	box(a, 0, d * 0.44, d, d * 0.12, color, 4)
	K.diamond(a, d / 2, d / 2, d * 0.33, color)
	return a
end
-- Faceted jewels and concentric seals are built in the client, with no texture downloads.
function K.jewel(p, x, y, d, tint)
	local mount = K.diamond(p, x, y, d, c.accent)
	K.grad(mount, hex("FFF2BD"), hex("AD591F"), 61)
	local well = box(mount, d * 0.10, d * 0.10, d * 0.80, d * 0.80, c.night, d * 0.05)
	local stone = box(well, d * 0.06, d * 0.06, d * 0.68, d * 0.68, tint, d * 0.05)
	K.grad(stone, tint:Lerp(c.white, 0.37), tint:Lerp(c.deep, 0.48), 32)
	local cut = box(stone, d * 0.13, d * 0.13, d * 0.42, d * 0.42, tint, d * 0.06)
	K.grad(cut, tint:Lerp(c.white, 0.63), tint, 92)
	box(stone, d * 0.08, d * 0.08, d * 0.17, d * 0.06, c.white, d * 0.025)
	return mount
end
function K.filigree(p, x, y, w, shade)
	local v = box(p, x, y, w, 1, nil)
	for _, side in ipairs({ -1, 1 }) do
		local length = w / 2 - 24
		box(v, if side == 1 then w / 2 + 22 else 2, 0, length, 1, shade).BackgroundTransparency = 0.25
		K.diamond(v, w / 2 + side * 17, 0, 4, shade)
		K.diamond(v, w / 2 + side * (w / 2 - 2), 0, 4, shade, 0.28)
	end
	K.jewel(v, w / 2, 0, 13, c.purple)
end
function K.trim(p, w, h, tint)
	local inner = box(p, 7, 7, w - 14, h - 14, nil, 14)
	K.stroke(inner, tint, 1, 0.65)
	for _, x in ipairs({ 12, w - 12 }) do
		K.diamond(p, x, 12, 6, tint)
		K.diamond(p, x, h - 12, 6, tint)
	end
end
function K.sigil(p, x, y, d, tint, fade, rich)
	local seal = box(p, x - d / 2, y - d / 2, d, d, nil)
	for i, frac in ipairs({ 0.99, 0.91, 0.72 }) do
		local m = d * (1 - frac) / 2
		local border = box(seal, m, m, d * frac, d * frac, nil, d)
		K.stroke(border, tint, if i == 1 then 1.5 else 1, fade)
	end
	for _, rotation in ipairs({ 0, 45 }) do
		local rect = box(seal, d * 0.18, d * 0.18, d * 0.64, d * 0.64, nil, 2)
		rect.Rotation = rotation
		K.stroke(rect, tint, 1, math.min(1, fade + 0.08))
	end
	local steps = if rich then 48 else 8
	for i = 1, steps do
		local r = i * 2 * math.pi / steps
		local dx, dy = d * 0.475 * math.cos(r), d * 0.475 * math.sin(r)
		if rich and i % 6 ~= 0 then
			local a = box(seal, d * 0.5 + dx - 1, d * 0.5 + dy - d * 0.009, 2, d * 0.018, tint)
			a.Rotation = math.deg(r) + 90
			a.BackgroundTransparency = fade
		else
			K.diamond(seal, d / 2 + dx, d / 2 + dy, d * 0.033, tint, math.max(0, fade - 0.09))
		end
	end
	return seal
end
function K.glow(p, x, y, d, tint)
	for i = 0, 7 do
		local r = d * (1 - i * 0.09)
		box(p, x - r / 2, y - r / 2, r, r, tint, d).BackgroundTransparency = 0.955
	end
end
function K.twinkle(p, x, y, d, tint)
	local jewel = K.spark(p, x, y, d, tint)
	local info = TweenInfo.new(1.6 + (x % 13) * 0.07, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	Tween:Create(jewel, info, { Rotation = 32 }):Play()
	return jewel
end
function K.pip(p, x, y, d, n, tint)
	-- The shape remains distinguishable even with all color removed.
	if n == 1 then
		box(p, x - d * 0.5, y - d * 0.5, d, d, tint, d)
	elseif n == 2 then
		K.diamond(p, x, y, d * 0.83, tint)
	elseif n == 3 then
		box(p, x - d * 0.45, y - d * 0.45, d * 0.9, d * 0.9, tint, 1)
	elseif n == 4 then
		box(p, x - d * 0.57, y - d * 0.16, d * 1.14, d * 0.32, tint, 2)
		box(p, x - d * 0.16, y - d * 0.57, d * 0.32, d * 1.14, tint, 2)
	else
		K.spark(p, x, y, d * 1.45, tint)
	end
end
function K.logo(p, x, y)
	local v = box(p, x, y, 258, 46, nil)
	local back = box(v, 3, 7, 24, 32, c.purple, 6)
	back.Rotation = -17
	local front = box(v, 16, 6, 24, 33, c.accent, 6)
	front.Rotation = 11
	K.jewel(front, 12, 16, 15, hex("8742E2"))
	text(v, 54, 0, 105, 46, "RUMMY", 24, c.white, nil, "display")
	text(v, 152, 0, 103, 46, "CHAOS", 24, c.accent, nil, "display")
end
function K.avatar(p, x, y, size, seat, empty)
	local accent = if empty then c.edge else K.seats[seat]
	local v = box(p, x, y, size, size, accent, math.floor(size * 0.35))
	K.grad(v, accent, accent:Lerp(c.bg, 0.2), 62)
	local m = size / 48
	local function dot(a, b, w, h, r, tint)
		return box(v, m * a, m * b, m * w, m * h, tint or c.bg, m * r)
	end
	if empty then
		dot(14, 22, 20, 4, 2, c.dim)
		dot(22, 14, 4, 20, 2, c.dim)
	else
		if seat == 2 then
			dot(9, 8, 10, 10, 3).Rotation = 26
			dot(29, 8, 10, 10, 3).Rotation = -26
		elseif seat == 3 then
			dot(22, 5, 4, 10, 2)
			dot(19, 4, 10, 6, 3)
		elseif seat == 4 then
			dot(8, 6, 9, 16, 5).Rotation = -22
			dot(31, 6, 9, 16, 5).Rotation = 22
		else
			dot(15, 8, 18, 5, 3)
			for i = 1, 3 do
				dot(7 + 7 * i, if i == 2 then 2 else 4, 5, 9, 2, c.night).Rotation = 20 * (i - 2)
			end
		end
		dot(7, 12, 34, 25, 9)
		dot(14, 19, 5, if seat == 2 then 4 else 9, 3, accent)
		dot(29, 19, 5, 9, 3, accent)
		if seat == 4 or seat == 1 then
			dot(21, 29, 6, 3, 2, accent)
		end
	end
	return v
end

function K.tile(p, x, y, w, h, t, fn, chosen, fresh, blocked, subLabel)
	local isJ = t.joker == true or t.n == 0
	local faceColor = if blocked
		then hex("E2C6CC")
		elseif isJ then hex("EEE4FF")
		elseif chosen then hex("FFF0BC")
		else hex("FFFBEE")
	local suit = if isJ then 5 else t.c
	local tint = K.inks[suit]
	local depth = math.max(3, math.floor(w / 12))
	local v = K.hit(p, x, y, w, h, fn, 8)
	v.Name = "Tile " .. tostring(t.id or t.n)
	local r = math.round(w * 0.15)
	local movable = box(v, 0, if chosen then -4 else 0, w, h, nil)
	box(movable, 0, depth + 1, w, h - depth, c.deep, r).BackgroundTransparency = 0.43
	box(
		movable,
		0,
		depth - 1,
		w,
		h - depth,
		if chosen or fresh then c.bronze elseif isJ then hex("AF98CE") else hex("C2AA92"),
		r
	)
	local face = box(movable, 0, 0, w, h - depth, faceColor, r)
	K.grad(face, faceColor, faceColor:Lerp(hex("D4BAAA"), 0.16))
	if chosen or fresh then
		K.stroke(face, c.accent, if chosen then 3 else 1.6)
	elseif w > 100 then
		K.stroke(face, c.deep, 1.7, 0.63)
		local inset = box(face, 8, 8, w - 16, h - depth - 16, nil, r - 4)
		K.stroke(inset, tint, 2, 0.66)
		K.pip(face, 23, 23, 11, suit, tint)
		K.pip(face, w - 23, h - depth - 23, 11, suit, tint)
	end
	local font = math.floor(math.min(w * 0.63, h * 0.52))
	text(face, 0, h * 0.08, w, h * 0.58, if isJ then "J" else t.n, font, tint, "center", "display")
	if subLabel and subLabel ~= "" then
		text(face, 1, h * 0.66, w - 2, h * 0.25, subLabel, math.max(9, math.floor(w * 0.21)), tint, "center", "display")
	else
		K.pip(face, w * 0.5, h * 0.755, math.max(6, w * 0.16), suit, tint)
	end
	if blocked then
		local slash = box(face, w * 0.1, h * 0.44, w * 0.8, 3, hex("A31433"), 2)
		slash.Rotation = -36
	elseif chosen then
		local badge = box(face, w - 14, -2, 16, 16, c.accent, 8)
		box(badge, 3, 8, 5, 2, c.night, 1).Rotation = 43
		box(badge, 6, 7, 8, 2, c.night, 1).Rotation = -48
	end
	if fn then
		K.hover(v, movable, 3)
	end
	return v
end

local catKinds = {
	attack = "bomb",
	defense = "shield",
	time = "clock",
	luck = "dice",
	economy = "coin",
	comeback = "coin",
	combo = "crown",
	joker = "joker",
	alchemy = "joker",
	rulebreak = "joker",
}
function K.toast(p, x, y, w, h, caption, tint)
	local a = box(p, x, y, w, h, tint:Lerp(c.deep, 0.72), 10)
	a.Active = false
	a.BackgroundTransparency = 0.08
	K.stroke(a, tint, 1.5, 0.15)
	local lbl = text(a, 10, 0, w - 20, h, caption, 15, c.white, "center", "bold")
	lbl.Active = false
	return a
end
function K.emblem(p, x, y, d, card, accent)
	local kind = if card then catKinds[card.category] or "joker" else "crown"
	local v = box(p, x, y, d, d, nil)
	local dark = accent:Lerp(c.bg, 0.80)
	local function part(a, b, w, h, r, color, rot)
		local t = box(v, d * a / 100, d * b / 100, d * w / 100, d * h / 100, color or accent, d * r / 100)
		if rot then
			t.Rotation = rot
		end
		return t
	end
	if d >= 90 then
		K.glow(v, d * 0.5, d * 0.5, d * 1.33, accent)
		K.sigil(v, d * 0.5, d * 0.5, d * 1.06, accent, 0.44, false)
	end
	local rim = part(9, 9, 82, 82, 41, dark)
	K.grad(rim, dark:Lerp(accent, 0.22), dark, 72)
	K.stroke(rim, accent, 1.5, 0.44)
	local ring = part(1, 1, 98, 98, 49, nil)
	ring.BackgroundTransparency = 1
	K.stroke(ring, accent, 1, 0.78)
	K.spark(v, 0.88 * d, 0.18 * d, 0.17 * d, accent)
	K.diamond(v, 0.085 * d, 0.69 * d, 0.065 * d, accent)
	if kind == "bomb" then
		part(51, 25, 19, 6, 3, accent, -29)
		part(49, 30, 14, 12, 2, accent, 31)
		part(26, 35, 44, 44, 24)
		part(34, 42, 13, 6, 3, dark, -33)
		K.spark(v, 0.72 * d, 0.21 * d, 0.22 * d, c.gold)
	elseif kind == "shield" then
		K.diamond(v, d * 0.5, d * 0.55, d * 0.36, accent)
		part(25, 26, 50, 33, 7)
		part(47, 33, 6, 31, 3, dark)
		part(36, 43, 28, 6, 3, dark)
	elseif kind == "clock" then
		local clock = part(23, 24, 54, 54, 28, dark)
		K.stroke(clock, accent, d * 0.053)
		part(47, 31, 6, 22, 3)
		part(48, 52, 18, 6, 3, nil, 31)
		part(42, 13, 16, 6, 3)
	elseif kind == "coin" then
		part(23, 31, 54, 49, 25, accent:Lerp(c.bg, 0.32))
		part(23, 23, 54, 51, 26)
		local ring2 = part(30, 30, 40, 37, 20, dark)
		K.diamond(ring2, 0.2 * d, 0.185 * d, 0.18 * d, accent)
	elseif kind == "dice" then
		local die = part(26, 26, 49, 49, 10, accent, -16)
		for _, point in ipairs({ { 12, 12 }, { 37, 12 }, { 24.5, 24.5 }, { 12, 37 }, { 37, 37 } }) do
			box(die, (point[1] - 4) * d / 100, (point[2] - 4) * d / 100, d * 0.08, d * 0.08, dark, d * 0.04)
		end
	elseif kind == "crown" then
		for i = 0, 2 do
			local dx = i * 22
			part(23 + dx, if i == 1 then 29 else 39, 10, 23, 3, nil, (i - 1) * 22)
			part(18 + i * 27, if i == 1 then 21 else 30, 10, 10, 5)
		end
		part(26, 48, 48, 14, 3)
		part(28, 66, 44, 7, 3)
	else
		part(23, 27, 37, 49, 6, accent:Lerp(c.bg, 0.35), -16)
		local a = part(37, 23, 38, 52, 6, accent, 13)
		K.diamond(a, 0.19 * d, 0.26 * d, 0.19 * d, dark)
	end
	return v
end
function K.scroll(p, x, y, w, h, canvasHeight, positions, key)
	local view = make("ScrollingFrame", p, x, y, w, h)
	view.ScrollBarThickness = 5
	view.ScrollBarImageColor3 = c.edge
	view.CanvasSize = UDim2.fromOffset(0, canvasHeight)
	view.ScrollingDirection = Enum.ScrollingDirection.Y
	view.CanvasPosition = Vector2.new(0, math.clamp(positions[key] or 0, 0, math.max(0, canvasHeight - h)))
	view:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		positions[key] = view.CanvasPosition.Y
	end)
	return view
end
return K
