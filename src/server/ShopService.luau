-- RUMMY CHAOS v3.0 ShopService: opening 2-step draft, round draft, 10s shop, discounts, cap-10 replacement.
-- Zero Roblox globals.

local MatchState = require("./MatchState")

local ShopService = {}

local function rollTier(m, weights)
	local total = weights[1] + weights[2] + weights[3] + weights[4]
	local roll = MatchState.rand(m, total)
	local acc = 0
	for tier = 1, 4 do
		acc += weights[tier]
		if roll <= acc then
			return tier
		end
	end
	return 2
end

local function pickUnownedFromList(m, p, list, excludeSet)
	local pool = {}
	for _, id in ipairs(list) do
		if not p.owned[id] and not (excludeSet and excludeSet[id]) then
			table.insert(pool, id)
		end
	end
	if #pool == 0 then
		return nil
	end
	return pool[MatchState.rand(m, #pool)]
end

local function pickUnownedTier(m, p, tier, excludeSet, fallbackAny)
	local C = m.C
	local id = pickUnownedFromList(m, p, C.byTier[tier], excludeSet)
	if id then
		return id
	end
	if not fallbackAny then
		return nil
	end
	for _, t in ipairs({ 2, 1, 3, 4 }) do
		if t ~= tier then
			id = pickUnownedFromList(m, p, C.byTier[t], excludeSet)
			if id then return id end
		end
	end
	return nil
end

function ShopService.grantAugment(m, p, augId, replaceId)
	local C = m.C
	local def = C.byId[augId]
	if not def then
		return false, "알 수 없는 증강체예요."
	end
	if p.owned[augId] then
		return false, "이미 보유한 증강체예요."
	end
	if #p.build >= C.limit then
		if not replaceId or not p.owned[replaceId] then
			return false, "보유 상한(10개)이에요. 교체할 증강체를 선택하세요."
		end
		-- Replace without refund; NEVER clear matchCounts or roundUses!
		p.owned[replaceId] = nil
		for i, id in ipairs(p.build) do
			if id == replaceId then
				table.remove(p.build, i)
				break
			end
		end
	end
	table.insert(p.build, augId)
	p.owned[augId] = true

	-- Match-once instant rewards (never reset by replace/reacquire).
	local instantKey = "instant_" .. augId
	if not p.matchCounts[instantKey] then
		p.matchCounts[instantKey] = 1
		if augId == "A021" then
			MatchState.addGold(m, p, 5)
			MatchState.addEvent(m, "gold", { seat = p.seat, source = "A021", amount = 5, text = "용돈 +5G" })
		elseif augId == "A023" then
			MatchState.addGold(m, p, 8)
			MatchState.addEvent(m, "gold", { seat = p.seat, source = "A023", amount = 8, text = "부자의 시작 +8G" })
		elseif augId == "A030" then
			MatchState.addGold(m, p, 12)
			MatchState.addEvent(m, "gold", { seat = p.seat, source = "A030", amount = 12, text = "황금 왕좌 +12G" })
		elseif augId == "A036" then
			MatchState.addGold(m, p, 3)
			p.futureInvestRounds = 0
			MatchState.addEvent(m, "gold", { seat = p.seat, source = "A036", amount = 3, text = "미래 투자 +3G" })
		elseif augId == "A039" then
			p.lateBloomerRounds = 0
		end
	end

	MatchState.recomputeCombos(m, p)
	return true
end

local function starterCandidates(C, tier)
	local list = table.clone(C.starterByTier[tier] or {})
	if #list < 3 then
		-- §2 fallback: same tier non-economy augments first.
		local seen = {}
		for _, id in ipairs(list) do seen[id] = true end
		for _, id in ipairs(C.byTier[tier] or {}) do
			if not seen[id] and C.byId[id].category ~= "economy" then
				seen[id] = true
				table.insert(list, id)
			end
		end
		if #list < 3 then
			for _, id in ipairs(C.byTier[tier] or {}) do
				if not seen[id] then
					seen[id] = true
					table.insert(list, id)
				end
			end
		end
	end
	return list
end

function ShopService.startDraft1(m, now)
	local C = m.C
	local commonTier = rollTier(m, C.odds.draft1)
	local pool = starterCandidates(C, commonTier)
	m.phase = "draft1"
	m.deadline = now + C.draftSeconds
	m.draftTier = commonTier
	m.revision += 1
	for _, p in ipairs(m.players) do
		p.ready = false
		p.offer = {}
		local used = {}
		for _s = 1, 3 do
			local id = pickUnownedFromList(m, p, pool, used)
				or pickUnownedTier(m, p, commonTier, used, true)
			if id then
				used[id] = true
				table.insert(p.offer, { id = id, cost = 0, free = true, tier = C.byId[id].tier })
			end
		end
	end
	MatchState.logHistory(m, "첫 번째 무료 증강 선택 (" .. C.draftSeconds .. "초)")
end

local function findDraft2Partners(C, p, firstId, preferredTier)
	local exact, other = {}, {}
	local seen = {}
	for _, combo in ipairs(C.collabsFor(firstId)) do
		if combo.tier == 1 then -- C001-C020 normal combos only
			for _, reqId in ipairs(combo.requiredIds) do
				if reqId ~= firstId and not p.owned[reqId] and not seen[reqId] then
					local def = C.byId[reqId]
					if def and (def.tier == 2 or def.tier == 3) then
						seen[reqId] = true
						if def.tier == preferredTier then
							table.insert(exact, reqId)
						else
							table.insert(other, reqId)
						end
					end
				end
			end
		end
	end
	return exact, other
end

function ShopService.startDraft2(m, now)
	local C = m.C
	local commonTier = rollTier(m, C.odds.draft2)
	m.phase = "draft2"
	m.deadline = now + C.draftSeconds
	m.draftTier = commonTier
	m.revision += 1
	for _, p in ipairs(m.players) do
		p.ready = false
		p.offer = {}
		local used = {}
		local firstId = p.build[1]
		if firstId then
			local exact, other = findDraft2Partners(C, p, firstId, commonTier)
			local partner = if #exact > 0
				then exact[MatchState.rand(m, #exact)]
				elseif #other > 0 then other[MatchState.rand(m, #other)]
				else nil
			if partner then
				used[partner] = true
				table.insert(p.offer, { id = partner, cost = 0, free = true, tier = C.byId[partner].tier, collabHint = true })
			end
		end
		while #p.offer < 3 do
			local id = pickUnownedTier(m, p, commonTier, used, true)
			if not id then break end
			used[id] = true
			table.insert(p.offer, { id = id, cost = 0, free = true, tier = C.byId[id].tier })
		end
	end
	MatchState.logHistory(m, "두 번째 무료 증강 선택 (콜라보 보장)")
end

function ShopService.startRoundDraft(m, now)
	local C = m.C
	local commonTier = rollTier(m, C.odds.roundDraft)
	m.phase = "round_draft"
	m.deadline = now + C.draftSeconds
	m.draftTier = commonTier
	m.revision += 1
	for _, p in ipairs(m.players) do
		p.ready = false
		p.offer = {}
		local used = {}
		for _s = 1, 3 do
			local id = pickUnownedTier(m, p, commonTier, used, true)
			if not id then break end
			used[id] = true
			table.insert(p.offer, { id = id, cost = 0, free = true, tier = C.byId[id].tier })
		end
	end
	MatchState.logHistory(m, "판 종료 무료 증강 선택 (" .. C.draftSeconds .. "초)")
end

function ShopService.quotePrice(m, p, augDef)
	local C = m.C
	local base = C.prices[augDef.tier]
	-- Explicit free-purchase voucher only yields 0G (A037 행운의 거지).
	if augDef.tier == 1 and MatchState.hasAugment(p, "A037")
		and p.shopEntryGold <= 5 and not p.usedBeggarFree
	then
		return 0, "beggar"
	end
	local discount = 0
	local flags = {}
	if p.shopBoughtCount == 0 then
		if MatchState.hasAugment(p, "A022") then
			discount += 2
			flags.first = true
		end
		if MatchState.hasCollab(p, "C008") then
			discount += 1
			flags.first = true
		end
		if MatchState.hasAugment(p, "A030") then
			discount += 4
			flags.first = true
		end
		if MatchState.hasCollab(p, "C039") then
			discount += 2
			flags.first = true
		end
	end
	if augDef.tier == 3 and MatchState.hasAugment(p, "A027") and not p.usedBlackMarketDiscount then
		discount += 2
		flags.blackMarket = true
	end
	local final = if discount > 0 then math.max(1, base - discount) else base
	return final, if flags.blackMarket then "bm" elseif flags.first then "first" else nil
end

local function rollShopSlots(m, p)
	local C = m.C
	local odds = if MatchState.hasAugment(p, "A027") then C.odds.blackMarket else C.odds.shop
	local used = {}
	local slots = {}
	for slot = 1, 3 do
		local tier
		if slot == 1 and MatchState.hasCollab(p, "C039") then
			local pxRoll = MatchState.rand(m, odds[3] + odds[4])
			tier = if pxRoll <= odds[3] then 3 else 4
		else
			tier = rollTier(m, odds)
		end
		local id = pickUnownedTier(m, p, tier, used, true)
		if id then
			used[id] = true
			slots[slot] = { id = id, tier = C.byId[id].tier }
		else
			slots[slot] = false
		end
	end
	p.offer = slots
end

local function enqueueFreeAugment(m, p, tier, source)
	local id = pickUnownedTier(m, p, tier, nil, true)
	if not id then
		return
	end
	if #p.build < m.C.limit then
		ShopService.grantAugment(m, p, id)
		MatchState.addEvent(m, "free", { seat = p.seat, source = source, id = id, text = m.C.byId[id].name .. " 무료 획득" })
	else
		table.insert(p.pendingFreeOffers, { id = id, tier = tier, source = source })
	end
end

function ShopService.startShop(m, now)
	local C = m.C
	m.phase = "shop"
	m.deadline = now + C.shopSeconds
	m.revision += 1
	for _, p in ipairs(m.players) do
		p.ready = false
		p.shopEntryGold = p.gold
		p.shopBoughtCount = 0
		p.usedBeggarFree = false
		p.usedBlackMarketDiscount = false
		p.freeRerolls = (if MatchState.hasAugment(p, "A025") then 1 else 0)
			+ (if MatchState.hasCollab(p, "C023") then 1 else 0)
		p.pendingFreeOffers = {}
		while p.pendingFreePrism > 0 do
			p.pendingFreePrism -= 1
			enqueueFreeAugment(m, p, 3, "free_prism")
		end
		while p.pendingFreeSilver > 0 do
			p.pendingFreeSilver -= 1
			enqueueFreeAugment(m, p, 1, "free_silver")
		end
		rollShopSlots(m, p)
	end
	MatchState.logHistory(m, "상점 오픈 (" .. C.shopSeconds .. "초)")
end

local function recordSpend(m, p, spent)
	if spent <= 0 then
		return
	end
	p.spentGoldTotal += spent
	-- A029 쇼핑 중독: every 16G spent -> free Silver, max 2/match.
	if MatchState.hasAugment(p, "A029") then
		local used = p.matchCounts.A029_grants or 0
		local earned = math.min(2, math.floor(p.spentGoldTotal / 16))
		while used < earned do
			used += 1
			p.matchCounts.A029_grants = used
			enqueueFreeAugment(m, p, 1, "A029")
		end
	end
end

function ShopService.buy(m, p, slotIndex, replaceId)
	local slot = p.offer[slotIndex]
	if not slot or slot == false then
		return "이미 구매했거나 없는 슬롯이에요."
	end
	local def = m.C.byId[slot.id]
	if not def then
		return "잘못된 증강체예요."
	end
	if p.owned[slot.id] then
		return "이미 보유한 증강체예요."
	end
	local cost, tag = ShopService.quotePrice(m, p, def)
	if p.gold < cost then
		return "골드가 부족해요."
	end
	if #p.build >= m.C.limit and (not replaceId or not p.owned[replaceId]) then
		return "보유 상한(10개)이에요. 교체할 증강체를 선택하세요."
	end
	local ok, err = ShopService.grantAugment(m, p, slot.id, replaceId)
	if not ok then
		return err
	end
	p.gold -= cost
	p.offer[slotIndex] = false -- purchased slot stays empty
	if tag == "beggar" then
		p.usedBeggarFree = true
	else
		p.shopBoughtCount += 1
		if def.tier == 3 and MatchState.hasAugment(p, "A027") and not p.usedBlackMarketDiscount then
			p.usedBlackMarketDiscount = true
		end
	end
	p.stats.shopBuys += 1
	recordSpend(m, p, cost)
	MatchState.logHistory(m, string.format("%d번 상점 구매: %s (%dG)", p.seat, def.name, cost))
	return nil
end

function ShopService.reroll(m, p)
	local cost = 0
	if p.freeRerolls > 0 then
		p.freeRerolls -= 1
	else
		cost = m.C.rerollCost
		if p.gold < cost then
			return "리롤 골드(2G)가 부족해요."
		end
		p.gold -= cost
		recordSpend(m, p, cost)
	end
	p.stats.shopRerolls += 1
	rollShopSlots(m, p)
	return nil
end

function ShopService.pickDraft(m, p, slotIndex, replaceId)
	if p.ready then
		return "이미 선택했어요."
	end
	local slot = p.offer[slotIndex]
	if not slot then
		return "잘못된 후보예요."
	end
	local ok, err = ShopService.grantAugment(m, p, slot.id, replaceId)
	if not ok then
		return err
	end
	p.ready = true
	return nil
end

function ShopService.skipDraft(m, p)
	if p.ready then
		return "이미 선택했어요."
	end
	if m.phase ~= "round_draft" then
		return "초반 선택은 건너뛸 수 없어요."
	end
	p.ready = true
	return nil
end

function ShopService.claimFreeOffer(m, p, accept, replaceId)
	local offer = p.pendingFreeOffers[1]
	if not offer then
		return "대기 중인 무료 증강이 없어요."
	end
	if accept then
		local ok, err = ShopService.grantAugment(m, p, offer.id, replaceId)
		if not ok then
			return err
		end
	end
	table.remove(p.pendingFreeOffers, 1)
	return nil
end

function ShopService.resolveDraftTimeout(m)
	for _, p in ipairs(m.players) do
		if not p.ready then
			if #p.build >= m.C.limit and m.phase == "round_draft" then
				p.ready = true
			elseif p.offer[1] then
				ShopService.grantAugment(m, p, p.offer[1].id)
				p.ready = true
			else
				p.ready = true
			end
		end
	end
end

function ShopService.allReady(m)
	for _, p in ipairs(m.players) do
		if not p.ready then
			return false
		end
	end
	return true
end

return ShopService
