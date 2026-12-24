local Layout = require("../src/client/Layout")
local Rules = require("../src/shared/Rules")
local Catalog = require("../src/shared/Catalog")
local widths = {
	{ 320, 550 },
	{ 390, 804 },
	{ 768, 1024 },
	{ 1024, 768 },
	{ 1366, 768 },
	{ 1920, 1080 },
	{ 820, 360 },
	{ 2240, 960 },
	{
		1200,
		1200,
	},
}
local groups = {}
for n = 1, 13 do
	groups[n] = table.create(n, n)
end
for _, screen in ipairs(widths) do
	local l = Layout.screen(screen[1], screen[2])
	assert(l.scale > 0 and l.w * l.scale <= screen[1] + 0.001 and l.h * l.scale <= screen[2] + 0.001)
	local usable = l.w - 2 * l.pad - 35 - (if l.portrait then 0 else 325)
	local positions, total = Layout.pack(groups, usable, if l.compact then 46 elseif l.portrait then 51 else 54)
	for i, p in ipairs(positions) do
		assert(p.x + p.w <= usable and p.y + p.h <= total and p.step >= 40)
		for k = 1, i - 1 do
			local q = positions[k]
			assert(q.y + q.h <= p.y or q.x + q.w <= p.x, "overlapping meld frames")
		end
	end
end

local tiles = {
	{ n = 3, c = 1 },
	{ n = 1, c = 2 },
	{ n = 0, c = 0 },
	{ n = 2, c = 1 },
	{ n = 1, c = 1 },
	{ n = 5, c = 1 },
	{
		n = 1,
		c = 3,
	},
}
local hand = { 1, 2, 3, 4, 5 }
assert(table.concat(Layout.order(hand, {}, tiles, false), ",") == "5,4,1,2,3")
assert(table.concat(Layout.order(hand, { [4] = true }, tiles, true), ",") == "5,2,1,3")
assert(#hand == 5 and hand[1] == 1)
local good = Layout.check({}, { { 5, 4, 1 } }, hand, tiles, {}, nil, Rules)
assert(good.valid and good.states[1] == "new" and good.count == 3)
local blocked = Layout.check({}, { { 5, 4, 1 } }, hand, tiles, {}, 1, Rules)
assert(not blocked.valid and blocked.states[1] == "error")
local special = Layout.check({ { 5, 1, 6 } }, { { 5, 1, 6 }, { 2, 7, 3 } }, { 2, 7, 3 }, tiles, {}, nil, Rules)
assert(special.valid and special.states[1] == "base" and special.count == 3)
local incomplete = Layout.check({}, { { 1, 2 } }, hand, tiles, {}, nil, Rules)
assert(not incomplete.valid and incomplete.states[1] == "error")
local owned = { bomb = true, echo = true }
local list = Layout.recipes(Catalog.combos, owned)
assert(#list == 40 and list[1].recipe.id == "twin" and list[1].left == 0)
local related = Layout.recipes(Catalog.combos, owned, "chain")
assert(related[1].recipe.id == "carpet" and related[1].left == 1)
for _, item in ipairs(related) do
	assert(table.find(item.recipe.needs, "chain"))
end
print("PASS | 9 safe-area sizes, 13 meld lengths, sorting, layout feedback, combo previews")
