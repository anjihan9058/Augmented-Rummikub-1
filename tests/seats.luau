local C = require("../src/shared/Catalog")
local Rules = require("../src/shared/Rules")
local Engine = require("../src/server/Engine")(C, Rules)

assert(not pcall(Engine.new, 1, 0, 1))
assert(not pcall(Engine.new, 1, 0, 5))

for size = 2, 4 do
	local m = Engine.new(100 + size, 0, size)
	assert(#m.players == size and #m:view(0).players == size)
	assert(m.phase == "draft1")

	-- Draft 1 timeout -> draft2
	m:tick(m.deadline)
	assert(m.phase == "draft2")
	for i = 1, size do
		assert(#m.players[i].build == 1)
	end

	-- Draft 2 timeout -> round 1 turn
	m:tick(m.deadline)
	assert(m.phase == "turn" and m.round == 1)
	for i = 1, size do
		assert(#m.players[i].build == 2)
		assert(#m.players[i].hand == 12)
	end

	-- Test disconnect auto-pass + reconnect restore
	local curSeat = m.active
	local handBefore = #m.players[curSeat].hand
	m:setDisconnected(curSeat, true, 100)
	assert(m:tick(101)) -- auto-passes immediately!
	assert(#m.players[curSeat].hand == handBefore + 1)
	assert(m.active ~= curSeat)

	-- Reconnect clears disconnected flag and preserves full snapshot
	m:setDisconnected(curSeat, false, 102)
	local snap = m:view(curSeat)
	assert(snap.seat == curSeat and not snap.players[curSeat].disconnected)
	assert(#snap.hand == handBefore + 1)

	-- Verify empty-pile 4 consecutive passes triggers round settlement
	m.pile = {}
	m.emptyPasses = 0
	for _ = 1, 4 do
		if m.phase == "turn" then
			m:command(m.active, { op = "draw" }, m.deadline - 1)
		end
	end
	assert(m.phase == "round_draft" and #m.results == size)
	-- Rotate first seat after round_draft + shop
	m:tick(m.deadline)
	assert(m.phase == "shop")
	m:tick(m.deadline)
	assert(m.phase == "turn" and m.round == 2 and m.first == 2)

	-- Test invalid seat rejection
	assert(m:command(size + 1, { op = "draw" }, m.deadline - 1))

	print("PASS seats", size, "players")
end
