# Build Boot 1.0

## 하는 일

Vita가 시작할 때 **X** 를 누르고 있으면 어디서 시작할지 묻는 메뉴가 나옵니다. 콘솔에 있는 메모리만 표시됩니다.

| Menu | |
| --- | --- |
| SD2Vita | SD2Vita가 ux0:, 소니 카드가 uma0: |
| 소니 메모리 카드 | 카드가 ux0:, SD2Vita가 uma0: |
| 내장 메모리 | 내장 메모리가 ux0: |
| Recovery | PS Vita Recovery Menu가 있으면 열고, 없으면 소니 메뉴 여는 법 안내 |
| Zeppelin | Tai Zeppelin 1.2 열기 |
| 재시작, 끄기 |  |

## 사용 방법

**X** 는 이번 시작만, **네모** 는 앞으로 계속, **동그라미** 는 평소대로. 30초 동안 답이 없으면 계속합니다.

## 주의

직접 마운트하지 않고 StorageMgr(config.txt에서 뒤에 있어야 함) 또는 YAMT(한 번 더 재시작)의 설정을 씁니다. 다른 메모리에 있는 앱은 열리지 않습니다. PlayStation TV에서는 메뉴가 없습니다. 아직 콘솔에서 시험하지 않았습니다. config.txt 사본을 보관하고 시작되지 않으면 **L** 을 누르세요.

## 파일

| 파일 | 섹션 |
| --- | --- |
| ur0:tai/buildboot.skprx | *KERNEL |
