-- Logical sizes use the player's safe area. Landscape opens a side rail, portrait stacks it.
local Layout = {}
function Layout.screen(w, h)
	w, h = math.max(w, 1), math.max(h, 1)
	local ratio = w / h
	local portrait = ratio < 1.06
	local narrow = ratio > 1.94
	local W = if portrait then 680 elseif narrow then 1200 else 1280
	local H = if portrait
		then math.clamp(math.round(W / ratio), 960, 1430)
		elseif narrow then 604
		else math.clamp(math.round(W / ratio), 670, 900)
	return {
		w = W,
		h = H,
		portrait = portrait,
		compact = narrow,
		scale = math.min(w / W, h / H),
		pad = if portrait then 16 else 24,
	}
end

-- Pack complete melds left to right. A 13-tile run never crosses a line.
function Layout.pack(groups, width, preferred)
	local x, y, rowHeight = 0, 0, 0
	local result = {}
	for index, group in ipairs(groups) do
		local step = math.min(preferred, math.floor((width - 62) / #group))
		local w = step * #group + 62
		local h = math.ceil((step - 4) * 1.22) + 16
		if x + w > width and x > 0 then
			y += rowHeight + 10
			x, rowHeight = 0, 0
		end
		result[index] = { x = x, y = y, w = w, h = h, step = step }
		x += w + 12
		rowHeight = math.max(rowHeight, h)
	end
	return result, y + rowHeight
end

function Layout.order(hand, placed, tiles, byNumber)
	local result = {}
	for _, id in ipairs(hand) do
		if not placed[id] then
			table.insert(result, id)
		end
	end
	table.sort(result, function(a, b)
		local x, y = tiles[a], tiles[b]
		if x.n == 0 or y.n == 0 then
			if x.n == y.n then
				return a < b
			end
			return y.n == 0
		end
		if byNumber and x.n ~= y.n then
			return x.n < y.n
		end
		if x.c ~= y.c then
			return x.c < y.c
		end
		if x.n ~= y.n then
			return x.n < y.n
		end
		return a < b
	end)
	return result
end

-- A submitted special run remains legal when a player without its ability leaves it alone.
local function key(group)
	local ids = table.clone(group)
	table.sort(ids)
	return table.concat(ids, ",")
end
function Layout.check(old, draft, hand, tiles, owned, blocked, rules)
	local original, private, placed, states = {}, {}, {}, {}
	for _, group in ipairs(old) do
		original[key(group)] = true
	end
	for _, id in ipairs(hand) do
		private[id] = true
	end
	local new = 0
	for index, group in ipairs(draft) do
		local hasNew, denied = false, false
		for _, id in ipairs(group) do
			placed[id] = true
			if private[id] then
				new += 1
				hasNew = true
				if tiles[id].c == blocked then
					denied = true
				end
			end
		end
		local ok = original[key(group)] or rules.classify(group, tiles, owned)
		states[index] = if denied or not ok then "error" elseif hasNew then "new" else "base"
	end
	local valid, err = rules.validate(old, hand, tiles, draft, owned, blocked)
	return { placed = placed, states = states, private = private, count = new, valid = valid ~= nil, error = err }
end

function Layout.recipes(recipes, owned, interested)
	local items = {}
	for i, recipe in ipairs(recipes) do
		local have, match = 0, false
		for _, id in ipairs(recipe.needs) do
			if owned[id] then
				have += 1
			end
			if id == interested then
				match = true
			end
		end
		if match or not interested then
			table.insert(items, { recipe = recipe, have = have, left = #recipe.needs - have, index = i })
		end
	end
	table.sort(items, function(a, b)
		if a.left ~= b.left then
			return a.left < b.left
		end
		if a.have ~= b.have then
			return a.have > b.have
		end
		return a.index < b.index
	end)
	return items
end
return Layout
