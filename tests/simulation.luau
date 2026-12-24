local C = require("../src/shared/Catalog")
local Rules = require("../src/shared/Rules")
local Engine = require("../src/server/Engine")(C, Rules)
local args = { ... }
local n = tonumber(args[1]) or 100
C.drawOptions = tonumber(args[2]) or C.drawOptions
C.turnCap = tonumber(args[3]) or C.turnCap
local assumed = tonumber(args[4]) or 7
assert(n > 0 and C.turnCap >= 4 and C.drawOptions >= 1 and assumed > 0)
local rounds, turns, caps, commands, time = 0, 0, 0, 0, 0
local minimum, maximum = math.huge, 0
local function invariant(m)
	local seen = {}
	local function scan(ids)
		for _, id in ipairs(ids) do
			assert(not seen[id] and m.tiles[id], "tile reused or missing")
			seen[id] = true
		end
	end
	scan(m.pile)
	for _, group in ipairs(m.board) do
		scan(group)
		assert(Rules.classify(group, m.tiles, { step = true, rainbow = true }), "illegal board")
	end
	for _, p in ipairs(m.players) do
		scan(p.hand)
		assert(p.gold >= 0 and p.score >= 0 and #p.build <= C.limit, "bad economy")
	end
end
for seed = 1, n do
	math.randomseed(seed)
	local m = Engine.new(math.random, 0, tonumber(args[5]))
	local steps, total = 0, 0
	while m.phase ~= "over" do
		steps += 1
		assert(steps < 2000, "nonterminating seed " .. seed)
		local seat = m.active
		if seat == 0 then
			for i, p in ipairs(m.players) do
				if not p.ready then
					seat = i
					break
				end
			end
		end
		local t = m.turn
		local err = m:bot(seat, 0)
		assert(not err, "seed " .. seed .. " step " .. steps .. " " .. tostring(err))
		invariant(m)
		if m.active == 0 and seat ~= 0 and t > 0 and m.turn == t and #m.results > 0 then
			if m.lastCounted ~= m.round then
				m.lastCounted = m.round
				total += t
				if t == C.turnCap then
					caps += 1
				end
			end
		end
	end
	assert(m.players[m.winner].score >= 9)
	turns += total
	commands += steps
	rounds += m.round
	minimum = math.min(minimum, total)
	maximum = math.max(maximum, total)
	time += total * assumed + C.shopSeconds * (m.round - 1) + C.draftSeconds
end
print(
	string.format(
		"%d options · %d turn cap · %d matches PASS | %d actions | %.2f deals/match | %.2f turns/deal | %d-%d turns/match | %d/%d caps | %.1f min at %.1fs/turn + full breaks",
		C.drawOptions,
		C.turnCap,
		n,
		commands,
		rounds / n,
		turns / rounds,
		minimum,
		maximum,
		caps,
		rounds,
		time / n / 60,
		assumed
	)
)
