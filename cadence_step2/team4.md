# team4 — WATCH_TEST 검토 및 개선안

## 0. 검토 범위와 근거
- 검토 대상 루트: `C:\Users\Administrator\Desktop\JSilicon\cadence_step2\team4\team4`
- 근거(확인된 자료): `constraints/watch_test.sdc`, 팀 공통 `scripts/innovus/pnr_flow.tcl` 패턴, `reports/pnr/timing_setup.rpt`, `reports/pnr/timing_hold.rpt`, `reports/pnr/violations.rpt`, `reports/final/summary.rpt`, `reports/final/timing_summary.rpt`, `team_constraints_summary_by_team.md`, `team_verification_summary.md`
- 범위 제한: RTL(`src/WATCH_TEST.v` 등) 전수 리뷰, 전체 DRC 상세 분류/카운트, LVS/GDS 최종 판정은 **추가 확인 필요**. `reports/final/summary.rpt` 발췌에서 floating IO 개수는 명확히 읽히지 않아 **추가 확인 필요**.

## 1. 현황 요약

| 항목 | 상태 | 요약(근거) |
|---|---|---|
| Setup Timing | **양호(MET 예시)** | `reports/pnr/timing_setup.rpt`, `reports/final/timing_summary.rpt`: Slack **+1.604 ns** (경로 예시: `SW_12H` → `U_DISPLAY/SEG_DATA_reg[4]/D`). |
| Hold Timing | **위반(FAIL 예시)** | `reports/pnr/timing_hold.rpt`: Slack **-0.996 ns** (`U_STOPWATCH/SW_HOUR_reg[0]/D`), **-0.950 ns** (`SW_HOUR_reg[2]/D`), **B2/HOLD_CNT_reg[3]/D** 관련 음수 slack 예시. |
| DRV / max_cap | **위반 예시** | `violations.rpt`/요약: `max_delay/setup`, `clock_period`, `skew`, `pulse_width` 관련 위반 없음으로 기재된 항목 존재. `max_capacitance` 최악 예시 **-0.017** (`U_DISPLAY/g285150__6417/Y`, `U_DISPLAY/g285836/Y`). `max_transition` 전수 여부는 rpt 전체 확인 권장. |
| DRC / Overlap | **확인 필요** | 상세 DRC 카운트/분류 미확인. `verifyGeometry`/`verifyConnectivity`, `reports/drc/*`, `logs/drc.log` **추가 확인 필요**. |
| IO / Connectivity | **이슈 관찰** | `reports/final/summary.rpt` 요약: Routed, Design **WATCH_TEST**, **# Instances 3561**. 요약상 **unplaced IO 다수**(`PIEZO`, `LED`, `SEG1`, `SEG_DATA` 등 언급). **floating IO 개수**는 발췌에서 불명확 → **추가 확인 필요**. |
| Flow / Log | **확인 필요** | `logs/*` 상세 미전수 확인. `team_verification_summary.md`: team4 `flow_summary.log` 시작 `2026-12-16 15:03:02`. |

## 2. 근거
- SDC: `constraints/watch_test.sdc` (팀 요약 기준)
  - `CLK`, **20.0 ns (50 MHz)**, `set_clock_uncertainty 0.8`, `set_clock_transition 0.3`
  - source latency `min 0.5 / max 1.0 ns`
  - `CLK`/`RESETN` 제외 I/O delay `max 8.0 / min 1.0 ns`
  - `BUFX1`(gscl45nm), `set_load 0.05`, `set_max_transition 1.0`, `set_max_fanout 30`
  - 출력 cap `max 1.0 / min 0.01 pF`, `TYPICAL`, `set_max_area 0`, `RESETN` false path(존재 시)
- 타이밍/제약(확인된 수치):
  - Setup: **+1.604 ns** (`SW_12H` → `U_DISPLAY/SEG_DATA_reg[4]/D`)
  - Hold: **-0.996 ns** (`U_STOPWATCH/SW_HOUR_reg[0]/D`), **-0.950 ns** (`SW_HOUR_reg[2]/D`), `B2/HOLD_CNT_reg[3]/D` 관련 음수 예시
  - max_cap 최악: **-0.017** (`U_DISPLAY/g285150__6417/Y`, `U_DISPLAY/g285836/Y`)
- 요약: `reports/final/summary.rpt` — Routed, **WATCH_TEST**, **# Instances 3561**; unplaced IO로 `PIEZO`, `LED`, `SEG1`, `SEG_DATA` 언급(요약)

