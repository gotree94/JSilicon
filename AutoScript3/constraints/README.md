# JSilicon SDC 타이밍 제약 상세 설명

> 대상: Cadence 툴 플로우(Genus 합성 → Innovus P&R → Tempus/xrun)에서 사용하는 SDC(Synopsys Design Constraints) 파일
> 목표: 100 MHz(10 ns), 저전력 구성, 45nm 라이브러리(`gscl45nm`)

---

## 0. 한눈에 보기

| 항목 | 값 | 의미 |
|---|---|---|
| 클럭 주기 | 10.0 ns | 100 MHz |
| 클럭 uncertainty | 0.8 ns | 지터 + 스큐 마진 |
| 클럭 transition | 0.3 ns | 이상적(ideal) 클럭 슬루 |
| 소스 latency | min 0.5 / max 1.0 ns | 클럭 소스 → 클럭 포트 지연 |
| 입력 지연 | max 4.0 / min 1.0 ns | 외부 회로가 데이터를 내보내는 시간 |
| 출력 지연 | max 4.0 / min 1.0 ns | 외부 회로가 데이터를 필요로 하는 시간 |
| 입력 구동 셀 | BUFX1 | 약한 드라이버 (저전력) |
| 출력 부하 | 0.05 pF (50 fF) | 출력 핀 로드 |
| max transition | 1.0 ns | 설계 전체 슬루 상한 |
| max fanout | 30 | 팬아웃 상한 |
| max / min cap | 1.0 / 0.01 pF | 출력 포트 커패시턴스 범위 |
| 동작 조건 | TYPICAL (min=max) | 단일 코너 분석 |
| 면적 목표 | `set_max_area 0` | 가능한 한 최소 면적 |
| False path | `rst_n` 에서 출발하는 경로 | 비동기 리셋 |

SDC는 **"회로가 어떤 환경에서 어떤 속도로 동작해야 하는가"** 를 툴에 알려주는 파일입니다. RTL/넷리스트(구조)는 그대로 두고, 타이밍 목표·외부 환경·예외를 별도로 기술합니다.

---

## 1. 클럭 정의 (Clock Definition)

![](002.png)

![](001-1.png)

![](001-2.png)

![](001-3.png)

### 1.1 `create_clock`

```tcl
create_clock -name clk -period 10.0 [get_ports clk]
```

- `clk` 라는 이름의 클럭을 **입력 포트 `clk`** 에 정의합니다.
- 주기 10.0 ns → 주파수 100 MHz. 파형 옵션(`-waveform`)을 생략했으므로 **듀티 50%** (rise 0 ns, fall 5 ns)가 기본값입니다.
- 시간 단위는 라이브러리(.lib)의 `time_unit`을 따르며, 보통 ns입니다. (`report_units` 로 확인)
- 이 클럭이 정의되어야 FF 간 setup/hold 경로가 타이밍 분석 대상이 됩니다.

### 1.2 `set_clock_uncertainty`

```tcl
set_clock_uncertainty 0.8 [get_clocks clk]
```

- 클럭 엣지가 이상적인 시각에서 벗어날 수 있는 **불확실성(지터 + 스큐 + 마진)** 을 반영합니다.
- 옵션 없이 지정하면 **setup과 hold 모두**에 적용됩니다. (`-setup`, `-hold` 로 따로 줄 수도 있음)
- **setup 효과**: 사용 가능한 주기가 10.0 − 0.8 = **9.2 ns** 로 줄어듭니다.
- **hold 효과**: hold 요구 조건이 0.8 ns만큼 더 엄격해집니다.
- 합성 단계에서는 CTS 이후 생길 스큐를 대신 반영하는 용도로 크게 잡고, **CTS 이후에는 실제 스큐가 계산되므로 값을 줄이는 것**이 일반적입니다. 0.8 ns는 10 ns 주기에서 8%로 꽤 보수적인 값입니다.

### 1.3 `set_clock_transition`

```tcl
set_clock_transition 0.3 [get_clocks clk]
```

- **ideal 클럭**의 슬루(상승/하강 시간)를 0.3 ns로 가정합니다.
- 클럭 네트워크가 ideal인 pre-CTS 단계에서만 의미가 있습니다. CTS 후 `set_propagated_clock` 상태가 되면 실제 버퍼 트리에서 계산된 슬루가 사용되고 이 값은 무시됩니다.
- FF의 clk→Q 지연과 setup/hold 시간은 클럭 슬루에 따라 변하기 때문에, 합성 때 현실적인 값을 주는 것이 중요합니다.

### 1.4 `set_clock_latency -source`

```tcl
set_clock_latency -source -min 0.5 [get_clocks clk]
set_clock_latency -source -max 1.0 [get_clocks clk]
```

