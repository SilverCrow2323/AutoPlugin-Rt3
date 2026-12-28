# RtLiveArea 2.2

## 용도

홈 화면 전체를 바꿉니다. 스타일마다 전용 옵션이 있으며 Vita 설정의 **테마 및 배경 > Home Screen** 에 있습니다. 재시작은 필요 없습니다.

## 스타일

| 스타일 | 설명 |
| --- | --- |
| Original | Vita 기본 그대로 |
| Android | 위젯 화면과 앱 서랍 |
| VitaFlix | 앱 줄, 큰 그림과 설명 |
| PSVBBN | 채널: 게임, 영화, 음악, 사진, 인터넷, 홈브류, 시스템 |
| OSDPS2 | PS2 메뉴 방식: Browser, 앱 종류별 메모리 카드와 디스크 |
| Custom LiveArea | 홈 화면 대신 원하는 앱이 열림 |

## 조작

| 위치 | 버튼 | 동작 |
| --- | --- | --- |
| 홈 | SELECT + 오른쪽 / 왼쪽 | 다음 또는 이전 스타일 |
| 홈 | SELECT + 아래, 또는 위쪽 가장자리에서 쓸기 | 빠른 패널 |
| 홈 | SELECT + 위 | 뉴스 (Vita Discover) |
| Android | □ 또는 길게 터치 | 메뉴: 앱, 위젯, 페이지 |
| Android | L / R | 페이지 변경 |
| VitaFlix | 방향키, X | 선택 후 실행. L과 R은 7개씩 이동 |
| PSVBBN | X / ○ | 채널 들어가기, 돌아가기 |
| PSVBBN | L / R | 다른 채널 |
| OSDPS2 | X / 동그라미 | 들어가기, 뒤로 |
| Custom LiveArea | 돌아갈 때 L을 누르고 있기 | Vita의 홈 화면이 돌아옴 |
| 게임 중 | PS를 누른 채 SELECT | 빠른 패널 |
| 빠른 메뉴 | Style 또는 Panel 터치 | 목록 왼쪽 |
| 패널 | 스틱 | 왼쪽 밝기, 오른쪽 음량 |
| 패널 | 앱에서 □ | 다른 앱으로 변경 |

## 시작 애니메이션과 소리

Android, VitaFlix, PSVBBN, OSDPS2는 각각 전용으로, Vita가 시작될 때 한 번 나옵니다. 아무 버튼이나 누르면 끝납니다. *Start, Panel and Buttons*에서 끌 수 있습니다.

## 설명과 뉴스

Vita 설정의 **테마 및 배경 > Home Screen > Downloads** 에 있습니다. *Automatic*: AutoPlugin Rt가 열려 있는 동안 뉴스와 게임 설명을 백그라운드로 받습니다. *Now*: AutoPlugin Rt가 열리고 바로 받습니다. iTLS-Enso가 없어도 됩니다.

Vita 설정의 테마 및 배경 > Home Screen > Vita Discover. 14개 소스는 그대로이고, 아래에 내 것을 여섯 개까지 넣을 수 있습니다. RSS 또는 Atom 피드 주소를 입력하세요. 지우려면 비우세요.

## 2.2

- 앱 아이콘을 다른 홈 플러그인과 같은 방식으로 그리고, 준비된 개수를 환경설정에 표시합니다.
- Vita 설정에서 옵션이 아이콘이 있는 구역으로 나뉩니다: Change Layout, LiveArea Widgets, Quick Panel, System Applications, Vita Discover, Preferences. Preferences에서 각 기능을 켜고 끕니다.
- Vita 기본 홈의 위젯: 시계, 날짜, 배터리, 여유 공간을 모서리마다 하나씩.
- Quick Panel이 손가락을 따라옵니다. 위 가장자리에서 끌어내리고 다시 올리면 닫힙니다. PS를 누르고 있으면 레이아웃, 위젯, 숨긴 앱 스위치 세 개가 있습니다.
- 숨긴 앱의 빈자리가 남지 않고 다른 버블이 당겨집니다. 폴더가 필요 없습니다.

PS Vita 1000(OLED), 3.65 Ensō에서 개발하고 시험했습니다. 아직 개발 중이며 새 기능은 실기 확인 전입니다. 켜지지 않으면 L을 누른 채 전원을 켜세요.

## 주의

펌웨어 3.65 전용. Android, VitaFlix, PSVBBN에서는 홈 화면에서 Engram이 쉽니다. 두 번 연속 시작이 끝나지 않으면 플러그인이 스스로 꺼집니다. Vita가 켜지지 않으면 **L** 을 누른 채 켜세요.

2.0부터 스타일은 자체 페이지에 표시됩니다(베타, 아직 콘솔에서 확인되지 않음). 폴더를 쓰거나 앱을 옮기고 지우려면 *Original* 을 선택하세요.
