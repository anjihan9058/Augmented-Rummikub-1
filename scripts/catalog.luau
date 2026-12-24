local C = require("../src/shared/Catalog")
local P = print
P("# RUMMY CHAOS 증강체와 콜라보\n")
P(
	"첫 40종은 개별 능력이다. 나머지 110종은 22개 조건마다 골드, 방어, 공격, 조커 교체, 손패 제거를 하나씩 붙인 시험용 카드다. 숫자와 확률은 플레이테스트에 따라 조정한다.\n"
)
P("## 콜라보 40종\n")
P(
	"조건을 모두 갖추면 자동으로 적용된다. 하위 콜라보도 유지된다. 핵전쟁은 융단 폭격의 주변 피해량을 주 대상과 동일하게 바꾼다.\n"
)
P("| 번호 | 단계 | 이름 | 필요 증강체 | 효과 |")
P("| --- | --- | --- | --- | --- |")
for i, item in ipairs(C.combos) do
	local args = {}
	for _, k in ipairs(item.needs) do
		table.insert(args, C.byId[k].name)
	end
	P(
		string.format(
			"| %d | %s | %s | %s | %s |",
			i,
			({ "일반", "특수", "초월" })[item.tier],
			item.name,
			table.concat(args, " + "),
			item.desc
		)
	)
end
for i, item in ipairs(C.items) do
	if i == 1 or i == 41 then
		P(
			if i == 1
				then "\n## 개별 증강체 40종\n"
				else "\n## 조건과 보상을 조합한 시험용 증강체 110종\n"
		)
		P("| 번호 | 이름 | 등급 | 가격 | 발동 | 효과 |")
		P("| --- | --- | --- | --- | --- | --- |")
	end
	P(
		string.format(
			"| %d | %s | %s | %dG | %s | %s |",
			i,
			item.name,
			C.tiers[item.tier],
			C.prices[item.tier],
			if item.kind == "passive" then "자동" else "버튼",
			item.desc
		)
	)
end
