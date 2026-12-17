# team5 — BAM (bam_test) 검토 및 개선안

## 0. 검토 범위와 근거
- 검토 대상 루트: `C:\Users\Administrator\Desktop\JSilicon\cadence_step2\team5\team5`
- 근거(확인된 자료): `constraints/bam.sdc`, 팀 공통 `scripts/innovus/pnr_flow.tcl` 패턴, `reports/pnr/timing_setup.rpt`, `reports/pnr/timing_hold.rpt`, `reports/pnr/violations.rpt`, `reports/final/summary.rpt`, `reports/final/timing_summary.rpt`, `team_constraints_summary_by_team.md`, `team_verification_summary.md`
- 범위 제한: RTL(`src/bam_test.v` 등) 전수 리뷰, 전체 DRC 상세 분류/카운트, LVS/GDS 최종 판정은 **추가 확인 필요**.

## 1. 현황 요약

| 항목 | 상태 | 요약(근거) |
|---|---|---|
| Setup Timing | **양호(MET 예시)** | `reports/pnr/timing_setup.rpt`, `reports/final/timing_summary.rpt`: Slack **+2.468 ns** (경로 예시: `KEY[7]` → `UCNT_reg[0]/D`). |
| Hold Timing | **위반(FAIL 예시)** | `reports/pnr/timing_hold.rpt`: Slack **-0.904 ns** (`CNT_SOUND_reg[7]/D`) 등 음수 예시 보고. |
| DRV / max_cap | **위반 예시** | `violations.rpt` 요약: `max_delay/setup`, `clock_period`, `skew`, `pulse_width`, `max_transition` 위반 없음으로 기재된 항목 존재. `max_capacitance` 최악 예시 **-0.012** (`g18386__9945/Y`). |
| DRC / Overlap | **확인 필요** | 상세 DRC 카운트/분류 미확인. `verifyGeometry`/`verifyConnectivity`, `reports/drc/*`, `logs/*` **추가 확인 필요**. |
| IO / Connectivity | **확인 필요** | `reports/final/summary.rpt`/팀 요약에서 미배치·플로팅 상세 수치가 명확히 정리되지 않은 경우가 있어, Routing/인스턴스 수 등 요약 외 구체 항목은 **추가 확인 필요**. |
| Flow / Log | **확인 필요** | `logs/*` 상세 미전수 확인. `team_verification_summary.md`: team5 `flow_summary.log` 시작 `2026-12-16 15:05:27`. |

## 2. 근거
- SDC: `constraints/bam.sdc` (팀 요약 기준)
  - `CLK`, **20.0 ns (50 MHz)**, `set_clock_uncertainty 0.8`, `set_clock_transition 0.3`
  - source latency `min 0.5 / max 1.0 ns`
  - `CLK`/`RESETN` 제외 I/O delay `max 8.0 / min 1.0 ns`
  - `BUFX1`(gscl45nm), `set_load 0.05`, `set_max_transition 1.0`, `set_max_fanout 30`
  - 출력 cap `max 1.0 / min 0.01 pF`, `TYPICAL`, `set_max_area 0`, `RESETN` false path(존재 시)
- 타이밍/제약(확인된 수치):
  - Setup: **+2.468 ns** (`KEY[7]` → `UCNT_reg[0]/D`)
  - Hold: **-0.904 ns** (`CNT_SOUND_reg[7]/D`)
  - max_cap 최악: **-0.012** (`g18386__9945/Y`)
- 요약: `reports/final/summary.rpt`/팀 요약 기준 Routed 흐름 언급(상세 IO 카운트는 **추가 확인 필요**)

### 스크립트 근거(요약, 팀 공통 `scripts/innovus/pnr_flow.tcl` 패턴)
```tcl
floorPlan -r 1.0 0.70 10.0 10.0 10.0 10.0
editPin -fixOverlap 1 -unit MICRON -spreadType start -spreadDirection clockwise -pin $all_ports
catch { addRing ... }
catch { addStripe ... }
sroute -connect {corePin} -nets {vdd gnd}
setPlaceMode -congEffort high -timingDriven true
optDesign -preCTS
create_ccopt_clock_tree_spec -immediate
ccopt_design
optDesign -postCTS -hold
routeDesign
catch { optDesign -postRoute -hold }
addFiller
verifyGeometry
verifyConnectivity
report_timing
report_constraint -all_violators
defOut
saveNetlist
```

## 3. 원인 분석
- **Hold 위반 예시(`CNT_SOUND_reg[7]/D`)**: 사운드/타이머 카운터 계열 경로에서 짧은 데이터 지연으로 hold 음수 가능. uncertainty 0.8 ns 일괄 및 ideal clock 기반 검증 관행 영향 가능. **RTL/경로 상세 확인 필요**.
- **max_cap 예시(-0.012)**: 국소 구동/부하 이슈 가능. 소규모지만 ECO로 정리 권장.
- **IO/연결성**: 팀 요약에서 세부 미배치·플로팅이 명확히 적히지 않은 경우가 있으므로 `summary.rpt`, `logs/*`, `verifyConnectivity` 결과로 확인 필요.

## 4. 개선안

### 4.1 로직/설계
- RTL 전수 확인 전 추측성 수정 금지. 사운드/키 스캔·카운터 관련 경로에서 불필요한 짧은 경로 검토 후 최소 리타이밍만 고려(기능 동등).

### 4.2 제약(SDC)
- `set_clock_uncertainty -setup 0.3 / -hold 0.1 [get_clocks CLK]` 검토.
- CTS 이후 propagated clock 기준 `timeDesign -postCTS/-postRoute -hold` 재검증.
- I/O delay, `RESETN` false path 실제 인터페이스 대조.

### 4.3 스크립트/플로우
- `catch { optDesign -postRoute -hold }` 로그 확인 및 필요 시 제거/조건부 처리.
- `editPin`·핀 전략 점검으로 IO 미배치/플로팅 여부 해소.
- DRC: `verifyGeometry`, `verifyConnectivity`, 필요 시 `ecoRoute -fix_drc` 루프.

### 4.4 물리/배치
- Hold ECO로 `CNT_SOUND_reg[7]/D` 등 경로 보정, setup 영향 확인.
- `g18386__9945/Y` 인근 max_cap 버퍼/업사이징 후 평가.

## 5. 재검증 체크리스트
- [ ] `timing_setup.rpt`, `timing_hold.rpt`, `final/timing_summary.rpt` 재확인
- [ ] `violations.rpt`에서 `max_transition`·`max_capacitance` 전수 확인
- [ ] propagated clock 기준 hold 재검증
- [ ] IO 미배치/플로팅/연결성(`verifyConnectivity`) 확인
- [ ] `reports/drc/*`, `logs/drc.log`, `logs/lvs.log`, `logs/gds.log`, `results/*` **추가 확인 필요**

## 6. 결론
- team5(BAM)는 **setup 예시 MET(+2.468 ns)**, **hold 예시 음수(-0.904 ns)**, **max_cap 예시(-0.012)**가 존재함. 개선은 SDC 분리·propagated 검증, hold ECO, cap 정리, IO/DRC 재검증 순이 적절함. **RTL 근본 원인, IO 상세 카운트, 전체 DRC/LVS/GDS 최종 상태**는 **추가 확인 필요**다.