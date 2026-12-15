# JSilicon3 멀티-PDK (045 / 090 / 180) 사용 가이드

## 1. 현재 환경 (확인된 내용)
- 워크스페이스: `C:\Users\user\Desktop\JSilicon3\JSilicon3`
- 플로우: `run_rtl2gds.csh` → Genus(synthesis) → Innovus(P&R) → GDS
- `tech/cadence.txt` 기준 로컬에 보이는 PDK:
  - `GPDK045_semi/gsclib045_all_v4.8` (stdcell: `lef/`, `gds/`, `timing/`, `qrc/` 등)
  - `GPDK045_semi/giolib045_v3.3` (IO pad 전용)
  - `gpdk045_v_6_0`, `gpdk090_v4.6`, `gpdk180_v3.3`
- 기존 상태: `gscl45nm`(FreePDK45 계열) 경로/라이브러리명이 스크립트에 하드코딩되어 있었음.

> 참고: RTL→GDS(디지털 stdcell)에는 **stdcell의 `.lib`(timing) + `.lef`(+tech LEF) + (선택) GDS/map/qrc**가 필요합니다. `giolib`는 IO 패드 라이브러리입니다.

## 2. 이번 수정으로 바뀐 구조 (PDK 스위치 방식)
PDK별 설정은 `tech/pdk_configs/*.csh` 한 곳에서 정의하고, `run_rtl2gds.csh`가 이를 `source`한 뒤 환경변수로 export → Tcl 스크립트가 env를 읽어 사용합니다.

```
JSilicon3/
  run_rtl2gds.csh                  # PDK 선택/검증/환경변수 export
  tech/
    pdk_configs/
      gpdk045.csh                  # 045 설정 (기본, gscl45nm)
      gpdk090.csh                  # 090 설정 (템플릿: 실제 lib/lef명 확인 필요)
      gpdk180.csh                  # 180 설정 (템플릿: 실제 lib/lef명 확인 필요)
    lib/  lef/  gds/               # 선택한 PDK의 lib/lef/map 배치 위치
  constraints/
    jsilicon.sdc                   # 기존(legacy) SDC
    jsilicon_gpdk045.sdc           # 045용 SDC (라이브러리/셀명 일치)
    jsilicon_gpdk090.sdc           # 090용 SDC (플레이스홀더, 확인 후 수정)
    jsilicon_gpdk180.sdc           # 180용 SDC (플레이스홀더, 확인 후 수정)
  scripts/genus/synthesis.tcl      # env(TECH_LIB/TECH_LEF/PDK_NAME) 사용
  scripts/innovus/mmmc.tcl         # env(TECH_LIB/LIB_NAME) 사용
  scripts/innovus/pnr_flow.tcl     # env(TECH_LEF/PWR/GND/CTS/FILL) 사용
  scripts/innovus/generate_gds.tcl # env(TECH_GDS_MAP) 사용
```

## 3. 사용 방법

### 3.1 기본 실행 (대화형 PDK 선택)
```tcsh
cd /path/to/JSilicon3
./run_rtl2gds.csh
# 1) gpdk045  2) gpdk090  3) gpdk180 선택
```

### 3.2 비대화형(권장, 자동화)
```tcsh
setenv PDK_NAME gpdk045   # 또는 gpdk090 / gpdk180
./run_rtl2gds.csh
```

### 3.3 수동 단계 실행 (디버그용)
```tcsh
cd /path/to/JSilicon3
source tech/pdk_configs/gpdk045.csh
# run_rtl2gds.csh와 동일하게 env export 필요 (아래 4절 참고) 후:
cd work/synthesis
genus -f ../../scripts/genus/synthesis.tcl
cd ../pnr
innovus -init ../../scripts/innovus/pnr_flow.tcl
innovus -init ../../scripts/innovus/generate_gds.tcl
```

## 4. PDK별로 반드시 맞춰야 하는 항목 (중요)
PDK를 바꾸면 “파일 경로”만이 아니라 아래가 함께 맞아야 합니다.

