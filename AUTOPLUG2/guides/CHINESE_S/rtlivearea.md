# RtLiveArea 2.2

## 用途

改变整个主屏幕。选择一种风格，每种都有自己的选项，位于 Vita 设置的 **主题与背景 > Home Screen**。无需重启。

## 风格

| 风格 | 说明 |
| --- | --- |
| Original | Vita 原样 |
| Android | 带小组件的桌面和应用抽屉 |
| VitaFlix | 应用行、大图和简介 |
| PSVBBN | 频道：游戏、影片、音乐、照片、网络、自制、系统 |
| OSDPS2 | 仿 PS2 菜单：Browser，再按应用类型分成记忆卡和硬盘 |
| Custom LiveArea | 用你的应用代替主屏幕 |

## 操作

| 位置 | 按键 | 作用 |
| --- | --- | --- |
| 主屏幕 | SELECT + 右 / 左 | 下一个或上一个风格 |
| 主屏幕 | SELECT + 下，或从上边缘下滑 | 快捷面板 |
| 主屏幕 | SELECT + 上 | 新闻 (Vita Discover) |
| Android | □ 或长按 | 菜单：应用、小组件、页面 |
| Android | L / R | 切换页面 |
| VitaFlix | 方向键、X | 选择并启动。L 和 R 跳过七个 |
| PSVBBN | X / ○ | 进入频道，返回 |
| PSVBBN | L / R | 其他频道 |
| OSDPS2 | X / 圆圈 | 进入、返回 |
| Custom LiveArea | 返回时按住 L | 恢复 Vita 自己的主屏幕 |
| 游戏中 | 按住 PS，再按 SELECT | 快捷面板 |
| 快捷菜单 | 触摸 Style 或 Panel | 在列表左侧 |
| 面板 | 摇杆 | 左：亮度，右：音量 |
| 面板 | 在应用上按 □ | 换成别的应用 |

## 启动动画和声音

Android、VitaFlix、PSVBBN、OSDPS2 各有一套，Vita 启动后播放一次，按任意键结束。可在 *Start, Panel and Buttons* 中关闭。

## 简介和新闻

位于 Vita 设置的 **主题与背景 > Home Screen > Downloads**。*Automatic*：AutoPlugin Rt 打开时在后台获取新闻和游戏简介。*Now*：开关会打开 AutoPlugin Rt 并立即下载。没有 iTLS-Enso 也可以。

位于 Vita 设置的 主题与背景 > Home Screen > Vita Discover。原有 14 个来源仍在，下方可添加六个自己的来源。 输入 RSS 或 Atom 源地址。清空即可删除。

## 2.2

- 应用图标改用其他主屏插件的绘制方式，偏好设置会显示已就绪的数量。
- 在 Vita 设置中，选项按区段排列并带图标：Change Layout、LiveArea Widgets、Quick Panel、System Applications、Vita Discover、Preferences。在 Preferences 中可开关每个部分。
- Vita 原生主屏上的小组件：时钟、日期、电量或剩余空间，每个角一个。
- Quick Panel 跟随手指：从上边缘拖下，向上拖回即关闭。按住 PS 时还有三个开关：布局、小组件、隐藏的应用。
- 隐藏的应用不留空位：本页其他气泡会补上，无需文件夹。

在 PS Vita 1000（OLED）3.65 Ensō 上开发并测试。仍在开发中：本版新内容尚未在主机上验证。若 Vita 无法启动，请按住 L 开机。

## 注意

仅限固件 3.65。使用 Android、VitaFlix 和 PSVBBN 时，Engram 在主屏幕上休息。连续两次启动未完成时插件会自动关闭。如果 Vita 无法启动，请按住 **L** 开机。

从 2.0 起，各样式使用自己的页面（测试版，尚未在主机上确认）。使用文件夹、移动或删除应用请选择 *Original*。
