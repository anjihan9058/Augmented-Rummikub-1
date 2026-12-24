-- Prices and chances are playtest defaults. No paid currency or persistent inventory.
local C = {
	seats = 4,
	opening = 12,
	target = 9,
	seconds = 18,
	draftSeconds = 18,
	shopSeconds = 24,
	turnCap = 80,
	drawOptions = 5,
	prices = { 4, 7, 11, 16 },
	limit = 8,
	tiers = { "실버", "골드", "프리즘", "초월" },
	colors = { "적", "청", "녹", "황" },
	items = {},
	byId = {},
	combos = {},
	byTier = { {}, {}, {}, {} },
}

local function add(id, tier, name, description, kind)
	local card = { id = id, tier = tier, name = name, desc = description, kind = kind or "passive" }
	assert(not C.byId[id], id)
	C.byId[id] = card
	table.insert(C.items, card)
	table.insert(C.byTier[tier], id)
	return card
end

-- Activated cards cost the action for this turn. Each can be used once per deal.
add("bomb", 1, "폭탄 배송", "지정한 상대에게 타일 2장 추가", "target")
add("echo", 2, "메아리", "폭탄 배송과 핵폭탄의 타격량 +1")
add("chain", 2, "연쇄 폭발", "같은 수 4장을 완성하면 선두 상대 +2장. 순수 조합은 +4장")
add("end", 4, "종말", "판 시작 시 상대 전원 +2장")
add("curse", 2, "저주", "상대가 다음 턴에 지정한 색의 손패를 내지 못함", "curse")
add(
	"virus",
	3,
	"바이러스",
	"상대 +2장. 다음 턴 종료 시 다른 상대 한 명에게 +1장 전염",
	"target"
)
add("nuke", 4, "핵폭탄", "상대 전원 +3장", "active")
add("shield", 1, "보호막", "매 판 첫 공격을 한 번 방어")
add("mirror", 2, "반사", "매 판 공격 한 번을 무효화하고 공격자에게 +2장")
add("revenge", 2, "복수", "직접 공격을 맞을 때마다 2G와 보호막 1개 획득")
add("clean", 1, "정화", "내 저주와 바이러스를 제거하고 보호막 1개 획득", "active")
add("prism", 2, "반사 강화", "반사 시 상대에게 +2장 추가. 판 시작 시 보호막 +1")
add("joker", 2, "조커 생성", "매 판 시작 시 내 타일 1장을 조커로 교체")
add("clone", 2, "조커 복제", "손에 조커가 있으면 일반 타일 1장을 조커로 교체", "active")
add("power", 3, "조커 강화", "매 판 처음 조커로 조합을 완성하면 손패 1장 제거")
add("alchemy", 2, "연금술", "손패 1장의 색과 숫자를 원하는 값으로 변경", "alchemy")
add("rainbow", 3, "색맹", "서로 다른 색도 연속 숫자로 연결 가능")
add("step", 2, "평행세계", "같은 색으로 2씩 증가하는 연속 조합 허용")
add("time", 3, "시간 조작", "매 판 처음 4장 이상 내려놓으면 추가 턴")
add("extra", 2, "추가 턴", "매 판 첫 순수 4종 세트 완성 시 추가 턴")
add("reset", 3, "능력 재발동", "첫 추가 턴에 사용한 능력을 다시 사용 가능")
add("dice", 1, "신의 주사위", "주사위 4 이상이면 손패 1장 제거. 6이면 2장", "active")
add("double", 2, "더블 오어 낫싱", "절반 확률로 손패 3장 제거. 실패 시 2장 추가", "active")
add("wheel", 3, "러시안 룰렛", "나를 포함한 무작위 한 명에게 4장 추가", "active")
add("jackpot", 3, "일확천금", "획득 직후 한 판에서 우승하면 승점 +2. 이후 소멸")
add("luck", 2, "도박 보상 증가", "주사위나 더블 성공 시 손패 1장 더 제거")
add("insurance", 1, "실패 보상", "주사위나 더블 실패 시 3G 획득")
add("interest", 1, "복리의 마법", "정산 시 이자 발생 단위가 10G에서 7G로 감소. 한도 5G")
add("ticket", 1, "황금 티켓", "상점 새로고침 비용 2G에서 1G로 할인")
add("market", 2, "암시장", "새 상품이 프리즘 또는 초월일 확률 증가")
add("vault", 2, "지하 금고", "우승을 놓칠 때마다 4G 적립. 우승 시 전액 수령")
add("free", 2, "무료 리롤", "상점마다 첫 두 번 무료 새로고침")
add("income", 1, "골드 획득 강화", "정산마다 +2G")
add("cash", 3, "캐시아웃", "2연패 이상 뒤 우승 시 8G와 프리즘 증강체 획득")
add("king", 3, "연승의 제왕", "2연승부터 우승할 때마다 승점 +1")
add("silver", 2, "콩의 가호", "2위를 연속으로 기록하면 두 번째부터 승점 +1")
add("throne", 3, "왕좌 찬탈", "판 시작 당시 단독 선두를 추월해 우승하면 승점 +1")
add(
	"deal",
	4,
	"악마의 계약",
	"구매 시 승점 2점을 지불하고 초월 능력 획득. 매 판 손패 2장 제거"
)
add(
	"forge",
	3,
	"조커 공방",
	"5장 이상 연속 조합을 새로 완성할 때마다 손패 1장을 조커로 교체"
)
add("purity", 2, "순수의 힘", "조커 없이 손패만으로 4종 세트를 완성하면 손패 1장 제거")
assert(#C.items == 40)

-- 22 distinct events × 5 effects. One award per card per deal, including rearrangements.
C.events = {
	{ "triple", "삼각", "같은 수 3장 완성" },
	{ "quad", "사중", "같은 수 4장 완성" },
	{ "pure", "원석", "순수 4종 세트 완성" },
	{ "run", "질주", "연속 조합 완성" },
	{ "long", "장거리", "5장 이상 연속 조합 완성" },
	{ "pair", "쌍둥이", "한 턴에 2개 이상 조합 기여" },
	{ "fresh", "개척", "손패만으로 새 조합 완성" },
	{ "extend", "연결", "기존 조합에 손패 추가" },
	{ "wild", "광대", "조커가 있는 조합에 기여" },
	{ "six", "육각", "한 턴에 6장 이상 제출" },
	{ "red", "홍옥", "빨간 손패 2장 이상 제출" },
	{ "blue", "사파이어", "파란 손패 2장 이상 제출" },
	{ "green", "비취", "초록 손패 2장 이상 제출" },
	{ "amber", "호박", "노란 손패 2장 이상 제출" },
	{ "high", "고지", "10 이상 손패 2장 이상 제출" },
	{ "low", "새싹", "4 이하 손패 2장 이상 제출" },
	{ "even", "짝수", "짝수 손패 3장 이상 제출" },
	{ "odd", "홀수", "홀수 손패 3장 이상 제출" },
	{ "edge", "양끝", "1 또는 13 제출" },
	{ "heavy", "거인", "제출한 일반 손패 합계 30 이상" },
	{ "last", "결전", "제출 후 손패 1~3장 남음" },
	{ "mixed", "무지개", "서로 다른 세 색 이상 제출" },
}
C.rewards = {
	{ "gold", "배당", 1, "3G 획득" },
	{ "ward", "수호", 1, "보호막 +1" },
	{ "strike", "기습", 2, "선두 상대 +2장" },
	{ "wild", "연성", 2, "일반 손패 1장을 조커로 교체" },
	{ "shed", "해방", 3, "손패 1장 제거" },
}
for _, event in ipairs(C.events) do
	for _, reward in ipairs(C.rewards) do
		local card = add(
			event[1] .. "_" .. reward[1],
			reward[3],
			event[2] .. " " .. reward[2],
			"판당 1회 · " .. event[3] .. " 시 " .. reward[4]
		)
		card.event, card.reward = event[1], reward[1]
	end
end

local function combo(id, name, keys, description)
	local index = #C.combos + 1
	local recipe = {
		id = id,
		name = name,
		needs = string.split(keys, " "),
		desc = description,
		tier = if index <= 20 then 1 elseif index <= 35 then 2 else 3,
	}
	for _, key in ipairs(recipe.needs) do
		assert(C.byId[key], key)
	end
	table.insert(C.combos, recipe)
end

combo("twin", "이중 폭격", "bomb echo", "폭탄 배송으로 대상에게 1장 추가")
combo("spikes", "가시 갑옷", "shield mirror", "보호막으로 막을 때도 공격자 +1장")
combo("mint", "황금 알", "income interest", "정산 이자 한도 +2G")
combo("broker", "단골 고객", "market ticket", "새로고침 1회 추가 무료")
combo("stash", "비상금", "income vault", "금고 적립액 +3G")
combo("safety", "안전 베팅", "dice insurance", "주사위 실패 시 보호막 +1")
combo("lucky", "승부사", "dice luck", "주사위 3도 성공")
combo("factory", "복제 공장", "joker clone", "조커 복제 시 1장 추가 교체")
combo("paint", "물감 상자", "rainbow alchemy", "판 시작 시 조커 1장 교체")
combo("jump", "도약", "step time", "시간 조작 발동 기준 3장")
combo("wall", "성벽", "shield clean", "보호막을 1개 더 갖고 시작")
combo("plague", "역병", "curse virus", "바이러스 첫 타격 +2장")
combo("fuse", "도화선", "bomb chain", "연쇄 폭발 타격 +1장")
combo("bright", "영광", "king throne", "우승할 때마다 +4G")
combo("runner", "은빛 저축", "silver vault", "2위마다 +2G")
combo("trial", "재도전", "double insurance", "더블 실패 시 한 장만 받음")
combo("lab", "연구소", "forge alchemy", "5장 이상 연속 조합 보상 +2G")
combo("duel", "결투", "purity extra", "순수 4종 세트 달성 시 +4G")
combo("armor", "철갑", "revenge prism", "반사 횟수 +1")
combo("dealers", "딜러의 손", "wheel dice", "룰렛에서 자신을 제외")
combo("carpet", "융단 폭격", "bomb echo chain", "폭탄 배송이 대상 외 상대에게도 +1장")
combo("army", "조커 군단", "joker clone power", "시작할 때 조커 2장 추가 교체")
combo("empire", "황금 제국", "interest free income", "이자를 2배로 획득")
combo("casino", "카지노의 신", "dice luck insurance", "도박 실패 1회마다 다음 성공 시 제거량 +1")
combo("absolute", "절대 반사", "shield mirror prism", "반사 횟수 +2. 반사 시 상대 +1장 추가")
combo("comeback", "인생 역전", "vault income cash", "2연패 후 우승할 때 승점 +1")
combo("frost", "격리 구역", "virus curse clean", "정화 사용 시 전원에게 1장 공격")
combo("nova", "초신성", "nuke echo chain", "핵폭탄 위력 +2장")
combo("stride", "초고속", "step time extra", "판당 첫 연속 조합으로 추가 턴 예약")
combo("karma", "인과응보", "shield mirror revenge", "직접 공격을 받으면 즉시 2G 추가")
combo("royal", "황실 금고", "throne king interest", "우승 시 보유 골드 10G당 2G 추가, 최대 8G")
combo("sky", "천운", "double wheel luck", "더블 성공 시 2장 추가 제거")
combo("diamond", "다이아몬드", "pure_gold purity chain", "순수 4종 세트로 상대 전원 +2장")
combo("shopper", "VIP", "market free ticket", "상점에서 모든 구매 2G 할인")
combo("rally", "재기", "silver cash insurance", "우승 실패 시 보호막을 다음 판 2개 추가")
combo("war", "핵전쟁", "bomb echo chain end", "폭탄 배송 시 대상 외 상대도 본 대상과 같은 피해")
combo(
	"infinite",
	"무한 복제",
	"joker clone power forge",
	"매 턴 시작 시 손패 최대 1장을 조커로 교체"
)
combo(
	"creator",
	"창조신",
	"rainbow alchemy step forge",
	"한 장만 제출해도 매번 손패 한 장 추가 제거"
)
combo(
	"singularity",
	"시간의 특이점",
	"extra reset time",
	"판마다 추가 턴 2회 더 획득. 연속 행동은 최대 3턴"
)
combo("exodia", "엑조디아", "deal end nuke jackpot", "정산 시 우승하면 승점 +3")
assert(#C.items == 150 and #C.combos == 40)

function C.comboList(owned)
	local enabled, list = {}, {}
	for _, comboDef in ipairs(C.combos) do
		local ok = true
		for _, id in ipairs(comboDef.needs) do
			if not owned[id] then
				ok = false
				break
			end
		end
		if ok then
			enabled[comboDef.id] = true
			table.insert(list, comboDef.name)
		end
	end
	return enabled, list
end
return C
