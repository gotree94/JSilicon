# `scripts/innovus/generate_gds.tcl`

## 개요
Innovus에서 최종 P&R 데이터베이스를 로드한 뒤, (선택적) RC 추출 산출물(SPEF/SDF)과 최종 리포트, 그리고 GDS 스트림아웃을 수행하는 스크립트입니다. PDK 이름과 GDS 레이어 맵 파일을 환경변수로 설정할 수 있습니다.

## 실행 대상/도구
- 대상 툴: Cadence Innovus
- 디자인: `tt_um_Jsilicon`

## 주요 경로/변수
- `project_root`: `../../`
- PDK 설정 (환경변수 우선):
  - `PDK_NAME` (기본: `gpdk045`)
  - `TECH_GDS_MAP` (기본: `tech/gds/gscl45nm.map`) → `map_file`
- 입력 DB: 현재 작업 디렉터리의 `jsilicon_final.enc.dat`

## 전제 조건 / 입력
- `jsilicon_final.enc.dat`가 현재 디렉터리에 있어야 함 (없으면 디렉터리 목록 출력 후 `exit 1`)
- 선택적 RC 추출용 QRC tech: `QRC_TECH` 환경변수로 프로젝트 루트 기준 경로 지정 시에만 사용

## 동작 흐름
1. **디자인 복원**
   - `restoreDesign $enc_file $DESIGN_NAME`
   - 복원 실패(`dbGet top.name` 비어 있음) 시 에러 종료
   - `fit`
2. **RC 추출 (조건부/보수적)**
   - `QRC_TECH`가 설정되고 파일이 존재하면 `extractRC`를 `catch`로 시도
   - 아니면 "Skipping extractRC (no QRC_TECH configured)" 경고 후 DB의 post-route 타이밍 사용
3. **SPEF/SDF 생성** (`$project_root/results/extraction`)
   - `rcOut -spef $extraction_dir/tt_um_Jsilicon.spef` (catch)
   - `write_sdf -version 3.0 $extraction_dir/tt_um_Jsilicon.sdf` (catch)
   - 생성 여부를 파일 존재로 확인해 메시지 출력
4. **최종 리포트 생성** (`$project_root/reports/final`)
   - `report_timing -late > timing_summary.rpt`
   - `report_power > power.rpt`
   - `report_area > area.rpt`
   - `summaryReport -outfile summary.rpt`
   - 모두 `catch`로 감싸 부분 실패 허용
5. **GDS 스트림아웃** (`$project_root/results/gds`)
   - 출력: `tt_um_Jsilicon.gds`
   - `map_file`이 존재하면 `-mapFile` 포함하여 `streamOut` 수행
   - 없으면 기본 레이어 매핑으로 `streamOut` 수행
   - 공통 옵션: `-libName/-structureName $DESIGN_NAME -units 1000 -mode ALL`
6. **GDS 결과 확인**
   - 파일 존재 시 크기(KB/MB) 출력
   - 1000 bytes 미만이면 불완전 가능성 경고
   - 생성 실패 시 DEF(`results/def/tt_um_Jsilicon.def`)를 대안으로 안내

## 출력물
- `results/extraction/tt_um_Jsilicon.spef` (생성 시)
- `results/extraction/tt_um_Jsilicon.sdf` (생성 시)
- `reports/final/{timing_summary.rpt,power.rpt,area.rpt,summary.rpt}`
- `results/gds/tt_um_Jsilicon.gds` (주 산출물)

## 에러/예외 처리
- DB 파일 누락/복원 실패: 치명적 종료.
- RC 추출, SPEF/SDF/리포트/GDS 스트림아웃은 `catch`로 처리하여 한 단계 실패가 전체를 즉시 중단시키지 않도록 함.
- GDS 미생성 시 에러 메시지와 함께 DEF 대안 경로를 제시.

## 사용/연계 참고
- 선행: `pnr_flow.tcl` 완료로 `jsilicon_final.enc.dat` 및 DEF가 준비되어야 함.
- 실제 QRC 기반 RC 추출을 활성화하려면 `QRC_TECH` 환경변수와 사이트 맞춤 `setExtractRCMode` 설정이 필요합니다(스크립트에 TODO 성격 주석 존재).
- GDS 레이어 매핑이 PDK와 맞지 않으면 잘못된 GDS가 생성될 수 있으므로, PDK 변경 시 `TECH_GDS_MAP`을 반드시 확인해야 합니다.
