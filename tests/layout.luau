local Layout = require("../src/client/Layout")
local C = require("../src/shared/Catalog")
local Rules = require("../src/shared/Rules")

for _, view in ipairs({
	{ 1920, 1080, false },
	{ 1280, 720, false },
	{ 844, 390, false },
	{ 390, 844, true },
	{ 768, 1024, true },
}) do
	local screen = Layout.screen(view[1], view[2])
	assert(screen.portrait == view[3] and screen.scale > 0)
	local groups = {}
	for i = 1, 12 do
		table.insert(groups, { ids = { i } })
	end
	local pack, total = Layout.pack(groups, screen.w - screen.pad * 2, 54)
	assert(#pack == 12 and total > 0)
end

local tiles = {
	{ n = 1, c = 1, joker = false },
	{ n = 2, c = 1, joker = false },
	{ n = 3, c = 1, joker = false },
	{ n = 4, c = 1, joker = false },
	{ n = 7, c = 2, joker = false },
	{ n = 0, c = 0, joker = true },
	{ n = 8, c = 3, joker = false },
	{ n = 9, c = 4, joker = false },
}

-- Unchanged special meld remains valid for non-owner in Layout.check
local specialOld = { { ids = { 1, 3, 5 }, ruleId = "A084", owner = 2 } }
local check1 = Layout.check(specialOld, specialOld, { 2, 4, 6 }, tiles, {}, {}, {}, 1, Rules)
assert(not check1.valid and check1.states[1] == "base") -- 0 tiles placed from hand

local check2 = Layout.check(
	specialOld,
	{ { ids = { 1, 3, 5 }, ruleId = "A084", owner = 2 }, { ids = { 2, 3, 4 } } },
	{ 2, 4 },
	tiles,
	{},
	{},
	{},
	1,
	Rules
)
assert(not check2.valid) -- duplicate id 3

local check3 = Layout.check(
	{},
	{ { ids = { 1, 2, 3 } } },
	{ 1, 2, 3, 4 },
	tiles,
	{},
	{},
	{},
	1,
	Rules
)
assert(check3.valid and check3.states[1] == "new" and check3.count == 3)

-- Check Layout.recipes sorting with C001-C040 requiredIds
local sorted = Layout.recipes(C.combos, { A003 = true, A096 = true }, "A003")
assert(#sorted > 0 and sorted[1].left == 0 and sorted[1].recipe.id == "C001")

-- Check Layout.cardMetrics non-overlap across all 5 viewports (draft 3-col, shop 4-col, with/without free offer).
local function noOverlap(a, b, label)
	local horiz = (a.x + a.w <= b.x) or (b.x + b.w <= a.x)
	local vert = (a.y + a.h <= b.y) or (b.y + b.h <= a.y)
	assert(horiz or vert, label .. " overlap!")
end

for _, view in ipairs({
	{ 1920, 1080, false },
	{ 1280, 720, false },
	{ 844, 390, false },
	{ 390, 844, true },
	{ 768, 1024, true },
}) do
	local sc = Layout.screen(view[1], view[2])
	local W, H, P, port = sc.w, sc.h, sc.pad, sc.portrait
	local w = W - 2 * P
	local cases = {
		{ name = "draft", cw = if port then w else (w - 32) / 3, ch = if port then math.floor((H - 52 - 148 - 24) / 3) else math.min(500, H - 52 - 148) },
		{ name = "shop", cw = if port then w - 6 else math.floor((w - 36) / 4), ch = if port then 196 else math.min(500, H - 126 - 196) },
		{ name = "shop+free", cw = if port then w - 6 else math.floor((w - 36) / 4), ch = if port then 196 else math.min(500, H - 126 - 236) },
	}
	for _, cs in ipairs(cases) do
		for _, hasSyn in ipairs({ true, false }) do
			local m = Layout.cardMetrics(cs.cw, cs.ch, port, hasSyn)
			local tag = string.format("%dx%d %s syn=%s", view[1], view[2], cs.name, tostring(hasSyn))
			noOverlap(m.icon, m.desc, tag .. " icon/desc")
			noOverlap(m.icon, m.syn, tag .. " icon/syn")
			noOverlap(m.desc, m.syn, tag .. " desc/syn")
			noOverlap(m.syn, m.btn, tag .. " syn/btn")
			noOverlap(m.desc, m.btn, tag .. " desc/btn")
			assert(m.syn.y + m.syn.h <= cs.ch, tag .. " syn bounds")
			assert(m.btn.y + m.btn.h <= cs.ch, tag .. " btn bounds")
		end
	end
end

print("PASS layout v3.0")
