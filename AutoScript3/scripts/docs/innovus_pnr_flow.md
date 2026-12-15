# `scripts/innovus/pnr_flow.tcl`

## 개요
Cadence Innovus에서 `tt_um_Jsilicon`의 전체 Place-and-Route(P&R) 플로우를 수행하는 메인 스크립트입니다. `init_design`부터 플로어플랜, 전원계획, 배치, CTS, 최적화, 라우팅, 필러 삽입, 검증, 리포트/산출물 생성까지 일괄 실행합니다. PDK 관련 값(LEF, 전원망 이름, CTS/필러 셀)은 환경변수로 오버라이드 가능합니다.

## 실행 대상/도구
- 대상 툴: Cadence Innovus
- 최상위 디자인: `tt_um_Jsilicon`
- 설계 초기화 방식: `init_design` (LEF/Verilog/MMMC 지정)

## 주요 경로/변수
- `project_root`: `../../`
- PDK/넷/셀 설정 (환경변수 우선):
  - `TECH_LEF` (기본: `tech/lef/gscl45nm.lef`)
  - `PDK_NAME` (기본: `gpdk045`)
  - `PWR_NET` (기본: `vdd`), `GND_NET` (기본: `gnd`)
  - `CTS_BUF_CELLS` (기본: `BUFX2 BUFX4`)
  - `CTS_INV_CELLS` (기본: `INVX1 INVX2 INVX4`)
  - `FILL_CELLS` (기본: `FILL*`)
- `init_design` 입력:
  - `init_lef_file = $tech_lef`
  - `init_verilog = $project_root/results/netlist/${DESIGN_NAME}_synth.v`
  - `init_top_cell = tt_um_Jsilicon`
  - `init_mmmc_file = $project_root/scripts/innovus/mmmc.tcl`
  - `init_pwr_net/init_gnd_net = $pwr_net/$gnd_net`

## 입력 파일 (사전 요구)
- 합성 넷리스트: `results/netlist/tt_um_Jsilicon_synth.v`
- 기술 LEF: `$TECH_LEF`(기본 `tech/lef/gscl45nm.lef`)
- MMMC 스크립트: `scripts/innovus/mmmc.tcl` (및 그가 참조하는 라이브러리/SDC)
- (MMMC 경유) `work/synthesis/tt_um_Jsilicon_synth.sdc`, 타이밍 라이브러리

필수 파일(LEF/넷리스트/MMMC) 누락 시 에러 출력 후 `exit 1`.

## 동작 흐름 (단계별)

### 0. 초기화
- `init_design` 실행으로 LEF/넷리스트/MMMC/전원망 기반 디자인 로드.

### 1. Floorplan
- `floorPlan -r 1.0 0.70 10.0 10.0 10.0 10.0` (코어 utilization/여백 기반)
- 다이 영역 출력
- `editPin`으로 IO 핀 배치 시도 (`catch`로 실패 허용)

### 2. Power Planning
- `globalNetConnect`로 전원/그라운드 핀 및 tie-hi/lo 연결
- `addRing` (metal9/metal10, width 2.0, spacing 1.0, offset 5.0) 시도
- `addStripe` (metal8 vertical, width 1.0, spacing 10.0, sets 3) 시도
- `sroute -connect {corePin}`로 전원 라우팅

### 3. Placement
- `setPlaceMode -congEffort high -timingDriven true`
- `place_design`
- 체크포인트 저장: `work/pnr/jsilicon_placed.enc`

### 4. Pre-CTS Optimization
- `optDesign -preCTS`

### 5. Clock Tree Synthesis (CTS)
- `set_ccopt_property`로 버퍼/인버터 셀 지정 (`CTS_BUF_CELLS/CTS_INV_CELLS`)
- `create_ccopt_clock_tree_spec -immediate` + `ccopt_design`을 `catch`로 시도
- 실패 시 "CTS skipped (library limitations)" 메시지 후 계속 진행
- 체크포인트 저장: `work/pnr/jsilicon_cts.enc`

### 6. Post-CTS Optimization
- `optDesign -postCTS`

### 7. Routing
- `setNanoRouteMode -drouteFixAntenna true`, `-droutePostRouteSwapVia true`
- `routeDesign`

### 8. Post-Route Optimization
- `setOptMode -addInstancePrefix POSTROUTE`
- `optDesign -postRoute`를 `catch`로 시도, 실패 시 기본 정리만 수행 메시지

### 9. Filler Cells
- `setFillerMode -corePrefix FILL -core $fill_cells`
- `addFiller`

### 10. Verification
- `reports/pnr` 디렉터리 생성
- `verifyGeometry -report .../geometry.rpt`
- `verifyConnectivity -report .../connectivity.rpt`

### 11. Report Generation
- `timing_setup.rpt` (late, max_paths 10)
- `timing_hold.rpt` (early, max_paths 10)
- `timing_summary.rpt` (late)
- `power_final.rpt`, `area_final.rpt`, `violations.rpt` (`report_constraint -all_violators`)
- `summary.rpt` (`summaryReport`)

### 12. Output Write
- DEF: `results/def/tt_um_Jsilicon.def` (`defOut -floorplan -netlist -routing`)
- 최종 넷리스트: `results/netlist/tt_um_Jsilicon_final.v` (`saveNetlist`)
- 최종 DB: `work/pnr/jsilicon_final.enc` (`saveDesign`)

## 출력물
- `work/pnr/jsilicon_placed.enc`, `work/pnr/jsilicon_cts.enc`, `work/pnr/jsilicon_final.enc`
- `results/def/tt_um_Jsilicon.def`
- `results/netlist/tt_um_Jsilicon_final.v`
- `reports/pnr/{geometry,connectivity,timing_setup,timing_hold,timing_summary,power_final,area_final,violations,summary}.rpt`

## 에러/예외 처리
- 입력(LEF/넷리스트/MMMC) 누락: 즉시 종료
- 핀 배치, 파워 링/스트라이프, CTS, post-route opt는 `catch`로 감싸 일부 환경/라이브러리 제약 시에도 플로우가 계속되도록 설계됨
- 스크립트 끝에서 `exit` 호출

## 사용/연계 참고
- 선행: `genus/synthesis.tcl`로 합성 넷리스트/SDC 생성 필요.
- 후행: `run_lvs.tcl`, `run_drc.tcl`, `generate_gds.tcl`은 `work/pnr/jsilicon_final.enc.dat`(최종 enc) 결과를 사용합니다.
- PDK 변경 시 LEF/전원망 이름/CTS·필러 셀명을 환경변수로 맞춰야 합니다. 금속층 이름(metal8/9/10 등)은 스크립트에 하드코딩되어 있으므로 다른 PDK에서는 수정이 필요할 수 있습니다.
