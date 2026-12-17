# team2 — Extended_ALU 검토 및 개선안

## 0. 검토 범위와 근거
- 검토 대상 루트: `C:\Users\Administrator\Desktop\JSilicon\cadence_step2\team2\team2`
- 근거(이번 검토에서 확인한 파일/자료): `constraints/extended_alu.sdc`, `scripts/innovus/pnr_flow.tcl` 계열(팀 공통 패턴 요약), `reports/pnr/timing_setup.rpt`, `reports/pnr/timing_hold.rpt`, `reports/pnr/violations.rpt`, `reports/final/summary.rpt`, `reports/final/timing_summary.rpt`, `team_constraints_summary_by_team.md`, `team_verification_summary.md`, 그리고 대화에서 수집된 팀2 요약 수치
- 주의(리포트 일관성): 기존 `team2.md`(과거 버전)에는 `WNS +21.529 ns`, `Hold WNS -0.935 ns`, `max_cap 34건/최대 -0.008` 등과 `25 MHz/40 ns` 관련 서술이 포함되어 있으나, 본 문서는 **현재 확인된 SDC/리포트 근거(`20.0 ns / 50 MHz`, 아래 수치)**를 기준으로 작성함. 과거 값은 `리포트 버전/코너/제약 재적용 여부 확인 필요`로 분리 표기.
- 범위 제한: RTL(`src/`) 전수 리뷰, 전체 DRC 상세 분류/카운트(파일 미비 시), LVS/GDS 최종 판정은 **추가 확인 필요**.

## 1. 현황 요약

| 항목 | 상태 | 요약(근거) |
|---|---|---|
| Setup Timing | **양호(MET 예시)** | `reports/pnr/timing_setup.rpt` 계열/요약 기준: Slack **+1.767 ns**, 시작점 `B[3]` → 종점 `Z[3]` 예시. 상세 분해 예: required **12.200**, arrival **10.433**, input delay **8**, source insertion **1**, external delay **8**, phase **20**, uncertainty **0.8**. |
| Hold Timing | **위반(FAIL 예시)** | Hold Slack 예시: `d/U_RS_232/CNT_TX_BIT_RATE_reg[5]/D` **-0.952 ns**, `CNT_TX_DATA_reg[2]/D` **-0.920 ns**, `TX_CHAR0_reg[4]/D` **-0.908 ns**. |
| DRV / max_cap | **소규모 위반 예시** | `reports/pnr/violations.rpt` 요약: setup/max_delay/clock_period/skew/pulse_width/max_transition 위반 없음. `max_capacitance` 최악 예시 **-0.015** (`d/FE_RC_0_0/Y`). |
| DRC / Overlap | **확인 필요** | 과거 `team2.md`/로그 언급 기준: `innovus.log`에 `374 geometry drc markers`, `0 antenna drc markers`가 기록되었다는 서술이 있으나, `reports/drc/` 상세 리포트 부재/미확인 가능. 본 문서에서는 수치/분류 확정 불가 → **추가 확인 필요**(상세 rpt 생성/확인 필요). |
| IO / Connectivity | **이슈 관찰** | `reports/final/summary.rpt` 요약: Routed, Design **Extended_ALU**, **# Instances 1272**. 요약상 **unplaced IO 43**, **floating** `SEG_DATA[0]`, `SEG_COM[2..7]`, 그리고 IO가 non-IO instance에 연결된 것으로 보고된 이슈 언급(요약). 상세 위치/개수는 **추가 확인 필요**. |
| Flow / Log | **확인 필요** | 플로우 로그(`logs/*`) 기반 상세 에러/경고는 본 근거 범위에서 전수 확인되지 않음. `team_verification_summary.md`에는 team2 `flow_summary.log` 시작 시각 `2026-12-16 14:52:36` 기록 언급. |

## 2. 근거
- SDC: `constraints/extended_alu.sdc` (팀 요약 기준)
  - `CLK`, 기간 **20.0 ns (50 MHz)**, `create_clock -name CLK -period 20.0 [get_ports CLK]`
  - `set_clock_uncertainty 0.8`, `set_clock_transition 0.3`
  - source latency `min 0.5 ns / max 1.0 ns` (`-source`)
  - `CLK`/`RESETN` 제외 I/O delay `max 8.0 ns / min 1.0 ns`
  - `set_driving_cell -lib_cell BUFX1` (gscl45nm), `set_load 0.05`, `set_max_transition 1.0`, `set_max_fanout 30`
  - 출력 cap `max 1.0 pF / min 0.01 pF`, `TYPICAL (min=max, gscl45nm)`, `set_max_area 0`
  - `RESETN` 존재 시 `set_false_path -from [get_ports RESETN]`
