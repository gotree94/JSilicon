# FACT_TOP Innovus P&R 결과 검토 서머리

> 이전 Genus 합성 검토(`FACT_TOP_genus_synthesis_review.md`)에 이어지는 배치배선(P&R) 단계 검토이다.

## 1. 개요

| 항목 | 내용 |
|---|---|
| 툴 / 버전 | Cadence Innovus 23.13-s082_1 (호스트 `gjchamber`) |
| 생성 일시 | 2026-12-16 14:57 (`*.old` 파일은 14:15) |
| 대상 | `FACT_TOP`, Design Status: **Routed** |
| 라이브러리 / 뷰 | gscl45nm.lib / `VIEW_TYPICAL` (단일 뷰), vdd 1.1 V |
| 클럭 | `CLK` 50 MHz (주기 20 ns) |
| 분석한 파일 | area_final, summary_1, timing_setup, timing_hold, timing_summary, violations, power_final, connectivity(+.old), geometry(+.old) |

**한 줄 결론:** Setup 타이밍과 transition/fanout은 통과했지만, **Hold 위반(약 −0.8 ns), Geometry DRC 665건(SHORT 456), 전원 연결 이상(Connectivity)** 이 남아 있어 **현재 상태로는 sign-off 불가**이다. 면적은 합성 대비 **+35.8%**(6,480.6), 전력은 **+44%**(0.758 mW)로 증가했고 원인은 대부분 `CLKBUF3` 203개이다.

---

## 2. 항목별 판정

| 항목 | 결과 | 판정 |
|---|---|---|
| Setup (late) | WNS +9.535 ns, 위반 0 | ✅ 통과 |
| Hold (early) | 상위 10경로 모두 −0.79 ~ −0.81 ns | ❌ 위반 |
| max_transition | 위반 없음 | ✅ |
| max_fanout | 위반 없음 (SDC 제한 30) | ✅ |
| max_capacitance | 273건 (대부분 라이브러리 값이 0인 셀) | ⚠️ 대부분 아티팩트 (4.4절) |
| Geometry DRC | 총 665건 (SHORT 456 / SPACING 128 / OVERLAP 81) | ❌ 위반 |
| Connectivity | 33건 (미연결 단자 2, special wire open 2, dangling wire 29) | ⚠️ 확인 필요 |
| IO 핀 | 58개 모두 Unplaced, Floating IO 17개 | ⚠️ 확인 필요 |

---

## 3. 타이밍

### 3.1 Setup (`timing_setup.rpt`, `timing_summary.rpt`)

- 상위 10경로 모두 MET, slack **9.535 ~ 9.740 ns**.
- Worst: `reset_sync_reg[1]/Q` → `LED[5]` (조합 경로: BUFX2 → INVX2 → OR2X2 → NOR3X1).
- 제약은 Genus와 동일: output delay 8.0 ns, uncertainty 0.8 ns, source latency 1.0 ns (ideal).
- Genus 대비 worst slack이 10.489 → 9.535 ns로 **약 0.95 ns 감소**했다. 배치배선 후 부하/배선 영향이 반영된 결과이다.
- `reset_sync_reg[1]`의 CLK→Q 지연이 0.543 ns(Genus 0.147 ns)로 크다. 리셋 net 부하가 매우 크기 때문이다(4.4절).

### 3.2 Hold (`timing_hold.rpt`)

| 순위 | 엔드포인트 | Slack (ns) |
|---:|---|---:|
| 1 | `U_FACT_TIMER/debounce_count_reg[14]/D` | −0.806 |
| 2 | `heartbeat_count_reg[31]/D` | −0.804 |
| 3 | `heartbeat_count_reg[8]/D` | −0.800 |
| 4~6 | `U_FACT_SEG_CTRL/pwm_count_reg[5]/[6]/[4]` | −0.800 ~ −0.799 |
| 7~10 | `heartbeat_count_reg[30]/[11]/[9]`, `pwm_count_reg[7]` | −0.798 ~ −0.792 |

