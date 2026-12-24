# SettingsDeploy 1.0

## 用途

把 VitaDeploy（SKGleba 制作）的菜单放进 Vita 设置的最后一项：**VitaDeploy**。

## 用法

- **Install HENkaku** 用浏览器打开 jailbreak.psp2.dev
- **File Manager**、**Install a Different OS**、**App Downloader**：由 VitaDeploy 打开并完成
- **Miscellaneous**：把 SD2Vita 挂到 grw0:、格式化、内置记忆卡、电池、音量限制、演示模式

## 注意

大多数选项需要 VitaDeploy 应用，AutoPlugin 的应用列表里有。带 **!** 的选项可能清除存储或更换固件，只有打开 *I Know What I Am Doing* 后才有效。已在 PS Vita 1000 (OLED), 3.65 Ensō 上测试，运行正常。没有出现该选项时：检查 config.txt 中的两行，然后重启 Vita。

## 文件

| 文件 | 段 |
| --- | --- |
| ur0:tai/settingsdeploy.suprx | *NPXS10015, *NPXS10016 |
