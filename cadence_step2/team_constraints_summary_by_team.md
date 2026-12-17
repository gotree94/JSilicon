# 팀별(Team1~6) 제약(Constraints) 항목별 값 정리

기준 경로: `C:\Users\Administrator\Desktop\cadence_step2\cadence_step2`

> 아래 표는 각 팀의 SDC(`team*/constraints/*.sdc`)를 기준으로 정리한 값입니다. “의미” 컬럼은 요청하신 항목 설명 템플릿을 그대로 반영했습니다.

## 공통(의미) 템플릿

| 항목 | 값 | 의미 |
|---|---|---|
| 클럭 주기 | (팀별) | (예: 10.0 ns → 100 MHz 형태로 표기) |
| 클럭 uncertainty | (팀별) | 지터 + 스큐 마진 |
| 클럭 transition | (팀별) | 이상적(ideal) 클럭 슬루 |
| 소스 latency | (팀별) | 클럭 소스 → 클럭 포트 지연 |
| 입력 지연 | (팀별) | 외부 회로가 데이터를 내보내는 시간 |
| 출력 지연 | (팀별) | 외부 회로가 데이터를 필요로 하는 시간 |
| 입력 구동 셀 | (팀별) | 입력 구동(드라이버) 셀 설정 |
| 출력 부하 | (팀별) | 출력 핀 로드 |
| max transition | (팀별) | 설계 전체 슬루 상한 |
| max fanout | (팀별) | 팬아웃 상한 |
| max / min cap | (팀별) | 출력 포트 커패시턴스 범위 |
| 동작 조건 | (팀별) | 동작 코너/조건 |
| 면적 목표 | (팀별) | 면적 목표 제약 |
| False path | (팀별) | 비동기/제외 경로 |

---

## team1 — FACT_TOP (`team1/constraints/fact_top.sdc`)

- 설계/클럭 포트: `CLK` (SDC: `create_clock -name CLK -period 20.0 [get_ports CLK]`)
- 리셋/false path: `RESETN` 존재 시 `set_false_path -from [get_ports RESETN]` 및 해당 입력 delay 제거
- SRC(관찰): `team1/src/`에 `FACT_ALU.v, FACT_FSM.v, FACT_INPUT_CTRL.v, FACT_REG.v, FACT_SEG_CTRL.v, FACT_STEP_MOTOR.v, FACT_TIMER.v, FACT_TOP.v` 존재 (RTL 소스 기준).

| 항목 | SRC에서 요구/관찰(요약) | 최종(제약/적용값, SDC 기준) | 의미 |
|---|---|---|---|
| 클럭 주기 | RTL 동작 기준 `CLK` 사용(세부 주파수는 상위 제약으로 확정) | `20.0 ns` (50 MHz), `create_clock -name CLK -period 20.0 [get_ports CLK]` | 타깃 동작 주기 |
| 클럭 uncertainty | — (타이밍 마진은 제약에서 정의) | `0.8 ns` (`set_clock_uncertainty 0.8`) | 지터 + 스큐 마진 |
| 클럭 transition | — | `0.3 ns` (`set_clock_transition 0.3`) | 이상적(ideal) 클럭 슬루 |
| 소스 latency | — | `min 0.5 ns / max 1.0 ns` (`-source -min 0.5 -max 1.0`) | 클럭 소스→포트 지연 |
| 입력 지연 | 외부 입출력 타이밍은 보드/상위 인터페이스 가정에 따름(소스 내 고정 수치 명시보다 제약 중심) | `max 8.0 ns / min 1.0 ns` (`set_input_delay ...`, `CLK/RESETN` 처리) | 외부가 데이터를 내보내는 시간 가정 |
| 출력 지연 | — | `max 8.0 ns / min 1.0 ns` (`set_output_delay ...`) | 외부가 데이터를 필요로 하는 시간 가정 |
| 입력 구동 셀 | — | `BUFX1` (library `gscl45nm`) (`set_driving_cell -lib_cell BUFX1`) | 입력 구동 모델 |
| 출력 부하 | — | `0.05 pF (50 fF)` (`set_load 0.05 [all_outputs]`) | 출력 핀 로드 |
| max transition | — | `1.0 ns` (`set_max_transition 1.0`) | 설계 전체 슬루 상한 |
| max fanout | — | `30` (`set_max_fanout 30`) | 팬아웃 상한 |
| max / min cap | — | `max 1.0 pF / min 0.01 pF` (outputs) | 출력 포트 커패시턴스 범위 |
| 동작 조건 | — | `TYPICAL (min=max, gscl45nm)` | 동작 코너/조건 |
| 면적 목표 | — | `set_max_area 0` | 최소 면적 지향 |
| False path | `RESETN` 비동기 성격(일반적) → 제약에서 제외 | `RESETN` 존재 시 `set_false_path -from [get_ports RESETN]` | 비동기 리셋 경로 제외 |