- 위반 경로는 모두 **카운터 레지스터의 FF→FF(자기 루프 포함) 경로**이다 (예: `debounce_count[13]` → HAX1 → HAX1 → AND2X2 → `[14]`). 데이터 경로가 0.1~0.2 ns로 매우 짧다.
- **핵심 원인은 clock uncertainty 0.8 ns가 hold에도 동일하게 적용된 점**이다. Path 1의 required time(2.026) = 1.000(latency) + 0.226(hold time) + **0.800(uncertainty)** 이다. uncertainty를 빼면 slack은 약 **−5 ps** 수준이고, 다른 경로 상당수는 0 근처 또는 양(+)이 된다.
- 따라서 실제 대응은 (1) `set_clock_uncertainty -hold`를 setup과 분리해 현실적인 값(예: 수십~100 ps)으로 설정하고, (2) 그 상태에서 `optDesign -postRoute -hold`로 재최적화한 뒤 남는 위반만 수정하는 순서가 적절하다.
- 클럭이 여전히 **ideal(Clock Network Latency (Ideal) 1.000)** 로 계산되고 있다. CTS를 수행했거나 propagated clock으로 전환했는지 확인이 필요하다 (`summary_1.rpt`에도 CTS 사용 권고 문구가 있음).

### 3.3 `violations.rpt` 주의점

- `max_delay/setup`, `clock_period`, `skew`, `pulse_width`, `max_transition`, `max_fanout`은 모두 이상 없음.
- **hold(min_delay) 항목이 이 리포트에는 없다.** 이 파일만 보면 hold가 깨끗해 보이므로, hold는 반드시 `timing_hold.rpt`로 판단해야 한다.

---

## 4. 면적 / 전력 / 제약

### 4.1 면적 (`area_final.rpt`, `summary_1.rpt`)

| 항목 | Genus | Innovus | 변화 |
|---|---:|---:|---:|
| Instance 수 | 1,323 | 1,392 | +69 |
| Std cell area | 4,770.904 | 6,480.564 | **+1,709.7 (+35.8%)** |

| 셀 | 합성 | P&R 후 | 비고 |
|---|---:|---:|---|
| BUFX2 | 271 | 103 | −168 |
| BUFX4 | 0 | 12 | +12 |
| CLKBUF1 | 0 | 18 | +18 |
| CLKBUF2 | 0 | 15 | +15 |
| **CLKBUF3** | 0 | **203 (1,810.1)** | 전체 면적의 **27.9%** |
| DFFSR | 205 | 205 | 동일 |

- CLKBUF 계열 합계 236개(2,008.6, 31.0%)가 증가분의 대부분이다. `FE_PHC340_stop_pulse (CLKBUF3)` 처럼 이름에 `FE_PHC`가 붙은 셀이 보이므로 **hold 수정용 지연 셀일 가능성**이 높다.
- 모듈별 변화(셀 면적 기준):

| 모듈 | Genus | Innovus | 증가 |
|---|---:|---:|---:|
| `U_FACT_INPUT_CTRL` | 1,593.3 | 2,223.1 | +629.8 (+40%) |
| `U_FACT_SEG_CTRL` | 1,037.6 | 1,338.4 | +300.8 (+29%) |
| `U_FACT_REG` | 156.3 | 382.5 | +226.2 (**+145%**) |
| `U_FACT_TIMER` | 731.2 | 953.6 | +222.4 (+30%) |
| `U_FACT_FSM` | 107.9 | 158.2 | +50.2 (+47%) |
| `U_FACT_STEP_MOTOR` | 84.5 | 94.8 | +10.3 |
| `U_FACT_ALU` | 92.9 | 88.2 | −4.7 |
| Top 직속 잔여 | 967.2 | 1,241.8 | +274.5 |

- 카운터가 많은 `REG`, `INPUT_CTRL`, `TIMER`, `SEG_CTRL`에서 증가가 크다. 3.2절의 hold 위반 경로 위치와 일치한다.

### 4.2 배치 밀도 (`summary_1.rpt`)

| 항목 | 값 |
|---|---|
| Core area | 6,829.7 µm² (약 82.6 × 82.6 µm), 33 rows |
| Chip area | 10,564.5 µm² |
| **Core density** | **94.9%** (Effective utilization 95.1%) |
| 총 배선 길이 | 29,938 µm (net당 평균 18.2 µm) |
| 층별 배선 | M3 11,890 / M2 8,031 / M4 5,909 / M5 3,567 / M1 407 / M6 133 µm (M7 이상 0) |
| PG 면적 비율 | metal1 2.71%, metal8 2.39% |

- **밀도 95%는 매우 높은 값**으로, 배선 혼잡과 셀 겹침의 가장 유력한 원인이다 (5절).
- 최상위 배선이 M6까지만 쓰여 상위층 자원은 남아 있다.

### 4.3 전력 (`power_final.rpt`)

