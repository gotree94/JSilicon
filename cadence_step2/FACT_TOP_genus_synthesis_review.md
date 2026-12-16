# FACT_TOP Genus 합성 결과 검토 서머리

## 1. 개요

| 항목 | 내용 |
|---|---|
| 툴 / 버전 | Cadence Genus Synthesis Solution 23.13-s073_1 |
| 생성 일시 | 2026-12-16 14:53 |
| 대상 모듈 | `FACT_TOP` |
| 라이브러리 | gscl45nm (+ physical_cells) |
| Operating condition | typical (단일 코너) |
| Interconnect mode | global |
| Area mode | physical library |
| 클럭 | `CLK`, 주기 20,000 ps (**50 MHz**) |
| 런타임 / 메모리 | 약 48 s / Genus peak 약 1.9 GB |

**한 줄 결론:** 50 MHz 기준 타이밍은 여유가 매우 크게 만족(WNS = +10.489 ns, 위반 0)하고, 면적은 셀 4,770.9 / 총 7,216.7, 전력은 약 0.525 mW(vectorless)이다. 면적·전력 모두 **플립플롭(DFFSR 205개)** 이 지배적이며, 개선 포인트는 타이밍이 아니라 **면적·전력(FF 수·FF 종류·버퍼)** 과 **리포트 신뢰도(제약·벡터·코너)** 쪽에 있다.

---

## 2. 타이밍 (`timing.rpt`, `qor.rpt`)

### 2.1 결과

| 항목 | 값 |
|---|---|
| Critical path slack | **+10,489 ps (MET)** |
| TNS | 0.0 |
| Violating paths | 0 |
| `default` 그룹 | No paths |

### 2.2 리포트된 10개 경로

- 10개 경로 **모두** `U_FACT_SEG_CTRL/pwm_count_reg[8]/CLK` → `SEG_DATA[0..6]` 출력 포트 (rise/fall 각각)이며 slack이 모두 10,489 ps로 동일하다.
- 경로 구성: `DFFSR` (CLK→Q 147 ps) → BUFX2 → INVX1 → OR2X2 ×2 → AOI21X1 → BUFX2 → NOR3X1 → INVX2 → AND2X2 → NOR3X1 → AND2X2 → AND2X2(출력단) 로 **조합 로직 약 12단**, data path 711 ps.
- 최종 AND2X2가 출력 포트 부하(약 53 fF)를 구동하며 transition 128 ps, delay 113 ps로 경로 내에서 가장 느린 셀이다.

### 2.3 제약 조건 해석

| 항목 | 값 |
|---|---|
| Output delay | 8,000 ps (주기의 40%) |
| Clock uncertainty | 800 ps |
| Source latency | 1,000 ps (launch / capture 동일) |
| CLK 핀 transition | 300 ps, fanout 205 (ideal 클럭) |

- Required time = 20,000 + 1,000 − 8,000 − 800 = 12,200 ps, arrival = 1,711 ps → slack 10,489 ps.
- 출력 I/O 경로가 worst로 잡힌 것은 8 ns output delay 때문이며, 내부 reg-to-reg 경로는 이보다 더 여유가 있을 가능성이 높다 (이번 리포트에는 포함되지 않음).

### 2.4 검토 의견

1. **타이밍 여유가 지나치게 큼.** 현재 제약 기준으로는 최적화 여지가 없다. 더 높은 주파수를 목표로 한다면 reg-to-reg 경로까지 보이도록 `report_timing -from/-to` 또는 경로 수 확대(`-max_paths`)로 재확인이 필요하다.
2. **`SEG_DATA`가 조합 로직 출력.** `pwm_count` 비교 결과가 12단 조합 로직을 거쳐 포트로 바로 나간다. 7-세그 PWM 밝기 제어 용도로 보이지만, 글리치·EMI 관점에서는 **출력 직전 레지스터(FF) 삽입**이 일반적으로 안전하다 (FF 증가분과 trade-off).
3. **ideal 클럭 가정.** Genus에서는 클럭 트리가 없고(fanout 205 단일 net), skew/insertion delay가 실제와 다르다. 최종 타이밍은 Innovus CTS 이후에 확인해야 한다.
4. **setup만 확인됨.** hold 검토는 P&R 이후 단계에서 수행해야 한다.

---

## 3. 면적 (`area.rpt`, `gates.rpt`, `qor.rpt`)

### 3.1 전체

| 항목 | 값 |
|---|---|
| Leaf instance | 1,323 (sequential 205 / combinational 1,118) |
| Hierarchical instance | 7 |
| Cell area | **4,770.904** |
| Net area | 2,445.762 (총 면적의 약 33.9%) |
| **Total area (Cell+Net)** | **7,216.666** |
| 평균 fanout | 1.7 |
| 최대 fanout | 205 (CLK) |
| 최소 fanout | 0 (`done_pulse`) |

