# PnR 타이밍 및 DRC 분석 리포트

> **기반 데이터:** `reports/pnr/*`, `constraints/extended_alu.sdc`, `innovus.log`

---

## 1. 현황 요약

| 항목 | 상태 | 상세 내용 및 근거 |
| :--- | :---: | :--- |
| **Setup Timing** | **양호 (Pass)** | `timing_setup.rpt` 기준 **WNS +21.529 ns**.<br>`violations.rpt` 내 `max_delay`, `setup`, `clock_period`, `skew`, `pulse_width`, `max_transition`, `max_fanout` 위반 없음. |
| **Hold Timing** | **위반 (Fail)** | `timing_hold.rpt` Top 10 기준 **WNS -0.935 ns**.<br>모두 `CLK` 동일 클럭 reg-to-reg 경로이며, 주로 `d/U_RS_232/*`에서 발생. |
| **DRV (`max_cap`)** | **소규모 위반** | `violations.rpt` 기준 `max_capacitance` 위반 **34건** (최대 `-0.008`, `a/g158230__6783/Y` 등).<br>리포트상 `required 0.000` 표기에 대해 실제 적용된 제약값 확인 필요. |
| **DRC / Overlap** | **확인 필요** | `innovus.log`에 `374 geometry drc markers` 및 `0 antenna drc markers` 기록됨.<br>단, `reports/drc/` 디렉터리가 비어 있어 상세 분류(오버랩/숏/스페이싱 등) 리포트 부재. |

---

## 2. Hold 위반 원인 분석 (리포트 기준)

1. **과도한 Clock Uncertainty 적용**
   - 위반 경로들의 공통점은 데이터 지연(Data Delay)이 매우 짧음(`~0.18 ns`).
   - Required Time 계산 시 `Clock Uncertainty 0.800 ns`가 크게 반영됨 (`constraints/extended_alu.sdc:5`의 `set_clock_uncertainty 0.8`).
2. **Ideal Clock 기준의 타이밍 분석**
   - `timing_hold.rpt`가 `Clock Network Latency (Ideal)` 기준으로 측정되어 있음.
   - CTS(Clock Tree Synthesis) 이후의 실제 propagated clock skew가 반영되지 않아 Hold 위반이 과대 계상되거나 왜곡되었을 가능성이 높음.

---

## 3. 수정 및 조치 권장 순서 (RTL 코드 수정 없이 진행)

### Step 1. SDC 제약 정리
- Hold에 과도한 `0.8 ns`를 일괄 적용하지 않고, Setup/Hold uncertainty를 분리 설정합니다.
  ```tcl
  # 예시 (플로우 및 코너에 맞게 재설정)
  set_clock_uncertainty -setup 0.3 [get_clocks CLK]
  set_clock_uncertainty -hold  0.1 [get_clocks CLK]
  ```
- `set_clock_latency -source`만으로는 네트워크 skew가 반영되지 않으므로, CTS 이후 반드시 propagated clock 기준으로 검증합니다.

### Step 2. 실제 클럭(Propagated) 기준 재분석
- CCOpt/CTS 결과에서 propagated clock을 적용하여 `report_timing -early/-late`를 재확인합니다.
  ```tcl
  timeDesign -postCTS -hold
  timeDesign -postRoute -hold
  ```

### Step 3. 자동 Hold Fix (ECO)
- Innovus에서 hold fixing을 활성화한 후, Setup 악화 제한 옵션을 확인하여 delay/buffer를 삽입합니다.
- 짧은 UART TX 경로(`CNT_TX_*`, `TX_ROUTINE_reg[0]` 등)를 보정합니다.
  ```tcl
  optDesign -postCTS -hold
  # 또는 라우팅 이후 DRV와 함께 수정 시
  optDesign -postRoute -hold -drv
  ```

### Step 4. DRV (`max_capacitance`) 정리
- Step 3의 postRoute `optDRV` 과정에서 셀 업사이즈 및 버퍼링으로 함께 정리 가능합니다.
- SDC의 `max_capacitance 1.0 (outputs only)` 설정과 리포트상 `required 0.000` 간의 불일치 원인을 재확인합니다.

### Step 5. RTL 수정 지양
- 타이밍 개선을 위한 인위적 지연 코드 삽입(RTL 수정)은 **비권장**합니다.
- 꼭 필요한 경우 기능적으로 동등한 파이프라인/enable 타이밍 재검토가 우선이며, 현재 단계에서는 **PnR ECO**가 가장 적합합니다.

---

## 4. 오버랩 / 근접(스페이싱) DRC 확인 및 대처안

### 상세 리포트 생성 (확인)
```tcl
# Connectivity 및 Geometry DRC 리포트 추출 (또는 scripts/innovus/run_drc.tcl 활용)
verifyConnectivity -type all -error 1000 -report reports/drc/connectivity.rpt
verify_drc -report reports/drc/drc.rpt -limit 1000

# 필요 시 안테나 검증 (현재 antenna marker 0건)
# verifyProcessAntenna -report reports/drc/antenna.rpt
```
- **GUI 확인:** Innovus GUI의 Marker Browser에서 `374 geometry DRC`를 유형별(Short / Spacing / Overlap / OffGrid 등)로 분류 확인합니다.

### 조치 방안
1. `ecoRoute -fix_drc` 실행 후 재검증합니다.
2. 잔여 위반 발생 시 `routeDesign -incremental` 또는 NanoRoute DRC-fix 옵션으로 정리합니다.
3. 최종적으로 `verifyConnectivity` 및 `verify_drc` **0건**을 목표로 합니다.
4. *(참고)* `summary.rpt`에 표기된 `IO unplaced/floating` 항목은 네트 오버랩과는 별개 이슈이므로, Pin Placement 관점에서 함께 확인하는 것을 권장합니다.

---

## 5. Q&A: 현재 시스템 25MHz 동작 클럭 설정에 문제가 없나?

**결론: 문제 없습니다.**

- **Setup 여유 충분:** `constraints/extended_alu.sdc:5`의 25MHz(주기 `40 ns`) 기준으로 Setup 여유(WNS)가 `+21.529 ns`로 매우 큽니다 (`reports/pnr/timing_setup.rpt:20`, `reports/pnr/summary.rpt` 기준 위반 없음).
- **Hold 위반과의 무관성:** 현재 발생한 Hold 위반(`-0.935 ns`, `reports/pnr/timing_hold.rpt`)은 클럭 주기와 무관한 **동일-엣지(same-edge) hold 이슈**이므로 25MHz 설정 때문이 아닙니다. 주로 과도한 uncertainty 설정 및 Ideal clock 기준 분석의 영향입니다.