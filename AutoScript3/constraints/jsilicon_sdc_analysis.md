# `jsilicon.sdc` 상세 분석

- **대상 파일**: `C:\Users\user\Desktop\cadence_step1\AutoScript\constraints\jsilicon.sdc`
- **목적**: JSilicon 설계의 타이밍/물리/환경 제약 정의 (Synopsys Design Compiler/Genus 호환 SDC 스타일)
- **타겟**: 100 MHz (주기 10.0 ns), 저전력(Low Power) 구성
- **공정/라이브러리**: FreePDK45 / `gscl45nm`

## 1. 전체 구조

| 섹션 | 내용 | 주요 명령 |
|---|---|---|
| 1. Clock Definition | 기준 클럭 정의 및 클럭 품질 가정 | `create_clock`, `set_clock_uncertainty`, `set_clock_transition`, `set_clock_latency` |
| 2. Input/Output Delays | 입출력 타이밍 여유(인터페이스 제약) | `set_input_delay`, `set_output_delay`, `remove_*_delay` |
| 3. Physical Constraints | 구동 셀, 부하, 입력 천이 | `set_driving_cell`, `set_load`, `set_input_transition` |
| 4. Design Rule Constraints | 천이/팬아웃/캡 제한 | `set_max_transition`, `set_max_fanout`, `set_max_capacitance`, `set_min_capacitance` |
| 5. Operating Conditions | PVT/동작 조건 | `set_operating_conditions` |
| 6. Area Constraints | 면적 목표 | `set_max_area` |
| 7. False Paths | 타이밍 분석 제외 경로 | `set_false_path` |

## 2. 클럭 정의 (Section 1)

```tcl
create_clock -name clk -period 10.0 [get_ports clk]
```
- 포트 `clk`에 100 MHz(10 ns) 기준 클럭 `clk` 생성.
- 모든 동기 타이밍(Setup/Hold, I/O delay 기준)은 이 클럭을 기준으로 계산됨.

```tcl
set_clock_uncertainty 0.8 [get_clocks clk]
```
- 클럭 불확실성 0.8 ns 설정 (지터 + 스큐 여유).
- 10 ns 주기 대비 8%로, 보수적 마진. 유효 타이밍 윈도우를 줄여 타이밍 수렴을 다소 어렵게 만듦(안전 측).

```tcl
set_clock_transition 0.3 [get_clocks clk]
```
- 클럭 천이(slew) 0.3 ns 가정.

```tcl
set_clock_latency -source -min 0.5 [get_clocks clk]
set_clock_latency -source -max 1.0 [get_clocks clk]
```
- 소스(source) 지연을 min 0.5 ns / max 1.0 ns로 설정.
- 주석대로 pre-CTS 추정치. CTS 이후에는 실제 클럭 트리 지연으로 대체/보정되는 것이 일반적.

## 3. 입출력 지연 (Section 2)

```tcl
set_input_delay -clock clk -max 4.0 [all_inputs]
set_input_delay -clock clk -min 1.0 [all_inputs]
set_output_delay -clock clk -max 4.0 [all_outputs]
set_output_delay -clock clk -min 1.0 [all_outputs]
```
- I/O 지연을 클럭 주기의 40%(4.0 ns)로 설정하여 비교적 완화된(relaxed) 인터페이스 타이밍 부여.
- 의미:
  - **Input max 4.0 ns**: 외부 로직이 클럭 엣지 후 최대 4.0 ns까지 데이터가 도착할 수 있음 → 내부 입력 경로 setup 제약 강화 요소(외부 지연이 큼).
  - **Input min 1.0 ns**: 최소 1.0 ns 후 도착 → hold 분석 기준.
  - **Output max 4.0 ns**: 외부 로직이 4.0 ns의 setup 시간을 요구한다고 가정 → 내부 출력 경로가 6.0 ns 내에 데이터 생성 필요.
  - **Output min 1.0 ns**: 외부 hold 요구 반영.

```tcl
remove_input_delay [get_ports clk]
remove_output_delay [get_ports clk]
```
- 클럭 포트는 데이터 입력이 아니므로 `all_inputs/all_outputs`에 포함되었을 수 있는 지연 제약을 제거(의도된 정리).

