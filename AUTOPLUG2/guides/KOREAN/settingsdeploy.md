# SettingsDeploy 1.1

## 하는 일

VitaDeploy(SKGleba 제작) 메뉴를 Vita 설정의 마지막 항목으로 추가합니다: **VitaDeploy**.

## 사용 방법

- **Install HENkaku** 는 브라우저로 jailbreak.psp2.dev 를 엽니다
- **File Manager**, **Install a Different OS**, **App Downloader**: VitaDeploy가 열려 작업합니다
- **Miscellaneous**: grw0:에 SD2Vita, 포맷, 내장 메모리 카드, 배터리, 음량 제한, 데모 모드

## 1.1

- 설치되어 있어도 VitaDeploy가 없다고 나왔습니다. 설정은 앱 폴더를 볼 수 없기 때문입니다. 이제 커널이 확인합니다.
- SKGleba의 VitaDeploy 커널 부분이 함께 옵니다: grw0:의 SD2Vita, 배터리, 음량 제한, 포맷은 앱 없이 됩니다. 다른 펌웨어, App Downloader, 내장 카드는 여전히 앱을 엽니다.
- File Manager는 VitaShell을 엽니다. 문제가 생기면 메시지에 콘솔이 준 번호가 나옵니다.

PS Vita 1000(OLED), 3.65 Ensō에서 개발하고 시험했습니다. 아직 개발 중이며 새 기능은 실기 확인 전입니다. 켜지지 않으면 L을 누른 채 전원을 켜세요.

## 주의

SKGleba의 VitaDeploy 커널 부분이 함께 옵니다: grw0:의 SD2Vita, 배터리, 음량 제한, 포맷은 앱 없이 됩니다. 다른 펌웨어, App Downloader, 내장 카드는 여전히 앱을 엽니다. **!** 항목은 메모리를 지우거나 펌웨어를 바꿀 수 있어 *I Know What I Am Doing* 을 켠 뒤에만 작동합니다. PS Vita 1000 (OLED), 3.65 Ensō에서 시험했고 잘 작동합니다. 항목이 보이지 않으면 config.txt의 두 줄을 확인하고 Vita를 다시 시작하세요.

## 파일

| 파일 | 섹션 |
| --- | --- |
| ur0:tai/settingsdeploy.suprx | *NPXS10015, *NPXS10016 |
