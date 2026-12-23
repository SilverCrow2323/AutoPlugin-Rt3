# Build Boot 1.0

## 用途

Vita 启动时按住 **X**。菜单会问从哪里启动，只列出主机里有的存储。

| Menu | |
| --- | --- |
| SD2Vita | SD2Vita 作为 ux0:，索尼卡作为 uma0: |
| 索尼记忆卡 | 记忆卡作为 ux0:，SD2Vita 作为 uma0: |
| 内置存储 | 内置存储作为 ux0: |
| Recovery | 有 PS Vita Recovery Menu 就打开，否则说明如何打开索尼的 |
| Zeppelin | 打开 Tai Zeppelin 1.2 |
| 重启、关机 |  |

## 用法

**X** 只用于这次启动，**方块** 以后都这样，**圆圈** 正常启动。30 秒不操作就继续。

## 注意

它自己不挂载：只写入 StorageMgr（在 config.txt 中必须排在它后面）或 YAMT（多重启一次）的设置。另一存储上的应用打不开。PlayStation TV 上没有菜单。尚未在主机上测试：请备份 config.txt，若无法启动请按住 **L**。

## 文件

| 文件 | 段 |
| --- | --- |
| ur0:tai/buildboot.skprx | *KERNEL |