- **source latency**: 클럭의 실제 발생원(PLL, 외부 오실레이터 등)에서 **클럭 정의 지점(`clk` 포트)까지**의 지연입니다. 칩 외부 또는 클럭 포트 앞단의 지연을 모델링합니다.
- `-min 0.5` / `-max 1.0` : 지연이 0.5 ~ 1.0 ns 범위에서 변할 수 있음을 의미합니다.
- 같은 클럭으로 동작하는 FF끼리의 경로에서는 launch/capture에 같은 source latency가 더해지므로 **원칙적으로 상쇄**됩니다. 다만 min/max 값이 다르면 툴이 setup에서는 launch에 max, capture에 min을 적용하는 식으로 계산하여 **0.5 ns 만큼의 비관적(pessimistic) 차이**가 생길 수 있습니다. (툴과 분석 모드에 따라 CRPR 처리 여부가 다르므로 `report_timing` 에서 확인)
- 외부 인터페이스(입출력 지연)와의 경로에서는 source latency가 상쇄되지 않고 실제로 영향을 줍니다.
- 칩 내부 클럭 트리 지연인 **network latency**(`-source` 없는 `set_clock_latency`)와 구분하세요. CTS 후에는 network latency가 실제 트리로 대체되고 source latency만 남습니다.

---

## 2. 입출력 지연 (Input / Output Delays)

```tcl
set_input_delay  -clock clk -max 4.0 [all_inputs]
set_input_delay  -clock clk -min 1.0 [all_inputs]
set_output_delay -clock clk -max 4.0 [all_outputs]
set_output_delay -clock clk -min 1.0 [all_outputs]
```

![](001.png)

### 2.1 입력 지연

- "입력 포트의 데이터는 클럭 엣지 이후 **최대 4.0 ns / 최소 1.0 ns** 에 도착한다"는 뜻입니다. 칩 밖의 회로(전 단 FF + 조합로직 + 보드 지연)가 이미 그만큼 시간을 썼다는 의미입니다.
- **setup(max)**: 입력 → 내부 FF까지 사용할 수 있는 시간
  `10.0 − 4.0 − 0.8(uncertainty) − Tsetup ≈ 5.2 ns − Tsetup`
- **hold(min)**: 입력이 너무 빨리 변해서 FF가 데이터를 잘못 잡지 않도록 하는 검사에 사용됩니다.

### 2.2 출력 지연

- "출력 포트 뒤의 외부 회로가 클럭 엣지 **4.0 ns 전에** 데이터를 받아야 한다(setup)", "최소 1.0 ns 동안 유지되어야 한다(hold)"는 뜻입니다.
- **setup(max)**: 내부 FF clk→Q + 출력 경로 로직 + 출력 버퍼 지연이
  `10.0 − 4.0 − 0.8 = 5.2 ns` 안에 들어와야 합니다.

### 2.3 주석의 "40% of clock period"

주석처럼 주기의 40%(4 ns)를 입출력 지연으로 준 것이며, 내부 로직에 남는 시간은 약 **52%** 입니다. 입출력 제약을 이렇게 느슨하게 주는 이유는 저전력 목적으로 작은 셀을 쓰도록 유도하기 위해서입니다.

> **주의 – feedthrough 경로**: 입력에서 출력으로 곧바로 가는 순수 조합로직 경로가 있으면 4.0 + 4.0 + 0.8 = 8.8 ns가 이미 소모되어, 내부 로직에 쓸 수 있는 시간이 약 **1.2 ns** 밖에 남지 않습니다.

### 2.4 `all_inputs` 의 함정과 정리 구문

```tcl
remove_input_delay [get_ports clk]
remove_output_delay [get_ports clk]

if { [sizeof_collection [get_ports rst_n]] > 0 } {
    remove_input_delay [get_ports rst_n]
}
```

- `all_inputs` 에는 **클럭 포트 `clk`** 와 **리셋 `rst_n`** 도 포함됩니다. 클럭 포트에 입력 지연이 붙으면 의미 없는 데이터 경로로 해석될 수 있으므로 제거합니다.
- `remove_output_delay [get_ports clk]` 는 `clk` 가 입력 포트이므로 지울 출력 지연이 없어 **경고가 날 수 있습니다.** 실질적 효과는 없으므로 지워도 무방합니다.
- `rst_n` 은 비동기 리셋이라 클럭 기준 입력 지연이 필요 없어서 제거합니다. 이 포트가 없는 설계에서도 스크립트가 에러 없이 돌도록 `sizeof_collection` 으로 존재 여부를 먼저 검사합니다. (`get_ports` 는 없는 포트면 에러)

---

## 3. 물리 제약 (Physical / Environment Constraints)

