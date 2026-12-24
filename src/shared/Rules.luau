-- Tiles are immutable IDs for the deal. Printed values live on the server.
local Rules = {}
local function dense(array, max)
	if type(array) ~= "table" or #array > max then
		return false
	end
	local n = 0
	for k in pairs(array) do
		n += 1
		if n > max or type(k) ~= "number" or k % 1 ~= 0 or k < 1 or k > #array then
			return false
		end
	end
	return n == #array
end

function Rules.copy(board)
	local result = {}
	for i, group in ipairs(board) do
		result[i] = table.clone(group)
	end
	return result
end

local function key(group)
	local ids = table.clone(group)
	table.sort(ids)
	return table.concat(ids, ",")
end

-- Return an ordered group as well as its type. All jokers must have distinct legal slots.
function Rules.classify(group, tiles, owned)
	if #group < 3 or #group > 13 then
		return nil
	end
	local real, jokers, colors, values = {}, {}, {}, {}
	local sameNumber, sameColor, distinctColors, distinctValues = true, true, true, true
	local first
	for _, id in ipairs(group) do
		local t = tiles[id]
		if not t then
			return nil
		end
		if t.n == 0 then
			table.insert(jokers, id)
		else
			first = first or t
			sameNumber = sameNumber and first.n == t.n
			sameColor = sameColor and first.c == t.c
			distinctColors = distinctColors and not colors[t.c]
			distinctValues = distinctValues and not values[t.n]
			colors[t.c], values[t.n] = true, id
			table.insert(real, id)
		end
	end
	if not first then
		return nil
	end
	if #group <= 4 and sameNumber and distinctColors then
		table.sort(real, function(a, b)
			return tiles[a].c < tiles[b].c
		end)
		for _, id in ipairs(jokers) do
			table.insert(real, id)
		end
		return "set", real, #jokers
	end
	if not distinctValues or not (sameColor or owned.rainbow) then
		return nil
	end
	for step = 1, (if owned.step then 2 else 1) do
		for start = 1, 13 - (#group - 1) * step do
			local ordered, missing = {}, 0
			for offset = 0, #group - 1 do
				local id = values[start + offset * step]
				if not id then
					missing += 1
					id = jokers[missing]
					if not id then
						break
					end
				end
				table.insert(ordered, id)
			end
			if #ordered == #group and missing == #jokers then
				return "run", ordered, missing
			end
		end
	end
	return nil
end

-- Validate an entire proposed board atomically. Never accept player-supplied tile values.
function Rules.validate(old, hand, tiles, proposed, owned, blocked)
	if not dense(proposed, 36) then
		return nil, "조합 형식을 확인해 주세요."
	end
	local origin, previous, seen, count = {}, {}, {}, 0
	for _, group in ipairs(old) do
		previous[key(group)] = group
		for _, id in ipairs(group) do
			origin[id] = "table"
			count += 1
		end
	end
	for _, id in ipairs(hand) do
		origin[id] = "hand"
	end
	local result = { board = {}, hand = {}, events = {}, played = 0, quads = 0, pures = 0, longs = 0 }
	local e = result.events
	local touched, sum, high, low, even, odd, kinds = 0, 0, 0, 0, 0, 0, 0
	local colors = { 0, 0, 0, 0 }
	for i, group in ipairs(proposed) do
		if not dense(group, 13) or #group < 3 then
			return nil, i .. "번째 조합은 3~13장이어야 해요."
		end
		local fresh = 0
		for _, id in ipairs(group) do
			if type(id) ~= "number" or not origin[id] or seen[id] then
				return nil, "중복되거나 사용할 수 없는 타일이에요."
			end
			seen[id] = true
			if origin[id] == "table" then
				count -= 1
			else
				local tile = tiles[id]
				if blocked and tile.c == blocked then
					return nil, "이번 턴에 금지된 색이에요."
				end
				fresh += 1
				result.played += 1
				if tile.n > 0 then
					sum += tile.n
					if tile.n >= 10 then
						high += 1
					end
					if tile.n <= 4 then
						low += 1
					end
					if tile.n % 2 == 0 then
						even += 1
					else
						odd += 1
					end
					if tile.n == 1 or tile.n == 13 then
						e.edge = true
					end
					if colors[tile.c] == 0 then
						kinds += 1
					end
					colors[tile.c] += 1
				end
			end
		end
		-- Special runs played by someone else may remain untouched.
		local keep = previous[key(group)]
		if keep then
			table.insert(result.board, keep)
		else
			local kind, order, jokers = Rules.classify(group, tiles, owned)
			if not kind then
				return nil, i .. "번째 조합의 숫자나 색이 맞지 않아요."
			end
			table.insert(result.board, order)
			if fresh == 0 then
				continue
			end
			touched += 1
			if fresh == #group then
				e.fresh = true
			else
				e.extend = true
			end
			if jokers > 0 then
				e.wild = true
			end
			if kind == "set" and #group == 4 then
				result.quads += 1
				e.quad = true
				if fresh == 4 and jokers == 0 then
					result.pures += 1
					e.pure = true
				end
			elseif kind == "set" then
				e.triple = true
			else
				e.run = true
				if #group >= 5 then
					e.long = true
					result.longs += 1
				end
			end
		end
	end
	if count ~= 0 then
		return nil, "테이블에 있던 타일을 모두 사용해 주세요."
	end
	if result.played == 0 then
		return nil, "손패를 최소 1장 내야 해요."
	end
	for _, id in ipairs(hand) do
		if not seen[id] then
			table.insert(result.hand, id)
		end
	end
	e.pair = touched >= 2
	e.six = result.played >= 6
	e.red, e.blue, e.green, e.amber = colors[1] >= 2, colors[2] >= 2, colors[3] >= 2, colors[4] >= 2
	e.high, e.low, e.even, e.odd = high >= 2, low >= 2, even >= 3, odd >= 3
	e.heavy, e.mixed, e.last = sum >= 30, kinds >= 3, #result.hand > 0 and #result.hand <= 3
	return result
end

-- Greedy hint shared by practice bots and players. It never inspects the draw pile.
function Rules.hint(board, hand, tiles, owned, blocked)
	local draft = Rules.copy(board)
	local pool = {}
	for _, id in ipairs(hand) do
		if tiles[id].c ~= blocked then
			table.insert(pool, id)
		end
	end
	local changed = false
	local function take(id)
		table.remove(pool, table.find(pool, id))
		changed = true
	end
	local function findGroup()
		local wild, sets, runs = {}, {}, { {}, {}, {}, {}, {} }
		for _, id in ipairs(pool) do
			local t = tiles[id]
			if t.n == 0 then
				table.insert(wild, id)
				continue
			end
			sets[t.n] = sets[t.n] or {}
			sets[t.n][t.c] = id
			runs[t.c][t.n] = id
			runs[5][t.n] = id
		end
		local best, score = nil, 0
		local function consider(list, missing)
			local value = #list * 3 - missing
			if #list >= 3 and missing < #list and value > score then
				best, score = table.clone(list), value
			end
		end
		for _, set in pairs(sets) do
			local list = {}
			for _, id in pairs(set) do
				table.insert(list, id)
			end
			local needed = math.max(0, 3 - #list)
			if needed <= #wild then
				for j = 1, needed do
					table.insert(list, wild[j])
				end
				consider(list, needed)
			end
		end
		for color = 1, (if owned.rainbow then 5 else 4) do
			for step = 1, (if owned.step then 2 else 1) do
				for start = 1, 13 - 2 * step do
					local list, missing = {}, 0
					for n = start, 13, step do
						local id = runs[color][n]
						if not id then
							missing += 1
							id = wild[missing]
						end
						if not id then
							break
						end
						table.insert(list, id)
						consider(list, missing)
					end
				end
			end
		end
		return best
	end
	while #pool >= 3 do
		local group = findGroup()
		if not group then
			break
		end
		table.insert(draft, group)
		for _, id in ipairs(group) do
			take(id)
		end
	end
	-- Borrow removable tiles for a new set/run, or replace a tile and rehome it.
	local function rearrange()
		local loose = {}
		for i, group in ipairs(draft) do
			for at, member in ipairs(group) do
				local rest = table.clone(group)
				table.remove(rest, at)
				if #rest >= 3 then
					local kind, order = Rules.classify(rest, tiles, owned)
					if kind then
						table.insert(loose, { id = member, row = i, rest = order })
					end
				end
			end
		end
		for _, a in ipairs(loose) do
			for j, x in ipairs(pool) do
				for k = j + 1, #pool do
					local y = pool[k]
					local kind, order = Rules.classify({ x, y, a.id }, tiles, owned)
					if kind then
						draft[a.row] = a.rest
						table.insert(draft, order)
						take(x)
						take(y)
						return true
					end
				end
			end
		end
		for i, a in ipairs(loose) do
			for j = i + 1, #loose do
				local b = loose[j]
				if a.row == b.row then
					continue
				end
				for _, x in ipairs(pool) do
					local kind, order = Rules.classify({ x, a.id, b.id }, tiles, owned)
					if kind then
						draft[a.row], draft[b.row] = a.rest, b.rest
						table.insert(draft, order)
						take(x)
						return true
					end
				end
			end
		end
		for i, group in ipairs(draft) do
			for pos, member in ipairs(group) do
				for _, x in ipairs(pool) do
					local old, new = tiles[member], tiles[x]
					if old.n == new.n and old.c == new.c then
						continue
					end
					local swap = table.clone(group)
					swap[pos] = x
					local ok, replacement = Rules.classify(swap, tiles, owned)
					if not ok then
						continue
					end
					for j, other in ipairs(draft) do
						if j == i then
							continue
						end
						local dest = table.clone(other)
						table.insert(dest, member)
						local valid, order = Rules.classify(dest, tiles, owned)
						if valid then
							draft[i], draft[j] = replacement, order
							take(x)
							return true
						end
					end
					for _, a in ipairs(loose) do
						if a.row == i then
							continue
						end
						for _, y in ipairs(pool) do
							if x == y then
								continue
							end
							local valid, order = Rules.classify({ member, a.id, y }, tiles, owned)
							if valid then
								draft[i], draft[a.row] = replacement, a.rest
								table.insert(draft, order)
								take(x)
								take(y)
								return true
							end
						end
					end
				end
			end
		end
		return false
	end
	local again = true
	while again and #pool > 0 do
		again = false
		for _, id in ipairs(pool) do
			for i, group in ipairs(draft) do
				local proposal = table.clone(group)
				table.insert(proposal, id)
				local kind, order = Rules.classify(proposal, tiles, owned)
				if kind then
					draft[i] = order
					take(id)
					again = true
					break
				end
			end
			if again then
				break
			end
		end
		if not again then
			again = rearrange()
		end
	end
	return if changed then draft else nil
end
return Rules
