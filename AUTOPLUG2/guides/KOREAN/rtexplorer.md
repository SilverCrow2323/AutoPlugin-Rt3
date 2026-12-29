# Esplora Risorse (파일 탐색기) 1.0 베타

## 용도

설정에서 Vita의 폴더를 엽니다. 화면은 Sony 스타일입니다. 설정의 마지막 항목 **파일 탐색기**입니다. 안의 메뉴는 영어입니다.

## 사용법

*All the Memories*를 고르거나 `ux0:data` 또는 `ur0:tai`로 바로 갑니다. *Show System Partitions*는 Sony의 파티션을 읽기 전용으로 추가합니다.

| 버튼 | 동작 |
| --- | --- |
| X | 열기 |
| □ | 선택: 그 뒤에는 터치로도 선택 |
| △ | 메뉴: 복사, 잘라내기, 붙여넣기, 삭제, 이름 변경, 상세 정보, 새 폴더, 정렬 |
| O | 뒤로. 선택한 것이 있으면 선택 해제 |
| L / R | 처음과 끝 |

## 못 하는 것

폴더와 텍스트만 엽니다. 그림, 음악, 동영상, 압축 파일, VPK는 File Manager 앱이나 VitaShell을 쓰세요. FTP는 없습니다. 게임 파일은 암호화된 상태입니다.

## 주의

휴지통이 없습니다. `ur0:tai`, `ux0:app` 등 콘솔에 필요한 폴더는 삭제, 이동, 이름 변경을 할 수 없습니다. 그 안의 내용은 확인 후 가능합니다. 덮어쓰지 않으며 두 번째 사본은 *이름 (2)*가 됩니다. **베타: PC에서만 시험했고 콘솔에서는 한 번도 시험하지 않았습니다. 중요한 것은 백업하세요.** 문제가 생기면 기록은 `ur0:data/rtexplorer/log.txt`에 있습니다.

## 파일

| 파일 | 위치 |
| --- | --- |
| rtexplorer.suprx | ur0:tai/, *NPXS10015 |
| rtexplorer_k.skprx | ur0:data/rtexplorer/ |
| rtexplorer_ui.suprx | ur0:data/rtexplorer/ |
| rtexplorer.rco | ur0:data/rtexplorer/ |