![](003.png)

### 3.1 `set_driving_cell`

```tcl
set_driving_cell -lib_cell BUFX1 -library gscl45nm [all_inputs]
```

- 입력 포트를 **`gscl45nm` 라이브러리의 BUFX1 셀이 구동**하는 것처럼 모델링합니다. 즉 칩 밖에서 약한 버퍼가 신호를 주는 환경입니다.
- 구동 셀이 약할수록 입력 슬루가 느려지고, 입력 포트에 연결된 첫 셀의 지연이 커집니다. 저전력 설정답게 보수적인 가정입니다.
- `all_inputs` 에 `clk` 가 포함되지만, ideal 클럭은 이 구동 셀의 영향을 받지 않으므로 보통 문제가 되지 않습니다.

### 3.2 `set_load`

```tcl
set_load 0.05 [all_outputs]
```

- 모든 출력 포트에 **0.05 pF = 50 fF** 의 외부 부하가 걸려 있다고 가정합니다.
- 단위는 라이브러리의 `capacitive_load_unit` 에 따릅니다. 이 스크립트는 pF를 가정한 것이므로, 라이브러리가 fF 단위라면 값이 크게 달라지니 `report_units` 로 확인하세요.
- 출력 버퍼의 크기와 출력 지연에 직접 영향을 줍니다.

### 3.3 `set_input_transition`

```tcl
set_input_transition 0.3 [all_inputs]
```

- 입력 포트의 슬루를 0.3 ns로 고정합니다.
- 앞의 `set_driving_cell` 과 **같은 포트에 중복 지정**되어 있습니다. 툴은 보통 둘 중 하나(나중에 적용된 쪽 또는 툴 정의 우선순위)만 사용하므로, 의도를 분명히 하려면 **둘 중 하나만 사용**하는 것을 권장합니다.
  - 구동 셀 모델링을 원하면 `set_driving_cell`
  - 단순히 슬루 값만 주려면 `set_input_transition`

---

## 4. 설계 규칙 제약 (Design Rule Constraints, DRC)

![](004.png)

```tcl
set_max_transition 1.0 [current_design]
set_max_fanout 30 [current_design]
set_max_capacitance 1.0 [all_outputs]
set_min_capacitance 0.01 [all_outputs]
```

| 구문 | 의미 |
|---|---|
| `set_max_transition 1.0` | 설계 내 모든 넷의 슬루가 1.0 ns를 넘지 않게 함. 주석처럼 1000 ps로 매우 느슨한 값 (45nm 기준 일반적으로 0.2~0.5 ns가 많음) |
| `set_max_fanout 30` | 한 드라이버가 구동하는 입력 핀 수를 30개 이하로 제한. 느슨할수록 버퍼 삽입이 줄어 면적/전력 절감 |
| `set_max_capacitance 1.0` | 출력 포트에서 보는 커패시턴스 상한 1.0 pF |
| `set_min_capacitance 0.01` | 출력 포트 커패시턴스 하한 0.01 pF (거의 쓰이지 않는 제약) |

- DRC 위반은 타이밍 위반과는 별개로 `report_constraint -drv_violation` 등에서 확인합니다.
- 합성 툴은 DRC를 **타이밍보다 우선**해서 맞추려 하므로, 너무 빡빡하면 버퍼가 과도하게 들어갑니다. 이 파일은 저전력을 위해 의도적으로 완화한 구성입니다.

---

## 5. 동작 조건 (Operating Conditions)

![](005.png)

```tcl
set_operating_conditions -min TYPICAL -min_library gscl45nm \
                         -max TYPICAL -max_library gscl45nm
```

- min 분석(hold)과 max 분석(setup)에 **모두 TYPICAL 코너(공정/전압/온도)** 를 사용합니다.
- 이름 `TYPICAL` 은 `gscl45nm` 라이브러리에 정의된 operating condition 이름과 일치해야 합니다.
- **단일 코너 분석**이라 교육/실습용으로는 단순하고 좋지만, 실제 사인오프는 보통 다음과 같이 코너를 나눕니다.
  - Setup: Slow 코너 (SS, 저전압, 고온)
  - Hold: Fast 코너 (FF, 고전압, 저온)

---

## 6. 면적 제약 (Area Constraints)

```tcl
set_max_area 0
```

- 최대 면적을 0으로 주면 **달성 불가능한 목표**이므로, 합성 툴은 **타이밍 제약을 만족한 뒤 가능한 한 면적을 줄이도록** 계속 최적화합니다. 관용적인 "면적 최소화" 지시입니다.
- 타이밍 제약이 항상 먼저이며, 면적은 그 다음 우선순위입니다.

---

## 7. False Path

