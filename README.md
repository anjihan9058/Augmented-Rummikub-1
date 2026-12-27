# RUMMY CHAOS v3.0

Roblox Luau로 구현된 **짧고 강렬한 증강 루미큐브**입니다.

## 핵심 규칙 (v3.0)
- **인원·타일**: 4인 기본 (로비 2~4인 지원), 106장 고유 ID (`4색 × 1~13 × 2 + 조커 2`), 판당 12장 배분, 최초 등록 30점 제한 없음.
- **일반 조합**: 같은 숫자 다른 색 3~4개 또는 같은 색 연속 3~13개. **조합당 조커 최대 1개, 실제 일반 타일 최소 2개**.
- **승점·종료**: 손패 0장 1위만 **+1점**, 선착순 **3승** (방장 토글 **2승 테스트 모드** 지원). 승점 조작·이자·연승·타일 삭제 승리 능력 없음. 최대 9판.
- **타이머**: 판 전체 **480초**(선택·상점 제외), 기본 턴 **60초**(최소 20초, 패 먹기/턴 넘기기 시 즉시 다음 턴), 추가 턴 **30초**.
- **드래프트 & 상점**: 시작 골드 `0G`. 첫 판 전 **무료 선택 2회**(각 30초, 전원 선택 시 즉시 진행, 1회차 빌드 핵심 15종 풀, 2회차 일반 콜라보 1장 보장). 비최종 판 종료마다 전원 `+5G` → 무료 선택 1회(30초) → 상점(30초, `4/8/14/20G`, 리롤 `2G`). 영구 보유 상한 **10개** (교체 시 환불 없음, 매치/판 횟수 ID별 유지).
- **내 턴 아닌 시간 활용**: 상대 턴에도 손패를 미리 묶어 **배치 구상**하고, **수동 증강·변환권**을 즉시 사용할 수 있습니다.
- **증강 100종 (`A001`–`A100`) & 콜라보 40종 (`C001`–`C040`)**: 전체 목록은 [CATALOG.md](CATALOG.md) 참고.

## 모듈 구조
- `src/shared/`
  - `AugmentRegistry.luau`: 설정 상수 및 증강체 `A001`–`A100`
  - `CollabRegistry.luau`: 콜라보 `C001`–`C040` (`requiredIds`, `overrideIds`)
  - `Catalog.luau`: 공용 파사드
  - `MeldValidator.luau`: 서버 권위 조합 검증, 조커 대체값 바인딩, 조커 회수/재사용, 특수 조합 12종, 이벤트 스냅샷
  - `Rules.luau`: 검증 파사드 및 추천 배치(`Rules.hint`)
- `src/server/`
  - `TilePool.luau`, `MatchState.luau`, `AttackResolver.luau`, `ShopService.luau`, `EffectQueue.luau`, `TurnTransaction.luau`, `Engine.luau`, `Main.server.luau`
- `src/client/`
  - `Kit.luau`, `Layout.luau`, `Game.client.luau`

## 검증 및 빌드
```bash
luau tests/spec.luau
luau tests/layout.luau
luau tests/seats.luau
luau tests/simulation.luau
luau scripts/catalog.luau > CATALOG.md
rojo build -o play/RummyChaos.rbxl
```
