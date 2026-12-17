# AutoScript -> team1~team6 포팅 시 수정 포인트

- 기준: `C:\Users\user\Desktop\cadence_step1\AutoScript`
- 대상: `C:\Users\user\Desktop\cadence_step1\team1` ~ `team6`

## 1. 공통 수정 포인트

### 1) `tech/`
- AutoScript의 `tech/`를 그대로 복사 (FreePDK45 `gscl45nm.lib/.lef`, GDS map 포함).
- 내용 수정 없음.

### 2) `constraints/` (기준: `AutoScript/constraints/jsilicon.sdc`)
- 파일명: `jsilicon.sdc` -> `<top>.sdc` (예: `fact_top.sdc`).
- 클럭 정의:
  - `create_clock -name clk -period 10.0 [get_ports clk]` -> 실제 클럭 포트명/주기.
  - `get_clocks clk` 참조도 동일한 클럭명으로 변경.
- I/O delay (AutoScript 규칙: 주기의 40% 유지):
  - `set_input_delay  -clock <CLK> -max <0.4*period> ...`
  - `set_output_delay -clock <CLK> -max <0.4*period> ...`
- 클럭/리셋 포트명:
  - `remove_input_delay/remove_output_delay [get_ports clk]` -> 실제 클럭 포트.
  - `rst_n` -> 실제 async reset 포트명 (`remove_input_delay`, `set_false_path -from`).
- 나머지(uncertainty/transition/driving_cell/load/DRC/operating_conditions/max_area)는 동일 유지 가능(설계 특성에 따라 조정).

### 3) `scripts/genus/synthesis.tcl`
- 디자인명: `JSilicon`/`tt_um_Jsilicon` -> `<TOP>`.
- RTL 목록: `set rtl_files { ... }` 및 `read_hdl -sv { ... }`를 해당 팀 `src/` 실제 파일로 교체.
- `elaborate <TOP>`로 top 모듈 변경.
- SDC 경로: `constraints/jsilicon.sdc` -> `constraints/<top>.sdc`.
- fallback 클럭: `create_clock -name clk -period 10.0 ...` -> 실제 클럭/주기.
- 출력명: `tt_um_Jsilicon_synth.v/sdc/sdf/db` -> `<TOP>_synth.*`.

### 4) `scripts/innovus/mmmc.tcl`
- 합성 SDC 입력: `work/synthesis/tt_um_Jsilicon_synth.sdc` -> `work/synthesis/<TOP>_synth.sdc`.

### 5) `scripts/innovus/pnr_flow.tcl`
- `set DESIGN_NAME "tt_um_Jsilicon"` -> `"<TOP>"`.
- netlist 입력: `${DESIGN_NAME}_synth.v` (DESIGN_NAME 변경으로 자동 반영).
- enc 체크포인트: `jsilicon_placed.enc / jsilicon_cts.enc / jsilicon_final.enc` -> `<top>_placed/_cts/_final.enc`.
- DEF/최종 netlist: `${DESIGN_NAME}.def`, `${DESIGN_NAME}_final.v`.

### 6) `scripts/innovus/generate_gds.tcl`
- `set DESIGN_NAME "tt_um_Jsilicon"` -> `"<TOP>"`.
- restore 대상: `jsilicon_final.enc.dat` -> `<top>_final.enc.dat`.
- 출력명: `tt_um_Jsilicon.spef/.sdf/.gds` -> `<TOP>.spef/.sdf/.gds`.

### 7) `create_scripts.py`
- 설정값 변경: `DESIGN`, `CLK`, `RESET`, `PERIOD`, `RTL_FILES`.
- 생성되는 SDC/스크립트/출력명/enc명 규칙을 위 공통 포인트와 일치시킴.
- team1은 전체 재생성 스크립트로 구성, team2~6은 구조 확인용 최소 스크립트 + 사전 생성된 TCL/SDC 사용.

### 8) `run_rtl2gds.csh`
- `DESIGN_NAME`/배너 문자열 변경.
- RTL 존재 검사 목록(`src/<file>`)을 팀 실제 RTL로 교체.
- 기대 산출물 검사명 변경:
  - `tt_um_Jsilicon_synth.v` -> `<TOP>_synth.v`
  - `tt_um_Jsilicon.def` -> `<TOP>.def`
  - `tt_um_Jsilicon.gds` -> `<TOP>.gds`

### 9) 잔여물 정리
- AutoScript 복사 후 불필요/오염 파일 제거:
  - `scripts/genus/.cadence`, `collectGenusLibrary.log`, `fv/`, `.rs_*.tstamp` 등
  - `scripts/innovus/jsilicon_final*`, `timingReports/`, `power.rpt`, `pvsUI_ipvs.log`, `.metrics`, `run_drc.tcl`, `run_lvs.tcl` (jsilicon 참조 포함)
- `constraints/jsilicon.sdc` 원본이 남지 않도록 확인.

## 2. 팀별 적용 값

