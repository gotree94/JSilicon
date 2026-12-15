# `scripts/genus/synthesis.tcl`

## 개요
Cadence Genus를 사용해 `tt_um_Jsilicon` RTL을 표준셀 넷리스트로 합성하는 스크립트입니다. PDK/라이브러리/LEF 경로를 환경변수로 오버라이드할 수 있으며, 기본값은 레거시 `gscl45nm`(FreePDK45 계열) 설정을 사용합니다.

## 실행 대상/도구
- 대상 툴: Cadence Genus
- 최상위 모듈: `tt_um_Jsilicon`
- RTL 언어: SystemVerilog (`-sv`)

## 주요 경로/변수
- `project_root`: `../../`를 정규화한 프로젝트 루트
- `src_dir`: `$project_root/src`
- PDK 관련 (환경변수 우선, 없으면 기본값):
  - `TECH_LIB` (기본: `tech/lib/gscl45nm.lib`) → `tech_lib`
  - `TECH_LEF` (기본: `tech/lef/gscl45nm.lef`) → `tech_lef`
  - `LIB_NAME` (기본: `gscl45nm`) → `lib_name`
  - `PDK_NAME` (기본: `gpdk045`) → `pdk_name`

## 입력 파일
- 타이밍 라이브러리: `$tech_lib`
- 물리 LEF: `$tech_lef`
- RTL 소스 (`$src_dir` 기준, 존재 여부를 개별 확인):
  - `alu.v`, `fsm.v`, `inst.v`, `pc.v`, `regfile.v`, `switch.v`, `uart.v`, `jsilicon.v`
- 제약(SDC): 아래 후보를 순서대로 탐색해 첫 번째 존재 파일 사용
  1. `$project_root/constraints/jsilicon_${pdk_name}.sdc`
  2. `$project_root/constraints/jsilicon.sdc`
  - 둘 다 없으면 경고 후 기본 클럭 생성: `create_clock -name clk -period 10.0 [get_ports clk]`

## 동작 흐름
1. **환경 출력/검증**
   - PDK/LIB/LEF 경로 출력
   - 라이브러리/LEF 파일 존재 확인, 없으면 `ERROR` 후 `exit 1`
2. **라이브러리/물리/RTL 읽기**
   - `read_libs $tech_lib`
   - `read_physical -lef $tech_lef`
   - `set_db init_hdl_search_path $src_dir` 설정 후 `read_hdl -sv { ... }`
3. **엘라보레이션**
   - `elaborate tt_um_Jsilicon`
   - 디자인 객체가 없으면 실패 처리
4. **제약 읽기**
   - PDK별 SDC 우선 적용, 없으면 기본 10ns 클럭 생성
5. **합성 옵션 설정**
   - `syn_generic_effort / syn_map_effort / syn_opt_effort / syn_global_effort = medium`
   - `lp_insert_clock_gating false`
   - `use_tiehilo_for_const duplicate`
6. **합성 3단계 수행** (각 단계 후 디자인 존재 확인)
   - `syn_generic` → `syn_map` → `syn_opt`
7. **리포트 생성** (`$project_root/reports/synthesis` 생성)
   - `area.rpt`, `gates.rpt`, `power.rpt`, `timing.rpt`(nworst 10), `qor.rpt`, `summary.rpt`
8. **산출물 기록**
   - 넷리스트: `$project_root/results/netlist/tt_um_Jsilicon_synth.v` (`write_hdl`) — 실패 시 에러 종료
   - SDC: `$project_root/work/synthesis/tt_um_Jsilicon_synth.sdc` (`write_sdc`) — 실패 시 경고
   - SDF: `$project_root/results/timing/tt_um_Jsilicon_synth.sdf` (`write_sdf -timescale ns -nonegchecks -recrem split -edges check_edge -setuphold split`) — 실패 시 경고
   - DB: `$project_root/work/synthesis/tt_um_Jsilicon_synth.db` (`write_db`) — 실패 시 경고

## 출력물
- `results/netlist/tt_um_Jsilicon_synth.v` (P&R 입력 넷리스트)
- `work/synthesis/tt_um_Jsilicon_synth.sdc` (PnR용 제약)
- `results/timing/tt_um_Jsilicon_synth.sdf`
- `work/synthesis/tt_um_Jsilicon_synth.db`
- `reports/synthesis/{area,gates,power,timing,qor,summary}.rpt`

## 에러/예외 처리
- 필수 파일(라이브러리/LEF/RTL) 누락 시 즉시 `exit 1`
- 엘라보레이션/합성 단계 실패 시 즉시 `exit 1`
- SDC/SDF/DB 쓰기 실패는 경고만 출력하고 계속 진행 (넷리스트 쓰기 실패는 치명적)

## 사용/연계 참고
- Innovus P&R(`pnr_flow.tcl`)은 이 스크립트가 생성한 `results/netlist/tt_um_Jsilicon_synth.v`와 `work/synthesis/tt_um_Jsilicon_synth.sdc`(MMMC를 통해)를 입력으로 사용합니다.
- 다른 PDK로 전환 시 `TECH_LIB/TECH_LEF/LIB_NAME/PDK_NAME` 환경변수를 설정하고, 대응하는 SDC(`constraints/jsilicon_<PDK_NAME>.sdc`)를 준비하면 됩니다.
