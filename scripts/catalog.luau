local C = require("../src/shared/Catalog")
local P = print

P("# RUMMY CHAOS v3.0 증강체와 콜라보\n")
P("> 본 문서는 `scripts/catalog.luau`로 `src/shared/AugmentRegistry.luau` 및 `src/shared/CollabRegistry.luau`에서 자동 생성된다.\n")
P(string.format("- 증강체: **%d종** (`A001`–`A%03d`)\n- 콜라보: **%d종** (`C001`–`C%03d`)\n- 승점: 오직 판 1위(+1점)로만 획득, 선착순 %d승 (테스트 모드 %d승)\n- 이자·연승·승점 조작·타일 삭제 승리 능력 없음\n", #C.items, #C.items, #C.combos, #C.combos, C.target, C.testTarget))

P(string.format("\n## 증강체 %d종\n", #C.items))
for _, cat in ipairs(C.categoryOrder) do
	P(string.format("\n### %s\n", C.categories[cat]))
	P("| ID | 등급 | 이름 | 발동 | 유형 | 제한 | 효과 |")
	P("| --- | --- | --- | --- | --- | --- | --- |")
	for _, item in ipairs(C.items) do
		if item.category == cat then
			local lim = if item.limit.scope == "none"
				then "상시"
				else (({ turn = "턴", base_turn = "기본턴", round = "판", cycle = "라운드", match = "매치" })[item.limit.scope] or item.limit.scope) .. " " .. tostring(item.limit.max or 1) .. "회"
			P(string.format(
				"| %s | %s | %s | %s | %s | %s | %s |",
				item.id,
				C.tierCodes[item.tier],
				item.name,
				item.condition,
				if item.kind == "passive" then "자동" else "수동",
				lim,
				item.desc
			))
		end
	end
end

P(string.format("\n## 콜라보 %d종\n", #C.combos))
for tier = 1, 3 do
	P(string.format("\n### %s 콜라보\n", C.comboTierNames[tier]))
	P("| ID | 이름 | 필요 증강체 | 대체 대상 | 효과 |")
	P("| --- | --- | --- | --- | --- |")
	for _, combo in ipairs(C.combos) do
		if combo.tier == tier then
			local reqNames = {}
			for _, rid in ipairs(combo.requiredIds) do
				table.insert(reqNames, rid .. " " .. C.byId[rid].name)
			end
			local ov = if #combo.overrideIds > 0 then table.concat(combo.overrideIds, ", ") else "-"
			P(string.format(
				"| %s | %s | %s | %s | %s |",
				combo.id,
				combo.name,
				table.concat(reqNames, " + "),
				ov,
				combo.desc
			))
		end
	end
end
