# team3 — Output_Top 검토 및 개선안

## 0. 검토 범위와 근거
- 검토 대상 루트: `C:\Users\Administrator\Desktop\JSilicon\cadence_step2\team3\team3`
- 근거(이번 검토에서 확인한 파일/자료): `constraints/output_top.sdc`, 팀 공통 `scripts/innovus/pnr_flow.tcl` 패턴, `reports/pnr/timing_setup.rpt`, `reports/pnr/timing_hold.rpt`, `reports/pnr/violations.rpt`, `reports/final/summary.rpt`, `reports/final/timing_summary.rpt`, `team_constraints_summary_by_team.md`, `team_verification_summary.md`
- 주의(클럭 포트 가능 불일치): 요약 문서에서는 설계 클럭이 `iCLK`로 언급되는 반면, `constraints/output_top.sdc`는 `create_clock -name CLK -period 100.0 [get_ports CLK]` 형태로 작성되어 **실제 RTL top 포트명(`iCLK`/`CLK`/`rstn_i`)과의 불일치 가능성**이 있음. signoff 전 RTL/SDC 대조 **필수**.
- 범위 제한: RTL(`src/`) 전수 리뷰, 전체 DRC 상세 분류/카운트, LVS/GDS 최종 판정은 **추가 확인 필요**.

## 1. 현황 요약

| 항목 | 상태 | 요약(근거) |
|---|---|---|
| Setup Timing | **양호(MET 예시, 여유 큼)** | `reports/final/timing_summary.rpt` 계열 요약: Slack **+53.835 ns**. `reports/pnr/timing_setup.rpt` 내 setup 관련 경로 예시로 긴 주기(100 ns) 환경에서 여유 양수 확인. |
| Hold Timing | **위반(FAIL 예시)** | `reports/pnr/timing_hold.rpt`: Slack **-0.776 ns** (`CNT_CLK_reg[2]/D`), **-0.719 ns** (`CNT_CLK_reg[3]/D`). |
| DRV / max_cap | **위반 예시** | `reports/pnr/violations.rpt` 요약: `max_delay/setup`, `clock_period`, `skew`, `pulse_width`, `max_transition` 위반 없음. `max_capacitance` 최악 예시 **-0.054** (`dout_o_reg/Q`), **-0.015** (`counter_reg[0]/Q`). |
| DRC / Overlap | **확인 필요** | 상세 DRC 리포트 카운트/분류는 본 근거 범위에서 미확인. `verifyGeometry`/`verifyConnectivity` 및 `reports/drc/*` 결과는 **추가 확인 필요**. |
| IO / Connectivity | **이슈 관찰** | `reports/final/summary.rpt` 요약: Routed, Design **Output_Top**, **# Instances 543**. 요약상 **unplaced IO 19**, **floating IO 0**(요약 값 기준). 상세는 **추가 확인 필요**. |
| Flow / Log | **확인 필요** | `logs/*` 상세(에러/경고)는 본 근거 범위에서 전수 확인되지 않음. `team_verification_summary.md`에는 team3 `flow_summary.log` 시작 시각 `2026-12-16 14:55:01` 기록 언급. |

## 2. 근거
- SDC: `constraints/output_top.sdc` (팀 요약 기준)
  - `create_clock -name CLK -period 100.0 [get_ports CLK]` → **10 MHz (100.0 ns)**
  - `set_clock_uncertainty 0.8`, `set_clock_transition 0.3`
  - source latency `min 0.5 ns / max 1.0 ns`
  - `CLK`/`rstn_i` 관련 처리로 I/O delay `max 40.0 ns / min 1.0 ns` (`set_input_delay`/`set_output_delay`)
  - `set_driving_cell -lib_cell BUFX1` (gscl45nm), `set_load 0.05`, `set_max_transition 1.0`, `set_max_fanout 30`
  - 출력 cap `max 1.0 pF / min 0.01 pF`, `TYPICAL (min=max, gscl45nm)`, `set_max_area 0`
  - `rstn_i` 존재 시 `set_false_path -from [get_ports rstn_i]`
- 타이밍/제약(확인된 수치):
  - Setup: Slack **+53.835 ns** (긴 주기)
  - Hold: **-0.776 ns** (`CNT_CLK_reg[2]/D`), **-0.719 ns** (`CNT_CLK_reg[3]/D`)
  - `violations.rpt` 요약: `max_delay/setup`, `clock_period`, `skew`, `pulse_width`, `max_transition` 위반 없음; `max_capacitance` 최악 예시 **-0.054** (`dout_o_reg/Q`), **-0.015** (`counter_reg[0]/Q`)
