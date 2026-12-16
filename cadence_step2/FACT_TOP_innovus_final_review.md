# FACT_TOP Innovus Final 리포트 검토 서머리

> 앞선 `FACT_TOP_innovus_pnr_review.md`(P&R 단계)에 이어지는 **final 단계 리포트** 검토이다. 두 세트를 항목별로 비교했다.

## 1. 개요

| 항목 | 내용 |
|---|---|
| 툴 / 버전 | Cadence Innovus 23.13-s082_1 (호스트 `gjchamber`) |
| 생성 일시 | 2026-12-16 14:58 (P&R 리포트는 14:57, 약 40초~1분 차이) |
| 대상 | `FACT_TOP`, Design Status: **Routed** |
| 출력 경로 | `reports/final/` (P&R 단계는 `reports/pnr/`) |
| 라이브러리 | `work/pnr/fact_top_final.enc.dat/libs/mmmc/gscl45nm.lib` (저장된 final DB에서 로드) |
| 분석한 파일 | `area_1`, `power_1`, `summary_36e35e`, `timing_summary_1` (4개) |

**한 줄 결론:** 이 4개 리포트는 **P&R 단계 결과와 사실상 동일한 설계 상태**를 final DB에서 다시 뽑은 것이다. 면적·인스턴스 수·밀도는 완전히 같고, setup slack은 +15 ps, 전력은 −0.26 µW 수준으로만 달라졌다. **즉 이전 검토에서 지적한 hold 위반, DRC 665건, 전원 연결 문제가 해결되었는지는 이 4개 파일로는 확인할 수 없다** (hold, geometry, connectivity, violations 리포트가 이번 세트에 없다).

---

## 2. P&R 단계 대비 변화

| 항목 | P&R (14:57) | Final (14:58) | 변화 |
|---|---:|---:|---|
| 총 인스턴스 | 1,392 | 1,392 | 동일 |
| Std cell 면적 | 6,480.564 | 6,480.564 | 동일 |
| 모듈별 면적/셀 수 (`area`) | – | – | **완전 동일** |
| Core density | 94.888% | 94.888% | 동일 |
| Setup worst slack | +9.535 ns | **+9.550 ns** | +15 ps |
| 총 전력 | 758.407 µW | **758.149 µW** | −0.259 µW (−0.03%) |
| Total Cap | 16.059 pF | 15.987 pF | −7.2 fF (−0.45%) |
| Design Status | Routed | Routed | 동일 |

- 설계 자체는 바뀌지 않았고, **저장된 DB를 다시 불러와 리포트를 재생성**한 단계로 보인다 (Innovus peak memory도 약 2.68 GB → 2.22 GB로 다른 세션).
- 따라서 이 문서의 면적 분석(모듈별 증가, CLKBUF3 203개 등)은 P&R 검토 문서와 동일하게 적용된다.

---

## 3. 타이밍 (`timing_summary_1.rpt`)

| 항목 | P&R | Final |
|---|---:|---:|
| Worst 경로 | `reset_sync_reg[1]/Q` → `LED[5]` | 동일 |
| Arrival time | 2.665 ns | **2.650 ns** |
| Required time | 12.200 ns | 12.200 ns |
| **Slack** | 9.535 ns | **9.550 ns** |
| 결과 | MET | MET |

경로 구성(Final): `reset_sync_reg[1]` DFFSR(CLK→Q 0.543) → BUFX2(0.521) → INVX2(0.161) → OR2X2(0.081) → NOR3X1(0.312) → `LED[5]`(0.031).

- 제약은 동일: external(output) delay 8.0 ns, uncertainty 0.8 ns, source insertion delay 1.0 ns, clock **ideal**.
- 개선분 15 ps는 최종 구간(출력 포트 부하) 0.053 → 0.031 ns 감소에서 나왔고, NOR3X1 지연은 오히려 0.304 → 0.312 ns로 소폭 늘었다. 의미 있는 설계 변경이라기보다 **RC/부하 계산 차이** 수준이다.
- 여전히 병목은 **리셋 신호의 큰 부하**이다. `reset_sync_reg[1]`의 CLK→Q 0.543 ns와 후속 BUFX2 0.521 ns가 경로 지연의 절반 이상(약 1.06 ns / 1.65 ns)을 차지한다. 리셋 net 구조(리셋 트리/버퍼링)가 개선 대상이다.
- 이 리포트는 `report_timing -late`(setup) 1건뿐이다. **Hold(`-early`)가 없다.** P&R 단계에서 hold가 −0.8 ns로 위반이었으므로 final 단계의 hold 상태는 별도 확인이 필요하다.

---

## 4. 면적 (`area_1.rpt`)

`area_final.rpt`와 **모든 값이 동일**하다.

| 인스턴스 | Inst 수 | Total area |
|---|---:|---:|
| `FACT_TOP` (전체) | 1,392 | **6,480.564** |
| `U_FACT_INPUT_CTRL` | 464 | 2,223.074 |
| `U_FACT_SEG_CTRL` | 312 | 1,338.444 |
| `U_FACT_TIMER` | 178 | 953.618 |
| `U_FACT_REG` | 65 | 382.480 |
| `U_FACT_FSM` | 44 | 158.154 |
| `U_FACT_STEP_MOTOR` | 24 | 94.799 |
| `U_FACT_ALU` | 39 | 88.228 |
| Top 직속 잔여 | 266 | 1,241.767 |

- Genus 대비 +35.8% 증가 상태(4,770.9 → 6,480.6)가 그대로 유지된다. 증가의 대부분은 `CLKBUF3` 203개(1,810.1, 전체의 27.9%)이다.
- 따라서 hold 수정용 지연 셀로 추정되는 CLKBUF 계열을 줄이는 작업은 아직 이루어지지 않았다.