![](007.png)

```tcl
if { [sizeof_collection [get_ports rst_n]] > 0 } {
    set_false_path -from [get_ports rst_n]
}
```

- `rst_n` 포트에서 출발하는 모든 경로를 타이밍 분석에서 제외합니다.
- 비동기 리셋은 클럭과 무관하게 들어오므로, 클럭 기준으로 setup/hold를 계산하는 것이 의미가 없다는 이유입니다.
- **주의**: false path는 리셋 해제 시점의 **recovery/removal 검사도 함께 제외**합니다. 리셋 해제가 클럭에 동기되지 않으면 메타스테이빌리티 위험이 생기므로, 설계 쪽에서 **리셋 동기화 회로(reset synchronizer)** 를 두는 것이 안전합니다.

---

## 8. 시간 예산 요약 (Setup Budget)

주기 10 ns 기준으로 경로 종류별 사용 가능 시간은 다음과 같습니다.

| 경로 종류 | 계산 | 내부에 쓸 수 있는 시간 |
|---|---|---|
| 레지스터 → 레지스터 | 10.0 − 0.8 − Tsetup − Tclk→Q | 약 9.2 ns에서 FF 오버헤드를 뺀 값 |
| 입력 → 레지스터 | 10.0 − 4.0 − 0.8 − Tsetup | 약 5.2 ns − Tsetup |
| 레지스터 → 출력 | 10.0 − 4.0 − 0.8 − Tclk→Q | 약 5.2 ns − Tclk→Q |
| 입력 → 출력 (조합) | 10.0 − 4.0 − 4.0 − 0.8 | 약 1.2 ns |

![](008.png)

---

## 9. 이 SDC에 없는 항목 (참고)

실제 프로젝트에서 필요에 따라 추가하는 구문들입니다.

| 구문 | 용도 |
|---|---|
| `set_propagated_clock [get_clocks clk]` | CTS 이후 실제 클럭 트리 지연을 사용 (이 때 ideal 값은 무시) |
| `set_clock_groups -asynchronous` | 비동기 클럭 간 경로 제외 (멀티 클럭 설계) |
| `set_multicycle_path` | 여러 사이클에 걸쳐 동작하는 경로 |
| `set_case_analysis` | 테스트 모드 등 신호를 상수로 고정 |
| `set_dont_touch` / `set_dont_use` | 특정 셀/모듈 최적화 금지 |
| `set_clock_gating_check` | 클럭 게이팅 셀 검사 |
| `set_input_delay -clock_fall` | 클럭 하강 엣지 기준 입출력 |

---

## 10. 툴에서의 사용과 점검

### Genus (합성)

```tcl
read_sdc ./constraints.sdc
check_timing_intent
report_clocks
report_timing -max_paths 10
report_constraint -all_violators
```

### Innovus (P&R)

```tcl
read_sdc ./constraints.sdc          ;# 또는 MMMC 뷰에 등록
set_propagated_clock [all_clocks]   ;# CTS 이후
report_timing -early                ;# hold
report_timing -late                 ;# setup
```

### 점검 포인트

1. `report_units` 로 시간/커패시턴스 단위를 확인합니다.
2. `check_timing` 으로 제약 누락(클럭 없는 FF, 제약 없는 입출력 등)을 확인합니다.
3. `report_clocks` 로 클럭 주기, latency, uncertainty가 의도대로 반영되었는지 확인합니다.
4. `all_inputs` 에 클럭이 섞여 들어간 지점(2.4절)이 경고 없이 정리되었는지 확인합니다.

---

## 11. 이 SDC에서 확인하면 좋은 점

1. **라이브러리 이름**: 헤더에는 FreePDK45로 적혀 있지만 `gscl45nm` 은 Cadence **GPDK045** 계열 라이브러리 이름입니다. 실제로 사용하는 라이브러리(`.lib`)의 library 이름, 셀 이름(`BUFX1`), operating condition 이름(`TYPICAL`)이 일치하는지 확인하세요. (FreePDK45의 Nangate 라이브러리라면 셀 이름이 `BUF_X1` 형태)
2. **입력 구동 모델 중복**: `set_driving_cell` 과 `set_input_transition` 이 같은 포트에 같이 쓰이고 있습니다.
3. **source latency min/max 차이**: 같은 클럭 도메인 경로에서 불필요한 비관성(pessimism)이 생기지 않는지 `report_timing` 으로 확인하세요.
4. **리셋 false path**: recovery/removal 검사가 빠진다는 점을 인지하고, 리셋 동기화를 설계에서 보장하세요.
5. **단일 코너**: 교육/실습용으로는 충분하지만, 사인오프용이라면 멀티 코너(MMMC)로 확장이 필요합니다.
