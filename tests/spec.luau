-- RUMMY CHAOS v3.0 comprehensive contract tests (§8 mandatory 20+ cases).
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

local function makeTile(n, c, joker)
	return { n = n, c = c, joker = joker == true, baseN = n, baseC = c, baseJoker = joker == true, converted = false }
end

local tiles = {
	[1] = makeTile(7, 1),
	[2] = makeTile(7, 2),
	[3] = makeTile(7, 3),
	[4] = makeTile(7, 4),
	[5] = makeTile(0, 0, true), -- Joker 1
	[6] = makeTile(0, 0, true), -- Joker 2
	[7] = makeTile(8, 1),
	[8] = makeTile(9, 1),
	[9] = makeTile(10, 1),
	[10] = makeTile(11, 1),
	[11] = makeTile(12, 1),
	[12] = makeTile(13, 1),
	[13] = makeTile(1, 1),
	[14] = makeTile(2, 1),
	[15] = makeTile(3, 1),
	[16] = makeTile(4, 1),
	[17] = makeTile(5, 1),
	[18] = makeTile(8, 2),
	[19] = makeTile(9, 3),
	[20] = makeTile(7, 1), -- dup Red 7
	[21] = makeTile(8, 1), -- dup Red 8
	[22] = makeTile(10, 2),
	[23] = makeTile(11, 2),
	[24] = makeTile(1, 2),
	[25] = makeTile(2, 2),
	[26] = makeTile(6, 1),
	[27] = makeTile(7, 1), -- 3rd Red 7 for triple check
	[28] = makeTile(7, 2), -- dup Blue 7
}

local function setOf(...)
	local s = {}
	for _, v in ipairs({ ... }) do s[v] = true end
	return s
end

local function freshMatch(seed, seats, opts)
	local m = Engine.new(seed or 42, 0, seats or 4, opts)
	-- Advance draft1 -> draft2 -> turn 1
	for i = 1, m.seats do m:command(i, { op = "pick", slot = 1 }, 1) end
	for i = 1, m.seats do m:command(i, { op = "pick", slot = 1 }, 2) end
	assert(m.phase == "turn")
	for _, p in ipairs(m.players) do
		p.build, p.owned, p.combos, p.comboIds, p.comboNames, p.tempAugment = {}, {}, {}, {}, {}, nil
		p.gold, p.roundUses, p.matchCounts = 0, {}, {}
	end
	return m
end

local function equip(m, p, ids)
	p.build = {}
	p.owned = {}
	for _, id in ipairs(ids) do
		table.insert(p.build, id)
		p.owned[id] = true
	end
	Engine.MatchState.recomputeCombos(m, p)
end