| 항목 | 위치 | gpdk045(현재) 예시 | 090/180에서 확인할 것 |
|---|---|---|---|
| 타이밍 라이브러리 | `tech/lib/*.lib` | `gscl45nm.lib` | 실제 stdcell .lib 파일명/코너(slow/fast/typical) |
| LEF | `tech/lef/*.lef` | `gscl45nm.lef` | tech LEF + macro LEF 분리 여부(분리 시 리스트로 로드 필요) |
| 라이브러리 논리명 | `.lib` 내부 `library(NAME)` / SDC | `gscl45nm` | .lib의 library 이름과 동일해야 함 |
| 드라이빙 셀 | SDC `set_driving_cell` | `BUFX1` | 해당 PDK에 존재하는 버퍼 셀명 |
| CTS 버퍼/인버터 | `pnr_flow.tcl` (env) | `BUFX2 BUFX4` / `INVX1 INVX2 INVX4` | PDK 셀명에 맞게 |
| 필러 셀 | `pnr_flow.tcl` (env) | `FILL*` | PDK 필러 네이밍에 맞게 |
| 전원/접지 넷명 | config/env | `vdd` / `gnd` | 라이브러리 핀명과 일치해야 함 |
| GDS layer map | `tech/gds/*.map` | (옵션) | PDK 제공 map 사용 권장 |
| QRC/PEX tech | config `QRC_TECH` | 비움(추출 생략) | 정확한 RC 추출이 필요하면 QRC tech 지정 |

확인 명령 예 (Linux/PDK 서버):
```sh
# .lib의 라이브러리 이름 확인
grep -m1 "^library" tech/lib/<your>.lib
# 버퍼/인버터/필러 셀명 확인
grep -oE 'cell\("?(BUFX?[0-9A-Z]+|INVX?[0-9A-Z]+|FILL[^"]*)"?\)' tech/lib/<your>.lib | head
```

## 5. 090 / 180을 실제로 붙이는 절차
1. PDK에서 **stdcell** 타이밍 .lib와 LEF를 골라 `JSilicon3/tech/lib`, `JSilicon3/tech/lef`에 복사(또는 심볼릭 링크).
   - 예: `tech/lib/gpdk090.lib`, `tech/lef/gpdk090.lef` (config의 `TECH_LIB/TECH_LEF`와 일치시킬 것)
2. `tech/pdk_configs/gpdk090.csh` (또는 gpdk180.csh)의 `LIB_NAME/DRV_CELL/CTS_* /FILL_CELLS/PWR_NET/GND_NET`를 실제 라이브러리에 맞게 수정.
3. `constraints/jsilicon_gpdk090.sdc`의 `-library`/`-lib_cell`/`set_operating_conditions`를 `.lib`에 맞게 수정.
4. (선택) `tech/gds/gpdk090.map`, `QRC_TECH` 지정.
5. `setenv PDK_NAME gpdk090` 후 `./run_rtl2gds.csh` 실행.

## 6. run_rtl2gds.csh가 export하는 환경변수 (Tcl이 읽음)
`PDK_NAME, PDK_LABEL, TECH_LIB, TECH_LEF, TECH_GDS_MAP, LIB_NAME, DRV_CELL, CTS_BUF_CELLS, CTS_INV_CELLS, FILL_CELLS, PWR_NET, GND_NET, QRC_TECH, DESIGN_NAME`

- `synthesis.tcl`: `TECH_LIB/TECH_LEF/PDK_NAME` 사용, SDC는 `constraints/jsilicon_${PDK_NAME}.sdc` → 없으면 `constraints/jsilicon.sdc` 순으로 탐색.
- `mmmc.tcl`: `TECH_LIB/LIB_NAME` 사용.
- `pnr_flow.tcl`: `TECH_LEF/PWR_NET/GND_NET/CTS_BUF_CELLS/CTS_INV_CELLS/FILL_CELLS` 사용.
- `generate_gds.tcl`: `TECH_GDS_MAP/QRC_TECH` 사용.

## 7. 알려진 주의사항 / 한계
- `gpdk090.csh`, `gpdk180.csh`, 대응 SDC는 **템플릿**입니다. 실제 GPDK090/180 stdcell의 라이브러리/셀 이름은 배포본에 따라 다르므로 `.lib` 기준으로 반드시 확인 후 수정해야 합니다 (현재 워크스페이스에는 045 gscl45nm lib/lef만 존재).
- LEF가 `tech.lef` + `cell.lef`처럼 분리된 PDK는 `pnr_flow.tcl`의 LEF 로드 부분을 리스트 처리로 확장해야 합니다(필요 시 `TECH_LEF`를 공백 구분 리스트로 넣고 `read_physical`/init 변수 처리).
- 코너가 복수(slow/fast)인 PDK는 `mmmc.tcl`을 확장해 multi-corner view를 구성하세요(현재는 단일 typical view).
- `create_scripts.py`는 레거시 생성기이며 현재 `run_rtl2gds.csh`는 “기존 Tcl 사용”으로 동작합니다(재생성 시 하드코딩이 다시 덮어쓸 수 있으니 주의).
- 전원/접지 핀명이 `vdd/gnd`가 아닌 PDK(예: `VDD/VSS`)는 config와 라이브러리 핀명 모두 일치시켜야 합니다.
