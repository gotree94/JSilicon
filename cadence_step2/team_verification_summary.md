# cadence_step2 팀별 제약 요구사항 대비 최종 결과 검증 요약

## 1) 문서 목적
- 대상 루트: `C:\Users\Administrator\Desktop\cadence_step2\cadence_step2`
- 목표: `team1`~`team6` 각 제약(SDC) 요구 사양을 기준으로, `logs/reports/results` 산출물을 어떻게 확인/검증할지 방법을 정리하고, 현재 확인된 범위에서 **최종 결과 만족 여부(요약)**를 기록한다.

## 2) 검증 방법(체크리스트 / 절차)

### A. 사양(요구 제약) 대조
1. 각 팀의 SDC 확인
- 경로 예시:
  - `team1/constraints/fact_top.sdc`
  - `team2/constraints/extended_alu.sdc`
  - `team3/constraints/output_top.sdc`
  - `team4/constraints/watch_test.sdc`
  - `team5/constraints/bam.sdc`
  - `team6/constraints/door_lock.sdc`
2. SDC에서 추출할 핵심 항목
- 타겟 클럭/주기: `create_clock`(이름, 주기 ns, MHz)
- 제약/지연: `set_clock_uncertainty`, `set_clock_transition`(src latency가 있는 경우 포함), I/O delay(`set_input_delay`/`set_output_delay`, 최대/최소)
- 로드/구동/드라이브: `set_load`, driving cell, in transition
- 설계 규칙/목표: `set_max_transition`, `set_max_fanout`, max/min output cap, `set_max_area`, operating condition
- 예외: false path(예: `RESETN`, `rstn_i` 등)

### B. 로그(Flow/Synth/PNR/DRC/LVS/GDS) 확인
확인 위치(팀별): `team*/logs/`

우선 확인:
- `flow_summary.log`: 플로우 시작 시각, 단계별 상태(예: START/END, 요약 메시지)
- `synthesis.log`: 합성 단계 진행/에러/경고 요약(치명 오류 유무)
- `pnr.log`: 배치/배선(Place & Route) 진행, 타이밍/DRC 관련 핵심 경고/에러
- `drc.log`: DRC 실행 로그(위반 카운트/요약 존재 여부)
- `lvs.log`: LVS 실행 로그(매치/불일치 여부)
- `gds.log`: GDS 생성 로그(성공/실패)

권장 확인 포인트:
- 각 단계에서 **ERROR/FATAL/failed/violations** 키워드 검색
- 최종 단계(GDS/LVS/DRC) 완료 메시지 존재 여부
- 팀 간 플로우 실행 시간/순서 참고: `flow_summary.log`의 `Start:` 시각

### C. 리포트(Reports) 핵심 지표 확인
주요 경로:
- `team*/reports/synthesis/*` (합성 결과/제약 반영 흔적)
- `team*/reports/sta/*` (STA 관련 리포트가 있을 경우)
- `team*/reports/pnr/*` 핵심:
  - `timing_setup.rpt` (setup 타이밍)
  - `timing_hold.rpt` (hold 타이밍)
  - `timing_summary.rpt`, `timing_violations.rpt`(존재 시), `power_*.rpt`, `congestion.rpt`, `clock_*.rpt`
- `team*/reports/drc/*`
  - `drc_summary.rpt`(또는 유사 요약 파일)
- `team*/reports/final/*`
  - `summary.rpt` (인스턴스/셀 요약 등)
  - `timing_summary.rpt`
  - `area.rpt`, `power.rpt`(있으면)

확인 포인트(권장):
- **Setup**: `WNS/TNS`, slack 분포, `MET/VIOLATED` 표기, 위반 경로 존재 여부
- **Hold**: `WNS/TNS` 또는 slack 음수 다수 여부, `MET/VIOLATED` 표기
- **DRC**: 총 위반 수(0인지), 카테고리별 위반 유무
- **Area/Power**: `area.rpt`, `power.rpt`의 핵심 수치 기록(비교/추적용)
- 리포트 간 수치 일관성(예: `final/timing_summary.rpt` vs `pnr/timing_setup.rpt`)

### D. 결과물(Results) 존재/일관성 확인
경로: `team*/results/*` (팀별 구조 상이할 수 있음)

확인 예시:
- 넷리스트: `results/synthesis/*netlist*`, `results/pnr/*netlist*` 또는 `*.v/.v.gz` 등
- 배치/배선 결과: `*.def`
- 추출: `results/pex/*` 또는 `*spef*`
- GDS: `results/gds/*gds*`
- LVS: `results/lvs/*` (리포트/로그 포함)
- 타이밍: `results/timing/*`

확인 포인트:
- 파이프라인 단계별로 **최종 산출물(GDS, 최종 netlist/DEF, 추출, LVS/DRC 결과)**이 존재하는지
- 로그에서 “완료”로 기록된 단계와 결과 파일 존재 여부가 일치하는지

