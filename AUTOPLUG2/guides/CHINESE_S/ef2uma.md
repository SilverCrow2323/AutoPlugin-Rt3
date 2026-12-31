# ARK-4's ef2uma plugin

> 本说明由 SPDW Factory 撰写，并非作者所写：找不到原版 README。

## 用途

Enabling PSP Go's ef0 (Internal Memory) and redirecting it to PS Vita's uma0:pspemu/, while leaving the original mapping of ms0 to ux0:pspemu/ intact, allowing both devices to be accessed at the same time.

## 使用方法

- 只对需要它的应用有效，AutoPlugin 已选好

## 注意

如果 Vita 无法启动，请按住 L 开机：将跳过 config.txt 中的插件。

## 文件

| 文件 | 部分 |
| --- | --- |
| ur0:tai/ef2uma.suprx | *NPUZ01234 |
| ur0:tai/ef2uma.suprx | *SCPS10084 |