| 구분 | Internal | Switching | Leakage | Total | 비중 |
|---|---:|---:|---:|---:|---:|
| Sequential | 396.8 µW | 14.8 µW | 22.3 µW | 433.8 µW | 57.2% |
| Combinational | 173.6 µW | 75.0 µW | 76.0 µW | 324.6 µW | 42.8% |
| **Total** | **570.4 µW (75.2%)** | **89.7 µW (11.8%)** | **98.3 µW (13.0%)** | **758.4 µW** | 100% |

- Genus(525.1 µW) 대비 **+44%**. 특히 **Leakage가 41.8 → 98.3 µW (약 2.35배)** 로 늘었다. `CLKBUF3` 1개당 누설 약 0.27 µW로 보이므로 203개면 약 54 µW이고, 증가분(약 56 µW)과 거의 일치한다. 즉 **추가된 CLKBUF3가 전력 증가의 주된 원인**으로 판단된다.
- 분석 조건: vectorless, 기본 활동도 0.2(입력·순차 소자), Parasitic 파일 미사용, activity 파일 없음. Genus 분석 조건과 다르므로 **두 값의 직접 비교는 참고용**이다.
- 가장 큰 단일 소모: `reset_sync_reg[1]` (DFFSR) 2.851 µW.

### 4.4 max_capacitance 273건의 해석

- 273건 중 **272건은 required 값이 0.000** 이다. 대상이 **모든 DFFSR의 Q 핀 205개 + AOI/NAND/NOR2 등 Y 핀 67개**이고, `summary_1.rpt`의 라이브러리 max_cap 표에서 이 셀들이 0.000000으로 나온다. 즉 **라이브러리에 max_capacitance가 0으로 정의된 셀이라 생기는 가짜 위반**일 가능성이 높다.
- **실제 위반은 1건**: `g1868__8428/Y` (required 0.097, actual 0.098, −0.001 pF). LED[5]로 가는 NOR3X1이다.
- 값이 큰 순서: `reset_sync_reg[1]/Q` 0.133 pF, `debounce_en_reg/Q` 0.074 pF. 리셋 및 enable 신호가 **fanout이 큰 net**임을 보여 준다. SDC의 max_fanout은 30이고 위반은 없으나, 리셋 net 구조(리셋 트리/버퍼링)는 점검할 가치가 있다.
- SDC 설정: max_transition 1,000 ps, max_fanout 30, max_cap N/A.

---

## 5. 물리 검증

### 5.1 Geometry (`geometry.rpt`)

| 유형 | 건수 |
|---|---:|
| SHORT | 456 |
| SPACING | 128 |
| OVERLAP (poly) | 81 |
| **합계** | **665** |
| Antenna | 0 |

- 발생 층: metal1 551, poly 81, metal2 17, via1 16. **대부분이 metal1 레벨 문제**이다.
- 위치는 칩 우측 영역(x 약 60~80 µm, y 20~70 µm)에 집중되어 있다.
- 관련 인스턴스: `U_FACT_INPUT_CTRL` 584회, `U_FACT_FSM` 42회, `U_FACT_REG` 27회, `U_FACT_SEG_CTRL` 11회 언급 → **`INPUT_CTRL` 부근에 편중**.
- 대표 유형: 셀 핀끼리 metal1 SHORT, 인접 셀 poly OVERLAP(`g4286` vs `g1888` 등), via 간격(SPACING, 0.0375 vs min 0.065/0.075).
- **OVERLAP 81건은 셀이 물리적으로 겹쳤다는 뜻**이므로 배치 합법화(legalization)가 깨진 상태이다. 밀도 95%에서 hold 수정 버퍼를 후반에 대량 삽입한 영향으로 추정된다.
- 조치 후보: 코어 면적 확대(밀도 70~80%대), hold 수정 후 `refinePlace`/`ecoPlace`, 재라우팅(`ecoRoute`), 이후 `verify_drc` 재실행.

### 5.2 Connectivity (`connectivity.rpt`)

| 코드 | 건수 | 내용 |
|---|---:|---|
| IMPVFC-96 | 2 | `U_FACT_INPUT_CTRL/g4442`의 vdd, gnd 단자 미연결 (약 65.7, 42~44 µm) |
| IMPVFC-200 | 2 | vdd / gnd special route에 open |
| IMPVFC-94 | 29 | dangling wire (metal1 다수는 x=93.67/10.07 가장자리, metal8 4개) |

