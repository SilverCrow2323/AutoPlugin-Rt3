# Tai Zeppelin v1.1 beta

## 作用

在其他插件之前打开的菜单，以及每次启动的加载日志。

## 使用方法

Vita 启动时按住 □（文本版）或 R + □（图形版）。菜单中可以不带插件启动、跳过某个插件、在 config.txt 中关闭它、选择本次启动的 ux0:、查看日志、重启或关机。

如果某个插件让启动停住，下次菜单会自动打开，20 秒后不加载该插件继续启动。在应用中，日志位于 config.txt 页面。

## 注意

已在 PS Vita 1000（3.65 Ensō）上测试。它只能看到 config.txt 中排在它后面的插件，看不到 boot_config.txt 中的插件。按住 L 也会跳过它。PlayStation TV 上没有菜单，只会跳过让上次启动停住的插件。

如果 Vita 无法启动，请按住 L 开机：会跳过 config.txt 中的插件。

## 文件

| 文件 | 分区 |
| --- | --- |
| ur0:tai/taizeppelin.skprx | *KERNEL |
