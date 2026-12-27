-- RUMMY CHAOS v3.0 real-tile bot simulation comparing 3-win vs 2-win modes (§8 metrics).
local C = require("../src/shared/Catalog")
local Rules = require("../src/shared/Rules")
local Engine = require("../src/server/Engine")(C, Rules)

local function simulate(matches, targetVP, seedBase)
	local durations = {}
	local over25 = 0
	local totalRounds, totalTurns = 0, 0
	local r1TriggerPlayers, totalPlayers = 0, 0
	local r2CollabPlayers = 0
	local totalAttackTiles = 0
	local totalShopBuys, totalShopOpportunities = 0, 0
	local totalRoundTimeouts, totalEmptyEnds = 0, 0

	for mi = 1, matches do
		local m = Engine.new(seedBase + mi * 31, 0, 4, { target = targetVP })
		local clock = 0
		local matchSecs = 0
		local safety = 0

		while m.phase ~= "over" and safety < 2500 do
			safety += 1
			if m.phase == "draft1" or m.phase == "draft2" or m.phase == "round_draft" then
				matchSecs += 5
				clock += 5
				for i = 1, 4 do
					if not m.players[i].ready then
						local slot = if #m.players[i].offer > 0 then 1 else nil
						if slot then
							if #m.players[i].build >= C.limit then
								m:command(i, { op = "skip" }, clock)
							else
								m:command(i, { op = "pick", slot = slot }, clock)
							end
						else
							m:command(i, { op = "skip" }, clock)
						end
					end
				end
			elseif m.phase == "shop" then
				matchSecs += 8
				clock += 8
				for i = 1, 4 do
					local p = m.players[i]
					if not p.ready then
						totalShopOpportunities += 1
						for s = 1, 3 do
							local o = p.offer[s]
							if o and o ~= false and #p.build < C.limit then
								local cost = Engine.ShopService.quotePrice(m, p, C.byId[o.id])
								if p.gold >= cost then
									m:command(i, { op = "buy", slot = s }, clock)
								end
							end
						end
						m:command(i, { op = "ready" }, clock)
					end
				end
			elseif m.phase == "turn" then
				local stepSec = 8 -- realistic human average pace per turn
				clock += stepSec
				matchSecs += stepSec
				if clock >= m.roundDeadline then
					m:tick(clock)
				else
					local seat = m.active
					local p = m.players[seat]
					if p.pendingDrawPick then
						m:command(seat, { op = "pickDraw", pick = 1 }, clock)
					elseif p.retryActive then
						local prop = Rules.hint(m.board, p.hand, m.tiles, p.owned, p.combos, Engine.MatchState.specialRemaining(m, p), seat)
						if prop then
							m:command(seat, { op = "play", board = prop }, clock)
						else
							m:command(seat, { op = "endRetry" }, clock)
						end
					else
						local prop = Rules.hint(m.board, p.hand, m.tiles, p.owned, p.combos, Engine.MatchState.specialRemaining(m, p), seat)
						if prop then
							local err = m:command(seat, { op = "play", board = prop }, clock)
							if err then
								m:command(seat, { op = "draw" }, clock)
							end
						else
							m:command(seat, { op = "draw" }, clock)
						end
					end
				end
			end
		end

		assert(m.phase == "over", "match failed to finish in safety limit")
		table.insert(durations, matchSecs / 60)
		if matchSecs > 25 * 60 then over25 += 1 end
		totalRounds += m.round
		totalTurns += m.stats.turns
		totalRoundTimeouts += m.stats.roundTimeouts
		totalEmptyEnds += m.stats.emptyEnds
		for _, p in ipairs(m.players) do
			totalPlayers += 1
			if p.stats.round1Triggers > 0 then r1TriggerPlayers += 1 end
			if p.stats.collabRound2 then r2CollabPlayers += 1 end
			totalAttackTiles += p.stats.attackTilesDealt
			totalShopBuys += p.stats.shopBuys
		end
	end

	table.sort(durations)
	local median = durations[math.ceil(#durations / 2)]
	print(string.format(
		"%d승제 (%d경기) | 중앙 %.1f분 | >25분 %.0f%% | 판/매치 %.2f | 턴/판 %.1f | R1발동 %.0f%% | R2콜라보 %.0f%% | 공격타일/매치 %.1f | 상점구매 %.2f/기회 | 시간종료 %d | 소진종료 %d",
		targetVP,
		matches,
		median,
		(over25 / matches) * 100,
		totalRounds / matches,
		totalTurns / totalRounds,
		(r1TriggerPlayers / totalPlayers) * 100,
		(r2CollabPlayers / totalPlayers) * 100,
		totalAttackTiles / matches,
		totalShopBuys / math.max(1, totalShopOpportunities),
		totalRoundTimeouts,
		totalEmptyEnds
	))
end

simulate(40, 3, 1000)
simulate(40, 2, 5000)
print("PASS simulation v3.0")