| 팀 | Top (`DESIGN_NAME`) | CLK | Reset (async, active-low) | Period / Freq | SDC | RTL (합성 입력) |
|---|---|---|---|---:|---|---|
| team1 | `FACT_TOP` | `CLK` | `RESETN` | 20.0ns / 50MHz | `constraints/fact_top.sdc` | `FACT_ALU.v FACT_FSM.v FACT_INPUT_CTRL.v FACT_REG.v FACT_SEG_CTRL.v FACT_STEP_MOTOR.v FACT_TIMER.v FACT_TOP.v` |
| team2 | `Extended_ALU` | `CLK` | `RESETN` | 20.0ns / 50MHz | `constraints/extended_alu.sdc` | `ALU_D.V B2D.v CH3_RS232.v CH3_RS232_TOP.V Extended_ALU.V SEG_DISP_DEC.V` |
| team3 | `Output_Top` | `CLK` | `rstn_i` | 100.0ns / 10MHz (코드 주석: `10MHz / 115200`) | `constraints/output_top.sdc` | `BCDCONVERTER.v Decimal_Digit.v converter_bit2ascii.v Output_Top.v` |
| team4 | `WATCH_TEST` | `CLK` | `RESETN` | 20.0ns / 50MHz | `constraints/watch_test.sdc` | `WATCH_TEST.v` (단일 파일 내 다수 모듈 포함) |
| team5 | `bam` | `CLK` | `RESETN` | 20.0ns / 50MHz | `constraints/bam.sdc` | `bam.v` |
| team6 | `DOOR_LOCK` | `CLK` | `RESETN` | 20.0ns / 50MHz | `constraints/door_lock.sdc` | `buzzer.v lcd.v pw_compare.v pw_input.v DOOR_LOCK.v` |

## 3. 실행 중 발견된 이슈/추가 수정 (Innovus v23.13)

### A) `[OK]` Tcl 명령 치환 에러 (P&R/GDS 중단)
- 증상: `invalid command name "OK"` (`pnr_flow.tcl`/`mmmc.tcl`/`generate_gds.tcl`의 `puts`에서 발생).
- 원인: Tcl에서 `[...]`는 명령 치환이라 `[OK]`가 명령으로 해석됨. (OA_HOME/IMPOAX 경고는 환경 경고로 별개)
- 수정: 해당 `puts` 문자열의 `[OK]` -> `\[OK\]` 이스케이프.
- 대상: `team1~6/scripts/innovus/{mmmc.tcl,pnr_flow.tcl,generate_gds.tcl}`, `team1/create_scripts.py`.

### B) `setPlaceMode -doPtnPin` 미지원 옵션 에러
- 증상: `"-doPtnPin" is not a legal option for command "setPlaceMode"` (Innovus v23.13).
- 수정: `setPlaceMode -congEffort high -timingDriven true -doPtnPin true -reorderScan false` -> `setPlaceMode -congEffort high -timingDriven true`.
- 대상: `team1~6/scripts/innovus/pnr_flow.tcl`, `team1/create_scripts.py`.

### C) `dbGet ... -p` 인자 에러 (placement 직후 중단)
- 증상: placement는 완료됐으나 `Option "<pattern>" is required when option "-p" is specified (dbGet)`로 중단 -> DEF/GDS 미생성.
- 수정:
  - cell count: `dbGet top.insts... -p` -> `get_cells -hierarchical ...` / `sizeof_collection` 기반, 카운트 실패 시 경고 후 계속 진행.
  - net count: `dbGet top.nets -p`/`dbGet top.nets.wire -p` -> `get_nets -hierarchical *` 기반, 실패 시 경고 후 계속 진행.
- 대상: `team1~6/scripts/innovus/pnr_flow.tcl`, `team1/create_scripts.py`.
- 참고: 이 에러로 중단된 런은 CTS/route/DEF/GDS가 생성되지 않음. 수정 스크립트를 Linux 실행 경로(`/home/AnalogIC/analog_ic20/team*/...`)에 동기화 후 `work/pnr`에서 P&R 재실행 필요.

## 4. 팀별 확인/주의 포인트

- **team2**: `RS232_TOP.V`는 `CH3_RS232_TOP.V`와 동일 모듈명(`CH3_RS232_TOP`) 중복 정의. top(`Extended_ALU`)이 `CH3_RS232_TOP`를 인스턴스화하므로 합성 RTL 목록에서 `RS232_TOP.V` 제외.
- **team3**: `src/`에 `ALUConvRS.v`, `CH3_RS232_TOP.v`, `Converter_TOP.v`, `ALU2.v` 등 별도 설계가 공존. `Output_Top.v`가 `Decimal_Digit`/`converter_bit2ascii`를 직접 인스턴스화하는 self-contained top이라 `Output_Top` 기준으로 구성. 의도한 top이 다르면 RTL 목록/포트/제약 재확인 필요.
- **team3 클럭**: SDC는 코드 주석의 10MHz 기준(100ns). 실제 보드 클럭이 다르면 period/I/O delay 재조정 필요.
- **team4**: `WATCH_TEST.v` 한 파일에 하위 모듈이 함께 정의됨(top=`WATCH_TEST`).
- **리셋 극성**: 모두 active-low 비동기 리셋으로 판단되어 `remove_input_delay` + `set_false_path -from [get_ports <RESET>]` 적용. 동기 리셋이면 false path 제거/수정 필요.
- **SDC I/O delay**: AutoScript 규칙(주기의 40%) 유지(20ns -> 8ns, 100ns -> 40ns).
- **미검증**: Genus/Innovus 실제 합성·P&R·GDS 실행, 포트/타이밍/DRC는 실행 환경에서 확인 필요.

## 5. 빠른 점검 명령

```powershell
# jsilicon 잔여 참조 확인
Select-String -Path team*\scripts\**\*.tcl,team*\run_rtl2gds.csh,team*\constraints\*.sdc -Pattern "jsilicon|tt_um|JSilicon"

# 팀별 top/클럭 확인
Select-String -Path team*\constraints\*.sdc -Pattern "create_clock"
Select-String -Path team*\scripts\genus\synthesis.tcl -Pattern "elaborate "
```