- 핵심은 **`g4442` 셀의 전원/접지 핀이 연결되지 않은 것**이다. 이 위치(INPUT_CTRL 부근)는 geometry 위반 집중 영역과 겹치므로 **같은 원인(셀 겹침/레일 접근 불가)일 가능성**이 높다.
- dangling wire는 PG 레일 끝단 스텁이 대부분이어서 영향이 작을 수 있지만, g4442 미연결은 반드시 해결해야 한다 (`sroute`/`addStripe` 재확인).
- 참고: `summary_1.rpt`의 "Floating PG Terms 0"과 `verifyConnectivity` 결과가 다르다. 서로 검사 범위가 다르므로 `verifyConnectivity` 결과를 기준으로 삼는다.

### 5.3 `.old` 파일 비교

- `connectivity_rpt.old`, `geometry_rpt.old`(14:15)는 현재 파일(14:57)과 **타임스탬프 외 내용이 완전히 동일**하다. 그 사이 수행한 수정이 연결성과 DRC 결과에 **전혀 영향을 주지 못했거나** 리포트만 재생성된 것이므로, 같은 접근을 반복하지 말고 5.1절의 근본 원인(밀도, 겹침)을 먼저 해결해야 한다.

---

## 6. IO 및 설계 일반 (`summary_1.rpt`)

| 항목 | 값 |
|---|---|
| Instances / Std cells / Macros | 1,392 / 1,392 / 0 |
| Net / Special net | 1,645 / 2 |
| 평균 net당 pin 수 | 2.643 |
| IO 핀 수 | 58 (**모두 Unplaced**로 표시) |
| Floating IO (17) | `LED[8..15]`(8), `SEG[0..7]`(8), `SEG_DATA[7]`(1) |
| Pins without timing lib | `OAI22X1`의 A, B 핀 |

- **IO 핀 58개가 전부 Unplaced로 표시**된다. 핀 배치 방식(`editPin` 또는 `place_pin`)을 확인해야 한다. 블록 단독 연습이면 큰 문제는 아니나, 핀 위치가 없으면 IO 타이밍과 배선이 현실을 반영하지 못한다.
- Floating IO 17개는 RTL에서 구동하지 않는 출력이다. 의도(예비 LED 8개, 7-세그 DP, 미사용 `SEG` 포트)인지 포트 매핑을 확인하자.
- 라이브러리 참고 사항: `OAI22X1`에 타이밍 정보가 없는 핀이 있어 해당 셀의 타이밍 분석이 불완전할 수 있다.

---

## 7. 종합 평가

| 영역 | 상태 | 비고 |
|---|---|---|
| Setup | ✅ | WNS +9.535 ns |
| Hold | ❌ | 약 −0.8 ns, 원인 대부분 hold uncertainty 0.8 ns |
| DRV (transition/fanout) | ✅ | 위반 없음 |
| max_cap | ⚠️ | 272건은 라이브러리 0값 아티팩트, 실제 1건(−1 fF) |
| Geometry DRC | ❌ | 665건, 밀도 95%, INPUT_CTRL 부근 집중 |
| Connectivity | ⚠️ | `g4442` 전원 핀 미연결 |
| 면적 | ⚠️ | +35.8%, CLKBUF3 203개가 28% |
| 전력 | ⚠️ | +44%, 누설 증가가 주원인 |

## 8. 권장 후속 작업 (우선순위 순)

1. **Hold 제약 정정:** `set_clock_uncertainty -hold`를 setup과 분리해 현실적 값으로 설정하고 hold 최적화를 다시 수행한다. 이것만으로 상당수 위반과 CLKBUF3 사용량이 줄어들 가능성이 크다.
2. **플로어플랜 완화:** 코어 밀도를 95% → 70~80%대로 낮추어 재배치한다. 겹침(OVERLAP)과 SHORT의 근본 대책이다.
3. **CTS 및 propagated clock 확인:** 클럭 트리를 구성하고 propagated 클럭으로 setup/hold를 재확인한다.
4. **PG 연결 재작업:** `g4442` 부근의 전원 레일/스트라이프를 확인하고 `verifyConnectivity`가 깨끗해질 때까지 반복한다.
5. **DRC 재검증:** 위 수정 후 `verify_drc`, `verifyConnectivity`, `timing_hold/setup`을 다시 생성한다 (`*.old`와 비교해 변화 확인).
6. **max_cap 정리:** 라이브러리의 `max_capacitance 0` 셀은 별도 정책(제외/보정)을 정하고, 실제 위반 1건과 리셋 net(0.133 pF)의 구조를 검토한다.
7. **IO 핀 배치와 Floating IO 확인:** 핀 배치를 지정하고 미사용 포트의 의도를 RTL에서 확인한다.
8. **전력 재분석:** CTS 후 parasitic(SPEF)과 시뮬레이션 활동도(SAIF/VCD)로 재계산한다.
