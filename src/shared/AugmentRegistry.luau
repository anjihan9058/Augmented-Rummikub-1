-- RUMMY CHAOS v3.0: 100 augments (A001-A100) + core constants.
-- Zero Roblox globals so the exact same module runs in Studio and standalone Luau CLI tests.

local AugmentRegistry = {}

AugmentRegistry.version = "3.0"
AugmentRegistry.seats = 4
AugmentRegistry.minSeats = 2
AugmentRegistry.target = 3
AugmentRegistry.testTarget = 2
AugmentRegistry.opening = 12
AugmentRegistry.maxRounds = 9
AugmentRegistry.limit = 10
AugmentRegistry.maxGold = 99
AugmentRegistry.roundSeconds = 300
AugmentRegistry.turnSeconds = 30
AugmentRegistry.minTurnSeconds = 15
AugmentRegistry.extraTurnSeconds = 18
AugmentRegistry.draftSeconds = 20
AugmentRegistry.shopSeconds = 20
AugmentRegistry.overSeconds = 15
AugmentRegistry.emptyPassLimit = 4
AugmentRegistry.attackCapNormal = 6
AugmentRegistry.attackCapTranscendent = 8
AugmentRegistry.maxExtraPerRound = 3
AugmentRegistry.maxConsecutiveExtra = 2

AugmentRegistry.colors = { "빨강", "파랑", "검정", "주황" }
AugmentRegistry.tiers = { "실버", "골드", "프리즘", "초월" }
AugmentRegistry.tierCodes = { "S", "G", "P", "X" }
AugmentRegistry.prices = { 4, 8, 14, 20 }
AugmentRegistry.rerollCost = 2
AugmentRegistry.roundEndGold = 5

AugmentRegistry.odds = {
	draft1 = { 0, 70, 25, 5 },
	draft2 = { 0, 85, 15, 0 },
	roundDraft = { 0, 75, 22, 3 },
	shop = { 45, 35, 17, 3 },
	blackMarket = { 35, 40, 22, 3 },
}

AugmentRegistry.categories = {
	attack = "공격",
	joker = "조커·복제",
	economy = "경제·상점",
	comeback = "역전·금고",
	defense = "방어",
	time = "시간",
	luck = "확률",
	alchemy = "연금술",
	rulebreak = "규칙 파괴",
	combo = "조합·콤보",
}

AugmentRegistry.categoryOrder = {
	"attack",
	"joker",
	"economy",
	"comeback",
	"defense",
	"time",
	"luck",
	"alchemy",
	"rulebreak",
	"combo",
}

AugmentRegistry.starterPool = {
	"A003", "A013", "A033", "A023", "A043",
	"A073", "A083", "A084", "A017", "A078",
	"A047", "A060", "A020", "A010", "A030",
}

-- Gold starter-pool augments without instant rewards (for A068 운명의 상자).
AugmentRegistry.tempBoxPool = {
	"A003", "A013", "A033", "A043", "A073", "A083", "A084",
}

local function def(id, priority, tier, category, name, desc, trigger, condition, effect, limitScope, limitMax, target, kind)
	return {
		id = id,
		priority = priority,
		tier = tier,
		category = category,
		name = name,
		desc = desc,
		trigger = trigger,
		condition = condition,
		effect = effect,
		limit = { scope = limitScope or "none", max = limitMax },
		target = target or "none",
		kind = kind or "passive",
	}
end