| 항목 | 값(팀1 실제, SDC) | 의미 |
|---|---|---|
| 클럭 주기 | `20.0 ns` (50 MHz) | `create_clock CLK` 주기 20.0 ns |
| 클럭 uncertainty | `0.8 ns` | 지터 + 스큐 마진 (`set_clock_uncertainty 0.8`) |
| 클럭 transition | `0.3 ns` | 이상적(ideal) 클럭 슬루 (`set_clock_transition 0.3`) |
| 소스 latency | `min 0.5 ns / max 1.0 ns` | 클럭 소스 → 클럭 포트 지연 (`-source -min 0.5`, `-max 1.0`) |
| 입력 지연 | `max 8.0 ns / min 1.0 ns` | 외부 회로가 데이터를 내보내는 시간 (`set_input_delay ... max 8.0 / min 1.0`, `CLK/RESETN` 관련 입력 delay 처리 포함) |
| 출력 지연 | `max 8.0 ns / min 1.0 ns` | 외부 회로가 데이터를 필요로 하는 시간 (`set_output_delay ... max 8.0 / min 1.0`) |
| 입력 구동 셀 | `BUFX1` (library `gscl45nm`) | 입력 드라이버 모델 (`set_driving_cell -lib_cell BUFX1 -library gscl45nm`) |
| 출력 부하 | `0.05 pF (50 fF)` | 출력 핀 로드 (`set_load 0.05 [all_outputs]`) |
| max transition | `1.0 ns` | 설계 전체 슬루 상한 (`set_max_transition 1.0`) |
| max fanout | `30` | 팬아웃 상한 (`set_max_fanout 30`) |
| max / min cap | `max 1.0 pF / min 0.01 pF` | 출력 포트 커패시턴스 범위 (`set_max_capacitance 1.0`, `set_min_capacitance 0.01` on outputs) |
| 동작 조건 | `TYPICAL (min=max, library gscl45nm)` | `set_operating_conditions -min TYPICAL -max TYPICAL -min_library gscl45nm -max_library gscl45nm` |
| 면적 목표 | `set_max_area 0` | 가능한 한 최소 면적 목표 (`set_max_area 0`) |
| False path | `RESETN`에서 출발하는 경로(존재 시) | `set_false_path -from [get_ports RESETN]` (RESETN 포트가 있을 때) |

### `team1/logs`, `team1/reports`, `team1/results`로 “SDC 제약 vs 최종 결과” 확인 방법(근거 파일)
아래는 해당 폴더에서 **어떤 파일을 열어 무엇을 대조**할 수 있는지 정리한 것(팀1 기준).

| 확인하려는 SDC/제약 항목 | 주로 볼 파일(팀1) | 확인 내용(발췌 예시/방법) |
|---|---|---|
| 클럭 정의/타이밍 요약(Setup/Hold 관점) | `reports/pnr/timing_setup.rpt`, `reports/pnr/timing_hold.rpt`, `reports/pnr/timing_summary.rpt`, `reports/final/timing_summary.rpt` | 외부 delay/uncertainty/phase 반영된 required/arrival/slack, 경로 예시. 팀1 발췌: setup 예시 다수 **MET**(예: `LED[5]` Slack ~9.535ns), hold 예시 다수 **VIOLATED**(예: `U_FACT_TIMER/debounce_count_reg[14]/D` Slack **-0.806ns**, `heartbeat_count_reg[31]/D` **-0.804ns**). |
| 전체 제약 위반 요약(Setup/Hold/transition/cap/skew 등) | `reports/pnr/violations.rpt` | `max_delay/setup`: No paths, `clock_period`: No paths, `skew`: No paths, `pulse_width`: No violating Checks, `max_transition`: No Violations. `max_capacitance`: 여러 핀 **Slack < 0** 목록(예: `reset_sync_reg[1]/Q` Required 0.000 Actual 0.133 Slack **-0.133** 등 다수). **min capacitance(0.01pF) 전용 표기가 따로 없으면** 해당 rpt 표 형식으로 간접 확인 필요(위반 항목 존재 여부는 rpt 검색). |
| 합성/배치-배선 후 요약(인스턴스, 진행 상태) | `reports/synthesis/summary.rpt`, `reports/synthesis/qor.rpt`, `reports/pnr/summary.rpt`, `reports/final/summary.rpt` | 구현 규모/상태(팀1 `final/summary.rpt` 발췌: Routed, `# Instances: 1392`). |
| 면적/전력(간접 참고) | `reports/synthesis/area.rpt,power.rpt`, `reports/pnr/area_final.rpt,power_final.rpt`, `reports/final/area.rpt,power.rpt` | `set_max_area 0`은 “목표/제약 의도”이며, 실제 면적 수치는 위 rpt에 기록(수치 상세는 파일별 확인). |
| DRC/LVS/GDS 결과(물리 검증) | `logs/drc.log`, `logs/lvs.log`, `logs/gds.log`, `reports/drc/*.rpt`, `results/lvs/lvs_summary.rpt`, `results/lvs/connectivity.rpt`, `results/gds/FACT_TOP.gds` | SDC 타이밍/드라이브/부하 제약의 “직접 통과/실패 숫자”라기보다 물리 검증 결과. 팀1 예: `results/lvs/lvs_summary.rpt` 존재(내용 확인 필요), DRC rpt 다수 존재. |
| SDF/넷리스트/DEF 등 산출물(교차 확인용) | `results/extraction/FACT_TOP.sdf`, `results/netlist/*.v`, `results/def/FACT_TOP.def`, `results/timing/FACT_TOP_synth.sdf` | 타이밍 백어노테이션/최종 넷리스트·배치 정보로 제약 반영 흔적 추적 가능(직접 “제약값 표기”라기보다 검증 입력물). |
| 플로우 진행 로그 | `logs/flow_summary.log`, `logs/synthesis.log`, `logs/pnr.log` | 단계별 실행/경고/에러 이력(제약 적용 과정 이슈 확인). |

> 요약(팀1, 위 발췌 기준): **Setup(외부 지연 기준 경로 예시)은 MET 여유 존재**로 보이나, **Hold 위반이 reports/pnr/timing_hold.rpt에 다수 관찰**됨(예: 수 nsec 단위 음수 slack). **max_transition 위반 없음**, **max_capacitance 위반 다수**(violations.rpt). `max_delay/setup`, `clock_period`, `skew`, `pulse_width`는 violations.rpt상 위반 없음으로 기재. DRC/LVS/GDS는 파일은 있으나 “통과/실패 최종 판정 문구”는 해당 로그/rpt를 열어 별도 확인 필요.

