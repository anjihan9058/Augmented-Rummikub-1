-- RUMMY CHAOS v3.0: 40 collabs (C001-C040).
-- Pure ID-based matching; temporary augments (e.g. A068) MUST NOT be passed in `owned`.

local CollabRegistry = {}

local function cdef(id, priority, tier, name, requiredIds, overrideIds, desc)
	return {
		id = id,
		priority = priority,
		tier = tier,
		name = name,
		requiredIds = requiredIds,
		needs = requiredIds, -- alias for UI/helper ergonomics
		overrideIds = overrideIds or {},
		desc = desc,
	}
end

local combos = {
	-- 일반 20종 (C001-C020)
	cdef("C001", 1, 1, "이중 폭격", { "A003", "A096" }, {}, "메아리가 폭탄 배송에 발동하면 추가 공격 +1(기존 메아리 추가 공격 대체)"),
	cdef("C002", 2, 1, "추적 미사일", { "A005", "A002" }, {}, "선두 저격 +2"),
	cdef("C003", 3, 1, "폭탄 생산라인", { "A006", "A004" }, {}, "공장 기준 8개"),
	cdef("C004", 4, 1, "광대 형제", { "A013", "A015" }, {}, "시작 조커 +1"),
	cdef("C005", 5, 1, "조커 연금술", { "A014", "A073" }, {}, "연금술 +1회"),
	cdef("C006", 6, 1, "황금 광대", { "A011", "A026" }, {}, "조각 발동 3G"),
	cdef("C007", 7, 1, "복리 투자", { "A024", "A028" }, {}, "장인 보너스 판 상한 +4G"),
	cdef("C008", 8, 1, "할인마트", { "A022", "A025" }, {}, "매 상점 첫 구매 추가 1G 할인"),
	cdef("C009", 9, 1, "황금 폭탄", { "A003", "A023" }, {}, "공격 성공 1G, 턴 1회"),
	cdef("C010", 10, 1, "연패 보험", { "A031", "A033" }, {}, "금고 지급액 +2G"),
	cdef("C011", 11, 1, "복수의 시간", { "A044", "A053" }, {}, "공격받은 뒤 질주 시 1개 조커화"),
	cdef("C012", 12, 1, "철벽 요새", { "A041", "A042" }, {}, "보호막 +1회"),
	cdef("C013", 13, 1, "역반격", { "A043", "A046" }, {}, "반사 +1타일"),
	cdef("C014", 14, 1, "초고속 질주", { "A053", "A054" }, {}, "질주 사용 횟수 +1"),
	cdef("C015", 15, 1, "행운 조작", { "A063", "A066" }, {}, "주사위 1이 나오면 1회 재굴림(새 결과 강제)"),
	cdef("C016", 16, 1, "황금 주사위", { "A063", "A061" }, {}, "주사위 4~6이면 2G"),
	cdef("C017", 17, 1, "색상 마법", { "A076", "A083" }, {}, "색상 통일 +1회"),
	cdef("C018", 18, 1, "숫자 마법", { "A072", "A084" }, {}, "숫자 조정 ±2"),
	cdef("C019", 19, 1, "은빛 왕좌", { "A091", "A094" }, {}, "장거리 미사일 발동 시 2G"),
	cdef("C020", 20, 1, "콤보 폭발", { "A092", "A004" }, {}, "순수 4색 공격 +1"),

	-- 특수 15종 (C021-C035)
	cdef("C021", 21, 2, "융단 폭격", { "A003", "A096", "A004" }, { "A003", "A096" }, "판 첫 폭탄 배송 공격을 모든 상대 +2로 대체; 이 사건에 메아리 미발동"),
	cdef("C022", 22, 2, "조커 군단", { "A013", "A015", "A017" }, { "C004" }, "판 시작 조커 변환 +1(광대 형제와 중첩 금지)"),
	cdef("C023", 23, 2, "황금 제국", { "A024", "A025", "A028" }, {}, "황금 손길 턴 상한 +2G, 무료 리롤 +1회"),
	cdef("C024", 24, 2, "인생 역전", { "A033", "A035", "A038" }, {}, "금고 4단계 개방 시 다음 상점 무료 프리즘 1개, 매치 1회"),
	cdef("C025", 25, 2, "절대 반사", { "A043", "A042", "A046" }, {}, "판 반사 +1회"),
	cdef("C026", 26, 2, "시간 폭주", { "A053", "A054", "A059" }, {}, "첫 추가 턴에서 3개 이상 배치 시 일반 손패 1개 조커화, 판 1회"),
	cdef("C027", 27, 2, "카지노의 신", { "A063", "A066", "A064" }, {}, "판 첫 더블 오어 낫싱 실패를 1회 재판정"),
	cdef("C028", 28, 2, "무한 복제", { "A015", "A019", "A096" }, {}, "복제 거울 사용 횟수 +1"),
	cdef("C029", 29, 2, "대마법사", { "A073", "A078", "A079" }, {}, "창조의 손 사용 횟수 +1"),
	cdef("C030", 30, 2, "규칙 파괴자", { "A083", "A084", "A082" }, {}, "색 무관, 간격 2, 13→1 순환을 결합한 길이 3~5 특수 조합 허용, 턴 1개"),
	cdef("C031", 31, 2, "폭발하는 금고", { "A033", "A003", "A026" }, {}, "금고 4단계 개방 시 모든 상대 +3, 판 1회"),
	cdef("C032", 32, 2, "무패의 황제", { "A093", "A053", "A097" }, {}, "질주 발동 시 일반 손패 1개 조커화, 판 1회"),
	cdef("C033", 33, 2, "영원한 2인자", { "A091", "A094", "A041" }, {}, "판 2위 시 추가 3G 및 다음 판 시작 일반 손패 1개 조커화"),
	cdef("C034", 34, 2, "신성한 방벽", { "A041", "A047", "A049" }, {}, "라운드 두 번째 공격을 판 1회 무효화(기존 보호막보다 먼저 적용)"),
	cdef("C035", 35, 2, "기적의 역전", { "A034", "A038", "A098" }, {}, "판 시작 단독 최하위에서 판 승리 시 다음 상점 6G, 매치 1회"),

	-- 초월 5종 (C036-C040)
	cdef("C036", 36, 3, "핵전쟁", { "A003", "A096", "A004", "A010" }, { "A010", "A004", "A003", "A096", "C021", "A007" }, "판 첫 순수 4색 완성 시 모든 상대 +6; 해당 사건의 종말·연쇄 폭발·폭탄 배송·메아리·융단 폭격 대체"),
	cdef("C037", 37, 3, "광대의 신", { "A013", "A015", "A017", "A020" }, { "A020" }, "순수 4색 완성 시 일반 손패 3개 조커화, 판 2회; 조커의 신 대체"),
	cdef("C038", 38, 3, "시간의 특이점", { "A053", "A054", "A059", "A060" }, {}, "시간의 지배자 발동 시 추가 턴에서 3개 이상 배치하면 추가 턴 1회, 판 1회; 연속 추가 턴 상한 2 유지"),
	cdef("C039", 39, 3, "신들의 경매장", { "A024", "A025", "A028", "A030" }, {}, "완성 즉시 8G(매치 1회), 매 상점 첫 슬롯 프리즘 이상 보장 및 첫 구매 추가 2G 할인"),
	cdef("C040", 40, 3, "엑조디아", { "A083", "A084", "A082", "A090" }, {}, "완성 이후 서로 다른 기본 턴에서 4색·순수 5연속·평행·순환·절대 규칙 조합을 각각 완성하면 일반 손패 최대 3개 자유 변환권, 매치 1회"),
}

local byId = {}
local byAugment = {}
for _, item in ipairs(combos) do
	byId[item.id] = item
	for _, req in ipairs(item.requiredIds) do
		byAugment[req] = byAugment[req] or {}
		table.insert(byAugment[req], item)
	end
end

CollabRegistry.combos = combos
CollabRegistry.byId = byId
CollabRegistry.tierNames = { "일반", "특수", "초월" }

function CollabRegistry.active(owned)
	local map, ids, names = {}, {}, {}
	for _, item in ipairs(combos) do
		local ok = true
		for _, req in ipairs(item.requiredIds) do
			if not owned[req] then
				ok = false
				break
			end
		end
		if ok then
			map[item.id] = true
			table.insert(ids, item.id)
			table.insert(names, item.name)
		end
	end
	return map, ids, names
end

function CollabRegistry.forAugment(augId)
	return byAugment[augId] or {}
end

return CollabRegistry
