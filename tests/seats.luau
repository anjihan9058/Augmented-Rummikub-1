local C = require("../src/shared/Catalog")
local Rules = require("../src/shared/Rules")
local Engine = require("../src/server/Engine")(C, Rules)
assert(not pcall(Engine.new, math.random, 0, 1))
assert(not pcall(Engine.new, math.random, 0, 5))
for size = 2, 4 do
	local m = Engine.new(math.random, 0, size)
	assert(#m.players == size and #m:view(0).players == size)
	m:tick(m.deadline)
	assert(m:command(size + 1, {}, m.deadline - 1))
	for i = 1, size do
		assert(m.active == i and #m.players[i].hand == 12)
		m:tick(m.deadline)
	end
	assert(m.active == 1)
	m.players[1].virus = 2
	m:tick(m.deadline)
	assert(not m.players[1].virus)
	m.pile = {}
	for i = 1, size do
		assert(m.phase == "turn")
		m:tick(m.deadline)
	end
	assert(m.phase == "shop" and #m.results == size)
	m:tick(m.deadline)
	assert(m.first == 2)
	if size > 2 then
		for seat = 1, size do
			local g = Engine.new(math.random, 0, size)
			g:leave(seat, 1)
			assert(#g.players == size - 1)
			g:tick(g.deadline)
			assert(g.phase == "turn")
		end
		m.players[1].virus = size
		local current = m.players[2]
		m:leave(1, m.deadline - 10)
		assert(m.active == 1 and m.players[1] == current and current.seat == 1)
		if size == 4 then
			m:leave(1, m.deadline - 8)
			assert(m.active == 1 and #m.players == 2)
		end
		for i, p in ipairs(m.players) do
			assert(i == p.seat)
		end
		local t = Engine.new(math.random, 0, size)
		t:tick(t.deadline)
		t:settle(t.deadline)
		t:leave(2, t.deadline - 1)
		assert(#t.results == size - 1)
		for _, r in ipairs(t.results) do
			assert(t.players[r.seat])
		end
	end
	print("PASS", size, "players")
end
