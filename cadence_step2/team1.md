# team1 — FACT_TOP 검토 및 개선안

## 0. 검토 범위와 근거
- 검토 대상 루트: `C:\Users\Administrator\Desktop\JSilicon\cadence_step2\team1\team1`
- 근거(이번 검토에서 확인한 파일): `constraints/fact_top.sdc`, `scripts/innovus/pnr_flow.tcl`(및 팀 공통 패턴 요약), `reports/pnr/timing_setup.rpt`, `reports/final/timing_summary.rpt`, `reports/pnr/timing_hold.rpt`, `reports/pnr/violations.rpt`, `reports/final/summary.rpt`, `reports/pnr/geometry.rpt`, `reports/drc/geometry_detailed.rpt`, `logs/pnr.log`
- 범위 제한: 본 문서는 위 근거와 함께 이전 대화에서 수집된 요약 근거를 바탕으로 작성됨. RTL(`src/`) 전수 리뷰, 전체 DRC 분류/카운트, LVS/GDS 최종 판정은 **추가 확인 필요**.

## 1. 현황 요약

| 항목 | 상태 | 요약(근거) |
|---|---|---|
| Setup Timing | **양호(MET 예시)** | `reports/pnr/timing_setup.rpt`: Slack **+9.535 ns**, worst path endpoint `LED[5]`, beginpoint `reset_sync_reg[1]/Q`. `reports/final/timing_summary.rpt`: 최종 타이밍 Slack **+9.550 ns**. |
| Hold Timing | **위반(FAIL 예시)** | `reports/pnr/timing_hold.rpt`: `U_FACT_TIMER/debounce_count_reg[14]/D` Slack **-0.806 ns**. 관찰된 추가 예시: `heartbeat_count_reg[31]/D` Slack **-0.804 ns**. |
| DRV / max_cap | **위반 존재** | `reports/pnr/violations.rpt`: `max_delay/setup`, `clock_period`, `skew`, `pulse_width`, `max_transition` 위반 없음. `max_capacitance` 위반 예시: `reset_sync_reg[1]/Q` Required **0.000**, Actual **0.133**, Slack **-0.133**; `U_FACT_TIMER/debounce_en_reg/Q` Slack **-0.074**. `min_capacitance(0.01 pF)` 전용 표기 여부는 rpt 형식상 추가 확인 필요. |
| DRC / Geometry | **위반 마커 관찰됨(샘플)** | `reports/pnr/geometry.rpt`, `reports/drc/geometry_detailed.rpt` 샘플: `OVERLAP: Cell U_FACT_INPUT_CTRL/drc_bufs4721 & Cell U_FACT_INPUT_CTRL/g4330__6161 (poly)`. `SHORT: Pin of Cell U_FACT_INPUT_CTRL/drc_bufs4717 & Blockage of Cell U_FACT_INPUT_CTRL/g3186__6417 (metal1)`. `SHORT: Pin of Cell g3632__5122 & Pin of Cell U_FACT_INPUT_CTRL/g4556 (metal1)`. `SHORT: Pin of Cell U_FACT_SEG_CTRL/FE_PHC211_scan_index_1 & Pin of Cell g4219 (metal1)`. 전체 카운트/분류는 **추가 확인 필요**. |
| IO/Connectivity | **확인 필요** | 최종 요약은 `Routed`로 표기되나, I/O pin 배치/연결 이슈에 대한 상세 수치는 본 근거 범위에서 미확인. `verifyConnectivity` 결과 등은 **추가 확인 필요**. |
| Flow/Log | **환경 이슈 관찰** | `logs/pnr.log`에 OpenAccess/OA_HOME 오류 관찰. 타이밍/물리 결과 해석과 분리된 환경/플로우 설정 이슈로 취급 필요. |

## 2. 근거

- 루트: `C:\Users\Administrator\Desktop\JSilicon\cadence_step2\team1\team1`
- SDC: `constraints/fact_top.sdc`
  - `CLK`, 기간 **20.0 ns (50 MHz)**, `set_clock_uncertainty 0.8`, `set_clock_transition 0.3`
  - source latency `min 0.5 ns / max 1.0 ns` (`-source`)
  - `CLK`/`RESETN` 제외 I/O delay `max 8.0 ns / min 1.0 ns`
  - `set_driving_cell -lib_cell BUFX1` (gscl45nm), `set_load 0.05`, `set_max_transition 1.0`, `set_max_fanout 30`
  - 출력 cap `max 1.0 pF / min 0.01 pF`, `set_operating_conditions ... TYPICAL ... gscl45nm`, `set_max_area 0`
  - `RESETN` 존재 시 false path 설정
