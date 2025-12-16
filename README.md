# my assets (가칭)

> 미래형 커스터마이즈 자산 관리 앱  
> 내가 투자한 자산의 **비중을 정확히** 파악하고, **카테고리/분류를 자유롭게** 구성하며, 기간별 추이와 성장률을 시각화한다.

---

## 1. 목표(Goals)
- 내가 투자한 금액(투입 원금, cost)의 **비중(Portfolio Allocation)** 을 빠르게 확인한다.
- (가능하면) 현재 평가금액(value)을 추가 입력하여 **손익/성장률**을 그래프로 확인한다.
- 모든 데이터는 **사용자 커스터마이즈 카테고리**로 분류되고 그래프로 가시화된다.

## 2. 비목표(Non-goals) — MVP에서 하지 않는 것
- 금융사/증권사 자동 연동, 자동 시세 조회
- 로그인/동기화(서버)
- 복잡한 수익률(IRR, 시간가중수익률 등)  ※ v2 후보

---

## 3. 타겟 유저(Target Users)
1) 나(켄쨩)  
2) 자산 투자를 시작한 초기 유저  
3) 투자 계획 중인 유저

---

## 4. 핵심 기능 Top 5
1) 금융 자산 등록  
2) 금융 자산 분류화(카테고리 커스텀 + 그래프 가시화)  
3) 기간별 추이 가시화(스냅샷 기반)  
4) 성장률 그래프(원금 대비 우선)  
5) 가계부(수입/지출 기록 + 월별 합계)

선택 기능(후순위): AI 자동 분석 + 경제 기사(매일 7시), 금융자산 시스템 연계

---

## 5. 플랫폼/제약
- 플랫폼: Android + iOS(최종), MVP는 Android 중심
- 로그인: 없음(MVP) → 추후 이메일/소셜(구글/애플)
- 데이터: 로컬 only(MVP)
- 오프라인: MVP는 로컬이라 기본 동작은 오프라인 가능(정책/정의는 추후 확정)
- 알림: 로컬 알림(리마인더) 사용

---

## 6. 용어 정의(Glossary)
- **Base Currency(기준 통화)**: 앱에서 합산/비중 계산의 기준이 되는 통화  
- **cost(투입 원금)**: 자산에 실제로 넣은 금액(초기 MVP 핵심 기준)  
- **value(현재 평가금액)**: 현재 시점의 평가 금액(입력 옵션)  
- **valueOrCost**: value가 없으면 cost로 대체하여 계산(그래프가 깨지지 않게 하기 위한 규칙)  
- **Snapshot(스냅샷)**: 특정 날짜에 포트폴리오 총액을 저장한 기록(추이 그래프용)

---

## 7. 멀티 통화/환율 규칙(FX Rules)
- 기준 통화(Base Currency): **JPY**
- MVP에서는 KRW/USD → JPY 환산을 **사용자 수동 환율 입력**으로 처리한다.
- 환율 입력 포맷(권장):
  - `1 KRW = ? JPY`
  - `1 USD = ? JPY`
- 환율은 “현재 계산”에 사용되며, 스냅샷 저장 시점에는 합산 결과를 고정 저장한다.
  - (즉, 과거 스냅샷을 환율 변경으로 재계산하지 않는다)

---

## 8. 포트폴리오 계산 규칙(Calculation)
### 8.1 환산
- `amountJPY = amount * fxRateToJPY(currency)`
- JPY는 rate=1

### 8.2 비중(Allocation)
- 기본: **cost 기준 비중**
  - `costJPY(asset)`를 모두 합한 뒤 비중 계산
- 옵션: **value 기준 비중**
  - `valueJPY(asset)`가 없으면 `costJPY(asset)`로 대체(valueOrCost)

### 8.3 성장률(원금 대비) — 우선순위 1
- `growth = (valueJPY - costJPY) / costJPY`
- value 미입력인 경우:
  - `valueJPY = costJPY`로 대체 → growth=0
  - UI에 “평가금액 미입력” 표시

### 8.4 스냅샷(추이) — 우선순위 2(필수)
- 스냅샷은 날짜별로 아래를 저장한다:
  - `totalCostJPY`
  - `totalValueJPY` (valueOrCost 기반)