## 3) 팀별 요구 사양(SDC 요약) vs 확인된 최종 결과(요약)

> 아래 “확인된 결과”는 대화에서 확인한 파일 발췌 기준 요약이며, 전체 리포트 전수 스캔이 아닐 수 있음. 누락 항목은 **추가 확인 필요**로 표기.

### team1 — FACT_TOP (`team1/constraints/fact_top.sdc`)
- **요구 사양(요약)**: 클럭 `CLK`, **50 MHz / 20.0 ns**. `set_clock_uncertainty 0.8`, `set_clock_transition 0.3`. src latency(상승 0.5 / 하강 1.0). `CLK/RESETN` 제외 I/O delay max 8.0 / min 1.0. driving cell `BUFX1`(gscl45nm), load 0.05, in trans 0.3. `set_max_transition 1.0`, `set_max_fanout 30`. 출력 max/min cap 1.0/0.01. operating `TYPICAL`. `set_max_area 0`. `RESETN` 있으면 false path 설정.
- **확인된 로그/흔적**: `team1/logs/flow_summary.log` 시작 `2026-12-16 14:52:26` (기록 존재).
- **확인된 결과(발췌)**:
  - `reports/final/summary.rpt`: 인스턴스 수 **1392** 등 요약 존재.
  - `reports/final/timing_summary.rpt`: 예시로 `Slack (MET) : 9.550ns` 계열 확인.
  - `reports/pnr/timing_setup.rpt`: 예시 `Slack (MET) : 9.535ns` 확인.
  - `reports/pnr/timing_hold.rpt`: **VIOLATED(Hold)** 예시 다수 관찰 (예: `Slack (VIOLATED) : -0.806ns` 등).
  - `reports/final/area.rpt`, `reports/final/power.rpt` 파일 존재 확인(세부 수치 전수 기재 없음).
- **만족도 판단(현재 확인 범위)**: **Setup은 MET 예시 확인**. **Hold 위반(VIOLATED) 예시 관찰** → Hold 관점은 **미충족 가능성/추가 조치 필요** 신호. DRC/LVS/GDS 최종 통과 여부는 로그/`reports/drc/*`, `results/lvs/*`, `results/gds/*` 추가 확인 필요.

### team2 — Extended_ALU (`team2/constraints/extended_alu.sdc`)
- **요구 사양(요약)**: `CLK`, **50 MHz / 20.0 ns**. team1과 유사(uncertainty 0.8, trans 0.3, src latency 0.5/1.0, I/O delay max 8.0/min 1.0(RESETN 제외), BUFX1/gscl45nm, load 0.05, in trans 0.3, max trans 1.0, fanout 30, out cap 1.0/0.01, TYPICAL, max_area 0, RESETN false path).
- **확인된 로그/흔적**: `team2/logs/flow_summary.log` 시작 `2026-12-16 14:52:36`.
- **확인된 결과(발췌)**:
  - `reports/final/summary.rpt`: 인스턴스 수 **1272**.
  - `final/timing_summary.rpt`: 예시 `Slack (MET) : 1.767ns`.
  - `pnr/timing_setup.rpt`: `Slack (MET) : 1.767ns` 확인.
  - `pnr/timing_hold.rpt`: **VIOLATED(Hold)** 예시 관찰 (예: `Slack (VIOLATED) : -0.952ns`).
- **만족도 판단(현재 확인 범위)**: **Setup MET 예시 확인**. **Hold VIOLATED 예시 관찰** → Hold 보완 필요 가능성. DRC/LVS/GDS/전력·면적 세부는 추가 확인 필요.

### team3 — Output_Top (`team3/constraints/output_top.sdc`)
- **요구 사양(요약)**: `iCLK`, **10 MHz / 100.0 ns**. uncertainty 0.8, trans 0.3, src latency 0.5/1.0. I/O delay **max 40.0 / min 1.0**. driving `BUFX1`(gscl45nm), load 0.05, in trans 0.3, max trans 1.0, fanout 30, out cap 1.0/0.01, TYPICAL, max_area 0. `rstn_i` 있으면 false path.
- **확인된 로그/흔적**: `team3/logs/flow_summary.log` 시작 `2026-12-16 14:55:01`.
- **확인된 결과(발췌)**:
  - `reports/final/summary.rpt`: 인스턴스 수 **543**.
  - `final/timing_summary.rpt`: **MET Setup** 예시 `Slack (MET) : 53.835ns`.
  - `pnr/timing_hold.rpt`: **VIOLATED(Hold)** 다수 예시 관찰 (예: `Slack (VIOLATED) : -0.776ns`).
  - `pnr/timing_setup.rpt`: 긴 리포트/일부 출력 잘림 확인(전수 파악에는 추가 확인 필요).