---

## team2 — Extended_ALU (`team2/constraints/extended_alu.sdc`)

- 설계/클럭 포트: `CLK`
- 리셋/false path: `RESETN` 존재 시 false path 및 입력 delay 제거
- SRC(관찰): `team2/src/`에 `ALU_D.V, B2D.v, CH3_RS232.v, CH3_RS232_TOP.V, Extended_ALU.V, RS232_TOP.V, SEG_DISP_DEC.V` 존재.

| 항목 | SRC에서 요구/관찰(요약) | 최종(제약/적용값, SDC 기준) | 의미 |
|---|---|---|---|
| 클럭 주기 | RTL은 `CLK` 기반 동작(상위 타이밍은 제약으로 확정) | `20.0 ns` (50 MHz), `create_clock -name CLK -period 20.0 [get_ports CLK]` | 타깃 동작 주기 |
| 클럭 uncertainty | — | `0.8 ns` (`set_clock_uncertainty 0.8`) | 지터 + 스큐 마진 |
| 클럭 transition | — | `0.3 ns` (`set_clock_transition 0.3`) | 이상적(ideal) 클럭 슬루 |
| 소스 latency | — | `min 0.5 ns / max 1.0 ns` (`-source -min 0.5 -max 1.0`) | 클럭 소스→포트 지연 |
| 입력 지연 | 외부 인터페이스 타이밍은 제약 값으로 가정 | `max 8.0 ns / min 1.0 ns` (`set_input_delay ...`, `CLK/RESETN` 처리) | 외부 입력 데이터 도착 가정 |
| 출력 지연 | — | `max 8.0 ns / min 1.0 ns` (`set_output_delay ...`) | 외부가 요구하는 출력 시점 가정 |
| 입력 구동 셀 | — | `BUFX1` (library `gscl45nm`) | 입력 구동 모델 |
| 출력 부하 | — | `0.05 pF (50 fF)` (`set_load 0.05`) | 출력 핀 로드 |
| max transition | — | `1.0 ns` (`set_max_transition 1.0`) | 설계 전체 슬루 상한 |
| max fanout | — | `30` (`set_max_fanout 30`) | 팬아웃 상한 |
| max / min cap | — | `max 1.0 pF / min 0.01 pF` (outputs) | 출력 포트 커패시턴스 범위 |
| 동작 조건 | — | `TYPICAL (min=max, gscl45nm)` | 동작 코너/조건 |
| 면적 목표 | — | `set_max_area 0` | 최소 면적 지향 |
| False path | `RESETN` 비동기 성격 → 제약 제외 | `RESETN` 존재 시 `set_false_path -from [get_ports RESETN]` | 비동기 리셋 경로 제외 |

| 항목 | 값(팀2 실제, SDC) | 의미 |
|---|---|---|
| 클럭 주기 | `20.0 ns` (50 MHz) | `create_clock CLK` 주기 20.0 ns |
| 클럭 uncertainty | `0.8 ns` | 지터 + 스큐 마진 (`set_clock_uncertainty 0.8`) |
| 클럭 transition | `0.3 ns` | 이상적(ideal) 클럭 슬루 (`set_clock_transition 0.3`) |
| 소스 latency | `min 0.5 ns / max 1.0 ns` | 클럭 소스 → 클럭 포트 지연 (`-source -min 0.5`, `-max 1.0`) |
| 입력 지연 | `max 8.0 ns / min 1.0 ns` | 외부 회로가 데이터를 내보내는 시간 (`set_input_delay ... max 8.0 / min 1.0`, `CLK/RESETN` 처리 포함) |
| 출력 지연 | `max 8.0 ns / min 1.0 ns` | 외부 회로가 데이터를 필요로 하는 시간 (`set_output_delay ... max 8.0 / min 1.0`) |
| 입력 구동 셀 | `BUFX1` (library `gscl45nm`) | 입력 드라이버 모델 (`set_driving_cell -lib_cell BUFX1`) |
| 출력 부하 | `0.05 pF (50 fF)` | 출력 핀 로드 (`set_load 0.05`) |
| max transition | `1.0 ns` | 설계 전체 슬루 상한 (`set_max_transition 1.0`) |
| max fanout | `30` | 팬아웃 상한 (`set_max_fanout 30`) |
| max / min cap | `max 1.0 pF / min 0.01 pF` | 출력 포트 커패시턴스 범위 (`set_max_capacitance 1.0`, `set_min_capacitance 0.01`) |
| 동작 조건 | `TYPICAL (min=max, library gscl45nm)` | `set_operating_conditions -min TYPICAL -max TYPICAL` |
| 면적 목표 | `set_max_area 0` | 가능한 한 최소 면적 목표 (`set_max_area 0`) |
| False path | `RESETN`에서 출발하는 경로(존재 시) | `set_false_path -from [get_ports RESETN]` |

