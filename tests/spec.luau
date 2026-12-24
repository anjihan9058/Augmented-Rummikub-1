local C = require("../src/shared/Catalog")
local Rules = require("../src/shared/Rules")
local Engine = require("../src/server/Engine")(C, Rules)
local passed = 0
local function test(name, fn)
	local ok, err = pcall(fn)
	assert(ok, name .. " | " .. tostring(err))
	print("PASS", name)
	passed += 1
end
local tiles = {
	{ n = 7, c = 1 },
	{ n = 7, c = 2 },
	{ n = 7, c = 3 },
	{ n = 7, c = 4 },
	{ n = 0, c = 0 },
	{ n = 7, c = 1 },
	{ n = 8, c = 1 },
	{ n = 9, c = 1 },
	{ n = 10, c = 1 },
	{ n = 11, c = 2 },
	{ n = 12, c = 1 },
	{ n = 13, c = 1 },
	{ n = 1, c = 1 },
	{ n = 2, c = 2 },
	{ n = 3, c = 1 },
	{ n = 4, c = 2 },
	{ n = 5, c = 1 },
	{ n = 0, c = 0 },
}
local function valid(old, hand, proposal, owned, block)
	return Rules.validate(old, hand, tiles, proposal, owned or {}, block)
end
local function fresh()
	local m = Engine.new(function(n)
		return n
	end, 0)
	for _, p in ipairs(m.players) do
		p.offer = { "bomb", "shield", "interest" }
	end
	return m
end
local function equip(p, ...)
	p.build = { ... }
	p.owned = {}
	for _, id in ipairs(p.build) do
		p.owned[id] = true
	end
	p.combo, p.names = C.comboList(p.owned)
end
local function send(m, i, op, data, t)
	local a = data or {}
	a.rev, a.ver, a.op = m.revision, m.players[i].ver, op
	return m:command(i, a, t or 0)
end