- 타이밍/제약 리포트(확인):
  - `reports/pnr/timing_setup.rpt`: setup Slack **+9.535 ns**, worst endpoint `LED[5]`, beginpoint `reset_sync_reg[1]/Q`
  - `reports/final/timing_summary.rpt`: Slack **+9.550 ns**
  - `reports/pnr/timing_hold.rpt`: `U_FACT_TIMER/debounce_count_reg[14]/D` Slack **-0.806 ns**; `heartbeat_count_reg[31]/D` Slack **-0.804 ns**
  - `reports/pnr/violations.rpt`: `max_delay/setup` 없음, `clock_period` 없음, `skew` 없음, `pulse_width` 위반 없음, `max_transition` 위반 없음, `max_capacitance` 위반 다수(예: `reset_sync_reg[1]/Q` Slack **-0.133**, `U_FACT_TIMER/debounce_en_reg/Q` Slack **-0.074**)
- 요약/물리 샘플:
  - `reports/final/summary.rpt`: `Routed`, **# Instances: 1392**
  - `reports/pnr/geometry.rpt`, `reports/drc/geometry_detailed.rpt` 샘플: 위 `OVERLAP`/`SHORT` 항목 4건
- 로그:
  - `logs/pnr.log`: OpenAccess/OA_HOME 오류 포함(환경 이슈)

### 스크립트 근거(요약, `scripts/innovus/pnr_flow.tcl` 계열 패턴)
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
- **Hold 위반(예시)**: `U_FACT_TIMER/debounce_count_reg[14]/D`, `heartbeat_count_reg[31]/D` 등에서 음수 slack이 관찰됨. 공통적으로 짧은 데이터 경로 + 큰 hold 마진(예: `set_clock_uncertainty 0.8`의 일괄 적용 영향 가능) 및 CTS 이후 propagated clock 미반영 검증 관행이 결합되면 hold 위반이 과대 계상되거나 잔존할 수 있음. (정확한 셀/로직 원인은 **추가 확인 필요**.)
- **max_capacitance 위반**: `reset_sync_reg[1]/Q`, `U_FACT_TIMER/debounce_en_reg/Q` 등에서 required 대비 actual capacitance 초과가 보고됨. 드라이브 강도, 팬아웃, 배치/배선 후 로드 증가 등이 원인일 수 있음.
- **Geometry(Overlap/Short) 샘플**: `U_FACT_INPUT_CTRL` 내부 버퍼/셀 관련 overlap 및 metal1 영역에서 pin-blockage/핀 간 short 샘플이 존재. 이는 배치/핀 배치/라우팅/DRC 수정 단계 미흡 또는 ECO 후 미검증으로 발생 가능.
- **Flow 환경 이슈**: `logs/pnr.log`의 OpenAccess/OA_HOME 오류는 PnR 결과 신뢰성 및 재현성에 직접 영향. 타이밍/물리 수치와 별도 환경 문제로 분리 대응 필요.

## 4. 개선안

### 4.1 로직/설계
- RTL 전수 확인 전에는 **추측성 리팩터 금지**. 필요 시 `FACT_TIMER`의 `debounce`/`heartbeat` 관련 레지스터 경로에서 불필요한 긴 조합 경로를 완화하도록 **최소한의 리타이밍/구조 조정**을 검토(기능 동등성 유지).
- `reset_sync`에서 파생된 신호가 `LED`/세그먼트 출력 경로로 길게 연결되는 경우, 동기화/게이팅 구조를 점검해 불필요한 조합 깊이를 줄이는 방안을 검토.
- 위 변경은 기능 검증(시뮬레이션/보드 검증)과 함께 수행하며, 임의의 RTL 지연 삽입은 지양.

### 4.2 제약(SDC)
- signoff 기준에 맞춰 `set_clock_uncertainty`를 setup/hold 분리 검토 예시:
  ```tcl
  set_clock_uncertainty -setup 0.3 [get_clocks CLK]
  set_clock_uncertainty -hold  0.1 [get_clocks CLK]
  ```
- CTS 이후에는 **propagated clock** 기준으로 `timeDesign -postCTS -hold`, `timeDesign -postRoute -hold`(또는 동등한 검증 플로우)로 재확인.
- `RESETN` false path, I/O delay(`max 8.0/min 1.0`) 가정이 보드/상위 인터페이스와 일치하는지 재점검. `src`/상위 문서와 대조 권장.