### `team2/logs`, `team2/reports`, `team2/results`로 “SDC 제약 vs 최종 결과” 확인 방법(근거 파일)
| 확인 항목 | 주로 볼 파일(팀2) | 확인 내용(발췌 예시/방법) |
|---|---|---|
| Setup/Hold/타이밍 요약 | `reports/pnr/timing_setup.rpt`, `reports/pnr/timing_hold.rpt`, `reports/pnr/timing_summary.rpt`, `reports/final/timing_summary.rpt` | required/arrival/slack. 팀2 발췌: setup 예시 `Z[3]` **MET**, Slack **1.767ns** (외부 지연/불확실성 반영). hold 예시 `d/U_RS_232/CNT_TX_BIT_RATE_reg[5]/D` **VIOLATED**, Slack **-0.952ns**. |
| 제약 위반 종합 | `reports/pnr/violations.rpt` | `max_delay/setup`, `clock_period`, `skew`, `pulse_width`, `max_transition`: 위반 없음 기재. `max_capacitance` 위반 다수(파일 내 목록) — 상세는 rpt 확인. |
| 요약/규모 | `reports/synthesis/*`, `reports/pnr/summary.rpt`, `reports/final/summary.rpt` | `final/summary.rpt` 발췌: Routed, Design **Extended_ALU**, **# Instances 1272**. |
| 면적/전력 | `reports/*/area*.rpt`, `power*.rpt` | 수치 상세는 파일 확인. |
| 물리 검증 | `logs/drc.log,lvs.log,gds.log`, `reports/drc/*`, `results/lvs/*`, `results/gds/*` | DRC/LVS/GDS 결과(팀1과 동일 방식). |
| 산출물 | `results/netlist/*`, `results/def/*`, `results/extraction/*.sdf` 등 | 타이밍/넷리스트 교차 확인. |

> 팀2 발췌 요약: setup 경로 예시 **MET**(여유 작게 양수), hold 경로 예시 **VIOLATED**(음수 slack), violations상 setup/clock_period/skew/pulse_width/max_transition 위반 없음·**max_cap 위반 다수** 관찰.

---

## team3 — Output_Top (`team3/constraints/output_top.sdc`)

- 설계/클럭 포트: `iCLK` (SDC 주석상 타깃 10 MHz / 100.0 ns). SDC 파일은 `create_clock -name CLK -period 100.0 [get_ports CLK]`로 작성되어 있어 **포트명 불일치 가능성** 있음(실제 RTL은 `Output_Top.v` 등에서 확인 필요).
- 리셋/false path: `rstn_i` 존재 시 false path 및 입력 delay 제거
- SRC(관찰): `team3/src/`에 `ALU2.v, ALUConvRS.v, BCDCONVERTER.v, CH3_RS232.v, CH3_RS232_TOP.v, Converter.v, converter_bit2ascii.v, Converter_TOP.v, Decimal_Digit.v, Output_Top.v` 존재.

| 항목 | SRC에서 요구/관찰(요약) | 최종(제약/적용값, SDC 기준) | 의미 |
|---|---|---|---|
| 클럭 주기 | RTL 내 클럭 포트 명칭/동작은 소스 확인 필요(주석상 10 MHz 목표) | `100.0 ns` (10 MHz), `create_clock CLK` 기간 100.0 ns | 타깃 동작 주기 |
| 클럭 uncertainty | — | `0.8 ns` (`set_clock_uncertainty 0.8`) | 지터 + 스큐 마진 |
| 클럭 transition | — | `0.3 ns` (`set_clock_transition 0.3`) | 이상적(ideal) 클럭 슬루 |
| 소스 latency | — | `min 0.5 ns / max 1.0 ns` (`-source -min 0.5 -max 1.0`) | 클럭 소스→포트 지연 |
| 입력 지연 | 외부 인터페이스는 제약 가정(느린 클럭에 맞춰 여유 큼) | `max 40.0 ns / min 1.0 ns` (`set_input_delay ...`, `CLK/rstn_i` 처리) | 외부 입력 데이터 도착 가정 |
| 출력 지연 | — | `max 40.0 ns / min 1.0 ns` (`set_output_delay ...`) | 외부가 요구하는 출력 시점 가정 |
| 입력 구동 셀 | — | `BUFX1` (library `gscl45nm`) | 입력 구동 모델 |
| 출력 부하 | — | `0.05 pF (50 fF)` (`set_load 0.05`) | 출력 핀 로드 |
| max transition | — | `1.0 ns` (`set_max_transition 1.0`) | 설계 전체 슬루 상한 |
| max fanout | — | `30` (`set_max_fanout 30`) | 팬아웃 상한 |
| max / min cap | — | `max 1.0 pF / min 0.01 pF` (outputs) | 출력 포트 커패시턴스 범위 |
| 동작 조건 | — | `TYPICAL (min=max, gscl45nm)` | 동작 코너/조건 |
| 면적 목표 | — | `set_max_area 0` | 최소 면적 지향 |
| False path | `rstn_i` 비동기 성격 → 제약 제외 | `rstn_i` 존재 시 `set_false_path -from [get_ports rstn_i]` | 비동기 리셋 경로 제외 |

| 항목 | 값(팀3 실제, SDC) | 의미 |
|---|---|---|
| 클럭 주기 | `100.0 ns` (10 MHz) | `create_clock CLK` 주기 100.0 ns |
| 클럭 uncertainty | `0.8 ns` | 지터 + 스큐 마진 (`set_clock_uncertainty 0.8`) |
| 클럭 transition | `0.3 ns` | 이상적(ideal) 클럭 슬루 (`set_clock_transition 0.3`) |
| 소스 latency | `min 0.5 ns / max 1.0 ns` | 클럭 소스 → 클럭 포트 지연 (`-source -min 0.5`, `-max 1.0`) |
| 입력 지연 | `max 40.0 ns / min 1.0 ns` | 외부 회로가 데이터를 내보내는 시간 (`set_input_delay ... max 40.0 / min 1.0`, `CLK/rstn_i` 처리 포함) |
| 출력 지연 | `max 40.0 ns / min 1.0 ns` | 외부 회로가 데이터를 필요로 하는 시간 (`set_output_delay ... max 40.0 / min 1.0`) |
| 입력 구동 셀 | `BUFX1` (library `gscl45nm`) | 입력 드라이버 모델 (`set_driving_cell -lib_cell BUFX1`) |
| 출력 부하 | `0.05 pF (50 fF)` | 출력 핀 로드 (`set_load 0.05`) |
| max transition | `1.0 ns` | 설계 전체 슬루 상한 (`set_max_transition 1.0`) |
| max fanout | `30` | 팬아웃 상한 (`set_max_fanout 30`) |
| max / min cap | `max 1.0 pF / min 0.01 pF` | 출력 포트 커패시턴스 범위 (`set_max_capacitance 1.0`, `set_min_capacitance 0.01`) |
| 동작 조건 | `TYPICAL (min=max, library gscl45nm)` | `set_operating_conditions -min TYPICAL -max TYPICAL` |
| 면적 목표 | `set_max_area 0` | 가능한 한 최소 면적 목표 (`set_max_area 0`) |
| False path | `rstn_i`에서 출발하는 경로(존재 시) | `set_false_path -from [get_ports rstn_i]` |