> 면적 단위는 라이브러리 단위 기준이다 (통상 µm²).

### 3.2 모듈별 면적

| 인스턴스 | 모듈 | Cell 수 | Cell area | Net area | Total | 비중 |
|---|---|---:|---:|---:|---:|---:|
| `U_FACT_INPUT_CTRL` | FACT_INPUT_CTRL | 429 | 1,593.274 | 726.874 | 2,320.148 | **32.1%** |
| `U_FACT_SEG_CTRL` | FACT_SEG_CTRL | 308 | 1,037.622 | 545.911 | 1,583.534 | **21.9%** |
| `U_FACT_TIMER` | FACT_TIMER (파라미터화) | 162 | 731.169 | 297.066 | 1,028.235 | 14.2% |
| `U_FACT_REG` | FACT_REG | 36 | 156.277 | 36.582 | 192.859 | 2.7% |
| `U_FACT_FSM` | FACT_FSM | 40 | 107.939 | 53.987 | 161.926 | 2.2% |
| `U_FACT_ALU` | FACT_ALU | 42 | 92.921 | 57.391 | 150.313 | 2.1% |
| `U_FACT_STEP_MOTOR` | FACT_STEP_MOTOR | 26 | 84.474 | 38.388 | 122.862 | 1.7% |
| Top 직속(서브모듈 제외 잔여) | FACT_TOP | 280 | 967.228 | 689.563 | 1,656.789 | 23.0% |

- `INPUT_CTRL` + `SEG_CTRL` + `TIMER` 세 블록이 서브모듈 합계의 **약 90%** 를 차지한다.
- Top 직속 잔여 280셀 / 1,656.8(23%)은 서브모듈 합계를 전체에서 뺀 값이다. 최상위 glue 로직과 버퍼가 대부분일 것으로 추정되나, 리포트만으로는 구성 확인이 어렵다. `report_gates -hier` 또는 top 레벨 인스턴스 목록으로 확인할 필요가 있다.
- `FACT_TIMER` 파라미터: CLK 50 MHz, DEBOUNCE 1 kHz, SEG_SCAN 1 kHz, MOTOR_STEP 100 Hz, PIEZO 10 kHz, LCD 1 MHz → 분주 카운터가 면적의 큰 부분을 차지하는 구조이다.

### 3.3 셀 종류별 (`gates.rpt`)

| 분류 | 인스턴스 | 면적 | 비중 |
|---|---:|---:|---:|
| Sequential | 205 | 2,116.543 | **44.4%** |
| Logic | 612 | 1,814.783 | 38.0% |
| Buffer | 271 | 508.721 | 10.7% |
| Inverter | 235 | 330.856 | 6.9% |
| Physical cells | 0 | 0 | 0% |
| **합계** | **1,323** | **4,770.904** | 100% |

면적 상위 게이트:

| 게이트 | 개수 | 면적 |
|---|---:|---:|
| DFFSR | 205 | 2,116.543 |
| BUFX2 | 271 | 508.721 |
| HAX1 (half adder) | 77 | 397.497 |
| OR2X2 | 160 | 375.440 |
| AND2X2 | 121 | 283.926 |
| MUX2X1 | 63 | 236.527 |
| INVX1 | 164 | 230.896 |

### 3.4 검토 의견

1. **모든 FF가 `DFFSR`(set/reset 포함)** 이다. 개당 약 10.3으로 면적이 크므로, 설계상 비동기 set/reset이 꼭 필요하지 않은 FF는 단순 FF(라이브러리에 해당 셀이 있다면)로 바뀔 여지가 있다. RTL의 리셋 방식(비동기/동기, 필요 여부)과 라이브러리의 `dont_use` 설정을 함께 확인해 볼 만하다.
2. **버퍼 271개(10.7%)** 가 많다. 타이밍 경로상에 `drc_bufs`가 보이므로 max fanout/transition 등 DRC 위반 해소용 버퍼가 상당수일 것으로 보인다. 제약(max_fanout, max_transition)과 high-fanout net을 점검할 가치가 있다.
3. **HAX1 77개**: 분주/PWM/디바운스 카운터의 증가 로직으로 보인다. 타이머 분주 카운터를 공유하거나 tick 생성 방식을 단순화하면 FF·가산기 수를 줄일 수 있다.
4. **Net area가 셀 면적의 51%** 로 큰 편이다. global interconnect 모드의 추정치이므로 P&R 이후에 실제 값으로 재평가해야 한다.
5. `INPUT_CTRL`(429셀)이 가장 크다. 입력 개수(스위치/키) 대비 디바운스·동기화 회로가 채널마다 중복되어 있다면 공유/시분할로 줄일 수 있는지 RTL 검토를 권장한다.

---

## 4. 전력 (`power.rpt`)

> **분석 모드: vectorless** (활동도 벡터 없음, 라이브러리 기본 toggle rate 추정)