- 타이밍/제약(현재 확인된 수치):
  - Setup: Slack **+1.767 ns** (`B[3]` → `Z[3]` 경로 예시, 위 분해값 포함)
  - Hold: **-0.952 ns** (`d/U_RS_232/CNT_TX_BIT_RATE_reg[5]/D`), **-0.920 ns** (`CNT_TX_DATA_reg[2]/D`), **-0.908 ns** (`TX_CHAR0_reg[4]/D`)
  - `reports/pnr/violations.rpt` 요약: `max_delay/setup`, `clock_period`, `skew`, `pulse_width`, `max_transition` 위반 없음; `max_capacitance` 최악 예시 **-0.015** (`d/FE_RC_0_0/Y`)
- 요약:
  - `reports/final/summary.rpt` 요약: Routed, Design **Extended_ALU**, **# Instances 1272**; unplaced IO **43**, floating `SEG_DATA[0]`, `SEG_COM[2..7]`, IO↔non-IO 연결 관련 이슈 언급(요약)
- 과거 문서 불일치(명시): 기존 `team2.md`의 `WNS +21.529 ns`, `Hold WNS -0.935 ns`, `max_cap 34건/최대 -0.008`, `374 geometry drc markers / 0 antenna` 및 `25 MHz/40 ns` 서술은 **현재 SDC(`20.0 ns/50 MHz`) 및 위 수치와 상충**하므로, `리포트 버전/코너/제약 재적용 여부 확인 필요`로 간주.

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
- **Hold 위반 예시(추정 요인)**: `CNT_TX_BIT_RATE_reg[*]`, `CNT_TX_DATA_reg[*]`, `TX_CHAR0_reg[*]` 등 UART TX/카운터·시리얼화 경로는 데이터 지연이 짧은 구간에서 hold slack이 음수가 되기 쉬움. 현재 제약은 `set_clock_uncertainty 0.8`를 일괄 적용하고, hold 검증이 ideal clock 기준으로 해석될 여지가 있어(과거 분석 관점) 실제 CTS propagated clock 반영 전에는 과대/왜곡 가능. **정확한 경로별 셀·로직 원인은 RTL/상세 rpt 교차 확인 필요**.
- **max_capacitance 예시(-0.015, `d/FE_RC_0_0/Y`)**: 국소 네트 로드 과다 또는 구동 능력 부족 가능성. DRV 정리는 `optDesign -postRoute -hold -drv` 또는 후속 ECO에서 버퍼링/업사이징으로 완화 가능하나, setup 영향 검토 필요.
- **IO 미배치/플로팅/비정상 연결**: `unplaced IO 43`, `SEG_DATA[0]`, `SEG_COM[2..7]` 플로팅, IO가 non-IO instance에 연결된 보고는 핀 배치 스크립트/제약, 포트 정의 불일치, RTL-패키지 매핑 오류 가능성을 시사. `editPin` 옵션 및 포트 목록, top 포트 정의를 점검해야 함.
- **리포트 불일치**: 과거 버전 수치와 현재 SDC/수치가 다르므로, **같은 툴 버전·같은 코너·같은 제약 적용 상태**로 다시 생성된 리포트인지 확인 필요(문서 간 혼선 방지).

## 4. 개선안

### 4.1 로직/설계
- RTL 전수 확인 전 **추측성 수정 금지**. UART TX 관련(`CNT_TX_*`, `TX_ROUTINE`/전송 레지스터 경로)에서 불필요하게 짧은 데이터 경로가 생기도록 한 구조가 있는지 검토하고, 기능 동등 범위에서 **최소 리타이밍/파이프라인 검토**만 고려.
- 세그먼트/디코드 경로(`SEG_DATA`, `SEG_COM`)는 핀 정의·출력 논리 일치 여부를 RTL과 제약/핀맵에서 교차 확인. 임의의 RTL 지연 삽입은 지양.

### 4.2 제약(SDC)
- signoff 기준에 맞춰 `set_clock_uncertainty`를 setup/hold 분리 검토:
  ```tcl
  set_clock_uncertainty -setup 0.3 [get_clocks CLK]
  set_clock_uncertainty -hold  0.1 [get_clocks CLK]
  ```