### `team3/logs`, `team3/reports`, `team3/results`로 “SDC 제약 vs 최종 결과” 확인 방법(근거 파일)
| 확인 항목 | 주로 볼 파일(팀3) | 확인 내용(발췌 예시/방법) |
|---|---|---|
| Setup/Hold/타이밍 요약 | `reports/pnr/timing_setup.rpt`, `timing_hold.rpt`, `timing_summary.rpt`, `reports/final/timing_summary.rpt` | 팀3 발췌: setup 예시 `SEL_reg[1]/D` 관련 경로 **MET**, Slack **53.835ns** (긴 주기 100ns 반영). hold 예시 `CNT_CLK_reg[2]/D` **VIOLATED**, Slack **-0.776ns**. |
| 제약 위반 종합 | `reports/pnr/violations.rpt` | `max_delay/setup`, `clock_period`, `skew`, `pulse_width`, `max_transition`: 위반 없음 기재. `max_capacitance` 위반 다수(파일 확인). |
| 요약/규모 | `reports/final/summary.rpt` 등 | `final/summary.rpt` 발췌: Routed, Design **Output_Top**, **# Instances 543**. |
| 면적/전력, 물리검증, 산출물 | 팀1/2와 동일 범주(`reports/*`, `logs/*`, `results/*`) | SDF/넷리스트/DEF/GDS/LVS/DRC로 교차 확인. |

> 팀3 발췌 요약: setup 여유 매우 큼(MET), hold 일부 **VIOLATED**(음수 slack), violations상 setup 계열·clock_period·skew·pulse_width·max_transition 위반 없음·**max_cap 위반 다수**.

---

## team4 — WATCH_TEST (`team4/constraints/watch_test.sdc`)

- 설계/클럭 포트: `CLK`
- 리셋/false path: `RESETN` 존재 시 false path 및 입력 delay 제거
- SRC(관찰): `team4/src/`에 `WATCH_TEST.v` 존재.

| 항목 | SRC에서 요구/관찰(요약) | 최종(제약/적용값, SDC 기준) | 의미 |
|---|---|---|---|
| 클럭 주기 | RTL 단일 파일 기반, `CLK` 입력 사용(타깃 주파수는 제약 확정) | `20.0 ns` (50 MHz), `create_clock CLK` 기간 20.0 ns | 타깃 동작 주기 |
| 클럭 uncertainty | — | `0.8 ns` (`set_clock_uncertainty 0.8`) | 지터 + 스큐 마진 |
| 클럭 transition | — | `0.3 ns` (`set_clock_transition 0.3`) | 이상적(ideal) 클럭 슬루 |
| 소스 latency | — | `min 0.5 ns / max 1.0 ns` (`-source -min 0.5 -max 1.0`) | 클럭 소스→포트 지연 |
| 입력 지연 | 외부 인터페이스 가정은 제약 값 적용 | `max 8.0 ns / min 1.0 ns` (`set_input_delay ...`, `CLK/RESETN` 처리) | 외부 입력 데이터 도착 가정 |
| 출력 지연 | — | `max 8.0 ns / min 1.0 ns` (`set_output_delay ...`) | 외부가 요구하는 출력 시점 가정 |
| 입력 구동 셀 | — | `BUFX1` (library `gscl45nm`) | 입력 구동 모델 |
| 출력 부하 | — | `0.05 pF (50 fF)` (`set_load 0.05`) | 출력 핀 로드 |
| max transition | — | `1.0 ns` (`set_max_transition 1.0`) | 설계 전체 슬루 상한 |
| max fanout | — | `30` (`set_max_fanout 30`) | 팬아웃 상한 |
| max / min cap | — | `max 1.0 pF / min 0.01 pF` (outputs) | 출력 포트 커패시턴스 범위 |
| 동작 조건 | — | `TYPICAL (min=max, gscl45nm)` | 동작 코너/조건 |
| 면적 목표 | — | `set_max_area 0` | 최소 면적 지향 |
| False path | `RESETN` 비동기 성격 → 제약 제외 | `RESETN` 존재 시 `set_false_path -from [get_ports RESETN]` | 비동기 리셋 경로 제외 |

