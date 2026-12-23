# Vita Turbo VPN v0.1.0

## 用途

让 Vita 的全部流量（包括游戏）经过你的 VPN 服务器。这不是免费 VPN：需要路由器、自己的服务器或 VPN 服务提供的 WireGuard 配置文件（.conf）。

## 使用方法

1. 安装插件及其全部文件。
2. 把 .conf 复制到 ux0:data/vita-turbo-vpn/profiles/
3. 在 AutoPlugin 的 VPN 页面选择配置。
4. 重启 Vita。
5. 在 设置 > 网络 > VPN Settings 中打开 VPN Enabled。

## 锁形图标

| 颜色 | 含义 |
| --- | --- |
| 白色 | VPN 已连接 |
| 红色 | 流量暂停：正在重连或 Lockdown 开启 |
| 无 | VPN 关闭或暂停 |

## 注意

实验性：作者只在 3.60 固件上测试过。每次重启后都是关闭状态。开启时不能进行 ad hoc 联机。.conf 含有你的私钥，不要给任何人。

如果 Vita 无法启动，请按住 L 开机：会跳过 config.txt 中的插件。
