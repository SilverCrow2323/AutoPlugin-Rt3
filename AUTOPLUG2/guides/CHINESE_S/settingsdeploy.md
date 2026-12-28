# SettingsDeploy 1.1

## 用途

把 VitaDeploy（SKGleba 制作）的菜单放进 Vita 设置的最后一项：**VitaDeploy**。

## 用法

- **Install HENkaku** 用浏览器打开 jailbreak.psp2.dev
- **File Manager**、**Install a Different OS**、**App Downloader**：由 VitaDeploy 打开并完成
- **Miscellaneous**：把 SD2Vita 挂到 grw0:、格式化、内置记忆卡、电池、音量限制、演示模式

## 1.1

- 以前即使已安装也提示缺少 VitaDeploy：设置无法查看应用文件夹。现在由内核查看。
- 插件自带 SKGleba 的 VitaDeploy 内核部分：grw0: 上的 SD2Vita、电池、音量限制和格式化无需应用。其他固件、App Downloader 和内置存储卡仍会打开应用。
- File Manager 打开 VitaShell。出错时消息中会带有主机给出的编号。

在 PS Vita 1000（OLED）3.65 Ensō 上开发并测试。仍在开发中：本版新内容尚未在主机上验证。若 Vita 无法启动，请按住 L 开机。

## 注意

插件自带 SKGleba 的 VitaDeploy 内核部分：grw0: 上的 SD2Vita、电池、音量限制和格式化无需应用。其他固件、App Downloader 和内置存储卡仍会打开应用。带 **!** 的选项可能清除存储或更换固件，只有打开 *I Know What I Am Doing* 后才有效。已在 PS Vita 1000 (OLED), 3.65 Ensō 上测试，运行正常。没有出现该选项时：检查 config.txt 中的两行，然后重启 Vita。

## 文件

| 文件 | 段 |
| --- | --- |
| ur0:tai/settingsdeploy.suprx | *NPXS10015, *NPXS10016 |