test("catalog 40 individual + 110 event cards and 20/15/5 recipes", function()
	local counts = { 0, 0, 0 }
	local normal = 0
	local seen = {}
	for _, item in ipairs(C.items) do
		assert(not seen[item.name])
		seen[item.name] = true
		if not item.event then
			normal += 1
		end
	end
	assert(#C.items == 150 and normal == 40)
	for _, recipe in ipairs(C.combos) do
		counts[recipe.tier] += 1
		local owned = {}
		for _, key in ipairs(recipe.needs) do
			owned[key] = true
		end
		assert(C.comboList(owned)[recipe.id])
		owned[recipe.needs[1]] = nil
		assert(not C.comboList(owned)[recipe.id])
	end
	assert(counts[1] == 20 and counts[2] == 15 and counts[3] == 5)
end)
test("no opening threshold, groups, runs, no wraparound", function()
	assert(valid({}, { 13, 14, 15 }, { { 13, 14, 15 } }, { rainbow = true }))
	assert(valid({}, { 1, 2, 3 }, { { 1, 2, 3 } }))
	assert(not valid({}, { 1, 2, 6 }, { { 1, 2, 6 } }))
	assert(not valid({}, { 11, 12, 13 }, { { 11, 12, 13 } }))
	assert(not valid({}, { 1, 7 }, { { 1, 7 } }))
	assert(valid({}, { 1, 7, 8 }, { { 8, 7, 1 } }))
end)
test("hand contribution and purity, joker is ordinary", function()
	local add = valid({ { 1, 2, 3 } }, { 4 }, { { 4, 3, 2, 1 } })
	assert(add.quads == 1 and add.pures == 0 and add.events.extend)
	local pure = valid({}, { 1, 2, 3, 4 }, { { 4, 1, 2, 3 } })
	assert(pure.quads == 1 and pure.pures == 1 and pure.events.pure)
	local wild = valid({}, { 1, 2, 3, 5 }, { { 5, 1, 3, 2 } })
	assert(wild.quads == 1 and wild.pures == 0 and wild.events.wild)
	assert(not valid(add.board, {}, { { 1, 2, 3, 4 } }))
end)
test("rearrangement must preserve all public IDs and cannot farm old sets", function()
	local original = { { 1, 2, 3 }, { 4, 5, 18 } }
	local result = valid(original, { 6, 7, 8 }, { { 1, 2, 3, 4 }, { 6, 7, 8, 5, 18 } })
	assert(result and not result.events.quad and result.events.run)
	assert(not valid({ { 1, 2, 3 } }, { 6, 7, 8 }, { { 6, 7, 8 } }))
	assert(not valid({ { 1, 2, 3 } }, { 4 }, { { 1, 2, 3, 4 }, { 1, 2, 3 } }))
	assert(not valid({}, { 1, 2, 3 }, { { 1, 2, 4 } }))
	assert(not valid({}, { 1, 2, 3 }, { { 1, 2, 3, wrong = 1 } }))
	assert(not valid({}, { 1, 2, 3 }, { { 1, 2, 3 } }, nil, 1))
end)
test("special runs remain legal only unchanged for other players", function()
	local x = valid({}, { 13, 15, 17 }, { { 13, 15, 17 } }, { step = true })
	assert(x and not valid({}, { 13, 15, 17 }, x.board))
	assert(valid(x.board, { 1, 2, 3 }, { { 17, 13, 15 }, { 1, 2, 3 } }))
	assert(not valid({}, { 13, 14, 15 }, { { 13, 14, 15 } }))
	assert(valid({}, { 11, 12, 5 }, { { 11, 12, 5 } }))
end)
test("draft timeout, 12 tiles, hidden hands and spectators", function()
	local m = fresh()
	assert(not m:tick(C.draftSeconds - 0.01))
	assert(m:tick(C.draftSeconds))
	assert(m.active == 1 and m.deadline == C.draftSeconds + C.seconds and #m.pile == 58)
	for i = 1, 4 do
		assert(#m.players[i].hand == 12)
	end
	local view = m:view(2)
	assert(#view.visible == 12 and view.players[1].hand == nil and #view.options == 0)
	assert(#m:view(0).visible == 0 and #m:view(1).visible == 12 + C.drawOptions)
	assert(m:view(1).players[2].offer == nil)
end)
test("late packet, out-of-turn, stale revision and forged pick", function()
	local m = fresh()
	m:deal(0)
	local rev = m.revision
	assert(send(m, 2, "draw"))
	assert(send(m, 1, "play", { board = { { 1, 2, 3 } } }))
	assert(send(m, 1, "draw", { pick = 99 }))
	assert(send(m, 1, "draw", {}, 18))
	assert(m.active == 1 and #m.players[1].hand == 12)
	assert(m:tick(18) and m.active == 2 and #m.players[1].hand == 13)
	assert(m:command(2, { op = "draw", rev = rev, ver = 0 }, 18))
	assert(not m:tick(18))
end)
test("visible draw choice and exact revision", function()
	local m = fresh()
	m:deal(0)
	local chosen = m:view(1).options[2]
	assert(not send(m, 1, "draw", { pick = 2 }))
	assert(m.players[1].hand[13] == chosen and m.turn == 2)
end)
test("one activation, reflect without recursion, shield", function()
	local m = fresh()
	local p, q = m.players[1], m.players[2]
	equip(p, "bomb", "mirror", "curse")
	equip(q, "shield", "mirror")
	m:deal(0)
	assert(send(m, 1, "use", { id = "bomb", target = 1 }))
	assert(not send(m, 1, "use", { id = "bomb", target = 2 }))
	assert(q.reflect == 0 and q.shield == 1 and #p.hand == 14 and p.reflect == 1)
	assert(send(m, 1, "use", { id = "curse", target = 2, color = 1 }))
	m:attack(p, q, 5)
	assert(q.shield == 0 and #q.hand == 12)
end)
test("bomb combo scales and spreads", function()
	local m = fresh()
	local p = m.players[1]
	equip(p, "bomb", "echo", "chain", "end")
	m:deal(0)
	assert(p.combo.twin and p.combo.carpet and p.combo.war)
	assert(not send(m, 1, "use", { id = "bomb", target = 2 }))
	for i = 2, 4 do
		assert(#m.players[i].hand == 18)
	end
end)
test("pure trigger fires once, extra turn and consecutive cap", function()
	local m = fresh()
	local p = m.players[1]
	equip(p, "pure_gold", "extra", "time", "reset")
	m:deal(0)
	m.tiles = tiles
	p.hand = { 1, 2, 3, 4, 7, 8 }
	assert(not send(m, 1, "play", { board = { { 1, 2, 3, 4 } } }))
	assert(p.gold == 3 and m.active == 1 and m.consecutive == 2)
	assert(not send(m, 1, "draw") and m.active == 1)
	assert(not send(m, 1, "draw") and m.active == 2)
end)
test("settlement, interest, streaks, simultaneous nine and final tie", function()
	local m = fresh()
	local p, q = m.players[1], m.players[2]
	p.score, q.score, p.gold, p.wins = 6, 8, 49, 2
	m:deal(0)
	p.hand, q.hand = {}, { 1 }
	m:settle(0)
	assert(p.score == 9 and q.score == 9 and m.phase == "over" and m.winner == 1)
	assert(p.gold == 61 and q.gold == 4 and m.results[1].interest == 3)
end)
test("bank payout, loss streak and comeback reward", function()
	local m = fresh()
	local p = m.players[1]
	equip(p, "vault", "income", "cash")
	for j = 1, 2 do
		m:deal(0)
		m.players[2].hand = {}
		m:settle(0)
		assert(p.bank == j * 7 and p.losses == j)
	end
	m:deal(0)
	p.hand = {}
	local old, oldScore = p.gold, p.score
	m:settle(0)
	assert(p.score - oldScore == 4 and p.bank == 0 and #p.build == 4 and p.gold - old >= 31)
end)
test("shop guards, upgrades, sale and one-deal jackpot", function()
	local m = fresh()
	local p = m.players[1]
	equip(p, "ticket", "free", "jackpot")
	m:deal(0)
	p.hand = {}
	m:settle(0)
	assert(p.score == 5 and not p.owned.jackpot and m.phase == "shop")
	assert(not send(m, 1, "reroll") and p.free == 1)
	assert(not send(m, 1, "upgrade", { id = "ticket" }))
	assert(send(m, 1, "upgrade", { id = "ticket" }))
	assert(send(m, 1, "buy", { id = "fake" }))
	p.offer = { "deal", "nuke" }
	p.gold = 20
	assert(not send(m, 1, "buy", { id = "deal" }))
	assert(p.score == 3 and p.gold == 4 and #p.build == 4)
end)
test("no pile, four passes, opening seat rotates", function()
	local m = fresh()
	m:deal(0)
	m.pile = {}
	for i = 1, 4 do
		assert(not send(m, i, "draw"))
	end
	assert(m.phase == "shop")
	m:tick(m.deadline)
	assert(m.round == 2 and m.active == 2 and #m.board == 0)
end)
print("PASS", passed, "test groups")