local items = {
	-- 공격 (A001-A010)
	def("A001", 1, 1, "attack", "작은 폭탄", "판 1회 기본 턴 시작 지정 상대 +2타일", "base_turn_start", "기본 턴 시작(편집 전)", "attack:2", "round", 1, "target", "manual_target"),
	def("A002", 2, 1, "attack", "추격자", "선두 대상 첫 공격 +1, 판 1회", "on_attack", "선두 대상 공격", "attack_bonus:1", "round", 1, "target", "passive"),
	def("A003", 3, 2, "attack", "폭탄 배송", "내 손패 3개 이상 배치 시 지정 상대 +2, 기본 턴당 1회", "on_commit", "기본 턴 내 타일 3개+", "attack:2", "base_turn", 1, "target", "passive"),
	def("A004", 4, 2, "attack", "연쇄 폭발", "4색 완성 시 지정 상대 +3, 턴 1회", "on_commit", "일반 4색 완성", "attack:3", "turn", 1, "target", "passive"),
	def("A005", 5, 2, "attack", "저격수", "기본 턴 시작에 지정 상대 +3, 판 1회", "base_turn_start", "기본 턴 시작(편집 전)", "attack:3", "round", 1, "target", "manual_target"),
	def("A006", 6, 2, "attack", "폭탄 공장", "판 누적 배치 10개마다 지정 상대 +3, 턴 최대 1회; 잔여 누적 유지", "on_commit", "누적 배치 10개마다", "attack:3", "turn", 1, "target", "passive"),
	def("A007", 7, 3, "attack", "융단 폭격", "순수 연속 5개 이상 완성 시 모든 상대 +2, 턴 1회", "on_commit", "순수 연속 5개+", "attack_all:2", "turn", 1, "all_opponents", "passive"),
	def("A008", 8, 3, "attack", "전염성 폭탄", "판 첫 성공한 단일 대상 공격의 실제 지급 수만큼 다른 상대 1명에게 추가 공격", "on_attack_hit", "판 첫 성공 단일 공격", "contagion", "round", 1, "target", "passive"),
	def("A009", 9, 3, "attack", "최후의 폭격", "확정 배치로 손패가 처음 1~3개가 되면 모든 상대 +3, 판 1회", "on_commit", "확정 후 손패 1~3개", "attack_all:3", "round", 1, "all_opponents", "passive"),
	def("A010", 10, 4, "attack", "종말", "순수 4색 완성 시 모든 상대 +5, 판 1회", "on_commit", "순수 4색 완성", "attack_all:5", "round", 1, "all_opponents", "passive"),

	-- 조커·복제 (A011-A020)
	def("A011", 11, 1, "joker", "조커 조각", "판 처음 누적 5개 사용 시 손패 1개 조커화", "on_commit", "누적 사용 5개", "jokerize:1", "round", 1, "self", "passive"),
	def("A012", 12, 1, "joker", "행운의 광대", "뽑은 타일 10% 확률 조커화", "on_draw", "타일 뽑기 시", "draw_joker:10", "none", nil, "self", "passive"),
	def("A013", 13, 2, "joker", "조커의 축복", "판 시작 일반 손패 2개를 무작위 조커화", "on_round_start", "판 시작", "jokerize:2", "round", 1, "self", "passive"),
	def("A014", 14, 2, "joker", "광대의 선물", "순수 4색 완성 시 손패 2개 조커화, 판 1회", "on_commit", "순수 4색 완성", "jokerize:2", "round", 1, "self", "passive"),
	def("A015", 15, 2, "joker", "복제 거울", "판 1회 손패 조커를 지정 일반 타일에 복제(조커화)", "base_turn_start", "손패 조커+일반 보유", "copy_joker:1", "round", 1, "self", "manual_joker_copy"),
	def("A016", 16, 2, "joker", "조커 회수", "조커 정상 교체·재사용 시 손패 1개 조커화, 판 1회", "on_commit", "조커 회수·재사용", "jokerize:1", "round", 1, "self", "passive"),
	def("A017", 17, 3, "joker", "광대 왕국", "내 타일 5개 이상 배치 시 남은 일반 손패 1개 조커화, 판 2회", "on_commit", "내 타일 5개+ 배치", "jokerize:1", "round", 2, "self", "passive"),
	def("A018", 18, 3, "joker", "이중 조커", "특수 조합 1개에 조커 최대 2개 허용, 실제 일반 타일 최소 2개 필요", "meld_rule", "특수 조합 생성", "rule:A018", "none", nil, "self", "passive"),
	def("A019", 19, 3, "joker", "만능 복제", "판 1회 일반 손패 2개를 지정 일반 손패의 숫자로 변환(색 유지)", "base_turn_start", "일반 손패 3개+", "omni_copy:2", "round", 1, "self", "manual_omni_copy"),
	def("A020", 20, 4, "joker", "조커의 신", "순수 4색 완성 시 남은 일반 손패 2개 조커화, 판 2회", "on_commit", "순수 4색 완성", "jokerize:2", "round", 2, "self", "passive"),

	-- 경제·상점 (A021-A030)
	def("A021", 21, 1, "economy", "용돈", "즉시 5G", "on_acquire", "획득 즉시(매치 1회)", "gold:5", "match", 1, "self", "passive"),
	def("A022", 22, 1, "economy", "알뜰 쇼핑", "상점 첫 구매 2G 할인", "shop", "상점 첫 구매", "discount_first:2", "none", nil, "self", "passive"),
	def("A023", 23, 2, "economy", "부자의 시작", "획득 즉시 8G, 이후 비최종 판 종료마다 2G", "on_acquire", "획득 즉시/비최종 판 종료", "gold:8/round_gold:2", "none", nil, "self", "passive"),
	def("A024", 24, 2, "economy", "황금 손길", "신규 일반 조합마다 1G, 턴 최대 3G", "on_commit", "신규 일반 조합 생성", "gold_per_meld:1", "turn", 3, "self", "passive"),
	def("A025", 25, 2, "economy", "황금 티켓", "상점 무료 리롤 1회", "shop", "매 상점 진입", "free_reroll:1", "none", nil, "self", "passive"),
	def("A026", 26, 2, "economy", "황금 타일", "순수 4색 완성 시 3G, 턴 1회", "on_commit", "순수 4색 완성", "gold:3", "turn", 1, "self", "passive"),
	def("A027", 27, 3, "economy", "암시장", "상점 슬롯 등급 확률 S/G/P/X=35/40/22/3%; 첫 P 구매 2G 할인", "shop", "상점 확률/첫 P 구매", "black_market", "none", nil, "self", "passive"),
	def("A028", 28, 3, "economy", "장인 보너스", "판 누적 배치 10개마다 4G, 판 최대 8G", "on_commit", "누적 배치 10개마다", "artisan_gold:4", "round", 2, "self", "passive"),
	def("A029", 29, 3, "economy", "쇼핑 중독", "누적 실제 지출 16G마다 무료 실버 1개, 매치 2회", "shop", "실제 지출 16G마다", "free_silver_on_spend:16", "match", 2, "self", "passive"),
	def("A030", 30, 4, "economy", "황금 왕좌", "획득 즉시 12G, 매 상점 첫 구매 4G 할인", "on_acquire", "획득 즉시/매 상점 첫 구매", "gold:12/discount_first:4", "none", nil, "self", "passive"),

	-- 역전·금고 (A031-A040)
	def("A031", 31, 1, "comeback", "패배 수당", "판 1위가 아니면 다음 상점에 2G", "on_round_end", "비최종 판 2~4위", "gold:2", "none", nil, "self", "passive"),
	def("A032", 32, 1, "comeback", "재도전", "판 4위 시 다음 판 손패 1개 조커화", "on_round_end", "판 최하위(4위)", "next_joker:1", "none", nil, "self", "passive"),
	def("A033", 33, 2, "comeback", "지하 금고", "기본 턴에서 배치 0개면 금고 단계 +1(최대 4); 이후 기본 턴에서 4개 이상 배치하면 단계별 2/5/9/14G 지급 후 초기화; 판 간 유지", "on_commit", "배치 0개 적립 / 4개+ 개방", "vault", "none", nil, "self", "passive"),
	def("A034", 34, 2, "comeback", "최후의 희망", "판 시작 승점이 선두보다 1점 이상 낮으면 일반 손패 1개 조커화", "on_round_start", "선두보다 승점 1점+ 뒤처짐", "jokerize:1", "round", 1, "self", "passive"),
	def("A035", 35, 2, "comeback", "복수의 서약", "직전 판 4위 후 다음 판 1위 시 6G", "on_round_end", "직전 판 최하위 → 1위", "gold:6", "none", nil, "self", "passive"),
	def("A036", 36, 2, "comeback", "미래 투자", "획득 즉시 3G, 이후 비최종 판 2회 종료 시 10G, 매치 1회", "on_acquire", "즉시/비최종 판 2회 종료", "gold:3/delayed_gold:10", "match", 1, "self", "passive"),
	def("A037", 37, 3, "comeback", "행운의 거지", "상점 진입 골드 5G 이하이면 첫 실버 구매 무료", "shop", "상점 진입 골드 ≤5G", "free_silver_entry", "none", nil, "self", "passive"),
	def("A038", 38, 3, "comeback", "왕의 귀환", "판 시작 단독 최하위에서 1위 시 다음 상점 무료 프리즘 1개, 매치 1회", "on_round_end", "단독 최하위 시작 → 1위", "free_prism:1", "match", 1, "self", "passive"),
	def("A039", 39, 3, "comeback", "대기만성", "획득 후 비최종 판 2회 종료 시 무료 프리즘 1개", "on_round_end", "비최종 판 2회 종료", "delayed_prism:1", "match", 1, "self", "passive"),
	def("A040", 40, 4, "comeback", "역전의 계약", "판 시작 선두보다 2점 뒤처지면 일반 손패 2개 조커화 및 1개 자유 변환권, 매치 1회", "on_round_start", "선두보다 승점 2점+ 뒤처짐", "jokerize:2/free_convert:1", "match", 1, "self", "passive"),

	-- 방어 (A041-A050)
	def("A041", 41, 1, "defense", "보호막", "판 첫 공격 무효", "on_defense", "타일 공격 피격", "shield:1", "round", 1, "self", "passive"),
	def("A042", 42, 1, "defense", "철벽", "받는 추가 타일 1개 감소", "on_defense", "타일 공격 피격", "reduce:1", "none", nil, "self", "passive"),
	def("A043", 43, 2, "defense", "반사 거울", "판 첫 타일 추가 공격 반사", "on_defense", "타일 공격 피격", "reflect:1", "round", 1, "attacker", "passive"),
	def("A044", 44, 2, "defense", "복수심", "실제 타일 공격을 받은 뒤 다음 기본 턴 확정 시 일반 손패 1개 조커화, 판 2회", "on_commit", "피격 후 다음 기본 턴 확정", "jokerize:1", "round", 2, "self", "passive"),
	def("A045", 45, 2, "defense", "정화", "판 1회 기본 턴 시작 시 자신의 시간 저주 제거", "base_turn_start", "기본 턴 시작(편집 전)", "purify", "round", 1, "self", "manual_instant"),
	def("A046", 46, 2, "defense", "역습", "단일 공격으로 실제 3개 이상 받으면 공격자 +2, 라운드 1회", "on_defense", "단일 피격 실제 3개+", "counter:2", "cycle", 1, "attacker", "passive"),
	def("A047", 47, 3, "defense", "절대 방패", "판 첫 두 공격 무효", "on_defense", "타일 공격 피격", "shield:2", "round", 2, "self", "passive"),
	def("A048", 48, 3, "defense", "흡수", "실제로 받은 공격 타일당 1G, 판 최대 4G", "on_defense", "실제 공격 타일 수령", "absorb_gold:4", "round", 4, "self", "passive"),
	def("A049", 49, 3, "defense", "불굴", "공격 직전 손패 1~3개이면 타일 공격 절반 올림", "on_defense", "피격 직전 손패 1~3개", "halve_ceil", "none", nil, "self", "passive"),
	def("A050", 50, 4, "defense", "신의 거울", "판 첫 타일 공격 2배 반사, 판 1회", "on_defense", "타일 공격 피격", "reflect_double:1", "round", 1, "attacker", "passive"),

	-- 시간 (A051-A060)
	def("A051", 51, 1, "time", "시간 연장", "기본 턴 제한 +3초, 판 전체 제한은 그대로", "passive", "기본 턴 타이머", "turn_time:+3", "none", nil, "self", "passive"),
	def("A052", 52, 1, "time", "재시도", "판 1회 기본 턴 뽑기 후 남은 시간에 배치 시도", "on_draw", "기본 턴 뽑기 시", "retry_draw", "round", 1, "self", "passive"),
	def("A053", 53, 2, "time", "질주", "순수 4색 완성 시 추가 턴, 판 1회", "on_commit", "순수 4색 완성", "extra_turn", "round", 1, "self", "passive"),
	def("A054", 54, 2, "time", "속전속결", "5개 이상 사용 시 추가 턴, 판 1회", "on_commit", "내 타일 5개+ 사용", "extra_turn", "round", 1, "self", "passive"),
	def("A055", 55, 2, "time", "시간 저주", "판 1회 기본 턴 시작 상대 다음 기본 턴 -5초", "base_turn_start", "기본 턴 시작(편집 전)", "time_curse:5", "round", 1, "target", "manual_target"),
	def("A056", 56, 2, "time", "시간 저장", "배치 0개인 기본 턴마다 다음 기본 턴 +2초, 최대 +4초; 사용 후 초기화", "on_turn_end", "기본 턴 배치 0개", "save_time:2", "none", nil, "self", "passive"),
	def("A057", 57, 3, "time", "시간 역행", "판 1회 기본 턴 시작 시 직전 공격으로 받은 타일 중 아직 손패에 있는 타일을 더미로 반환(최대 2개, 손패 최소 1개 유지)", "base_turn_start", "기본 턴 시작(편집 전)", "rewind:2", "round", 1, "self", "manual_instant"),
	def("A058", 58, 3, "time", "시간 도둑", "순수 연속 5개 이상 시 지정 상대 다음 기본 턴 제한 -5초, 판 1회", "on_commit", "순수 연속 5개+", "time_curse:5", "round", 1, "target", "passive"),
	def("A059", 59, 3, "time", "초가속", "판 처음 4개 이상 사용 시 추가 턴", "on_commit", "내 타일 4개+ 사용", "extra_turn", "round", 1, "self", "passive"),
	def("A060", 60, 4, "time", "시간의 지배자", "기본 턴에 내 타일 5개 이상 배치 시 추가 턴, 판 최대 2회", "on_commit", "기본 턴 내 타일 5개+", "extra_turn", "round", 2, "self", "passive"),

	-- 확률 (A061-A070)
	def("A061", 61, 1, "luck", "행운의 동전", "기본 턴에 3개 이상 배치 시 50% 확률 2G", "on_commit", "기본 턴 3개+ 배치", "coin_flip:2", "base_turn", 1, "self", "passive"),
	def("A062", 62, 1, "luck", "행운의 뽑기", "뽑기 시 20% 확률로 2개 중 1개 선택", "on_draw", "타일 뽑기 시", "draw_choice:20", "none", nil, "self", "passive"),
	def("A063", 63, 2, "luck", "신의 주사위", "판 1회 기본 턴 시작; 1: 일반 타일 1개 뽑기, 2~3: 일반 손패 1개 조커화, 4~5: 일반 손패 1개 자유 변환, 6: 일반 손패 2개 조커화", "base_turn_start", "기본 턴 시작(편집 전)", "god_dice", "round", 1, "self", "manual_instant"),
	def("A064", 64, 2, "luck", "더블 오어 낫싱", "판 1회 기본 턴 시작; 50% 확률 일반 손패 2개 조커화, 실패 시 타일 +2", "base_turn_start", "기본 턴 시작(편집 전)", "double_nothing", "round", 1, "self", "manual_instant"),
	def("A065", 65, 2, "luck", "복불복 폭탄", "판 1회 기본 턴 시작; 자신 포함 균등 무작위 1명에게 타일 +3", "base_turn_start", "기본 턴 시작(편집 전)", "roulette_bomb:3", "round", 1, "random_all", "manual_instant"),
	def("A066", 66, 2, "luck", "도박꾼", "더블 오어 낫싱 또는 올인 실패 시 다음 해당 확률 +10%p, 최대 +20%p; 성공 후 초기화", "passive", "A064/A069 실패 시", "gambler_pity", "none", nil, "self", "passive"),
	def("A067", 67, 3, "luck", "잭팟", "순수 연속 5개 이상 완성 시 20% 확률 8G, 판 1회 성공까지", "on_commit", "순수 연속 5개+", "jackpot:8", "round", 1, "self", "passive"),
	def("A068", 68, 3, "luck", "운명의 상자", "판 시작 무작위 미보유 골드 1개 임시 획득(시작 선택 풀 중 즉시 보상 없는 것만), 콜라보 불인정", "on_round_start", "판 시작", "temp_gold", "round", 1, "self", "passive"),
	def("A069", 69, 3, "luck", "올인", "판 1회 기본 턴 시작; 50% 확률 일반 손패 최대 3개 자유 변환권, 실패 시 타일 +3", "base_turn_start", "기본 턴 시작(편집 전)", "all_in", "round", 1, "self", "manual_instant"),
	def("A070", 70, 4, "luck", "기적의 주사위", "판 1회 기본 턴 시작; 1~2: 일반 손패 1개, 3~5: 2개, 6: 3개 자유 변환권", "base_turn_start", "기본 턴 시작(편집 전)", "miracle_dice", "round", 1, "self", "manual_instant"),

	-- 연금술 (A071-A080)
	def("A071", 71, 1, "alchemy", "색상 변경", "판 1회 타일 1개 색 변경", "base_turn_start", "기본 턴 시작(편집 전)", "recolor:1", "round", 1, "self", "manual_color"),
	def("A072", 72, 1, "alchemy", "숫자 조정", "판 1회 숫자 ±1", "base_turn_start", "기본 턴 시작(편집 전)", "nudge:1", "round", 1, "self", "manual_delta"),
	def("A073", 73, 2, "alchemy", "연금술사", "판 2회 기본 턴 시작, 일반 손패 1개 숫자 또는 색 변경", "base_turn_start", "기본 턴 시작(편집 전)", "half_convert:1", "round", 2, "self", "manual_half"),
	def("A074", 74, 2, "alchemy", "교환술", "판 2회 기본 턴 시작, 일반 손패 2개를 더미의 무작위 2개와 교환", "base_turn_start", "기본 턴 시작, 더미 2장+", "exchange:2", "round", 2, "self", "manual_exchange"),
	def("A075", 75, 2, "alchemy", "쌍둥이", "판 1회 타일 2개 동일 숫자로 변경", "base_turn_start", "기본 턴 시작(편집 전)", "twin_num:2", "round", 1, "self", "manual_twin"),
	def("A076", 76, 2, "alchemy", "색상 통일", "판 1회 지정 3개 색 통일", "base_turn_start", "기본 턴 시작(편집 전)", "unify_color:3", "round", 1, "self", "manual_color3"),
	def("A077", 77, 3, "alchemy", "완벽한 숫자", "판 1회 3개를 원하는 동일 숫자로 변경", "base_turn_start", "기본 턴 시작(편집 전)", "perfect_num:3", "round", 1, "self", "manual_num3"),
	def("A078", 78, 3, "alchemy", "창조의 손", "판 2회 1개 숫자와 색 자유 변경", "base_turn_start", "기본 턴 시작(편집 전)", "free_convert:1", "round", 2, "self", "manual_free"),
	def("A079", 79, 3, "alchemy", "대연금술", "판 시작 일반 손패 최대 2개 숫자 또는 색 변경권", "on_round_start", "판 시작", "grant_half:2", "round", 1, "self", "passive"),
	def("A080", 80, 4, "alchemy", "창조신", "순수 4색 완성 시 일반 손패 최대 3개 자유 변환권, 판 1회", "on_commit", "순수 4색 완성", "grant_free:3", "round", 1, "self", "passive"),

	-- 규칙 파괴 (A081-A090)
	def("A081", 81, 1, "rulebreak", "작은 예외", "판 1회 색 무관 연속 3개 허용", "meld_rule", "특수 조합 확정", "rule:A081", "round", 1, "self", "passive"),
	def("A082", 82, 1, "rulebreak", "순환 숫자", "같은 색 12-13-1 또는 13-1-2 허용", "meld_rule", "특수 조합 확정", "rule:A082", "none", nil, "self", "passive"),
	def("A083", 83, 2, "rulebreak", "색맹", "턴 1개까지 색 무관 연속 조합 허용", "meld_rule", "특수 조합 확정", "rule:A083", "turn", 1, "self", "passive"),
	def("A084", 84, 2, "rulebreak", "평행세계", "같은 색 숫자 간격 2인 3개 이상 허용", "meld_rule", "특수 조합 확정", "rule:A084", "none", nil, "self", "passive"),
	def("A085", 85, 2, "rulebreak", "쌍둥이 세계", "판 2회 서로 다른 숫자의 2색 페어 2개를 한 조합으로 인정", "meld_rule", "특수 조합 확정", "rule:A085", "round", 2, "self", "passive"),
	def("A086", 86, 2, "rulebreak", "거울 세계", "같은 색 a-b-a, 숫자 차이 1 허용", "meld_rule", "특수 조합 확정", "rule:A086", "none", nil, "self", "passive"),
	def("A087", 87, 3, "rulebreak", "연결 고리", "같은 색 연속 숫자 2쌍을 한 조합으로 허용, 두 쌍의 숫자 간격은 2 이상, 판 1회", "meld_rule", "특수 조합 확정", "rule:A087", "round", 1, "self", "passive"),
	def("A088", 88, 3, "rulebreak", "색상의 지배자", "같은 숫자 조합 중복 색 1개 허용", "meld_rule", "특수 조합 확정", "rule:A088", "none", nil, "self", "passive"),
	def("A089", 89, 3, "rulebreak", "무한 순환", "같은 색 13→1 연속 허용, 최대 13개", "meld_rule", "특수 조합 확정", "rule:A089", "none", nil, "self", "passive"),
	def("A090", 90, 4, "rulebreak", "절대 규칙", "같은 색 숫자 a,a+1,a+3,a+4의 4개 조합 허용, 판 1회", "meld_rule", "특수 조합 확정", "rule:A090", "round", 1, "self", "passive"),

	-- 조합·콤보 (A091-A100)
	def("A091", 91, 1, "combo", "은메달 수집가", "판 2위 시 2G", "on_round_end", "비최종 판 2위", "gold:2", "none", nil, "self", "passive"),
	def("A092", 92, 1, "combo", "콤보 입문", "4개 이상 사용 시 2G, 턴 1회", "on_commit", "내 타일 4개+ 사용", "gold:2", "turn", 1, "self", "passive"),
	def("A093", 93, 2, "combo", "도미노", "신규 일반 조합 2개 이상 생성 시 지정 상대 +3, 턴 1회", "on_commit", "신규 일반 조합 2개+", "attack:3", "turn", 1, "target", "passive"),
	def("A094", 94, 2, "combo", "장거리 미사일", "일반 연속 조합 7개 이상 완성 시 지정 상대 +4, 판 1회", "on_commit", "일반 연속 7개+", "attack:4", "round", 1, "target", "passive"),
	def("A095", 95, 2, "combo", "현상금 사냥꾼", "판 시작 선두(동률이면 시작 순서 우선)보다 높은 순위로 종료 시 3G", "on_round_end", "시작 선두보다 상위", "gold:3", "none", nil, "self", "passive"),
	def("A096", 96, 2, "combo", "메아리", "판 첫 성공한 자신의 단일 대상 배치 유발 공격의 실제 지급 수만큼 동일 대상에 추가 공격 1회", "on_attack_hit", "판 첫 성공 단일 배치 공격", "echo", "round", 1, "target", "passive"),
	def("A097", 97, 3, "combo", "완벽주의자", "한 기본 턴에 내 타일 6개 이상 배치 시 일반 손패 1개 자유 변환권, 판 1회", "on_commit", "기본 턴 내 타일 6개+", "grant_free:1", "round", 1, "self", "passive"),
	def("A098", 98, 3, "combo", "테이블의 지배자", "기존 타일 6개 이상 소속 변경 및 내 타일 3개 이상 배치 시 일반 손패 1개 조커화, 판 2회", "on_commit", "소속 변경 6+ & 내 타일 3+", "jokerize:1", "round", 2, "self", "passive"),
	def("A099", 99, 3, "combo", "콤보 마스터", "신규 일반 조합 3개 이상 생성 시 모든 상대 +2, 판 1회", "on_commit", "신규 일반 조합 3개+", "attack_all:2", "round", 1, "all_opponents", "passive"),
	def("A100", 100, 4, "combo", "핵폭탄", "한 기본 턴에 내 타일 8개 이상 배치 시 모든 상대 +6, 판 1회", "on_commit", "기본 턴 내 타일 8개+", "attack_all:6", "round", 1, "all_opponents", "passive"),
}

local byId = {}
local byTier = { {}, {}, {}, {} }
local starterSet = {}
for _, id in ipairs(AugmentRegistry.starterPool) do
	starterSet[id] = true
end
local starterByTier = { {}, {}, {}, {} }

for _, item in ipairs(items) do
	byId[item.id] = item
	table.insert(byTier[item.tier], item.id)
	if starterSet[item.id] then
		table.insert(starterByTier[item.tier], item.id)
	end
end

AugmentRegistry.items = items
AugmentRegistry.byId = byId
AugmentRegistry.byTier = byTier
AugmentRegistry.starterSet = starterSet
AugmentRegistry.starterByTier = starterByTier

return AugmentRegistry