---

## 5. 전력 (`power_1.rpt`)

| 구분 | Internal | Switching | Leakage | Total | 비중 |
|---|---:|---:|---:|---:|---:|
| Sequential | 396.8 µW | 14.8 µW | 22.3 µW | 433.8 µW | 57.22% |
| Combinational | 173.6 µW | 74.7 µW | 76.0 µW | 324.3 µW | 42.78% |
| **Total** | **570.4 µW (75.24%)** | **89.5 µW (11.80%)** | **98.3 µW (12.96%)** | **758.1 µW** | 100% |

- P&R 단계(758.4 µW) 대비 **switching 89.72 → 89.47 µW** 감소분만 반영되어 총 −0.26 µW이다. Internal, Leakage는 사실상 동일하다.
- 분석 조건은 동일: vectorless, 입력/순차 소자 기본 활동도 0.2, Parasitic 파일 없음, 활동 파일 없음, vdd 1.1 V, 50 MHz.
- 가장 큰 단일 소모: `reset_sync_reg[1]`(DFFSR) 2.851 µW. 가장 큰 누설 셀: `FE_PHC340_stop_pulse`(CLKBUF3) 0.267 µW.
- **Genus 합성(525.1 µW) 대비 +44% 상태 유지.** 누설 증가(41.8 → 98.3 µW)는 CLKBUF3 203개 영향으로 설명된다.
- 클럭 전력은 계속 0으로 표시된다(`Clock (Combinational/Sequential)` 0). CTS가 수행되지 않았거나 클럭 트리 인식이 안 된 상태로 보이므로, 실제 클럭 전력은 과소평가되어 있을 가능성이 높다.

---

## 6. 설계 요약 (`summary_36e35e.rpt`)

`summary_1.rpt`와 비교하면 **차이는 4줄뿐**이다 (타임스탬프, 출력 경로, 라이브러리 핀 레이어 정보).

| 항목 | 값 (두 세트 동일) |
|---|---|
| Instances / Std cells / Macros | 1,392 / 1,392 / 0 |
| Net / Special net | 1,645 / 2 |
| Core area / Core density | 6,829.7 µm² / 94.888% |
| IO 핀 | 58개 모두 Unplaced로 표시, Floating IO 17개 |
| 총 배선 길이 | 29,938 µm |

**유일한 실질 차이: 라이브러리 핀 레이어 정보**

- P&R 단계: 핀 레이어 `metal2`, `metal1`
- Final 단계: 핀 레이어 `metal2`, `metal1`, **`poly`**, 주의 문구도 "poly, metal1 and metal2 pins"로 바뀜
- 즉 final DB를 다시 로드하면서 **poly 층에 핀이 있는 것으로 인식**된다. 이전 검토의 DRC OVERLAP 81건이 모두 poly 층이었으므로 연관될 가능성이 있으나, 이 리포트만으로 인과를 단정할 수는 없다.
- Innovus는 이 경우 `setPlaceMode -prerouteAsObs {1 2 3}` 설정을 권고한다. 배치 단계에서 PG 프리라우트를 장애물로 취급해 핀 접근성을 확보하라는 뜻이다. **현재 배치 스크립트에 해당 설정이 있는지 확인**해 볼 만하다.

미해결로 남은 항목(P&R 검토와 동일): IO 핀 전부 Unplaced, Floating IO 17개(`LED[8..15]`, `SEG[0..7]`, `SEG_DATA[7]`), `OAI22X1`의 타이밍 정보 없는 핀 A, B.

---

## 7. 이 세트로 확인 가능 / 불가능한 것

| 항목 | 상태 | 비고 |
|---|---|---|
| Setup 타이밍 | ✅ 통과 (+9.550 ns) | 확인됨 |
| 면적 / 인스턴스 | 변화 없음 | 확인됨 |
| 전력 | 변화 거의 없음 | 확인됨 |
| **Hold 위반 해소 여부** | ❓ 확인 불가 | hold 리포트 없음 |
| **Geometry DRC 665건** | ❓ 확인 불가 | geometry 리포트 없음 |
| **Connectivity(g4442 전원 핀)** | ❓ 확인 불가 | connectivity 리포트 없음 |
| max_cap / transition / fanout | ❓ 확인 불가 | violations 리포트 없음 |

면적과 인스턴스 수가 P&R 때와 완전히 같으므로, **hold 위반이나 셀 겹침을 고치기 위한 배치/버퍼 변경은 이 DB에 반영되지 않았을 가능성이 높다.** 실제로 수정이 있었다면 CLKBUF 수나 면적이 바뀌었어야 한다.

## 8. 권장 후속 작업

1. **Final 단계에서도 전체 검증 리포트를 생성한다:** `report_timing -early`(hold), `verify_drc`(geometry), `verifyConnectivity`, `report_constraint -all_violators` 를 `reports/final/`에도 출력해 P&R 단계와 비교한다.
2. **Hold 제약 정정이 선행되어야 한다:** `set_clock_uncertainty -hold`를 setup과 분리하고, 이후 `optDesign -postRoute -hold`를 수행한다 (자세한 근거는 P&R 검토 문서 3.2절).
3. **플로어플랜 밀도 완화(95% → 70~80%대)** 후 재배치·재라우팅으로 SHORT/OVERLAP을 줄인다.
4. **`setPlaceMode -prerouteAsObs {1 2 3}`** 적용 여부를 확인한다 (poly 핀 인식 관련 경고).
5. 리셋 net(`reset_sync_reg[1]`)의 fanout 구조를 개선해 worst 경로의 약 1 ns를 줄인다.
6. CTS와 propagated clock, SPEF 기반 전력 재분석을 수행한다.