- 라인 차트는 기본적으로 `totalValueJPY`를 사용(미입력 시 cost와 동일)

---

## 9. 데이터 모델(로컬 저장) — MVP
> 실제 파일 구조/DB는 구현에 따라 변경될 수 있으나, JSON 구조는 RN 재구현에서도 동일하게 유지하는 것을 목표로 한다.

### 9.1 Asset
```json
{
  "id": "uuid",
  "name": "AAPL",
  "cost": { "amount": 1000, "currency": "USD" },
  "value": { "amount": 1200, "currency": "USD" },
  "categoryId": "uuid",
  "updatedAt": "2025-12-16T00:00:00Z"
}
```

### 9.2 Category
```json
{
  "id": "uuid",
  "domain": "portfolio",
  "name": "주식",
  "colorHex": 4294967295
}
```

### 9.3 Snapshot
```json
{
  "id": "uuid",
  "date": "2025-12-16",
  "totalCostJPY": 150000,
  "totalValueJPY": 165000
}
```
### 9.4 Exchange Rates (Manual)
```json
{
  "base": "JPY",
  "ratesToJPY": {
    "USD": 150.0,
    "KRW": 0.11
  },
  "format": {
    "USD": "1 USD = ? JPY",
    "KRW": "1 KRW = ? JPY"
  },
  "updatedAt": "2025-12-16T00:00:00Z"
}
```
## 10. 화면 구성(Screens) — MVP

- Portfolio
  - 자산 리스트 / 추가 / 수정 / 삭제
  - 파이 차트(비중): cost 기준(기본), value 기준(토글)
  - value 미입력 시 valueOrCost = cost 로 대체(그래프/비중 안 깨지게)

- Analytics
  - 성장률(원금 대비): (value - cost) / cost
  - 스냅샷 추이 라인 차트 (우선순위 2지만 사실상 필수)

- Ledger
  - MVP는 JPY 고정: 수입/지출 기록 + 월별 합계 차트

- Settings
  - Base Currency 표시(고정: JPY)
  - 수동 환율 입력(USD/KRW → JPY)
  - 데이터 내보내기/가져오기(Spike 후 또는 v1)

## 11. 개발 계획(Development Plan)
### 11.1 Flutter Spike (기간 제한 없음, 목표 달성 시 종료)

- Exit Criteria (4):

1) 파이 차트(비중): cost 기본, value 토글(value 없으면 cost로 대체)
2) 스냅샷 라인 차트 + 스냅샷 저장 버튼
3) 로컬 저장 CRUD(자산 추가/수정/삭제 후 재실행 유지)
4) 멀티 통화 환산(USD/KRW → JPY 수동 환율)

### 11.2 Spec Freeze
- Spike 종료 시 아래를 확정한다:
  - 데이터 모델(JSON)
  - 계산 규칙(환산/비중/성장률/스냅샷)
  - 화면/플로우

### 11.3 React Native + Python(FastAPI) 재구현
- RN에서 동일한 데이터 모델/계산 규칙으로 구현
- FastAPI는 v2(동기화/AI/연동)에서 도입 가능

## 12. 품질/테스트/배포 게이트
- 테스트:
  - 단위(Unit): 환산/비중/성장률 계산
  - 위젯(UI): 자산 추가 후 차트 반영
  - 통합(Integration): 로컬 저장 후 재실행 유지

- 배포 게이트:
  1) 에뮬레이터 테스트
  2) 실기기 디버그
  3) 내부 배포(Internal/TestFlight)
  4) 소규모 베타
  5) 점진 롤아웃 + 모니터링/롤백

## 13. 결정 로그(Decision Log)
- 2025-12-16
  - Base Currency = JPY
  - KRW/USD는 수동 환율로 JPY 환산 (입력 포맷: 1 USD = ? JPY, 1 KRW = ? JPY)
  - Ledger는 MVP에서 JPY 고정
  - Asset은 cost 필수, value 옵션(value 미입력 시 cost로 대체)
  - 성장률 우선순위: (value - cost) / cost
  - Portfolio: cost 비중 기본 + value 비중 토글
  - Flutter Spike(기간 제한 없음) → Exit Criteria 달성 시 Spec Freeze → RN 재구현