### 4.1 카테고리별

| 카테고리 | Leakage | Internal | Switching | Total | 비율 |
|---|---:|---:|---:|---:|---:|
| register | 22.27 µW | 381.31 µW | 4.90 µW | **408.48 µW** | 77.79% |
| logic | 19.54 µW | 31.95 µW | 45.27 µW | 96.76 µW | 18.43% |
| clock | 0 | 0 | 19.84 µW | 19.84 µW | 3.78% |
| memory / latch / bbox / pad / pm | 0 | 0 | 0 | 0 | 0% |
| **Subtotal** | **41.80 µW** | **413.26 µW** | **70.01 µW** | **525.08 µW** | 100% |
| 비율 | 7.96% | 78.71% | 13.33% | | |

### 4.2 검토 의견

1. 총 전력은 약 **0.525 mW**. **레지스터가 77.8%**, 그중 대부분이 **Internal power(클럭 핀 구동 등 셀 내부 소비)** 로, 면적과 마찬가지로 FF 수(205개)와 FF 종류(DFFSR)가 핵심 변수이다.
2. **클럭 전력 19.8 µW는 과소평가**되어 있다. 클럭 트리가 없는 ideal 상태이므로 CTS 이후에는 증가한다.
3. **신뢰도 한계:** vectorless 계산이라 실제 동작(타이머 분주, 세그먼트 스캔 등)의 toggle 패턴이 반영되지 않았다. 의미 있는 전력 비교가 필요하면 **시뮬레이션 기반 SAIF/VCD** 로 재분석할 것을 권장한다.
4. 절감 수단 후보: (a) 사용하지 않는 구간의 클럭 게이팅 / enable 활용, (b) 필요 없는 FF 제거, (c) 느린 클럭 도메인으로 분주 카운터 구조 개선.

### 4.3 경고/정보 메시지

| 메시지 | 의미 | 조치 |
|---|---|---|
| `Library 'gscl45nm' found in multiple domains` | 라이브러리 중복 로드. 도메인 `-1` 선택됨 | 합성 스크립트의 `read_libs` 중복 여부 확인 |
| `PWRA-0302` | vectorless에서는 frequency scaling 무시 | 정보성 |
| `PWRA-0304` | vectorless에서는 `-stim` 옵션 무시 | 정보성 |
| 종합 | Info 6 / Warn 2 / Error 0 / Fatal 0 | 오류 없음 |

---

## 5. 요약 리포트 (`summary.rpt`)

- 내용: `No statistics data was found for design (FACT_TOP).` + Flow settings(Total runtime 00:00:46, memory 1,856.95 MB, 실행 파일 23.13-s073_1).
- 통계 데이터가 비어 있어 **이 파일에서는 얻을 정보가 없다.** 해당 리포트가 생성되는 시점/명령(`report_summary` 호출 시점 등)이 합성 통계 수집 이전이었을 가능성이 있으므로, 합성 완료 후 호출하도록 스크립트 순서를 확인하면 된다. 실제 수치는 `qor.rpt` 와 `area.rpt` 에서 확인할 수 있다.

---

## 6. 종합 평가

| 영역 | 상태 | 비고 |
|---|---|---|
| 타이밍 (setup, 50 MHz) | ✅ 양호 | WNS +10.489 ns, 위반 0 |
| 면적 | ⚠️ 검토 여지 | FF 44%, 버퍼 10.7%, net area 34% |
| 전력 | ⚠️ 참고용 | vectorless, FF 비중 78% |
| 라이브러리/스크립트 | ⚠️ 확인 필요 | 라이브러리 중복 로드 |
| 리포트 완성도 | ⚠️ 확인 필요 | summary.rpt 비어 있음, typical 코너만 |

## 7. 권장 후속 작업

1. **제약 재검토:** 클럭 주기, I/O delay(8 ns가 의도된 값인지), max_fanout / max_transition, set_load 값 확인.
2. **reg-to-reg, input→reg 경로 보고:** 그룹별/경로 유형별 `report_timing`으로 내부 경로 여유 확인.
3. **면적 최적화 검토:** DFFSR 사용 사유(리셋 방식), 버퍼 수, 상위 3개 블록(`INPUT_CTRL`, `SEG_CTRL`, `TIMER`)의 RTL 구조.
4. **전력 재분석:** 시뮬레이션 활동도(SAIF/VCD) 기반으로 재계산.
5. **미사용 신호 확인:** `done_pulse` fanout 0 — 의도된 미사용인지 확인.
6. **스크립트 정리:** `read_libs` 중복 및 `report_summary` 호출 시점 수정.
7. **다음 단계:** 합성 결과(netlist + SDC)를 Innovus로 넘겨 CTS 이후 타이밍(setup/hold)·전력·면적을 재확인하고, 필요하면 multi-corner(slow/fast)에서도 검증.
