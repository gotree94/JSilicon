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

| 항목 | 값(팀1 실제) | 의미 |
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

---

## team2 — Extended_ALU (`team2/constraints/extended_alu.sdc`)

- 설계/클럭 포트: `CLK`
- 리셋/false path: `RESETN` 존재 시 false path 및 입력 delay 제거

| 항목 | 값(팀2 실제) | 의미 |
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

---

## team3 — Output_Top (`team3/constraints/output_top.sdc`)

- 설계/클럭 포트: `iCLK` (SDC: `create_clock -name CLK -period 100.0 [get_ports CLK]`)  
  ※ 주의: SDC 주석/내용상 타깃은 “10 MHz (100.0ns period)”, 포트명은 파일에 `[get_ports CLK]`로 작성됨(실제 RTL 포트명과 불일치 가능성은 별도 확인 필요).
- 리셋/false path: `rstn_i` 존재 시 false path 및 입력 delay 제거

| 항목 | 값(팀3 실제) | 의미 |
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

---

## team4 — WATCH_TEST (`team4/constraints/watch_test.sdc`)

- 설계/클럭 포트: `CLK`
- 리셋/false path: `RESETN` 존재 시 false path 및 입력 delay 제거

| 항목 | 값(팀4 실제) | 의미 |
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

---

## team5 — bam (`team5/constraints/bam.sdc`)

- 설계/클럭 포트: `CLK`
- 리셋/false path: `RESETN` 존재 시 false path 및 입력 delay 제거

| 항목 | 값(팀5 실제) | 의미 |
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

---

## team6 — DOOR_LOCK (`team6/constraints/door_lock.sdc`)

- 설계/클럭 포트: `CLK`
- 리셋/false path: `RESETN` 존재 시 false path 및 입력 delay 제거

| 항목 | 값(팀6 실제) | 의미 |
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

---

## 참고(짧은 비교 메모)
- team1/2/4/5/6: 클럭 `20.0 ns(50 MHz)`, I/O delay `max 8.0 / min 1.0`, false path 포트는 주로 `RESETN`(존재 시).
- team3: 클럭 `100.0 ns(10 MHz)`, I/O delay `max 40.0 / min 1.0`, false path 포트는 `rstn_i`(존재 시). SDC는 `get_ports CLK`로 작성되어 있어 실제 포트명은 RTL과 대조 권장.
