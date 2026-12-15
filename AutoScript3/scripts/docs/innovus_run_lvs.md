# `scripts/innovus/run_lvs.tcl`

## 개요
Innovus에서 P&R 완료된 디자인(`jsilicon_final.enc.dat`)을 로드해, 레이아웃 넷리스트를 추출하고 연결성(connectivity) 기반 검증을 수행하는 LVS 보조 스크립트입니다. 실제 상용 LVS(예: Calibre/Assura signoff)의 대체가 아니라, 플로우 내에서 레이아웃 넷리스트 추출과 기본 연결성 확인을 자동화하는 용도입니다.

## 실행 대상/도구
- 대상 툴: Cadence Innovus
- 디자인: `tt_um_Jsilicon`

## 전제 조건 / 입력
- 현재 작업 디렉터리에 `jsilicon_final.enc.dat`가 존재해야 함
  - 일반적으로 `work/pnr/`에서 실행하거나 해당 경로에 DB가 있어야 함
- 스크립트는 `restoreDesign jsilicon_final.enc.dat $DESIGN_NAME`으로 디자인 복원
- DB가 없으면 에러 출력 후 `exit 1`

## 주요 변수
- `DESIGN_NAME = "tt_um_Jsilicon"`
- `project_root = [file normalize ../../]`
- `lvs_dir = $project_root/results/lvs` (없으면 생성)

## 동작 흐름
1. **디자인 로드**
   - `jsilicon_final.enc.dat` 존재 확인 → `restoreDesign ... tt_um_Jsilicon`
   - `fit`으로 화면/뷰 갱신
2. **레이아웃 넷리스트 추출** (`$lvs_dir`)
   - SPICE: `saveNetlist -excludeLeafCell -includePhysicalInst -includePowerGround $lvs_dir/layout_extracted.sp`
   - Verilog: `saveNetlist $lvs_dir/layout_extracted.v`
3. **연결성 검증**
   - `verifyConnectivity -noAntenna -noUnroutedNet -report $lvs_dir/connectivity.rpt`
4. **통계 수집**
   - 인스턴스 수: `[llength [dbGet top.insts]]`
   - 넷 수: `[llength [dbGet top.nets]]`
   - 포트 수: `[llength [dbGet top.terms -e]]`
   - 콘솔에 출력
5. **LVS 요약 리포트 작성**
   - `$lvs_dir/lvs_summary.rpt`를 직접 생성(텍스트)
   - 포함 내용: 디자인명, 날짜, 인스턴스/넷/포트 수, 생성된 넷리스트/리포트 파일명

## 출력물
- `results/lvs/layout_extracted.sp` (레이아웃 추출 SPICE 넷리스트)
- `results/lvs/layout_extracted.v` (레이아웃 추출 Verilog 넷리스트)
- `results/lvs/connectivity.rpt`
- `results/lvs/lvs_summary.rpt`

## 에러/예외 처리
- 디자인 DB(`jsilicon_final.enc.dat`) 미존재 시 즉시 종료.
- 그 외 명령 실패에 대한 별도 `catch`는 없으며, Innovus 실행 환경/DB 상태에 따라 툴 에러가 발생할 수 있음.

## 사용/연계 참고
- 선행: `pnr_flow.tcl` 완료 후 생성된 `jsilicon_final.enc(.dat)` 필요.
- 이 스크립트는 "연결성/넷리스트 추출" 중심이며, 스키매틱 대비 형식적 LVS 매칭은 포함하지 않습니다. 사인오프 LVS는 별도 툴/룰덱으로 수행해야 합니다.
- `run_drc.tcl`과 동일한 DB를 입력으로 사용하며, 보통 P&R 결과 디렉터리에서 함께 실행합니다.