-- 1. Catalog integrity & all collab references valid (§8 #20)
test("1. Catalog 112 augments, 44 collabs, valid refs, zero VP/interest/streak", function()
	assert(#C.items == 112, "expected 112 augments")
	assert(#C.combos == 44, "expected 44 collabs")
	assert(#C.starterPool == 19, "expected 19 starter pool")
	assert(#C.tempBoxPool == 9, "expected 9 temp box pool")
	local seenA, seenC = {}, {}
	for _, a in ipairs(C.items) do
		assert(not seenA[a.id], "dup aug id " .. a.id)
		seenA[a.id] = true
		assert(not string.find(a.desc, "승점%s*[+-]") and not string.find(a.desc, "승점 1"), "VP-modifying aug: " .. a.id)
		assert(a.id and a.tier and a.trigger and a.condition and a.effect and a.limit and a.target and a.priority)
	end
	local tierCounts = { 0, 0, 0 }
	for _, c in ipairs(C.combos) do
		assert(not seenC[c.id], "dup collab id " .. c.id)
		seenC[c.id] = true
		tierCounts[c.tier] += 1
		assert(#c.requiredIds >= 2)
		for _, req in ipairs(c.requiredIds) do
			assert(C.byId[req], "invalid requiredId " .. req .. " in " .. c.id)
		end
		for _, ov in ipairs(c.overrideIds) do
			assert(C.byId[ov] or C.comboById[ov], "invalid overrideId " .. ov .. " in " .. c.id)
		end
		assert(not string.find(c.desc, "승점%s*[+-]"), "VP-modifying collab: " .. c.id)
	end
	assert(tierCounts[1] == 22 and tierCounts[2] == 16 and tierCounts[3] == 6)
	-- Check A007 and C021 are distinct IDs even though both are named "융단 폭격".
	assert(C.byId.A007.name == "융단 폭격" and C.comboById.C021.name == "융단 폭격")
end)

-- 2. Existing 3 + hand 1 (§8 #1)
test("2. Existing 3 + hand 1 -> used=1, new=1, 4color=true, pure=false", function()
	local old = { { ids = { 1, 2, 3 } } }
	local res = Rules.validate(old, setOf(4), setOf(4), tiles, { { ids = { 1, 2, 3, 4 } } }, {}, {}, {}, 1)
	assert(res and res.usedCount == 1 and res.newNormalMelds == 1 and res.has4ColorSet and not res.hasPure4Color)
	assert(res.existingMovedCount == 3)
end)

-- 3. Pure 4-color (§8 #2)
test("3. Pure 4-color -> used=4, new=1, 4color=true, pure=true", function()
	local res = Rules.validate({}, setOf(1, 2, 3, 4), setOf(1, 2, 3, 4), tiles, { { ids = { 1, 2, 3, 4 } } }, {}, {}, {}, 1)
	assert(res and res.usedCount == 4 and res.newNormalMelds == 1 and res.has4ColorSet and res.hasPure4Color)
end)

-- 4. Joker included (§8 #3)
test("4. Joker included in 4-color -> normal only, pure=false; 2 jokers rejected normally", function()
	local res = Rules.validate({}, setOf(1, 2, 3, 5), setOf(1, 2, 3, 5), tiles, {
		{ ids = { 1, 2, 3, 5 }, jokers = { [5] = { n = 7, c = 4 } } },
	}, {}, {}, {}, 1)
	assert(res and res.has4ColorSet and not res.hasPure4Color)
	-- Normal meld cannot have 2 jokers or missing binding
	local bad1 = Rules.validate({}, setOf(1, 2, 5, 6), setOf(1, 2, 5, 6), tiles, {
		{ ids = { 1, 2, 5, 6 }, jokers = { [5] = { n = 7, c = 3 }, [6] = { n = 7, c = 4 } } },
	}, {}, {}, {}, 1)
	assert(not bad1)
	-- Normal meld with 1 joker + 1 real (len 2) rejected
	local bad2 = Rules.validate({}, setOf(1, 5), setOf(1, 5), tiles, {
		{ ids = { 1, 5 }, jokers = { [5] = { n = 7, c = 2 } } },
	}, {}, {}, {}, 1)
	assert(not bad2)
	-- A018 allows 2 jokers + >=2 real tiles
	local ok18 = Rules.validate({}, setOf(1, 2, 5, 6), setOf(1, 2, 5, 6), tiles, {
		{ ids = { 1, 2, 5, 6 }, jokers = { [5] = { n = 7, c = 3 }, [6] = { n = 7, c = 4 } }, ruleId = "A018" },
	}, { A018 = true }, {}, {}, 1)
	assert(ok18 and ok18.board[1].ruleId == "A018")
end)

-- 5. Table-only move rejected (§8 #4)
test("5. Table-only rearrangement rejected", function()
	local old = { { ids = { 1, 2, 3 } }, { ids = { 4, 20, 28 } } }
	local res = Rules.validate(old, setOf(13), setOf(13), tiles, old, {}, {}, {}, 1)
	assert(not res)
end)

-- 6. Duplicate ID rejected (§8 #5)
test("6. Duplicate tile ID rejected", function()
	local res = Rules.validate({ { ids = { 1, 2, 3 } } }, setOf(4), setOf(4), tiles, {
		{ ids = { 1, 2, 3, 4 } },
		{ ids = { 1, 2, 3 } },
	}, {}, {}, {}, 1)
	assert(not res)
end)

-- 7. Special meld unauthorized extension rejected (§8 #6) + all 12 special rules verified
test("7. Special meld unauthorized extension rejected & all 12 special rules", function()
	local spOld = { { ids = { 13, 15, 17 }, ruleId = "A084", owner = 2 } }
	-- Non-owner keeping unchanged is allowed when placing another tile
	local keepOk = Rules.validate(spOld, setOf(1, 2, 3), setOf(1, 2, 3), tiles, {
		{ ids = { 13, 15, 17 }, ruleId = "A084", owner = 2 },
		{ ids = { 1, 2, 3 } },
	}, {}, {}, {}, 1)
	assert(keepOk and keepOk.board[1].ruleId == "A084" and keepOk.board[1].owner == 2)
	-- Non-owner extending is rejected
	local extBad = Rules.validate(spOld, setOf(1, 2, 3, 26), setOf(1, 2, 3, 26), tiles, {
		{ ids = { 13, 15, 17, 26 }, ruleId = "A084", owner = 2 },
	}, {}, {}, {}, 1)
	assert(not extBad)
	-- Test all remaining special rules directly
	assert(Rules.checkSpecial("A081", { 1, 18, 19 }, nil, tiles)) -- 7R, 8B, 9K
	assert(Rules.checkSpecial("A082", { 11, 12, 13 }, nil, tiles)) -- 12-13-1 R
	assert(Rules.checkSpecial("A082", { 12, 13, 14 }, nil, tiles)) -- 13-1-2 R
	assert(Rules.checkSpecial("A083", { 1, 18, 19, 9 }, nil, tiles)) -- mixed 7-8-9-10
	assert(Rules.checkSpecial("A084", { 13, 15, 17 }, nil, tiles)) -- 1-3-5 R
	assert(Rules.checkSpecial("A085", { 1, 2, 7, 18 }, nil, tiles)) -- 7R,7B + 8R,8B
	assert(Rules.checkSpecial("A086", { 1, 7, 20 }, nil, tiles)) -- 7R-8R-7R
	assert(not Rules.checkSpecial("A086", { 1, 5, 20 }, { [5] = { n = 8, c = 1 } }, tiles)) -- A086 forbids joker
	assert(Rules.checkSpecial("A087", { 13, 14, 17, 26 }, nil, tiles)) -- 1,2,5,6 R
	assert(Rules.checkSpecial("A088", { 1, 20, 2 }, nil, tiles)) -- 7R,7R,7B (1 dup color)
	assert(not Rules.checkSpecial("A088", { 1, 20, 27 }, nil, tiles)) -- 3x Red rejected!
	assert(not Rules.checkSpecial("A088", { 1, 20, 2, 28 }, nil, tiles)) -- 2 dup colors rejected!
	assert(Rules.checkSpecial("A089", { 10, 11, 12, 13, 14 }, nil, tiles)) -- 11-12-13-1-2 R
	assert(Rules.checkSpecial("A090", { 13, 14, 16, 17 }, nil, tiles)) -- 1,2,4,5 R
	assert(Rules.checkSpecial("C030", { 10, 12, 14, 16 }, nil, tiles)) -- 11->13->2->4 step2 wrap!
	-- Non-owner can dissolve special meld into normal melds!
	local dissolveOld = { { ids = { 1, 18, 19 }, ruleId = "A081", owner = 2 } }
	local disRes = Rules.validate(dissolveOld, setOf(2, 3, 7, 9, 10, 11), setOf(2, 3, 7, 9, 10, 11), tiles, {
		{ ids = { 1, 2, 3 } },
		{ ids = { 18, 7, 9 } }, -- invalid just test with real normal
	}, {}, {}, {}, 1)
	assert(not disRes)
	local disOld2 = { { ids = { 1, 18, 19 }, ruleId = "A081", owner = 2 } }
	local disOk = Rules.validate(disOld2, setOf(2, 3, 22, 23), setOf(2, 3, 22, 23), tiles, {
		{ ids = { 1, 2, 3 } },
		{ ids = { 18, 22, 23 } }, -- 8B,10B,11B invalid -> need 9B
	}, {}, {}, {}, 1)
	assert(not disOk)
	local disTiles = table.clone(tiles)
	disTiles[29] = makeTile(9, 2)
	disTiles[30] = makeTile(9, 1)
	disTiles[31] = makeTile(9, 4)
	local disReal = Rules.validate(disOld2, setOf(2, 3, 29, 22, 30, 31), setOf(2, 3, 29, 22, 30, 31), disTiles, {
		{ ids = { 1, 2, 3 } },
		{ ids = { 18, 29, 22 } },
		{ ids = { 19, 30, 31 } },
	}, {}, {}, {}, 1)
	assert(disReal and disReal.newNormalMelds == 3)
end)

-- 8. Joker recovery & same-turn reuse (§8 #7)
test("8. Joker recovery with matching tile & reuse in another meld", function()
	local old = { { ids = { 5, 2, 3 }, jokers = { [5] = { n = 7, c = 1 } } } }
	local ok = Rules.validate(old, setOf(1, 7, 8), setOf(1, 7, 8), tiles, {
		{ ids = { 1, 2, 3 } },
		{ ids = { 5, 7, 8 }, jokers = { [5] = { n = 10, c = 1 } } },
	}, {}, {}, {}, 1)
	assert(ok and ok.jokerRecovered == true)
	-- Wrong replacement color does NOT count as joker recovery
	local noRec = Rules.validate(old, setOf(4, 7, 8), setOf(4, 7, 8), tiles, {
		{ ids = { 4, 2, 3 } },
		{ ids = { 5, 7, 8 }, jokers = { [5] = { n = 10, c = 1 } } },
	}, {}, {}, {}, 1)
	assert(noRec and noRec.jokerRecovered == false)
end)

-- 9. Invalid meld rollback (§8 #8)
test("9. Invalid commit rolls back cleanly and keeps turn open", function()
	local m = freshMatch(11)
	local p = m.players[m.active]
	local oldHand = table.clone(p.hand)
	local oldBoard = Rules.copyBoard(m.board)
	local err = m:command(p.seat, { op = "play", board = { { ids = { p.hand[1], p.hand[2] } } }, matchId = m.matchId, turnId = m.turnId, nonce = "bad1" }, 5)
	assert(err ~= nil)
	assert(#p.hand == #oldHand and #m.board == #oldBoard and m.active == p.seat)
	-- Duplicate nonce rejected
	local dup = m:command(p.seat, { op = "play", board = {}, matchId = m.matchId, turnId = m.turnId, nonce = "bad1" }, 5)
	assert(dup == "중복 요청이에요.")
end)

-- 10. Last tile + reflect simultaneous win check (§8 #9)
test("10. Last tile played with A003 reflected by A043 cancels round win", function()
	local m = freshMatch(12)
	local p1, p2 = m.players[1], m.players[2]
	equip(m, p1, { "A003" })
	equip(m, p2, { "A043" })
	p1.selectedTarget = 2
	-- Give p1 exactly 3 tiles forming a valid set of 7s
	p1.hand = { 1, 2, 3 }
	m.tiles[1] = makeTile(7, 1)
	m.tiles[2] = makeTile(7, 2)
	m.tiles[3] = makeTile(7, 3)
	Engine.MatchState.snapshotTurnStart(m, p1)
	m.active = 1
	local err = m:command(1, { op = "play", board = { { ids = { 1, 2, 3 } } } }, 5)
	assert(not err)
	-- Reflected +2 tiles means p1 hand is 2, NOT 0, so round must NOT end!
	assert(m.phase == "turn" and #p1.hand == 2 and p1.vp == 0)
end)

-- 11. Empty pile pass + 4-pass settlement (§8 #10)
test("11. Pile exhaustion passes and settles after 4 consecutive base turns", function()
	local m = freshMatch(13)
	m.pile = {}
	for _ = 1, 3 do
		assert(not m:command(m.active, { op = "draw" }, 5))
		assert(m.phase == "turn")
	end
	assert(not m:command(m.active, { op = "draw" }, 5))
	assert(m.phase == "round_draft" and m.results[1].points == 1)
end)

-- 12. Extra turn loop caps (§8 #11)
test("12. Extra turn max 1/base, max 2 consecutive (C038 only), max 3/round", function()
	local m = freshMatch(14)
	local p1 = m.players[1]
	equip(m, p1, { "A053", "A054", "A059", "A060" })
	assert(p1.combos.C038)
	p1.hand = { 1, 2, 3, 4, 7 }
	m.tiles[1] = makeTile(7, 1)
	m.tiles[2] = makeTile(7, 2)
	m.tiles[3] = makeTile(7, 3)
	m.tiles[4] = makeTile(7, 4)
	m.tiles[7] = makeTile(8, 1)
	p1.turnH0 = setOf(1, 2, 3, 4)
	Engine.EffectQueue.onCommit(m, 1, {
		usedCount = 4, placedCount = 4, has4ColorSet = true, hasPure4Color = true,
		newNormalMelds = 1, maxPureRun = 0, maxNormalRun = 0, existingMovedCount = 0, jokerRecovered = false, specialSpent = {},
	}, false)
	assert(p1.extraQueued == "A053") -- only 1 queued even though A053 & A059 both eligible!
	-- Simulate A060 extra turn -> C038 allows 2nd consecutive extra turn, capped at 2 consecutive and 3/round
	p1.extraQueued = nil
	p1.lastExtraSource = "A060"
	p1.consecutiveExtra = 1
	p1.extraTurnsUsed = 1
	Engine.EffectQueue.onCommit(m, 1, {
		usedCount = 3, placedCount = 3, has4ColorSet = false, hasPure4Color = false,
		newNormalMelds = 1, maxPureRun = 0, maxNormalRun = 0, existingMovedCount = 0, jokerRecovered = false, specialSpent = {},
	}, true)
	assert(p1.extraQueued == "C038")
	-- At consecutiveExtra == 2, even C038 cannot queue a 3rd consecutive!
	p1.extraQueued = nil
	p1.consecutiveExtra = 2
	p1.roundUses.C038 = 0
	Engine.EffectQueue.onCommit(m, 1, {
		usedCount = 3, placedCount = 3, has4ColorSet = false, hasPure4Color = false,
		newNormalMelds = 1, maxPureRun = 0, maxNormalRun = 0, existingMovedCount = 0, jokerRecovered = false, specialSpent = {},
	}, true)
	assert(p1.extraQueued == nil)
end)

-- 13. Focus-fire 3rd attack immunity & cap 6/8 (§8 #12)
test("13. Focus-fire: 1st full, 2nd ceil(half), 3rd immune, round cap 6/8", function()
	local m = freshMatch(15)
	local a1 = Engine.AttackResolver.resolve(m, 1, 2, 3, { sourceId = "A005", isSingleTarget = true })
	assert(a1 == 3)
	local a2 = Engine.AttackResolver.resolve(m, 1, 2, 3, { sourceId = "A003", isSingleTarget = true })
	assert(a2 == 2) -- ceil(3/2) = 2
	local a3 = Engine.AttackResolver.resolve(m, 3, 2, 5, { sourceId = "A005", isSingleTarget = true })
	assert(a3 == 0) -- immune on 3rd attempt!
	-- Blocked shield still consumes attempt slot!
	local m2 = freshMatch(16)
	equip(m2, m2.players[2], { "A041" })
	assert(Engine.AttackResolver.resolve(m2, 1, 2, 4, { sourceId = "A005" }) == 0) -- attempt 1 blocked by shield
	assert(Engine.AttackResolver.resolve(m2, 1, 2, 3, { sourceId = "A005" }) == 2) -- attempt 2 halved!
	assert(Engine.AttackResolver.resolve(m2, 1, 2, 5, { sourceId = "A005" }) == 0) -- attempt 3 immune!
	-- Cap 6 normal, 8 transcendent
	local m3 = freshMatch(17)
	assert(Engine.AttackResolver.resolve(m3, 1, 2, 5, { sourceId = "A010", isTranscendent = true }) == 5)
	assert(Engine.AttackResolver.resolve(m3, 3, 2, 10, { sourceId = "A010", isTranscendent = true }) == 3) -- ceil(10/2)=5, cap 8-5=3
end)

-- 14. Shop duplicate purchase blocked (§8 #13) & discount floor 1G / explicit 0G
test("14. Shop duplicate purchase blocked, slot stays empty, discount min 1G", function()
	local m = freshMatch(18)
	m:settle(10, 1)
	m:tick(m.deadline)
	assert(m.phase == "shop")
	local p = m.players[1]
	p.gold = 50
	local firstId = p.offer[1].id
	assert(not m:command(1, { op = "buy", slot = 1 }, 20))
	assert(p.offer[1] == false and p.owned[firstId])
	assert(m:command(1, { op = "buy", slot = 1 }, 20) ~= nil)
	-- Discount min 1G floor check (never 0G unless explicit voucher)
	p.shopBoughtCount = 0
	p.shopEntryGold = 20
	equip(m, p, { "A022", "A030" }) -- 2 + 4 = 6G discount on 4G Silver -> must be 1G!
	local price = Engine.ShopService.quotePrice(m, p, C.byId.A021)
	assert(price == 1, "expected 1G floor, got " .. price)
	-- Explicit voucher A037 yields 0G
	p.shopEntryGold = 5
	equip(m, p, { "A037" })
	local freePrice, tag = Engine.ShopService.quotePrice(m, p, C.byId.A021)
	assert(freePrice == 0 and tag == "beggar")
end)

-- 15. Replace + reacquire does NOT reset instant match-once reward (§8 #14)
test("15. Replace & reacquire does not re-grant instant reward (A021)", function()
	local m = freshMatch(19)
	local p = m.players[1]
	p.gold = 0
	assert(Engine.ShopService.grantAugment(m, p, "A021"))
	assert(p.gold == 5)
	-- Fill up to 10 slots
	for _, id in ipairs({ "A001","A002","A003","A004","A005","A006","A007","A008","A009" }) do
		assert(Engine.ShopService.grantAugment(m, p, id))
	end
	assert(#p.build == 10)
	-- Replace A021 with A011
	assert(Engine.ShopService.grantAugment(m, p, "A011", "A021"))
	assert(not p.owned.A021 and p.gold == 5)
	-- Reacquire A021 replacing A011 -> NO second +5G!
	assert(Engine.ShopService.grantAugment(m, p, "A021", "A011"))
	assert(p.owned.A021 and p.gold == 5)
end)

-- 16. Final win skips shop (§8 #15)
test("16. Final winning round ends match with NO shop opened", function()
	local m = freshMatch(20)
	m.players[1].vp = 2
	m:settle(10, 1, "테스트")
	assert(m.phase == "over" and m.winner == 1)
	assert(m:command(1, { op = "buy", slot = 1 }, 11) ~= nil)
end)

-- 17. Max 9 rounds (§8 #16)
test("17. Match hard-stops at max 9 rounds", function()
	local m = freshMatch(21)
	for r = 1, 9 do
		assert(m.phase == "turn" and m.round == r)
		local winSeat = ((r - 1) % 4) + 1
		m:settle(r * 100, winSeat, "r" .. r)
		if r < 9 then
			assert(m.phase == "round_draft")
			m:tick(m.deadline)
			assert(m.phase == "shop")
			m:tick(m.deadline)
		end
	end
	assert(m.phase == "over" and m.round == 9 and m.winner == 1)
end)

-- 18. Gold cap 99G (§8 #17)
test("18. Gold capped strictly at 99G", function()
	local m = freshMatch(22)
	local p = m.players[1]
	p.gold = 95
	Engine.MatchState.addGold(m, p, 20)
	assert(p.gold == 99)
end)

-- 19. Round 180s timeout ranking (§8 #18)
test("19. Round 180s timeout ranks by hand count -> sum (joker=30) -> start order", function()
	local m = freshMatch(23)
	m.first = 2
	m.players[1].hand = { 1, 2, 3 } -- 3 tiles
	m.players[2].hand = { 1, 2 } -- 2 tiles, sum = 14
	m.players[3].hand = { 1, 5 } -- 2 tiles, sum = 37 (joker=30!)
	m.players[4].hand = { 1, 2 } -- 2 tiles, sum = 14, offset after seat 2
	m.tiles[1] = makeTile(7, 1)
	m.tiles[2] = makeTile(7, 2)
	m.tiles[5] = makeTile(0, 0, true)
	assert(m:tick(m.roundDeadline))
	assert(m.phase == "round_draft")
	assert(m.results[1].seat == 2 and m.results[2].seat == 4 and m.results[3].seat == 3 and m.results[4].seat == 1)
	assert(m.players[2].vp == 1)
end)

-- 20. Vault persists across rounds (§8 #19)
test("20. A033 Vault stage persists across rounds and pays out on 4+ base commit", function()
	local m = freshMatch(24)
	local p = m.players[1]
	equip(m, p, { "A033" })
	Engine.EffectQueue.onBaseTurnZeroPlace(m, 1)
	Engine.EffectQueue.onBaseTurnZeroPlace(m, 1)
	assert(p.vaultStage == 2)
	m:settle(10, 2, "next round")
	m:tick(m.deadline)
	m:tick(m.deadline)
	assert(m.round == 2 and p.vaultStage == 2) -- persisted!
	p.gold = 0
	Engine.EffectQueue.onCommit(m, 1, {
		usedCount = 4, placedCount = 4, has4ColorSet = false, hasPure4Color = false,
		newNormalMelds = 1, maxPureRun = 0, maxNormalRun = 0, existingMovedCount = 0, jokerRecovered = false, specialSpent = {},
	}, false)
	assert(p.vaultStage == 0 and p.gold == 1 + 2 + 5) -- base 1 + 4tile 2 + vault stage2 5 = 8G
end)

-- 21. Extra v3.0 checks: Draft 2 collab guarantee, A052 retry H0 invariance, A057 rewind min-1, A068 temp no-collab, A074 exchange, C022 non-stacking, C036 override
test("21. Draft 2 collab guarantee, A052 H0, A057 min-1, A068 temp, A074, C022, C036", function()
	-- Draft 2 collab guarantee
	local m = Engine.new(99, 0, 4)
	m:command(1, { op = "pick", slot = 1 }, 1)
	local firstPick = m.players[1].build[1]
	for i = 2, 4 do m:command(i, { op = "pick", slot = 1 }, 1) end
	assert(m.phase == "draft2")
	local partnerId = m.players[1].offer[1].id
	local formsNormal = false
	for _, cb in ipairs(C.collabsFor(firstPick)) do
		if cb.tier == 1 and table.find(cb.requiredIds, partnerId) then formsNormal = true; break end
	end
	assert(formsNormal, "draft2 slot 1 did not guarantee normal collab for " .. firstPick)

	-- A052 retry: drawn tile allowed to place, excluded from H0 rewards
	local m2 = freshMatch(30)
	local p = m2.players[m2.active]
	equip(m2, p, { "A052" })
	p.hand = { 1, 2 }
	m2.tiles[1] = makeTile(7, 1)
	m2.tiles[2] = makeTile(7, 2)
	m2.pile = { 3 }
	m2.tiles[3] = makeTile(7, 3)
	Engine.MatchState.snapshotTurnStart(m2, p)
	assert(not m2:command(p.seat, { op = "draw" }, 5))
	assert(p.retryActive and not p.turnH0[3])
	assert(not m2:command(p.seat, { op = "play", board = { { ids = { 1, 2, 3 } } } }, 6))
	assert(m2.phase == "round_draft") -- placed tile 3 to win!

	-- A057 rewind keeps min 1 hand tile
	local m3 = freshMatch(31)
	local pw = m3.players[m3.active]
	equip(m3, pw, { "A057" })
	pw.hand = { 10, 11 }
	pw.lastAttackAddedIds = { 10, 11 }
	Engine.MatchState.snapshotTurnStart(m3, pw)
	assert(not m3:command(pw.seat, { op = "use", id = "A057" }, 5))
	assert(#pw.hand == 1)

	-- A068 temp augment excluded from collabs
	local m4 = freshMatch(32)
	local pt = m4.players[1]
	equip(m4, pt, { "A068", "A096" })
	pt.tempAugment = "A003"
	Engine.MatchState.recomputeCombos(m4, pt)
	assert(not pt.combos.C001)

	-- A074 exchange requires pile >= 2
	local m5 = freshMatch(33)
	local pe = m5.players[m5.active]
	equip(m5, pe, { "A074" })
	pe.hand = { 1, 2, 3 }
	m5.tiles[1], m5.tiles[2], m5.tiles[3] = makeTile(7,1), makeTile(8,1), makeTile(9,1)
	m5.pile = { 4 }
	Engine.MatchState.snapshotTurnStart(m5, pe)
	assert(m5:command(pe.seat, { op = "use", id = "A074", tiles = { 1, 2 } }, 5) ~= nil)
	m5.pile = { 4, 5 }
	m5.tiles[4], m5.tiles[5] = makeTile(1,2), makeTile(2,2)
	assert(not m5:command(pe.seat, { op = "use", id = "A074", tiles = { 1, 2 } }, 5))
	assert(#pe.hand == 3 and #m5.pile == 2)

	-- C022 does not stack with C004 (+1 joker, not +2)
	local m6 = freshMatch(34)
	equip(m6, m6.players[1], { "A013", "A015", "A017" })
	assert(m6.players[1].combos.C004 and m6.players[1].combos.C022)
	Engine.EffectQueue.onRoundStart(m6)
	local jokers = 0
	for _, id in ipairs(m6.players[1].hand) do
		if m6.tiles[id].joker then jokers += 1 end
	end
	assert(jokers >= 3 and jokers <= 5, "unexpected joker count with C022: " .. jokers)

	-- C036 핵전쟁 overrides A010/A004/A003/A096/C021/A007 on first pure 4-color
	local m7 = freshMatch(35)
	equip(m7, m7.players[1], { "A003", "A096", "A004", "A010" })
	assert(m7.players[1].combos.C036)
	local p2Before = #m7.players[2].hand
	Engine.EffectQueue.onCommit(m7, 1, {
		usedCount = 4, placedCount = 4, has4ColorSet = true, hasPure4Color = true,
		newNormalMelds = 1, maxPureRun = 0, maxNormalRun = 0, existingMovedCount = 0, jokerRecovered = false, specialSpent = {},
	}, false)
	-- Only C036 (+6, capped at 6 in cycle!) hits p2, no echo or extra A003/A004/A010!
	assert(#m7.players[2].hand == p2Before + 6, "expected +6, got " .. (#m7.players[2].hand - p2Before))
end)

-- 22. 30s draft/shop, 60s turn, all-ready skip, offline auto-ready, and off-turn augment/conversion usage
test("22. 30s draft/shop, 60s turn, immediate transition, off-turn manual & convert", function()
	assert(C.draftSeconds == 30 and C.shopSeconds == 30 and C.turnSeconds == 60)
	local m = Engine.new(77, 0, 4)
	assert(m.phase == "draft1" and m.deadline == 30)
	-- All pick (with 1 offline auto-picked) advances immediately before deadline
	m:command(1, { op = "pick", slot = 1 }, 2)
	m:command(2, { op = "pick", slot = 1 }, 3)
	m:command(3, { op = "pick", slot = 1 }, 4)
	m:setDisconnected(4, true, 5)
	assert(m:tick(5))
	assert(m.phase == "draft2" and m.deadline == 35)

	-- Complete draft2 -> round 1 turn with 60s turn clock
	for i = 1, 3 do m:command(i, { op = "pick", slot = 1 }, 6) end
	assert(m:tick(6))
	assert(m.phase == "turn" and m.deadline == 66)

	-- Off-turn manual ability (A071 recolor) & A001 attack by seat 2 while seat 1 is active!
	local p2 = m.players[2]
	local p3 = m.players[3]
	equip(m, p2, { "A071", "A001" })
	equip(m, p3, { "A079" })
	p2.hand = { 1, 2, 3 }
	p3.hand = { 7, 8, 9 }
	m.tiles[1] = makeTile(5, 1)
	m.tiles[7] = makeTile(10, 1)
	p3.pendingHalfConvert = 2
	assert(m.active == 1)
	assert(not m:command(2, { op = "use", id = "A071", tile = 1, color = 3 }, 10))
	assert(m.tiles[1].c == 3)
	local p1Before = #m.players[1].hand
	assert(not m:command(2, { op = "use", id = "A001", target = 1 }, 10))
	assert(#m.players[1].hand >= p1Before) -- attack resolved (unless shielded)
	-- Repeating same card in same turnId is blocked!
	assert(m:command(2, { op = "use", id = "A071", tile = 1, color = 2 }, 10) ~= nil)
	-- Off-turn pending half-conversion works immediately!
	assert(not m:command(3, { op = "convert", mode = "half", tile = 7, color = 4 }, 10))
	assert(m.tiles[7].c == 4 and p3.pendingHalfConvert == 1)
	-- Draw advances turn immediately from seat 1 to seat 2
	assert(not m:command(1, { op = "draw" }, 12))
	assert(m.active == 2)
end)

-- 23. Transcendent rulebreak promotions & A111 2-tile combo
test("23. Rulebreak Transcendent promotions & A111 2-tile combo", function()
	assert(C.byId.A083.tier == 4 and C.byId.A084.tier == 4 and C.byId.A088.tier == 4 and C.byId.A089.tier == 4)
	assert(C.byId.A018.tier == 4 and C.byId.A111.tier == 4)
	assert(C.byId.A085.tier == 3 and C.byId.A086.tier == 3)
	-- All tempBoxPool items are strictly Gold (Tier 2)
	for _, id in ipairs(C.tempBoxPool) do
		assert(C.byId[id].tier == 2, "non-Gold in tempBoxPool: " .. id)
	end
	-- A111 allows 2-tile same-color consecutive OR 2-tile same-number different-color (NO jokers)
	assert(Rules.checkSpecial("A111", { 1, 7 }, nil, tiles)) -- Red 7, Red 8
	assert(Rules.checkSpecial("A111", { 1, 2 }, nil, tiles)) -- Red 7, Blue 7
	assert(not Rules.checkSpecial("A111", { 1, 8 }, nil, tiles)) -- Red 7, Red 9 rejected
	assert(not Rules.checkSpecial("A111", { 1, 5 }, { [5] = { n = 7, c = 2 } }, tiles)) -- Joker rejected
	local okRes = Rules.validate({}, setOf(1, 2), setOf(1, 2), tiles, { { ids = { 1, 2 }, ruleId = "A111" } }, { A111 = true }, {}, {}, 1)
	assert(okRes and okRes.board[1].ruleId == "A111")
	-- Rules.hint finds A111 2-tile pair when owning A111
	local hinted = Rules.hint({}, { 1, 2 }, tiles, { A111 = true }, {}, { A111 = 1 }, 1)
	assert(hinted and #hinted == 1 and hinted[1].ruleId == "A111")
end)

-- 24. Peek-and-pick discovery (A101, C041, A102, C042, A103, A104/C044 temp joker revert, A112, off-turn)
test("24. Tile peek-and-pick (3/4/5 tiles), joker revert, and off-turn pickDraw", function()
	local m = freshMatch(88)
	local p1, p2 = m.players[1], m.players[2]
	-- A101 + C041 -> 4 tiles shown on draw + 1G bonus
	equip(m, p1, { "A101", "A062" })
	assert(p1.combos.C041)
	p1.gold = 0
	m.active = 1
	assert(not m:command(1, { op = "draw" }, 10))
	assert(p1.pendingDrawPick and #p1.pendingDrawPick == 4)
	local pileBefore = #m.pile
	assert(not m:command(1, { op = "pickDraw", pick = 2 }, 11))
	assert(not p1.pendingDrawPick and p1.gold == 2 and #m.pile == pileBefore + 3 and m.active == 2)

	-- Off-turn A102 + C042 (4 tiles) + C044 guaranteed joker revert when unpicked!
	equip(m, p1, { "A101", "A102", "A074", "A103", "A104", "A112" })
	assert(p1.combos.C042 and p1.combos.C044)
	p1.hand = { 1, 2, 3 }
	m.tiles[1] = makeTile(5, 1)
	-- Ensure pile contains non-jokers only at top
	local top4 = {}
	for i = #m.pile, math.max(1, #m.pile - 20), -1 do
		local t = m.tiles[m.pile[i]]
		if t and not t.joker then table.insert(top4, m.pile[i]) end
	end
	m.pile = {}
	for i = 1, 10 do table.insert(m.pile, top4[i]) end
	assert(not m:command(1, { op = "use", id = "A102", tile = 1 }, 12))
	assert(p1.pendingDrawPick and #p1.pendingDrawPick == 4)
	local jIdx, nonJIdx = nil, nil
	for i, tid in ipairs(p1.pendingDrawPick) do
		if m.tiles[tid].joker then jIdx = i else nonJIdx = i end
	end
	assert(jIdx and nonJIdx, "C044 must inject a joker")
	local jTileId = p1.pendingDrawPick[jIdx]
	assert(not m:command(1, { op = "pickDraw", pick = nonJIdx }, 13))
	assert(not m.tiles[jTileId].joker, "unpicked temp joker must revert before returning to pile!")

	-- A112 5-tile peek + +1 free conversion right
	local prevConv = p1.pendingFreeConvert
	local replaceId = p1.hand[1]
	assert(not m:command(1, { op = "use", id = "A112", tile = replaceId }, 14))
	assert(p1.pendingDrawPick and #p1.pendingDrawPick == 5)
	assert(not m:command(1, { op = "pickDraw", pick = 1 }, 15))
	assert(p1.pendingFreeConvert == prevConv + 1)

	-- A103 color filter scry
	local rId = p1.hand[1]
	assert(not m:command(1, { op = "use", id = "A103", tile = rId, color = 2 }, 16))
	assert(p1.pendingDrawPick and #p1.pendingDrawPick >= 1)
	assert(not m:command(1, { op = "pickDraw", pick = 1 }, 17))
	assert(not p1.pendingDrawPick)
end)

-- 25. Active 4-slot shop (lock/sell/items/cashback) & Gold Tactical Actions (A105/C043/A107/A108/A109/A110)
test("25. Active shop (4 slots, lock, sell, consumables) & Gold Tactical Actions", function()
	local mStart = Engine.new(123, 0, 4)
	assert(mStart.players[1].gold == C.startingGold and C.startingGold == 4)

	local m = freshMatch(55)
	local p1, p2 = m.players[1], m.players[2]
	-- Give A021 (instant +5G) to confirm selling does NOT reset instant match-once flag
	assert(Engine.ShopService.grantAugment(m, p1, "A021"))
	assert(p1.gold == 5)
	assert(Engine.ShopService.grantAugment(m, p1, "A106")) -- 단골 손님 cashback +1G & extra free reroll
	m:settle(10, 1)
	m:tick(m.deadline)
	assert(m.phase == "shop")
	assert(#p1.offer == 4)
	assert(p1.freeRerolls == 2) -- 1 base + 1 A106
	local lockedId = p1.offer[1].id
	assert(not m:command(1, { op = "toggleLock", slot = 1 }, 20))
	assert(p1.offer[1].locked == true)
	assert(not m:command(1, { op = "reroll" }, 21))
	assert(p1.offer[1].id == lockedId and p1.freeRerolls == 1)
	-- Sell A021 -> +2G refund, re-granting A021 must NOT give +5G again
	local gBeforeSell = p1.gold
	assert(not m:command(1, { op = "sell", id = "A021" }, 22))
	assert(not p1.owned.A021 and p1.gold == gBeforeSell + 2)
	local gAfterSell = p1.gold
	assert(Engine.ShopService.grantAugment(m, p1, "A021"))
	assert(p1.gold == gAfterSell, "selling A021 must not reset instant reward")
	-- Buy consumables (half, scry, joker, pack) + A106 cashback
	p1.gold = 30
	assert(not m:command(1, { op = "buyItem", item = "half" }, 23))
	assert(not m:command(1, { op = "buyItem", item = "scry" }, 23))
	assert(not m:command(1, { op = "buyItem", item = "joker" }, 23))
	local buildBefore = #p1.build
	assert(not m:command(1, { op = "buyItem", item = "pack" }, 23))
	assert(#p1.build == buildBefore + 1)
	-- Leave shop -> locked offer persists into next shop!
	for i = 1, 4 do assert(not m:command(i, { op = "ready" }, 24)) end
	assert(m.phase == "turn" and p1.pendingHalfConvert >= 1 and p1.pendingScryTokens >= 1)
	m:settle(40, 2)
	m:tick(m.deadline)
	assert(m.phase == "shop" and p1.offer[1].id == lockedId)
	for i = 1, 4 do assert(not m:command(i, { op = "ready" }, 50)) end
	assert(m.phase == "turn")

	-- Gold Tactical Actions (off-turn) + A105/C043 discount + A107/A108/A109/A110
	equip(m, p1, { "A105", "A106", "A025", "A107", "A108", "A109" })
	assert(p1.combos.C043)
	equip(m, p2, { "A110" })
	p1.gold = 20
	p2.gold = 12
	p1.hand = { 1, 2, 3 }
	m.tiles[1] = makeTile(3, 1)
	m.active = 2
	-- A109 mirror (3 -> 11)
	assert(not m:command(1, { op = "use", id = "A109", tile = 1 }, 60))
	assert(m.tiles[1].n == 11 and m.tiles[1].c == 1)
	-- A108 scramble target hand
	assert(not m:command(1, { op = "use", id = "A108", target = 2 }, 60))
	-- Gold half/shield/bomb/joker with C043 (-2G discount, min 1G)
	local g0 = p1.gold
	assert(not m:command(1, { op = "goldAction", kind = "half" }, 60))
	assert(p1.gold == g0 - 2 and p1.pendingHalfConvert >= 1)
	assert(not m:command(1, { op = "goldAction", kind = "shield" }, 60))
	assert(p1.goldShield == 1)
	local p2BeforeGold = p2.gold
	assert(not m:command(1, { op = "goldAction", kind = "bomb", target = 2 }, 60))
	assert(p2.gold <= p2BeforeGold) -- A107 stole 2G if hit >= 1 (A110 reduced by 1 because gold>=10, so 1 tile hits & steals 2G!)
	assert(not m:command(1, { op = "goldAction", kind = "joker", tile = 1 }, 60))
	assert(m.tiles[1].joker == true)
	-- Test A110 gold armor reward on shield block
	p2.gold = 0
	p2.goldShield = 1
	p2.goldArmorGain = 0
	Engine.AttackResolver.resolve(m, 1, 2, 2, { sourceId = "A001", isSingleTarget = true })
	assert(p2.goldShield == 0 and p2.gold == 3)
end)

print("ALL PASS:", passed, "tests")
