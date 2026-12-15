# `scripts/innovus/mmmc.tcl`

## 개요
Innovus P&R에서 사용하는 MMMC(Multi-Mode Multi-Corner) 분석 뷰를 구성하는 스크립트입니다. 단일 라이브러리/단일 RC 코너/단일 제약 모드의 기본(typical) 분석 뷰를 만들어 setup/hold 공통으로 사용합니다. `pnr_flow.tcl`의 `init_design` 과정에서 `init_mmmc_file`로 참조됩니다.

## 실행 대상/도구
- 대상 툴: Cadence Innovus
- 용도: `init_design` 전 MMMC 설정 파일

## 주요 경로/변수
- `project_root`: `../../` 정규화
- PDK/라이브러리 (환경변수 우선):
  - `TECH_LIB` (기본: `tech/lib/gscl45nm.lib`) → `tech_lib`
  - `LIB_NAME` (기본: `gscl45nm`) → `lib_name`
  - `PDK_NAME` (기본: `gpdk045`) → `pdk_name`
- `sdc_file`: `$project_root/work/synthesis/tt_um_Jsilicon_synth.sdc` (Genus 합성 산출물)

## 입력 파일
- 타이밍 라이브러리: `$tech_lib` (필수, 없으면 `exit 1`)
- SDC: `$sdc_file` (선택)
  - 없으면 경고 출력 후 `sdc_file=""`로 두고 제약 모드를 빈 상태로 생성 (합성 단계 제약에 의존)

## 동작 흐름
1. **환경 출력 및 검증**
   - PDK/루트/라이브러리/SDC 경로 출력
   - 라이브러리 파일 미존재 시 에러 종료
   - SDC 미존재 시 경고 후 빈 제약 모드로 진행
2. **라이브러리 셋 생성**
   - `create_library_set -name LIB_TYPICAL -timing $tech_lib`
3. **RC 코너 생성**
   - `create_rc_corner -name RC_TYPICAL -temperature 27 ...`
   - pre/post route 저항/커패시턴스 스케일 1.0, 클럭 RC 0.0, cross cap 1.0
4. **딜레이 코너 생성**
   - `create_delay_corner -name DELAY_TYPICAL -library_set LIB_TYPICAL -rc_corner RC_TYPICAL`
5. **제약 모드 생성**
   - SDC가 있으면: `create_constraint_mode -name CONSTRAINTS -sdc_files [list $sdc_file]`
   - 없으면: `create_constraint_mode -name CONSTRAINTS`
6. **분석 뷰 생성/설정**
   - `create_analysis_view -name VIEW_TYPICAL -constraint_mode CONSTRAINTS -delay_corner DELAY_TYPICAL`
   - `set_analysis_view -setup VIEW_TYPICAL -hold VIEW_TYPICAL` (setup/hold 모두 동일 뷰)

## 생성되는 MMMC 객체
| 종류 | 이름 | 내용 |
|---|---|---|
| Library set | `LIB_TYPICAL` | `$tech_lib` 단일 타이밍 라이브러리 |
| RC corner | `RC_TYPICAL` | 27C, pre/post route RC 스케일 1.0 |
| Delay corner | `DELAY_TYPICAL` | `LIB_TYPICAL` + `RC_TYPICAL` |
| Constraint mode | `CONSTRAINTS` | 합성 SDC(있을 때) |
| Analysis view | `VIEW_TYPICAL` | setup/hold 공통 사용 |

## 에러/예외 처리
- 타이밍 라이브러리 누락: 치명적(`exit 1`)
- SDC 누락: 비치명적(경고 후 계속). 이 경우 타이밍 제약이 비어 있을 수 있어 P&R 타이밍 구동이 제한될 수 있음.

## 사용/연계 참고
- `pnr_flow.tcl`에서 `set init_mmmc_file $project_root/scripts/innovus/mmmc.tcl`로 지정되어 `init_design` 시 자동 로드됩니다.
- 멀티코너(SS/FF 등) 확장이 필요하면 이 파일에 라이브러리 셋/RC/딜레이 코너/뷰를 추가하고 `set_analysis_view`를 조정해야 합니다.