- **만족도 판단(현재 확인 범위)**: **Setup 여유 양수 예시(MET) 확인**. **Hold VIOLATED 예시 다수 관찰** → Hold 이슈 존재 가능성 큼. DRC/LVS/GDS 및 setup 위반 전수 여부는 추가 확인 필요.

### team4 — WATCH_TEST (`team4/constraints/watch_test.sdc`)
- **요구 사양(요약)**: `CLK`, **50 MHz / 20.0 ns**. team1류와 동일 특성(uncertainty/trans/src latency, I/O max 8.0/min 1.0(RESETN 제외), BUFX1/gscl45nm, load 0.05, in trans 0.3, max trans/fanout/caps/area/TYPICAL, RESETN false path).
- **확인된 로그/흔적**: `team4/logs/flow_summary.log` 시작 `2026-12-16 15:03:02`.
- **확인된 결과(발췌)**:
  - `reports/final/summary.rpt`: 인스턴스 수 **3561**.
  - `final/timing_summary.rpt` / `pnr/timing_setup.rpt`: **MET Setup** 예시 `Slack (MET) : 1.604ns` 확인.
  - `pnr/timing_hold.rpt`: **VIOLATED(Hold)** 예시 관찰 (예: `Slack (VIOLATED) : -0.996ns`).
- **만족도 판단(현재 확인 범위)**: **Setup MET 예시 확인**. **Hold VIOLATED 예시 관찰** → Hold 보완 필요 가능성. DRC/LVS/GDS 등은 추가 확인 필요.

### team5 — bam (`team5/constraints/bam.sdc`)
- **요구 사양(요약)**: `CLK`, **50 MHz / 20.0 ns**. team1류와 동일(RESETN false path 포함).
- **확인된 로그/흔적**: `team5/logs/flow_summary.log` 시작 `2026-12-16 15:02:58`.
- **확인된 결과(발췌)**:
  - `reports/final/summary.rpt`: 인스턴스 수 **797**.
  - `final/timing_summary.rpt` / `pnr/timing_setup.rpt`: **MET Setup** 예시 `Slack (MET) : 2.471ns` / `2.468ns` 확인.
  - `pnr/timing_hold.rpt`: **VIOLATED(Hold)** 예시 관찰 (예: `Slack (VIOLATED) : -0.904ns`).
- **만족도 판단(현재 확인 범위)**: **Setup MET 예시 확인**. **Hold VIOLATED 예시 관찰** → Hold 이슈 가능성. DRC/LVS/GDS 및 전체 위반 요약은 추가 확인 필요.

### team6 — DOOR_LOCK (`team6/constraints/door_lock.sdc`)
- **요구 사양(요약)**: `CLK`, **50 MHz / 20.0 ns**. team1류와 동일(RESETN false path 포함).
- **확인된 로그/흔적**: `team6/logs/flow_summary.log` 시작 `2026-12-16 15:02:53`.
- **확인된 결과(발췌)**:
  - `reports/final/summary.rpt`: 인스턴스 수 **1341**.
  - `final/timing_summary.rpt` / `pnr/timing_setup.rpt`: **MET Setup** 예시 `Slack (MET) : 3.219ns` / `3.215ns` 확인.
  - `pnr/timing_hold.rpt`: **VIOLATED(Hold)** 예시 관찰 (예: `Slack (VIOLATED) : -1.010ns`).
- **만족도 판단(현재 확인 범위)**: **Setup MET 예시 확인**. **Hold VIOLATED 예시 관찰** → Hold 보완 필요 가능성. DRC/LVS/GDS/전력·면적 세부는 추가 확인 필요.

## 4) 추가로 확인 권장(미확인 항목)
- 각 팀 `reports/drc/drc_summary.rpt` 및 `logs/drc.log`의 **DRC 위반 0 여부**
- `logs/lvs.log`, `results/lvs/*`의 **LVS 일치 여부**
- `logs/gds.log`, `results/gds/*`의 **GDS 생성 성공 여부**
- `reports/pnr/timing_violations.rpt`(존재 시), `reports/final/*` 전 항목의 **WNS/TNS/경로 수** 요약 정리
- `reports/final/area.rpt`, `reports/final/power.rpt` 수치의 팀별 기록 표준화

## 5) 한 줄 결론(현재 근거 기준)
- **공통적으로 확인된 점**: 팀1~팀6 SDC의 클럭 주기/핵심 제약은 파일로 확인되었고, 발췌 리포트 기준 **Setup slack 예시는 MET**인 경우가 많음. 다만 **Hold 타이밍에서 음수 slack(VIOLATED) 예시가 team1~team6 전부에서 관찰**되어, “Hold까지 모두 만족”이라고 단정하기 어렵고 **추가 확인/보정(CTS/hold fixing, 리포트 전수 확인)**이 필요함. DRC/LVS/GDS 최종 통과 여부는 해당 로그/리포트/결과 파일의 **명시적 PASS/위반 0 확인**이 추가로 필요함.