- CTS 이후 **propagated clock** 기준으로 `timeDesign -postCTS -hold`, `timeDesign -postRoute -hold` 재검증.
- `extended_alu.sdc`의 20.0 ns/50 MHz, I/O delay, `RESETN` false path가 실제 보드/상위 인터페이스와 일치하는지 재확인. 과거 문서의 25 MHz/40 ns 언급은 **오적용 여부 점검** 대상.

### 4.3 스크립트/플로우
- `catch { optDesign -postRoute -hold }`는 hold ECO 실패를 숨길 수 있으므로 로그 확인 후 필요 시 제거/조건부 처리 검토.
- `editPin -fixOverlap 1 ... -pin $all_ports` 전에 clock/reset 핀 및 세그먼트/출력 핀 의도 배치를 명시적으로 검토하고, `unplaced IO 43`, `SEG_DATA[0]`, `SEG_COM[2..7]`가 해결되도록 핀 목록/방향/제약을 점검.
- `addRing`/`addStripe`, `sroute`의 `catch`는 전력망 생성 실패를 은폐할 수 있으므로 결과 검증 절차를 강화.
- DRC: `verifyGeometry`, `verifyConnectivity` 재실행. 과거 `374 geometry drc markers`가 있었다면 `ecoRoute -fix_drc` → 증분 라우팅/DRC-fix → 재검증 루프로 `verify_drc`/`verifyConnectivity` 0건 목표. `reports/drc/`에 상세 rpt 생성 여부를 확인.

### 4.4 물리/배치
- Hold ECO로 UART TX 카운터/시리얼화 관련 짧은 경로 보정(`optDesign -postCTS -hold`, 필요 시 `-postRoute -hold -drv`), setup 악화 제한 확인.
- `max_capacitance -0.015` 네트(`d/FE_RC_0_0/Y` 등)는 버퍼 삽입/셀 업사이징으로 완화하되 타이밍/면적 영향 평가.
- 핀 배치: unplaced/floating IO 및 IO-비IO 연결 문제를 우선 해소(포트 정의, 핀 할당, RTL 일치).

## 5. 재검증 체크리스트
- [ ] `reports/pnr/timing_setup.rpt`, `reports/final/timing_summary.rpt`에서 setup Slack(+1.767 ns 예시) 및 대표 경로 재확인
- [ ] `reports/pnr/timing_hold.rpt`에서 `d/U_RS_232/CNT_TX_BIT_RATE_reg[5]/D`, `CNT_TX_DATA_reg[2]/D`, `TX_CHAR0_reg[4]/D` 등 음수 slack 해소 여부 확인
- [ ] `reports/pnr/violations.rpt`에서 `max_capacitance` 위반 목록/최악값 재확인
- [ ] CTS 이후 propagated clock 기준 `timeDesign -postCTS/-postRoute -hold` 재실행
- [ ] `editPin`/핀 배치 후 unplaced IO(43) 및 `SEG_DATA[0]`, `SEG_COM[2..7]` 플로팅 해소 확인, IO-비IO 연결 이슈 해소 확인
- [ ] `verifyGeometry`, `verifyConnectivity`, (가능 시) `verify_drc` 결과 확인 및 상세 DRC rpt 생성
- [ ] 과거 `team2.md` 수치와 현재 리포트의 불일치 원인(코너/버전/제약 재적용) 문서화
- [ ] (해당 시) `logs/drc.log`, `logs/lvs.log`, `logs/gds.log`, `results/lvs/*`, `results/gds/*`로 최종 물리/검증 상태 확인

## 6. 결론
- 현재 확인된 근거 기준으로 team2(Extended_ALU)는 **setup 예시는 MET(+1.767 ns)**이나, **hold 음수 slack 예시 다수(-0.908~-0.952 ns)**와 **max_cap 예시(-0.015)**가 존재함. 또한 요약상 **unplaced/floating IO 및 IO-비IO 연결 이슈**가 보고되어 핀/포트 정합성 점검이 필요함.
- 개선은 (1) SDC uncertainty 분리 및 propagated clock 기반 재검증, (2) UART/카운터 관련 hold ECO 및 cap DRV 정리, (3) 핀 배치/포트 정의 수정 및 DRC/연결성 재검증 순서가 적절함.
- 과거 `team2.md`의 수치(예: `+21.529 ns`, `-0.935 ns`, `374 geometry markers` 등)는 **현재 근거와 불일치**하므로 혼용하지 말고, 리포트 재생성/코너 확인 후 갱신해야 함. **RTL 근본 원인 확정, 전체 DRC 상세 카운트, LVS/GDS 최종 통과 여부**는 **추가 확인 필요**다.