| 항목 | 값(팀4 실제, SDC) | 의미 |
|---|---|---|
| 클럭 주기 | `20.0 ns` (50 MHz) | `create_clock CLK` 주기 20.0 ns |
| 클럭 uncertainty | `0.8 ns` | 지터 + 스큐 마진 (`set_clock_uncertainty 0.8`) |
| 클럭 transition | `0.3 ns` | 이상적(ideal) 클럭 슬루 (`set_clock_transition 0.3`) |
| 소스 latency | `min 0.5 ns / max 1.0 ns` | 클럭 소스 → 클럭 포트 지연 (`-source -min 0.5`, `-max 1.0`) |
| 입력 지연 | `max 8.0 ns / min 1.0 ns` | 외부 회로가 데이터를 내보내는 시간 (`set_input_delay ... max 8.0 / min 1.0`, `CLK/RESETN` 처리 포함) |
| 출력 지연 | `max 8.0 ns / min 1.0 ns` | 외부 회로가 데이터를 필요로 하는 시간 (`set_output_delay ... max 8.0 / min 1.0`) |
| 입력 구동 셀 | `BUFX1` (library `gscl45nm`) | 입력 드라이버 모델 (`set_driving_cell -lib_cell BUFX1`) |
| 출력 부하 | `0.05 pF (50 fF)` | 출력 핀 로드 (`set_load 0.05`) |
| max transition | `1.0 ns` | 설계 전체 슬루 상한 (`set_max_transition 1.0`) |
| max fanout | `30` | 팬아웃 상한 (`set_max_fanout 30`) |
| max / min cap | `max 1.0 pF / min 0.01 pF` | 출력 포트 커패시턴스 범위 (`set_max_capacitance 1.0`, `set_min_capacitance 0.01`) |
| 동작 조건 | `TYPICAL (min=max, library gscl45nm)` | `set_operating_conditions -min TYPICAL -max TYPICAL` |
| 면적 목표 | `set_max_area 0` | 가능한 한 최소 면적 목표 (`set_max_area 0`) |
| False path | `RESETN`에서 출발하는 경로(존재 시) | `set_false_path -from [get_ports RESETN]` |

### `team4/logs`, `team4/reports`, `team4/results`로 “SDC 제약 vs 최종 결과” 확인 방법(근거 파일)
| 확인 항목 | 주로 볼 파일(팀4) | 확인 내용(발췌 예시/방법) |
|---|---|---|
| Setup/Hold/타이밍 요약 | `reports/pnr/timing_setup.rpt`, `timing_hold.rpt`, `reports/final/timing_summary.rpt` 등 | 팀4 발췌: setup 예시 `U_DISPLAY/SEG_DATA_reg[4]/D` 관련 **MET**, Slack **1.604ns**. hold 예시 `U_STOPWATCH/SW_HOUR_reg[0]/D` **VIOLATED**, Slack **-0.996ns**. |
| 제약 위반 종합 | `reports/pnr/violations.rpt` | `max_delay/setup`, `clock_period`, `skew`, `pulse_width`: 위반 없음 기재. `max_transition`, `max_capacitance` 등은 파일 하단/전체에서 확인(요약 발췌 범위 밖이면 rpt 전체 검색). |
| 요약/규모 | `reports/final/summary.rpt` | Routed, Design **WATCH_TEST**, **# Instances 3561**. |
| 면적/전력, 물리검증, 산출물 | `reports/*`, `logs/*`, `results/*` | 팀1~3과 동일 절차로 DRC/LVS/GDS/SDF/넷리스트 확인. |

> 팀4 발췌 요약: setup 예시 **MET**(여유 소폭), hold 예시 **VIOLATED**(음수 slack). UDPATE(update) 관점: “SDC 수치” 자체는 제약 파일이 기준이고, **최종 구현 타이밍 적합성**은 `timing_*.rpt`/`violations.rpt`로 확인(hold 위반 존재).

---

## team5 — bam (`team5/constraints/bam.sdc`)

- 설계/클럭 포트: `CLK`
- 리셋/false path: `RESETN` 존재 시 false path 및 입력 delay 제거
- SRC(관찰): `team5/src/`에 `bam.v` 존재.

| 항목 | SRC에서 요구/관찰(요약) | 최종(제약/적용값, SDC 기준) | 의미 |
|---|---|---|---|
| 클럭 주기 | RTL 단일 모듈 기준 `CLK` 동작(목표 주파수는 제약 확정) | `20.0 ns` (50 MHz), `create_clock CLK` 기간 20.0 ns | 타깃 동작 주기 |
| 클럭 uncertainty | — | `0.8 ns` (`set_clock_uncertainty 0.8`) | 지터 + 스큐 마진 |
| 클럭 transition | — | `0.3 ns` (`set_clock_transition 0.3`) | 이상적(ideal) 클럭 슬루 |
| 소스 latency | — | `min 0.5 ns / max 1.0 ns` (`-source -min 0.5 -max 1.0`) | 클럭 소스→포트 지연 |
| 입력 지연 | 외부 인터페이스 가정은 제약 값 적용 | `max 8.0 ns / min 1.0 ns` (`set_input_delay ...`, `CLK/RESETN` 처리) | 외부 입력 데이터 도착 가정 |
| 출력 지연 | — | `max 8.0 ns / min 1.0 ns` (`set_output_delay ...`) | 외부가 요구하는 출력 시점 가정 |
| 입력 구동 셀 | — | `BUFX1` (library `gscl45nm`) | 입력 구동 모델 |
| 출력 부하 | — | `0.05 pF (50 fF)` (`set_load 0.05`) | 출력 핀 로드 |
| max transition | — | `1.0 ns` (`set_max_transition 1.0`) | 설계 전체 슬루 상한 |
| max fanout | — | `30` (`set_max_fanout 30`) | 팬아웃 상한 |
| max / min cap | — | `max 1.0 pF / min 0.01 pF` (outputs) | 출력 포트 커패시턴스 범위 |
| 동작 조건 | — | `TYPICAL (min=max, gscl45nm)` | 동작 코너/조건 |
| 면적 목표 | — | `set_max_area 0` | 최소 면적 지향 |
| False path | `RESETN` 비동기 성격 → 제약 제외 | `RESETN` 존재 시 `set_false_path -from [get_ports RESETN]` | 비동기 리셋 경로 제외 |