- 요약: `reports/final/summary.rpt` 요약 — Routed, **Design Output_Top**, **# Instances 543**, **unplaced IO 19**, **floating IO 0**(요약 값)
- 클럭 포트 리스크: 요약 문서 상 `iCLK` 언급 vs SDC의 `CLK` 포트 — RTL(`Output_Top.v`)과 반드시 대조 필요.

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
- **Hold 위반 예시(`CNT_CLK_reg[2]/D`, `CNT_CLK_reg[3]/D`)**: 카운터/클럭 분주·제어 관련 레지스터에서 짧은 경로 hold 음수 발생 가능. `set_clock_uncertainty 0.8` 일괄 적용 및 ideal clock 기반 검증 관행이 영향할 수 있으며, CTS 이후 propagated clock 미반영 시 과대 계상 가능. **RTL 세부 경로 확인 필요**.
- **max_capacitance 예시(`dout_o_reg/Q`, `counter_reg[0]/Q`)**: 출력/내부 고구동 노드 부하 증가 또는 국소 드라이브 부족 가능. `optDesign -postRoute -hold -drv` 등으로 완화 가능하나 setup 영향 검토 필요.
- **클럭 포트 불일치 리스크**: SDC가 `CLK`를 대상으로 하는데 실제 top이 `iCLK`이면 제약 미적용/오적용으로 타이밍 분석이 왜곡될 수 있음(치명적).
- **미배치 IO 19건**: 핀 배치/포트 리스트/방향 정의 문제 가능. `editPin` 전 클럭/리셋/주요 신호 핀 전략 점검 필요.

## 4. 개선안

### 4.1 로직/설계
- RTL 전수 확인 전 **추측성 수정 금지**. `CNT_CLK`/카운터 경로에서 불필요하게 짧은 데이터 경로가 있는지 확인 후, 기능 동등 범위에서 최소 리타이밍 검토. 임의 RTL 지연 삽입 지양.
- 출력 레지스터(`dout_o_reg` 등) 드라이브/부하 관점은 PnR ECO(버퍼링) 우선 검토.

### 4.2 제약(SDC)
- **최우선**: `Output_Top.v` 등 RTL과 `output_top.sdc`의 클럭/리셋 포트명(`iCLK` vs `CLK`, `rstn_i`) 대조 후 SDC 수정 또는 top 수정으로 일치시킬 것.
- setup/hold uncertainty 분리 검토:
  ```tcl
  set_clock_uncertainty -setup 0.3 [get_clocks <실제클럭명>]
  set_clock_uncertainty -hold  0.1 [get_clocks <실제클럭명>]
  ```
- CTS 이후 propagated clock 기준으로 `timeDesign -postCTS -hold`, `timeDesign -postRoute -hold` 재검증.
- I/O delay `max 40.0/min 1.0`이 외부 인터페이스 가정과 일치하는지 확인.

### 4.3 스크립트/플로우
- `catch { optDesign -postRoute -hold }`는 hold ECO 실패 은폐 가능 → 로그 확인 후 제거/조건부 처리 검토.
- `editPin -pin $all_ports` 전 clock/reset 및 주요 IO 핀 전략 점검, 미배치 IO 19건 해소를 위한 핀 리스트/배치 순서 조정.
- `addRing`/`addStripe`, `sroute`의 `catch` 결과 검증 강화.
- DRC: `verifyGeometry`, `verifyConnectivity` 실행 및 `ecoRoute -fix_drc` → 증분 라우팅/재검증 루프 권장.

### 4.4 물리/배치
- Hold ECO로 `CNT_CLK_reg[2]/D`, `CNT_CLK_reg[3]/D` 경로 보정(`optDesign -postCTS/-postRoute -hold`, 필요 시 `-drv`), setup 영향 확인.
- `dout_o_reg/Q`, `counter_reg[0]/Q` 주변 max_cap은 버퍼/업사이징으로 완화하되 면적/타이밍 트레이드오프 평가.
- 미배치 IO 19건에 대해 핀 배치 재검토 및 연결성 확인.

## 5. 재검증 체크리스트
- [ ] RTL top과 SDC 클럭/리셋 포트명 일치 확인 (`iCLK`/`CLK`, `rstn_i`)
- [ ] `reports/pnr/timing_setup.rpt`, `reports/final/timing_summary.rpt`에서 setup Slack(+53.835 ns 예시) 재확인
- [ ] `reports/pnr/timing_hold.rpt`에서 `CNT_CLK_reg[2]/D`, `CNT_CLK_reg[3]/D` hold 해소 여부 확인
- [ ] `reports/pnr/violations.rpt`에서 `max_capacitance` 위반 재확인
- [ ] CTS 이후 propagated clock 기준 hold 검증 재실행
- [ ] unplaced IO 19건 해소, `verifyConnectivity`/`verifyGeometry` 결과 확인
- [ ] (해당 시) `logs/drc.log`, `logs/lvs.log`, `logs/gds.log`, `results/*` 최종 검증 확인

## 6. 결론
- team3(Output_Top)는 **setup 여유는 매우 크나**(예: +53.835 ns), **hold 음수 예시**와 **max_cap 예시**가 존재하며, **unplaced IO 19건**이 보고됨. 가장 치명적 리스크는 **SDC 클럭 포트명 불일치 가능성**이므로 RTL과 즉시 대조가 필요함.
- 개선은 포트명 정합 → propagated clock 기반 검증/uncertainty 분리 → hold ECO 및 cap DRV → 핀 배치/DRC 재검증 순서가 적절함. **RTL 근본 원인 확정, 전체 DRC 상세, LVS/GDS 최종 통과 여부**는 **추가 확인 필요**다.