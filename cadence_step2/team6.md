# team6 — Door_Lock 검토 및 개선안

## 0. 검토 범위와 근거
- 검토 대상 루트: `C:\Users\Administrator\Desktop\JSilicon\cadence_step2\team6\team6`
- 근거(확인된 자료): `constraints/door_lock.sdc`, 팀 공통 `scripts/innovus/pnr_flow.tcl` 패턴, `reports/pnr/timing_setup.rpt`, `reports/pnr/timing_hold.rpt`, `reports/pnr/violations.rpt`, `reports/final/summary.rpt`, `reports/final/timing_summary.rpt`, `team_constraints_summary_by_team.md`, `team_verification_summary.md`
- 범위 제한: RTL(`src/door_lock.v` 등) 전수 리뷰, 전체 DRC 상세 분류/카운트, LVS/GDS 최종 판정은 **추가 확인 필요**. (팀 요약에 IO 상세가 덜 명시된 경우 **추가 확인 필요**.)

## 1. 현황 요약

| 항목 | 상태 | 요약(근거) |
|---|---|---|
| Setup Timing | **양호(MET 예시)** | `reports/pnr/timing_setup.rpt`, `reports/final/timing_summary.rpt`: Slack **+3.215 ns** (경로 예시: `KEY[5]` → `U_IN/KEY1_reg[5]/D`). |
| Hold Timing | **위반(FAIL 예시)** | `reports/pnr/timing_hold.rpt`: Slack **-1.010 ns** (`U_BZ/STEP_reg[14]/D`), **-0.997 ns** (`U_BZ/STEP_reg[11]/D`) 등 음수 예시 보고. |
| DRV / max_cap | **위반 예시** | `violations.rpt` 요약: `max_delay/setup`, `clock_period`, `skew`, `pulse_width`, `max_transition` 위반 없음으로 기재된 항목 존재. `max_capacitance` 최악 예시 **-0.122** (`U_BZ/g9257__8246/Y`). |
| DRC / Overlap | **확인 필요** | 상세 DRC 카운트/분류 미확인. `verifyGeometry`/`verifyConnectivity`, `reports/drc/*`, `logs/*` **추가 확인 필요**. |
| IO / Connectivity | **확인 필요** | `reports/final/summary.rpt`/팀 요약에서 미배치·플로팅 상세가 명확하지 않을 수 있음. Routed/인스턴스 등 요약 외 항목은 **추가 확인 필요**. |
| Flow / Log | **확인 필요** | `logs/*` 상세 미전수 확인. `team_verification_summary.md`: team6 `flow_summary.log` 시작 `2026-12-16 15:08:50`. |

## 2. 근거
- SDC: `constraints/door_lock.sdc` (팀 요약 기준)
  - `CLK`, **20.0 ns (50 MHz)**, `set_clock_uncertainty 0.8`, `set_clock_transition 0.3`
  - source latency `min 0.5 / max 1.0 ns`
  - `CLK`/`RESETN` 제외 I/O delay `max 8.0 / min 1.0 ns`
  - `BUFX1`(gscl45nm), `set_load 0.05`, `set_max_transition 1.0`, `set_max_fanout 30`
  - 출력 cap `max 1.0 / min 0.01 pF`, `TYPICAL`, `set_max_area 0`, `RESETN` false path(존재 시)
- 타이밍/제약(확인된 수치):
  - Setup: **+3.215 ns** (`KEY[5]` → `U_IN/KEY1_reg[5]/D`)
  - Hold: **-1.010 ns** (`U_BZ/STEP_reg[14]/D`), **-0.997 ns** (`U_BZ/STEP_reg[11]/D`)
  - max_cap 최악: **-0.122** (`U_BZ/g9257__8246/Y`)
- 요약: Routed 흐름 언급(팀 요약 기준). 상세 IO/DRC 수치는 **추가 확인 필요**.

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
- **Hold 위반 예시(`U_BZ/STEP_reg[14]/D`, `U_BZ/STEP_reg[11]/D`)**: 부저/스텝 카운터 경로에서 짧은 데이터 경로로 인한 hold 음수 가능. `set_clock_uncertainty 0.8` 일괄 적용 및 ideal clock 기준 검증 관행 영향 가능. **RTL 경로 상세 확인 필요**.
- **max_cap 최악(-0.122, `U_BZ/g9257__8246/Y`)**: 부저 구동/관련 네트 부하가 커서 구동 셀 용량 부족 가능성이 상대적으로 큼. 버퍼 삽입·셀 업사이징·분산 구동 검토 필요(면적/타이밍 영향).
- **IO/연결성/DRC**: 상세 미확인. `verifyConnectivity`, `verifyGeometry`, `reports/drc/*`로 확인해야 함.

## 4. 개선안

### 4.1 로직/설계
- RTL 전수 확인 전 추측성 수정 금지. 부저(`U_BZ`) 스텝/타이밍 카운터 경로에서 불필요한 짧은 경로 여부 검토 후 최소 리타이밍만 고려(기능 동등). 임의 지연 삽입 지양.

### 4.2 제약(SDC)
- `set_clock_uncertainty -setup 0.3 / -hold 0.1 [get_clocks CLK]` 분리 검토.
- CTS 이후 propagated clock 기준 `timeDesign -postCTS/-postRoute -hold` 재검증.
- I/O delay, `RESETN` false path를 실제 인터페이스와 대조.

### 4.3 스크립트/플로우
- `catch { optDesign -postRoute -hold }` 로그 확인 및 필요 시 제거/조건부 처리(hold ECO 은폐 방지).
- `editPin`/핀 전략으로 IO 미배치·플로팅 점검.
- DRC: `verifyGeometry`, `verifyConnectivity`, 필요 시 `ecoRoute -fix_drc` → 재검증 루프.

### 4.4 물리/배치
- Hold ECO로 `U_BZ/STEP_reg[*]` 관련 경로 보정(`-postCTS/-postRoute -hold`, 필요 시 `-drv`), setup 영향 평가.
- `U_BZ/g9257__8246/Y` 주변 max_cap(-0.122)은 우선 버퍼 체인 추가 또는 드라이브 셀 업사이징 검토 후 타이밍/면적 영향 확인.
- 부저 출력 구동 강도·배선 부하를 고려한 배치/버퍼 전략 검토(대형 cap 위반 완화).

## 5. 재검증 체크리스트
- [ ] `timing_setup.rpt`, `timing_hold.rpt`, `final/timing_summary.rpt`에서 예시 경로 재확인
- [ ] `violations.rpt`에서 `max_capacitance` 전수 확인 및 `U_BZ/g9257__8246/Y` 해소 여부 점검
- [ ] propagated clock 기준 hold 재검증
- [ ] IO 미배치/플로팅/연결성(`verifyConnectivity`) 확인
- [ ] `reports/drc/*`, `logs/drc.log`, `logs/lvs.log`, `logs/gds.log`, `results/*` **추가 확인 필요**

## 6. 결론
- team6(Door_Lock)는 **setup 예시 MET(+3.215 ns)**이나 **hold 음수 예시(특히 U_BZ STEP 레지스터)**와 **max_cap 최악(-0.122, U_BZ 관련)**이 존재함. 개선은 SDC 분리·propagated 검증, 부저 경로 hold ECO 및 cap DRV 집중 완화, IO/DRC 재검증 순이 적절함. **RTL 근본 원인, IO 상세, 전체 DRC/LVS/GDS 최종 상태**는 **추가 확인 필요**다.