| 항목 | 값(팀5 실제, SDC) | 의미 |
|---|---|---|
| 클럭 주기 | `20.0 ns` (50 MHz) | `create_clock CLK` 주기 20.0 ns |
| 클럭 uncertainty | `0.8 ns` | 지터 + 스큐 마진 (`set_clock_uncertainty 0.8`) |
| 클럭 transition | `0.3 ns` | 이상적(ideal) 클럭 슬루 (`set_clock_transition 0.3`) |
| 소스 latency | `min 0.5 ns / max 1.0 ns` | 클럭 소스 → 클럭 포트 지연 (`-source -min 0.5`, `-max 1.0`) |
| 입력 지연 | `max 8.0 ns / min 1.0 ns` | 외부 회로가 데이터를 내보내는 시간 (`set_input_delay ... max 8.0 / min 1.0`, `CLK/RESETN` 처리 포함) |
| 출력 지연 | `max 8.0 ns / min 1.0 ns` | 외부 회로가 데이터를 필요로 하는 시간 (`set_output_delay ... max 8.0 / min 1.0`) |
| 입력 구동 셀 | `BUFX1` (library `gscl45nm`) | 입력 드라이버 모델 (`set_driving_cell -lib_cell BUFX1`) |
| 출력 부하 | `0.05 pF (50 fF)` | 출력 핀 로드 (`set_load 0.05`) |
| max transition | `1.0 ns` | 설계 전체 슬루 상한 (`set_max_transition 1.0`) |
| max fanout | `30` | 팬아웃 상한 (`set_max_fanout 30`) |
| max / min cap | `max 1.0 pF / min 0.01 pF` | 출력 포트 커패시턴스 범위 (`set_max_capacitance 1.0`, `set_min_capacitance 0.01`) |
| 동작 조건 | `TYPICAL (min=max, library gscl45nm)` | `set_operating_conditions -min TYPICAL -max TYPICAL` |
| 면적 목표 | `set_max_area 0` | 가능한 한 최소 면적 목표 (`set_max_area 0`) |
| False path | `RESETN`에서 출발하는 경로(존재 시) | `set_false_path -from [get_ports RESETN]` |

### `team5/logs`, `team5/reports`, `team5/results`로 “SDC 제약 vs 최종 결과” 확인 방법(근거 파일)
| 확인 항목 | 주로 볼 파일(팀5) | 확인 내용(발췌 예시/방법) |
|---|---|---|
| Setup/Hold/타이밍 요약 | `reports/pnr/timing_setup.rpt`, `timing_hold.rpt`, `reports/final/timing_summary.rpt` 등 | 팀5 발췌: setup 예시 `UCNT_reg[0]/D` **MET**, Slack **2.468ns**. hold 예시 `CNT_SOUND_reg[7]/D` **VIOLATED**, Slack **-0.904ns**. |
| 제약 위반 종합 | `reports/pnr/violations.rpt` | `max_delay/setup`, `clock_period`, `skew`, `pulse_width`: 위반 없음 기재. `max_transition`/`max_capacitance`는 rpt 전체 확인 권장(발췌는 상단 요약 위주). |
| 요약/규모 | `reports/final/summary.rpt` | Routed, Design **bam**, **# Instances 797**. |
| 면적/전력, 물리검증, 산출물 | `reports/*`, `logs/*`, `results/*` | DRC/LVS/GDS, SDF/넷리스트/DEF로 교차 확인. |

> 팀5 발췌 요약: setup 예시 **MET**, hold 예시 **VIOLATED**(음수 slack). SDC 값 준수 여부는 제약 파일 기준이며, 최종 타이밍 적합성은 위 rpt로 판정.

---

## team6 — DOOR_LOCK (`team6/constraints/door_lock.sdc`)

- 설계/클럭 포트: `CLK`
- 리셋/false path: `RESETN` 존재 시 false path 및 입력 delay 제거
- SRC(관찰): `team6/src/`에 `buzzer.v, DOOR_LOCK.v, lcd.v, pw_compare.v, pw_input.v` 존재.

| 항목 | SRC에서 요구/관찰(요약) | 최종(제약/적용값, SDC 기준) | 의미 |
|---|---|---|---|
| 클럭 주기 | RTL 다중 모듈 구성, `CLK` 기준 동작(목표 주파수는 제약 확정) | `20.0 ns` (50 MHz), `create_clock CLK` 기간 20.0 ns | 타깃 동작 주기 |
| 클럭 uncertainty | — | `0.8 ns` (`set_clock_uncertainty 0.8`) | 지터 + 스큐 마진 |
| 클럭 transition | — | `0.3 ns` (`set_clock_transition 0.3`) | 이상적(ideal) 클럭 슬루 |
| 소스 latency | — | `min 0.5 ns / max 1.0 ns` (`-source -min 0.5 -max 1.0`) | 클럭 소스→포트 지연 |
| 입력 지연 | 외부 인터페이스 가정은 제약 값 적용 | `max 8.0 ns / min 1.0 ns` (`set_input_delay ...`, `CLK/RESETN` 처리) | 외부 입력 데이터 도착 가정 |
| 출력 지연 | — | `max 8.0 ns / min 1.0 ns` (`set_output_delay ...`) | 외부가 요구하는 출력 시점 가정 |
| 입력 구동 셀 | — | `BUFX1` (library `gscl45nm`) | 입력 구동 모델 |
| 출력 부하 | — | `0.05 pF (50 fF)` (`set_load 0.05`) | 출력 핀 로드 |
| max transition | — | `1.0 ns` (`set_max_transition 1.0`) | 설계 전체 슬루 상한 |
| max fanout | — | `30` (`set_max_fanout 30`) | 팬아웃 상한 |
| max / min cap | — | `max 1.0 pF / min 0.01 pF` (outputs) | 출력 포트 커패시턴스 범위 |
| 동작 조건 | — | `TYPICAL (min=max, gscl45nm)` | 동작 코너/조건 |
| 면적 목표 | — | `set_max_area 0` | 최소 면적 지향 |
| False path | `RESETN` 비동기 성격 → 제약 제외 | `RESETN` 존재 시 `set_false_path -from [get_ports RESETN]` | 비동기 리셋 경로 제외 |