### 스크립트 근거(요약, 팀 공통 `scripts/innovus/pnr_flow.tcl` 패턴)
```tcl
floorPlan -r 1.0 0.70 10.0 10.0 10.0 10.0
editPin -fixOverlap 1 -unit MICRON -spreadType start -spreadDirection clockwise -pin $all_ports
catch { addRing ... }
catch { addStripe ... }
sroute -connect {corePin} -nets {vdd gnd}
setPlaceMode -congEffort high -timingDriven true
optDesign -preCTS
create_ccopt_clock_tree_spec -immediate
ccopt_design
optDesign -postCTS -hold
routeDesign
catch { optDesign -postRoute -hold }
addFiller
verifyGeometry
verifyConnectivity
report_timing
report_constraint -all_violators
defOut
saveNetlist
```

## 3. 원인 분석
- **Hold 위반 예시**: 스톱워치/시간 카운터 경로(`U_STOPWATCH/SW_HOUR_*`, `B2/HOLD_CNT_*`) 및 디스플레이 관련 경로에서 음수 slack 관찰. 짧은 경로 + 큰 hold uncertainty(0.8 ns 일괄) + ideal clock 기준 검증 가능성이 복합 원인일 수 있음. **RTL 세부 확인 필요**.
- **max_cap**: 디스플레이 구동 관련 셀/넷에서 부하 증가로 인한 위반 예시. 버퍼/업사이징으로 완화 가능.
- **IO 미배치**: `PIEZO`, `LED`, `SEG1`, `SEG_DATA` 등 대량/다수 미배치 언급은 핀맵/포트 정의·`editPin` 전략 문제 가능성.
- floating IO 개수는 미확인 상태이므로 별도 확인 필요.

## 4. 개선안

### 4.1 로직/설계
- RTL 전수 확인 전 추측성 수정 금지. 스위치/디바운스·시간 카운터·디스플레이 디코드 경로에서 불필요한 짧은 경로가 있는지 검토 후 최소 리타이밍만 고려(기능 동등). 임의 RTL 지연 삽입 지양.

### 4.2 제약(SDC)
- `set_clock_uncertainty`를 setup/hold 분리 검토:
  ```tcl
  set_clock_uncertainty -setup 0.3 [get_clocks CLK]
  set_clock_uncertainty -hold  0.1 [get_clocks CLK]
  ```
- CTS 이후 propagated clock 기준 `timeDesign -postCTS/-postRoute -hold` 재검증.
- I/O delay, `RESETN` false path, 핀 관련 제약과 실제 보드/패키지 매핑 대조.

### 4.3 스크립트/플로우
- `catch { optDesign -postRoute -hold }` 로그 확인 및 필요 시 제거/조건부 처리.
- `editPin` 전 클럭/리셋 우선 고정, `PIEZO/LED/SEG1/SEG_DATA` 핀 리스트·배치 전략 재검토(미배치 해소).
- `addRing`/`addStripe`/`sroute` `catch` 결과 검증 강화.
- DRC: `verifyGeometry`, `verifyConnectivity`, `ecoRoute -fix_drc` 후 재검증.

### 4.4 물리/배치
- Hold ECO로 스톱워치/디스플레이 관련 경로 보정(`-postCTS/-postRoute -hold`, 필요 시 `-drv`), setup 악화 확인.
- `U_DISPLAY` 인근 max_cap 위반은 버퍼/업사이징으로 완화 후 타이밍/면적 평가.
- unplaced/floating IO 정리(핀 배치·연결성).

## 5. 재검증 체크리스트
- [ ] `timing_setup.rpt`, `timing_hold.rpt`, `final/timing_summary.rpt`에서 예시 경로 재확인
- [ ] `violations.rpt`에서 `max_transition`, `max_capacitance` 전수 확인
- [ ] propagated clock 기준 hold 재검증
- [ ] `PIEZO/LED/SEG1/SEG_DATA` 등 unplaced IO 해소 및 floating IO 개수/목록 확인
- [ ] `verifyGeometry`, `verifyConnectivity`, `reports/drc/*`, `logs/drc.log` 확인
- [ ] (해당 시) `logs/lvs.log`, `logs/gds.log`, `results/*` 최종 검증

## 6. 결론
- team4(WATCH_TEST)는 **setup 예시는 MET(+1.604 ns)**이나 **hold 음수 예시**와 **디스플레이 관련 max_cap 예시**가 있으며, **다수 unplaced IO**가 관찰됨. 개선은 SDC 분리/propagated 검증, hold ECO+DRV, 핀 배치/DRC 재검증 순이 적절함. **RTL 근본 원인, floating IO 정확 수치, 전체 DRC/LVS/GDS 최종 상태**는 **추가 확인 필요**다.