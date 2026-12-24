-- The same simulation runs in Roblox and in standalone Luau tests.
return function(C, Rules)
	local Engine = {}
	Engine.__index = Engine

	local function int(n, limit)
		return type(n) == "number" and n % 1 == 0 and n >= 1 and n <= limit
	end
	local function one(flag)
		return if flag then 1 else 0
	end
	local function recalc(p)
		p.combo, p.names = C.comboList(p.owned)
	end
	local function give(p, id)
		if p.owned[id] or #p.build >= C.limit then
			return false
		end
		p.owned[id] = true
		table.insert(p.build, id)
		recalc(p)
		return true
	end
	function Engine:log(msg)
		table.insert(self.history, 1, msg)
		if #self.history > 8 then
			table.remove(self.history)
		end
	end
	function Engine:nextPhase(phase, now, seconds)
		self.phase = phase
		self.deadline = now + seconds
		self.revision += 1
	end

	local function price(p, id)
		return math.max(1, C.prices[C.byId[id].tier] - 2 * one(p.combo.shopper))
	end
	local function reroll(p)
		return if p.free > 0 then 0 elseif p.owned.ticket then 1 else 2
	end

	-- Offers are unique within the row. Some rolls prefer an unfinished recipe.
	function Engine:offers(p, draft)
		local taken, offer = {}, {}
		local function eligible(id)
			return not taken[id]
				and not p.owned[id]
				and (
					id ~= "deal"
					or (
						not draft
						and p.score >= 2
						and #p.build <= C.limit - 2
						and not (p.owned["end"] and p.owned.nuke)
					)
				)
		end
		for slot = 1, 3 do
			local roll = self.rand(100)
			local tier = if draft
				then (if roll <= 62 then 1 elseif roll <= 96 then 2 else 3)
				elseif p.owned.market then (if roll <= 22
					then 1
					elseif roll <= 58 then 2
					elseif roll <= 88 then 3
					else 4)
				else (if roll <= 42 then 1 elseif roll <= 78 then 2 elseif roll <= 96 then 3 else 4)
			local pool = {}
			if not draft and slot == 1 and self.rand(100) <= 60 then
				for _, recipe in ipairs(C.combos) do
					local found = false
					for _, k in ipairs(recipe.needs) do
						if p.owned[k] then
							found = true
							break
						end
					end
					if not found then
						continue
					end
					for _, k in ipairs(recipe.needs) do
						if eligible(k) and (C.byId[k].tier < 4 or tier == 4) then
							table.insert(pool, k)
						end
					end
				end
			end
			if #pool == 0 then
				local core = draft or (slot <= 2 and self.rand(100) <= 65)
				for _, id in ipairs(C.byTier[tier]) do
					if eligible(id) and (not core or not C.byId[id].event) then
						table.insert(pool, id)
					end
				end
			end
			if #pool == 0 then
				for _, card in ipairs(C.items) do
					if eligible(card.id) and card.tier <= 2 then
						table.insert(pool, card.id)
					end
				end
			end
			local id = pool[self.rand(#pool)]
			offer[slot] = id
			taken[id] = true
		end
		p.offer = offer
	end
	function Engine.new(random, now, size)
		size = size or C.seats
		assert(int(size, C.seats) and size >= 2, "Expected 2-4 seats")
		local self = setmetatable({
			players = {},
			board = {},
			pile = {},
			tiles = {},
			round = 0,
			revision = 0,
			history = {},
			rand = random,
			turn = 0,
			active = 0,
			results = {},
			winner = 0,
		}, Engine)
		for i = 1, size do
			local p = {
				seat = i,
				score = 0,
				gold = 0,
				bank = 0,
				wins = 0,
				losses = 0,
				seconds = 0,
				hand = {},
				build = {},
				owned = {},
				upgraded = {},
				ready = false,
				free = 0,
				used = {},
				shield = 0,
				reflect = 0,
				ver = 0,
			}
			self.players[i] = p
			recalc(p)
			self:offers(p, true)
		end
		self:nextPhase("draft", now, C.draftSeconds)
		return self
	end
	function Engine:bonus(p, tier)
		if #p.build >= C.limit then
			return false
		end
		local pool = {}
		for _, id in ipairs(C.byTier[tier]) do
			if not p.owned[id] and id ~= "deal" then
				table.insert(pool, id)
			end
		end
		if #pool == 0 then
			return false
		end
		return give(p, pool[self.rand(#pool)])
	end
	function Engine:market(p, action)
		local draft = self.phase == "draft"
		local op, id = action.op, action.id
		if p.ready then
			return "이미 준비했어요."
		end
		if op == "buy" then
			if type(id) ~= "string" or not table.find(p.offer, id) then
				return "상품이 바뀌었어요."
			end
			if #p.build >= C.limit or p.owned[id] then
				return "보유 한도에 도달했어요."
			end
			local cost = if draft then 0 else price(p, id)
			if p.gold < cost then
				return "골드가 부족해요."
			end
			if id == "deal" then
				if p.score < 2 or #p.build > C.limit - 2 or (p.owned["end"] and p.owned.nuke) then
					return "2점과 빈 슬롯 2개가 필요해요."
				end
				if not self:bonus(p, 4) then
					return "받을 수 있는 초월 능력이 없어요."
				end
				p.score -= 2
			end
			p.gold -= cost
			give(p, id)
			for index = #p.offer, 1, -1 do
				if p.owned[p.offer[index]] then
					table.remove(p.offer, index)
				end
			end
			if draft then
				p.ready = true
			end
		elseif not draft and op == "reroll" then
			local cost = reroll(p)
			if p.gold < cost then
				return "골드가 부족해요."
			end
			p.gold -= cost
			p.free = math.max(p.free - 1, 0)
			self:offers(p, false)
		elseif not draft and op == "upgrade" then
			if type(id) ~= "string" or not p.owned[id] or p.upgraded[id] then
				return "강화할 수 없어요."
			end
			if p.gold < 6 then
				return "강화 비용은 6G예요."
			end
			p.gold -= 6
			p.upgraded[id] = true
		elseif not draft and op == "ready" then
			p.ready = true
		else
			return "이 단계에서 사용할 수 없어요."
		end
		p.ver += 1
		return nil
	end

	function Engine:draw(p, n)
		local drawn = 0
		for _ = 1, n do
			local id = table.remove(self.pile)
			if not id then
				break
			end
			table.insert(p.hand, id)
			drawn += 1
		end
		return drawn
	end
	function Engine:shed(p, n)
		for _ = 1, math.min(n, #p.hand) do
			table.remove(p.hand, self.rand(#p.hand))
		end
	end
	function Engine:wild(p, n)
		local pool = {}
		for _, id in ipairs(p.hand) do
			if self.tiles[id].n ~= 0 then
				table.insert(pool, id)
			end
		end
		for _ = 1, math.min(n, #pool) do
			local id = table.remove(pool, self.rand(#pool))
			self.tiles[id] = { n = 0, c = 0 }
		end
	end
	function Engine:leader(p)
		local best
		for _, other in ipairs(self.players) do
			if
				other ~= p
				and (not best or other.score > best.score or (other.score == best.score and #other.hand < #best.hand))
			then
				best = other
			end
		end
		return best
	end
	function Engine:attack(p, q, n, effect, color)
		-- Reflected damage is a raw draw. Defenses cannot recurse into a loop.
		if p ~= q and q.reflect > 0 then
			q.reflect -= 1
			local count = self:draw(p, 2 + 2 * one(q.owned.prism) + one(q.combo.absolute))
			self:log(q.seat .. "번 반사 · " .. p.seat .. "번 +" .. count .. "장")
			return
		elseif p ~= q and q.shield > 0 then
			q.shield -= 1
			if q.combo.spikes then
				self:draw(p, 1)
			end
			self:log(q.seat .. "번 보호막 발동")
			return
		end
		local count = self:draw(q, n)
		if effect == "curse" then
			q.curse = color
		end
		if effect == "virus" then
			q.virus = p.seat
		end
		if q.owned.revenge and p ~= q then
			q.gold += 2 + 2 * one(q.combo.karma)
			q.shield += 1
		end
		self:log(
			p.seat
				.. "번 → "
				.. q.seat
				.. "번 "
				.. (if effect == "curse" then C.colors[color] .. "색 봉인" else "+" .. count .. "장")
		)
	end
	function Engine:area(p, n, except)
		for _, q in ipairs(self.players) do
			if q ~= p and q ~= except then
				self:attack(p, q, n)
			end
		end
	end
	function Engine:deal(now)
		self.round += 1
		self.turn, self.dry, self.first, self.consecutive = 0, 0, (self.round - 1) % #self.players + 1, 0
		self.board, self.pile, self.tiles, self.results = {}, {}, {}, {}
		self.history = {}
		-- Randomise physical IDs independently of values before dealing.
		local values = {}
		for _ = 1, 2 do
			for c = 1, 4 do
				for n = 1, 13 do
					table.insert(values, { n = n, c = c })
				end
			end
			table.insert(values, { n = 0, c = 0 })
		end
		for i = 1, #values do
			self.tiles[i] = table.remove(values, self.rand(#values))
			table.insert(self.pile, i)
		end
		for _, p in ipairs(self.players) do
			local a, b = p.owned, p.combo
			p.startScore = p.score
			p.hand, p.used, p.fired, p.offer = {}, {}, {}, {}
			p.curse, p.virus, p.bonus, p.luck = nil, nil, 0, 0
			p.shield = one(a.shield) + one(a.prism) + one(b.wall) + 2 * one(b.rally and p.losses > 0)
			p.reflect = one(a.mirror) + one(b.armor) + 2 * one(b.absolute)
			for id in pairs(p.upgraded) do
				if C.byId[id].kind == "passive" then
					p.shield += 1
				end
			end
			p.ready = false
			self:draw(p, C.opening)
			if a.deal then
				self:shed(p, 2)
			end
			self:wild(p, one(a.joker) + 2 * one(b.army) + one(b.paint))
		end
		for _, p in ipairs(self.players) do
			if p.owned["end"] then
				self:area(p, 2)
			end
		end
		self:log(self.round .. "판 시작 · " .. self.first .. "번 선공")
		self:startTurn(self.first, now)
	end
	function Engine:startTurn(seat, now)
		self.turn += 1
		self.consecutive = if self.active == seat then self.consecutive + 1 else 1
		self.active = seat
		local p = self.players[seat]
		p.acted = false
		if p.combo.infinite then
			self:wild(p, 1)
		end
		self:nextPhase("turn", now, C.seconds)
	end

	function Engine:ability(p, action)
		local id = action.id
		local card = if type(id) == "string" then C.byId[id] else nil
		if not card or not p.owned[id] or card.kind == "passive" or p.acted or p.used[id] then
			return "지금 사용할 수 없는 능력이에요."
		end
		local a, b = p.owned, p.combo
		local q
		if card.kind == "target" or card.kind == "curse" then
			if not int(action.target, #self.players) or action.target == p.seat then
				return "상대 한 명을 선택해 주세요."
			end
			q = self.players[action.target]
		end
		if id == "curse" and not int(action.color, 4) then
			return "색을 선택해 주세요."
		end
		if
			id == "alchemy"
			and (
				not int(action.tile, 106)
				or not table.find(p.hand, action.tile)
				or not int(action.color, 4)
				or not int(action.number, 13)
			)
		then
			return "손패 1장과 새 색, 숫자를 지정해 주세요."
		end
		if id == "clone" then
			local count = 0
			for _, tile in ipairs(p.hand) do
				if self.tiles[tile].n == 0 then
					count += 1
				end
			end
			if count == 0 or count == #p.hand then
				return "조커와 일반 타일이 모두 필요해요."
			end
		end
		p.acted = true
		p.used[id] = true
		self:log(p.seat .. "번 · " .. card.name)
		if id == "bomb" then
			local n = 2 + one(a.echo) + one(b.twin)
			self:attack(p, q, n)
			if b.carpet then
				self:area(p, if b.war then n else 1, q)
			end
		elseif id == "curse" then
			self:attack(p, q, 0, "curse", action.color)
		elseif id == "virus" then
			self:attack(p, q, 2 + 2 * one(b.plague), "virus")
		elseif id == "nuke" then
			self:area(p, 3 + one(a.echo) + 2 * one(b.nova))
		elseif id == "clean" then
			p.curse, p.virus = nil, nil
			p.shield += 1
			if b.frost then
				self:area(p, 1)
			end
		elseif id == "clone" then
			self:wild(p, 1 + one(b.factory))
		elseif id == "alchemy" then
			self.tiles[action.tile] = { n = action.number, c = action.color }
		elseif id == "wheel" then
			local seat = if b.dealers
				then (p.seat - 1 + self.rand(#self.players - 1)) % #self.players + 1
				else self.rand(#self.players)
			self:attack(p, self.players[seat], 4)
		elseif id == "dice" or id == "double" then
			local roll = self.rand(6)
			local success = roll >= 4 - one(id == "dice" and b.lucky)
			if success then
				local n = if id == "dice" then 1 + one(roll == 6) else 3 + 2 * one(b.sky)
				self:shed(p, n + one(a.luck) + p.luck)
				p.luck = 0
			else
				if id == "double" then
					self:draw(p, 2 - one(b.trial))
				end
				if a.insurance then
					p.gold += 3
				end
				if b.safety and id == "dice" then
					p.shield += 1
				end
				if b.casino then
					p.luck += 1
				end
			end
			self:log("주사위 " .. roll .. (if success then " · 성공" else " · 실패"))
		end
		if p.upgraded[id] then
			p.gold += 2
		end
		return nil
	end

	local function once(p, key, condition)
		if condition and not p.fired[key] then
			p.fired[key] = true
			return true
		end
		return false
	end
	function Engine:apply(p, result)
		local a, b, e = p.owned, p.combo, result.events
		self.board = result.board
		p.hand = result.hand
		self:log(p.seat .. "번 · " .. result.played .. "장 제출")
		if a.chain and e.quad then
			self:attack(p, self:leader(p), (2 + one(b.fuse)) * result.quads + 2 * result.pures)
		end
		if a.purity and e.pure then
			self:shed(p, result.pures)
		end
		if b.duel and e.pure then
			p.gold += 4 * result.pures
		end
		if b.diamond and e.pure then
			self:area(p, 2 * result.pures)
		end
		if once(p, "power", a.power and e.wild) then
			self:shed(p, 1)
		end
		if a.forge and e.long then
			self:wild(p, result.longs)
		end
		if b.lab then
			p.gold += 2 * result.longs
		end
		if b.creator then
			self:shed(p, 1)
		end
		if once(p, "time", a.time and result.played >= 4 - one(b.jump)) then
			p.bonus += 1
		end
		if once(p, "extra", a.extra and e.pure) then
			p.bonus += 1
		end
		if once(p, "stride", b.stride and e.run) then
			p.bonus += 1
		end
		if once(p, "singularity", b.singularity) then
			p.bonus += 2
		end
		for _, id in ipairs(p.build) do
			local card = C.byId[id]
			if card.event and once(p, id, e[card.event]) then
				if card.reward == "gold" then
					p.gold += 3
				elseif card.reward == "ward" then
					p.shield += 1
				elseif card.reward == "strike" then
					self:attack(p, self:leader(p), 2)
				elseif card.reward == "wild" then
					self:wild(p, 1)
				elseif card.reward == "shed" then
					self:shed(p, 1)
				end
				self:log(p.seat .. "번 · " .. card.name)
			end
		end
	end

	local function rank(self)
		local order = {}
		for _, p in ipairs(self.players) do
			local sum = 0
			for _, id in ipairs(p.hand) do
				local n = self.tiles[id].n
				sum += if n == 0 then 30 else n
			end
			table.insert(
				order,
				{ seat = p.seat, left = #p.hand, sum = sum, priority = (p.seat - self.first) % #self.players }
			)
		end
		table.sort(order, function(a, b)
			if a.left ~= b.left then
				return a.left < b.left
			end
			if a.sum ~= b.sum then
				return a.sum < b.sum
			end
			return a.priority < b.priority
		end)
		return order
	end
	function Engine:settle(now)
		self.results = rank(self)
		local top, leaders = 0, 0
		for _, p in ipairs(self.players) do
			if p.startScore > top then
				top, leaders = p.startScore, 1
			elseif p.startScore == top then
				leaders += 1
			end
		end
		local best = 0
		for place, row in ipairs(self.results) do
			local p = self.players[row.seat]
			local a, b = p.owned, p.combo
			local win = place == 1
			local comeback = win and p.losses >= 2
			p.wins = if win then p.wins + 1 else 0
			p.losses = if win then 0 else p.losses + 1
			p.seconds = if place == 2 then p.seconds + 1 else 0
			local streak = math.clamp(math.max(p.wins, p.losses) - 1, 0, 2)
			local interest = math.min(
				math.floor(p.gold / (if a.interest then 7 else 10)),
				(if a.interest then 5 else 3) + 2 * one(b.mint)
			)
			if b.empire then
				interest *= 2
			end
			local gold = 3 + one(place <= 2) + streak + interest + 3 * one(win) + 2 * one(a.income)
			local points = if win then 3 elseif place == 2 then 1 else 0
			if win then
				gold += p.bank + 4 * one(b.bright)
				p.bank = 0
				if b.royal then
					gold += math.min(8, 2 * math.floor(p.gold / 10))
				end
				points += one(a.king and p.wins >= 2) + 2 * one(a.jackpot) + 3 * one(b.exodia)
				if a.throne and leaders == 1 and p.startScore < top and p.startScore + points > top then
					points += 1
				end
				if comeback and a.cash then
					gold += 8
					points += one(b.comeback)
				end
			else
				if a.vault then
					p.bank += 4 + 3 * one(b.stash)
				end
				if b.runner and place == 2 then
					gold += 2
				end
				points += one(p.seconds >= 2 and a.silver)
			end
			if a.jackpot then
				a.jackpot, p.upgraded.jackpot = nil, nil
				table.remove(p.build, table.find(p.build, "jackpot"))
				recalc(p)
			end
			-- A jackpot earned from the payout belongs to the following deal.
			if comeback and a.cash and not self:bonus(p, 3) then
				gold += 4
			end
			p.score += points
			p.gold += gold
			row.points, row.gold, row.interest = points, gold, interest
			if p.score >= C.target and p.score > best then
				self.winner, best = p.seat, p.score
			end
		end
		self.active = 0
		if self.winner > 0 then
			self:nextPhase("over", now, 18)
			return
		end
		for _, p in ipairs(self.players) do
			p.ready = false
			p.free = 2 * one(p.owned.free) + one(p.combo.broker)
			self:offers(p, false)
		end
		self:nextPhase("shop", now, C.shopSeconds)
	end
	function Engine:finish(now)
		local p = self.players[self.active]
		if #p.hand == 0 then
			self:settle(now)
			return
		end
		p.curse = nil
		if p.virus then
			local source = self.players[p.virus]
			local targets = {}
			for _, other in ipairs(self.players) do
				if other ~= p and other ~= source then
					table.insert(targets, other)
				end
			end
			if #targets > 0 then
				self:attack(source, targets[self.rand(#targets)], 1)
			end
			p.virus = nil
		end
		if self.dry >= #self.players or self.turn >= C.turnCap then
			self:settle(now)
			return
		end
		if p.bonus > 0 and self.consecutive < 3 then
			p.bonus -= 1
			if once(p, "reset", p.owned.reset) then
				p.used = {}
			end
			self:log(p.seat .. "번 · 추가 턴")
			self:startTurn(p.seat, now)
		else
			self:startTurn(p.seat % #self.players + 1, now)
		end
	end

	-- The server supplies seat, time and match identity. Invalid requests never refresh a clock.
	function Engine:command(seat, action, now)
		if not int(seat, #self.players) or type(action) ~= "table" then
			return "잘못된 요청이에요."
		end
		local p = self.players[seat]
		if action.rev ~= self.revision or action.ver ~= p.ver or now >= self.deadline then
			return "단계가 바뀌었어요."
		end
		if self.phase == "draft" or self.phase == "shop" then
			local err = self:market(p, action)
			if err then
				return err
			end
			for _, other in ipairs(self.players) do
				if not other.ready then
					return nil
				end
			end
			self:deal(now)
		elseif self.phase == "turn" and self.active == seat then
			if action.op == "play" then
				local result, err = Rules.validate(self.board, p.hand, self.tiles, action.board, p.owned, p.curse)
				if not result then
					return err
				end
				self:apply(p, result)
				self.dry = 0
			elseif action.op == "draw" then
				if action.pick ~= nil then
					if not int(action.pick, math.min(#self.pile, C.drawOptions)) then
						return "해당 타일을 뽑을 수 없어요."
					end
					local index = #self.pile + 1 - action.pick
					self.pile[index], self.pile[#self.pile] = self.pile[#self.pile], self.pile[index]
				end
				local n = self:draw(p, 1)
				self.dry = if n == 0 then self.dry + 1 else 0
				self:log(seat .. "번 · " .. (if n == 1 then "1장 뽑기" else "패스"))
			elseif action.op == "use" then
				local err = self:ability(p, action)
				if err then
					return err
				end
				p.ver += 1
				if #p.hand > 0 then
					return nil
				end
			else
				return "잘못된 행동이에요."
			end
			self:finish(now)
		else
			return "내 차례에만 가능해요."
		end
		return nil
	end
	-- A departure invalidates the old seat mapping. The server advances the session too.
	function Engine:leave(seat, now)
		assert(#self.players > 2 and self.phase ~= "over")
		local function nextIndex(i)
			if not i or i == 0 then
				return i
			end
			if i == seat then
				return if i > #self.players then 1 else i
			end
			return if i > seat then i - 1 else i
		end
		local wasActive = self.active == seat
		table.remove(self.players, seat)
		for i, p in ipairs(self.players) do
			p.seat = i
			p.virus = if p.virus == seat then nil else nextIndex(p.virus)
		end
		self.history = {}
		self:log("플레이어 퇴장 · " .. #self.players .. "인전으로 계속")
		self.first = nextIndex(self.first)
		self.revision += 1
		if self.phase == "turn" then
			self.dry = 0
			if wasActive then
				local nextSeat = nextIndex(self.active)
				self.active = 0
				self:startTurn(nextSeat, now)
			else
				self.active = nextIndex(self.active)
			end
		else
			for i = #self.results, 1, -1 do
				local r = self.results[i]
				if r.seat == seat then
					table.remove(self.results, i)
				else
					r.seat = nextIndex(r.seat)
				end
			end
			for _, p in ipairs(self.players) do
				if not p.ready then
					return
				end
			end
			self:deal(now)
		end
	end
	function Engine:tick(now)
		if now < self.deadline or self.phase == "over" then
			return false
		end
		if self.phase == "turn" then
			local p = self.players[self.active]
			local n = self:draw(p, 1)
			self.dry = if n == 0 then self.dry + 1 else 0
			self:log(self.active .. "번 · 시간 초과")
			self:finish(now)
		else
			for _, p in ipairs(self.players) do
				if self.phase == "draft" and not p.ready then
					give(p, p.offer[1])
				end
			end
			self:deal(now)
		end
		return true
	end

	-- One AI decision per call. Buying and casting use exactly the same checks as real players.
	function Engine:bot(seat, now)
		local p = self.players[seat]
		local function send(action)
			action.rev = self.revision
			action.ver = p.ver
			return self:command(seat, action, now)
		end
		if self.phase == "draft" and not p.ready then
			return send({ op = "buy", id = p.offer[self.rand(#p.offer)] })
		elseif self.phase == "shop" and not p.ready then
			for _, id in ipairs(p.offer) do
				if #p.build < C.limit and p.gold >= price(p, id) and id ~= "deal" then
					return send({ op = "buy", id = id })
				end
			end
			return send({ op = "ready" })
		elseif self.phase == "turn" and self.active == seat then
			if not p.acted then
				for _, id in ipairs(p.build) do
					local card = C.byId[id]
					if p.used[id] or card.kind == "passive" or id == "alchemy" then
						continue
					end
					if id == "clean" and not (p.curse or p.virus) then
						continue
					end
					local err = send({ op = "use", id = id, target = self:leader(p).seat, color = self.rand(4) })
					if not err then
						return nil
					end
				end
			end
			local board = Rules.hint(self.board, p.hand, self.tiles, p.owned, p.curse)
			if board then
				return send({ op = "play", board = board })
			end
			local pick, best = nil, -1
			for i = 1, math.min(C.drawOptions, #self.pile) do
				local candidate = self.pile[#self.pile + 1 - i]
				local sample = table.clone(p.hand)
				table.insert(sample, candidate)
				local layout = Rules.hint(self.board, sample, self.tiles, p.owned, nil)
				local score = 0
				if layout then
					local test = Rules.validate(self.board, sample, self.tiles, layout, p.owned, nil)
					score = if test then test.played * 10 else 0
				else
					local t = self.tiles[candidate]
					for _, other in ipairs(p.hand) do
						local q = self.tiles[other]
						if (q.c == t.c and math.abs(q.n - t.n) == 1) or (q.c ~= t.c and q.n == t.n) then
							score += 1
						end
					end
				end
				if score > best then
					best, pick = score, i
				end
			end
			return send({ op = "draw", pick = pick })
		end
		return "봇 차례가 아닙니다."
	end

	function Engine:view(seat)
		-- RemoteEvents serialize by value. Send tile records, never sparse ID maps, to clients.
		local s = {
			phase = self.phase,
			rev = self.revision,
			deadline = self.deadline,
			seat = seat,
			round = self.round,
			active = self.active,
			turn = self.turn,
			board = self.board,
			pile = #self.pile,
			players = {},
			visible = {},
			history = self.history,
			results = self.results,
			winner = self.winner,
		}
		local function reveal(ids)
			for _, id in ipairs(ids) do
				local tile = self.tiles[id]
				table.insert(s.visible, { id = id, n = tile.n, c = tile.c })
			end
		end
		for _, group in ipairs(self.board) do
			reveal(group)
		end
		for i, p in ipairs(self.players) do
			s.players[i] = {
				score = p.score,
				gold = p.gold,
				count = #p.hand,
				build = p.build,
				names = p.names,
				shield = p.shield,
				reflect = p.reflect,
				ready = p.ready,
				bank = p.bank,
				wins = p.wins,
				losses = p.losses,
				upgraded = p.upgraded,
			}
		end
		local me = self.players[seat]
		if me then
			s.hand = me.hand
			reveal(me.hand)
			s.options = {}
			if seat == self.active then
				for i = 1, math.min(C.drawOptions, #self.pile) do
					table.insert(s.options, self.pile[#self.pile + 1 - i])
				end
				reveal(s.options)
			end
			s.ver, s.used, s.acted, s.curse, s.virus = me.ver, me.used, me.acted, me.curse, me.virus
			s.offer = {}
			for _, id in ipairs(me.offer) do
				table.insert(s.offer, { id = id, cost = if self.phase == "draft" then 0 else price(me, id) })
			end
			s.reroll = reroll(me)
			s.free = me.free
		end
		return s
	end

	return Engine
end