| 항목 | 값(팀6 실제, SDC) | 의미 |
|---|---|---|
| 클럭 주기 | `20.0 ns` (50 MHz) | `create_clock CLK` 주기 20.0 ns |
| 클럭 uncertainty | `0.8 ns` | 지터 + 스큐 마진 (`set_clock_uncertainty 0.8`) |
| 클럭 transition | `0.3 ns` | 이상적(ideal) 클럭 슬루 (`set_clock_transition 0.3`) |
| 소스 latency | `min 0.5 ns / max 1.0 ns` | 클럭 소스 → 클럭 포트 지연 (`-source -min 0.5`, `-max 1.0`) |
| 입력 지연 | `max 8.0 ns / min 1.0 ns` | 외부 회로가 데이터를 내보내는 시간 (`set_input_delay ... max 8.0 / min 1.0`, `CLK/RESETN` 처리 포함) |
| 출력 지연 | `max 8.0 ns / min 1.0 ns` | 외부 회로가 데이터를 필요로 하는 시간 (`set_output_delay ... max 8.0 / min 1.0`) |
| 입력 구동 셀 | `BUFX1` (library `gscl45nm`) | 입력 드라이버 모델 (`set_driving_cell -lib_cell BUFX1`) |
| 출력 부하 | `0.05 pF (50 fF)` | 출력 핀 로드 (`set_load 0.05`) |
| max transition | `1.0 ns` | 설계 전체 슬루 상한 (`set_max_transition 1.0`) |
| max fanout | `30` | 팬아웃 상한 (`set_max_fanout 30`) |
| max / min cap | `max 1.0 pF / min 0.01 pF` | 출력 포트 커패시턴스 범위 (`set_max_capacitance 1.0`, `set_min_capacitance 0.01`) |
| 동작 조건 | `TYPICAL (min=max, library gscl45nm)` | `set_operating_conditions -min TYPICAL -max TYPICAL` |
| 면적 목표 | `set_max_area 0` | 가능한 한 최소 면적 목표 (`set_max_area 0`) |
| False path | `RESETN`에서 출발하는 경로(존재 시) | `set_false_path -from [get_ports RESETN]` |

### `team6/logs`, `team6/reports`, `team6/results`로 “SDC 제약 vs 최종 결과” 확인 방법(근거 파일)
| 확인 항목 | 주로 볼 파일(팀6) | 확인 내용(발췌 예시/방법) |
|---|---|---|
| Setup/Hold/타이밍 요약 | `reports/pnr/timing_setup.rpt`, `timing_hold.rpt`, `reports/final/timing_summary.rpt` 등 | 팀6 발췌: setup 예시 `U_IN/KEY1_reg[5]/D` **MET**, Slack **3.215ns**. hold 예시 `U_BZ/STEP_reg[14]/D` **VIOLATED**, Slack **-1.010ns** (상당한 음수). |
| 제약 위반 종합 | `reports/pnr/violations.rpt` | `max_delay/setup`, `clock_period`, `skew`, `pulse_width`: 위반 없음 기재. `max_transition`/`max_capacitance`는 rpt 전체 확인 권장. |
| 요약/규모 | `reports/final/summary.rpt` | Routed, Design **DOOR_LOCK**, **# Instances 1341**. |
| 면적/전력, 물리검증, 산출물 | `reports/*`, `logs/*`, `results/*` | DRC/LVS/GDS, SDF/넷리스트/DEF 등으로 교차 확인. |

> 팀6 발췌 요약: setup 예시 **MET**, hold 예시 **VIOLATED**(Slack **-1.010ns**로 비교적 큼). SDC 제약값은 파일이 기준이며, “최종 결과가 제약을 만족했는가”는 `timing_hold/setup`·`violations.rpt`(및 필요 시 DRC/LVS)로 판단.

---

## 참고(짧은 비교 메모)
- team1/2/4/5/6: 클럭 `20.0 ns(50 MHz)`, I/O delay `max 8.0 / min 1.0`, false path 포트는 주로 `RESETN`(존재 시).
- team3: 클럭 `100.0 ns(10 MHz)`, I/O delay `max 40.0 / min 1.0`, false path 포트는 `rstn_i`(존재 시). SDC는 `get_ports CLK`로 작성되어 있어 실제 포트명은 RTL과 대조 권장.
- `logs/reports/results`(각 팀 `reports/pnr/*`, `reports/final/summary.rpt`, `results/*`, `logs/*`)로 확인한 공통 발췌 패턴(전수 아님): `timing_setup`/외부지연 포함 경로 예시는 대체로 **MET**(여유는 팀별 상이), 반면 `timing_hold.rpt`에서는 **team1~6 모두 hold 위반 예시(Slack 음수)** 가 관찰됨. `violations.rpt` 상 `max_delay/setup`, `clock_period`, `skew`, `pulse_width`, `max_transition`은 발췌 범위에서 위반 없음으로 기재된 경우가 많으나, **max_capacitance 위반 다수**가 team1/2/3에서 확인됨(팀4~6은 발췌 일부만 확인). DRC/LVS/GDS 최종 판정은 `logs/drc.log,lvs.log,gds.log` 및 `results/lvs/*`, `reports/drc/*`를 열어 개별 확인 필요.