### 4.3 스크립트/플로우
- `catch { optDesign -postRoute -hold }`는 hold ECO 실패를 숨길 수 있으므로, 로그에서 실제 수행 여부/경고를 확인하고 필요 시 `catch` 제거 또는 조건부 처리로 변경 검토.
- `editPin -pin $all_ports` 실행 전 clock/reset 핀(`CLK`, `RESETN`)을 명시적으로 고정/배치하는 단계를 추가 검토(의도치 않은 핀 이동/겹침 방지).
- `addRing`/`addStripe`, `sroute`에 대한 `catch` 블록은 전력망 생성 실패를 은폐할 수 있으므로 결과 검증(예: 전력망 확인 리포트/DRC)을 강제하는 흐름 권장.
- OA_HOME/OpenAccess 환경 오류(`logs/pnr.log`)를 먼저 해결해 PnR 재현성과 결과 신뢰성을 확보.
- DRC 해소: `ecoRoute -fix_drc` 실행 후 `verifyGeometry`, `verifyConnectivity` 재실행. 필요 시 `routeDesign -incremental`/추가 DRC-fix 옵션 검토.
- Hold ECO: `optDesign -postCTS -hold`, 라우팅 후에는 필요 시 `optDesign -postRoute -hold -drv`(또는 프로젝트 표준 옵션)로 버퍼/딜레이 삽입을 검토하되 setup 악화 제한을 확인.

### 4.4 물리/배치
- 샘플된 overlap/short(`U_FACT_INPUT_CTRL/*`, `g3632__5122`, `U_FACT_SEG_CTRL/FE_PHC211_scan_index_1` 인근) 마커를 우선 해소하고, 전체 geometry/DRC 리포트로 잔여 항목을 0건 목표로 정리.
- 핀 배치(`editPin`) 결과와 `verifyConnectivity`를 함께 확인해 의도치 않은 pin blockage/단선·쇼트 유발 요인을 점검.
- `max_capacitance` 위반은 DRV 개선(버퍼 삽입/셀 업사이즈)으로 완화하되, 타이밍/면적 영향 평가 후 적용.

## 5. 재검증 체크리스트
- [ ] `reports/pnr/timing_setup.rpt`, `reports/final/timing_summary.rpt`에서 setup slack 및 대표 경로 재확인
- [ ] `reports/pnr/timing_hold.rpt`에서 hold slack(특히 `U_FACT_TIMER/debounce_count_reg[14]/D`, `heartbeat_count_reg[31]/D`) 재확인
- [ ] `reports/pnr/violations.rpt`에서 `max_capacitance` 위반 해소 여부 및 `min_capacitance` 관련 항목 명시적 확인
- [ ] CTS/라우팅 이후 `optDesign -postCTS -hold`, 필요 시 `-postRoute -hold`/`-drv` 결과 재확인
- [ ] `verifyGeometry`, `verifyConnectivity` 결과 0건(또는 프로젝트 기준) 달성 확인
- [ ] `ecoRoute -fix_drc` 적용 후 DRC 리포트 재생성/확인
- [ ] `logs/pnr.log`의 OpenAccess/OA_HOME 오류 해소 확인
- [ ] (해당 시) `results/lvs/*`, `results/gds/*`, `logs/drc.log`/`logs/lvs.log`/`logs/gds.log`로 최종 물리/검증 상태 확인

## 6. 결론
- 현재 근거 기준으로 team1 FACT_TOP은 **setup 예시는 양호(MET)**이나, **hold 위반 예시와 max_capacitance 위반**, 그리고 **geometry overlap/short 샘플**이 확인됨. 또한 **`logs/pnr.log`의 OA/OpenAccess 환경 오류**는 별도로 반드시 해결해야 함.
- 개선은 (1) SDC의 setup/hold uncertainty 및 propagated clock 기반 검증 정비, (2) hold ECO 및 cap DRV 정리, (3) DRC/geometry 해소 및 재검증, (4) 필요 시 RTL의 짧은 경로/리셋 동기화 경로만 최소 수정의 순서가 적절함.
- 본 문서는 요약 근거 기반이며, **전체 DRC 카운트/분류, RTL 근본 원인 확정, LVS/GDS 최종 통과 여부**는 **추가 확인 필요**다.