# `scripts/innovus/run_drc.tcl`

## 개요
Innovus에서 P&R 완료된 디자인(`jsilicon_final.enc.dat`)을 로드해 기하(geometry) 및 연결성(connectivity) DRC성 검증을 수행하고 요약 리포트를 생성하는 스크립트입니다. Innovus 내장 검증용으로, 테이프아웃용 사인오프 DRC(Calibre/Assura 등)를 대체하지 않습니다.

## 실행 대상/도구
- 대상 툴: Cadence Innovus
- 디자인: `tt_um_Jsilicon`
- 기준 기술 표기: FreePDK45 (gscl45nm) (요약 리포트에 기록)

## 전제 조건 / 입력
- 현재 작업 디렉터리에 `jsilicon_final.enc.dat` 존재
- `restoreDesign jsilicon_final.enc.dat $DESIGN_NAME`로 복원
- DB 미존재 시 에러 출력 후 `exit 1`

## 주요 변수
- `DESIGN_NAME = "tt_um_Jsilicon"`
- `project_root = [file normalize ../../]`
- `drc_dir = $project_root/reports/drc` (없으면 생성)

## 동작 흐름
1. **디자인 로드**
   - DB 존재 확인 후 `restoreDesign`
   - `fit` 실행
2. **Geometry DRC**
   - `verifyGeometry -report $drc_dir/geometry_detailed.rpt`
3. **Connectivity DRC**
   - `verifyConnectivity -report $drc_dir/connectivity_drc.rpt`
4. **DRC 요약 리포트 생성**
   - `$drc_dir/drc_summary.rpt`를 직접 작성
   - 포함 내용: 디자인/날짜/기술(FreePDK45 gscl45nm), 수행한 체크 항목, 상세 리포트 파일명
   - "For production tapeout, formal DRC with Calibre/Assura is required." 주석 포함

## 출력물
- `reports/drc/geometry_detailed.rpt`
- `reports/drc/connectivity_drc.rpt`
- `reports/drc/drc_summary.rpt`

## 에러/예외 처리
- 디자인 DB 미존재 시 즉시 종료.
- 검증 명령 자체는 `catch` 없이 실행됨(실패 시 툴 에러가 그대로 노출).

## 사용/연계 참고
- 선행: `pnr_flow.tcl`이 생성한 최종 DB(`jsilicon_final.enc.dat`) 필요.
- `run_lvs.tcl`과 함께 P&R 이후 기본 물리 검증 단계로 사용하기 적합합니다.
- 요약 리포트에 위반 개수는 직접 파싱하지 않고 "See detailed reports for violation counts"로 안내합니다.
