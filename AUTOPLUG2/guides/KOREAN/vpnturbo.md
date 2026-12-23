# Vita Turbo VPN v0.1.0

## 용도

게임을 포함한 Vita의 모든 통신을 내 VPN 서버로 보냅니다. 무료 VPN이 아니며 공유기, 내 서버 또는 VPN 서비스의 WireGuard 프로필(.conf)이 필요합니다.

## 사용법

1. 플러그인을 모든 파일과 함께 설치합니다.
2. .conf를 ux0:data/vita-turbo-vpn/profiles/에 복사합니다.
3. AutoPlugin의 VPN 페이지에서 프로필을 고릅니다.
4. Vita를 다시 시작합니다.
5. 설정 > 네트워크 > VPN Settings에서 VPN Enabled를 켭니다.

## 자물쇠

| 색 | 뜻 |
| --- | --- |
| 흰색 | VPN 켜짐 |
| 빨간색 | 통신 멈춤: 다시 연결 중이거나 Lockdown |
| 없음 | VPN 꺼짐 또는 일시 정지 |

## 주의

실험적입니다. 제작자는 펌웨어 3.60에서만 확인했습니다. 다시 시작하면 꺼집니다. 켜져 있으면 애드혹 게임을 할 수 없습니다. .conf에는 개인 키가 있으니 아무에게도 주지 마세요.

Vita가 켜지지 않으면 L을 누른 채 켜세요. config.txt의 플러그인을 건너뜁니다.