```tcl
if { [sizeof_collection [get_ports rst_n]] > 0 } {
    remove_input_delay [get_ports rst_n]
}
```
- 비동기 리셋 포트 `rst_n`이 존재할 때 입력 지연 제약 제거.
- 리셋은 동기 데이터 경로가 아니므로 I/O delay 대신 false path(Section 7)로 처리하는 일관된 구성.

## 4. 물리/환경 제약 (Section 3)

```tcl
set_driving_cell -lib_cell BUFX1 -library gscl45nm [all_inputs]
```
- 모든 입력 포트의 외부 구동 셀을 `gscl45nm`의 `BUFX1`(약한 드라이버)로 가정.
- 저전력/작은 드라이브 강도 가정 → 입력 천이 및 셀 지연이 보수적으로 계산될 수 있음.

```tcl
set_load 0.05 [all_outputs]
```
- 출력 부하 0.05 (라이브러리 시간/캐패시턴스 단위 기준, 주석상 50 fF = 0.05 pF).
- 출력 드라이버 sizing 및 출력 지연 계산에 영향.

```tcl
set_input_transition 0.3 [all_inputs]
```
- 입력 신호 천이 시간 0.3 ns 가정(완화된 값).

## 5. 설계 규칙 제약 / DRC (Section 4)

```tcl
set_max_transition 1.0 [current_design]
```
- 설계 전체 최대 천이 1.0 ns(1000 ps). 저전력 목표에 맞춘 완화된 한계.

```tcl
set_max_fanout 30 [current_design]
```
- 최대 팬아웃 30. 완화된 값으로, 버퍼 삽입 압박을 줄이는 대신 부하 증가 가능.

```tcl
set_max_capacitance 1.0 [all_outputs]
set_min_capacitance 0.01 [all_outputs]
```
- 출력 포트의 최대/최소 캐패시턴스 제한.

## 6. 동작 조건 (Section 5)

```tcl
set_operating_conditions -min TYPICAL -min_library gscl45nm \
                         -max TYPICAL -max_library gscl45nm
```
- min/max 모두 `TYPICAL` 코너로 설정(동일 코너).
- **의미/주의**: 일반적인 signoff는 slow/fast(또는 max/min PVT) 조합을 사용하나, 여기서는 단일 코너(TYPICAL)로 고정. 타이밍 마진이 낙관적일 수 있으므로 실제 signoff용이 아니라 합성/탐색 단계의 단순화 설정으로 해석됨.

## 7. 면적 제약 (Section 6)

```tcl
set_max_area 0
```
- 최대 면적을 0으로 지정 → 합성 도구가 가능한 한 면적을 최소화하도록 유도하는 관용적 설정(“면적 제약 없음”이 아니라 “최소화” 목적).

## 8. 예외 경로 (Section 7)

```tcl
if { [sizeof_collection [get_ports rst_n]] > 0 } {
    set_false_path -from [get_ports rst_n]
}
```
- `rst_n`이 존재하면 리셋 포트에서 출발하는 경로를 false path로 선언.
- 비동기 리셋의 비동기적 assertion/release를 동기 타이밍 체크에서 제외. (리셋 해제의 recovery/removal은 별도 관리가 필요할 수 있으나 본 SDC에는 미포함)

## 9. 종합 관찰 사항

- **일관성**: 100 MHz 저전력 목표에 맞춰 불확실성/천이/팬아웃/I-O delay가 모두 비교적 완화되어 있음.
- **클럭/리셋 처리**: `clk`/`rst_n`에 대한 불필요한 I/O delay 제거 및 리셋 false path 처리로 기본적인 SDC 위생(hygiene)이 갖춰짐.
- **잠재적 확인 포인트**:
  - `set_operating_conditions`가 TYPICAL 단일 코너로 고정됨 → 코너 커버리지 제한.
  - `set_max_area 0`은 강한 면적 최적화 압력(타이밍과 트레이드오프 가능).
  - `set_clock_latency -source`는 pre-CTS 가정치이므로 CTS 후 재검토 필요.
  - 비동기 리셋의 recovery/removal 제약(`set_async_reset`/관련 제약 또는 라이브러리 체크) 미정의.
  - `all_inputs`/`all_outputs` 사용 시 클럭 포트가 포함될 수 있어 제거 구문이 필요하며, 현재 스크립트는 이를 처리함.
