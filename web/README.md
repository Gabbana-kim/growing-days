# 마을이 자라는 시간 — 웹 테스트판

`web/index.html`을 더블클릭하면 바로 실행됩니다. 설치나 서버는 필요 없습니다.
다른 사람에게 보낼 때는 `web` 폴더를 통째로 압축해서 보내세요.

## 원본과 같은 것
- 생산·판매·운송·해금·업그레이드·12시간 복귀 정산 규칙과 모든 수치 (`data/*.json`을 그대로 사용)
- 프롤로그와 튜토리얼 대사

- 퀘스트 6개 (`data/quest.json`: 메인 4, 히든 2)

## 웹판에서 임시로 채운 것 (`web/js/config.js`에서 수정)
- 마을 레벨: 누적 판매액 기준. 원본은 항상 Lv1이라 주민 주택을 지을 수 없음
- 꾸미기 가격과 배치
- 밀밭·제분소 건설비 남겨 두기 (진행 불가 방지)
- 전용 그림이 없는 시설 4곳(커피농장·로스팅·꽃밭·잡화점)의 임시 그림
- 황금 밀·우수한 밀가루 확률 1% (`WEB.quest.rare`)
- 심은 씨앗의 효과(다음 수확 때 밀 +1), 영입한 주민은 이름 앞에 ★ 표시. 주민 등장 시점은 원본대로 시설 건설 때
- 구역 3곳(마을·생산시설·재배시설)과 배경 지도에 맞춘 부지 배치 (`WEB.zones`, `WEB.plots`)

## 수치를 바꿔 보려면
1. `data/*.json`을 수정합니다.
2. `powershell -ExecutionPolicy Bypass -File tools\build_web.ps1 -DataOnly`를 실행합니다.
3. 브라우저를 새로고침합니다.

그림이나 음악을 바꿨다면 `-DataOnly` 없이 실행하세요.

## 검사
- 규칙 검사: `node tests/web/run_tests.js`
- 진행 속도 측정: `node tests/web/pacing.js`
- 실제 브라우저 검사: `node tests/web/browser.js new <스크린샷 폴더>` (`new`, `late`, `phone`. Node 22 이상)
