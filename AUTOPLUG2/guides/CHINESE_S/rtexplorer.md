# Esplora Risorse (文件资源管理器) 1.0 测试版

## 用途

从设置中打开 Vita 的文件夹，界面为索尼风格。它是设置的最后一项：**文件资源管理器**。其中的菜单为英文。

## 使用方法

选择 *All the Memories*，或直接进入 `ux0:data` 或 `ur0:tai`。*Show System Partitions* 会加入索尼的分区，仅可读取。

| 按键 | 作用 |
| --- | --- |
| X | 打开 |
| □ | 选择：之后点按也会选择 |
| △ | 菜单：复制、剪切、粘贴、删除、重命名、详情、新建文件夹、排序 |
| O | 返回；有选中项时取消选择 |
| L / R | 第一个和最后一个 |

## 做不到的事

只能打开文件夹和文本。图片、音乐、视频、压缩包和 VPK 请用 File Manager 应用或 VitaShell。没有 FTP。游戏文件仍为加密状态。

## 注意

没有回收站。`ur0:tai`、`ux0:app` 等主机需要的文件夹不能删除、移动或重命名；其中的内容在确认后可以。不会覆盖任何文件：第二份副本名为 *名称 (2)*。**测试版：只在电脑上测试过，从未在主机上试过。请备份重要内容。** 如有问题，记录在 `ur0:data/rtexplorer/log.txt`。

## 文件

| 文件 | 位置 |
| --- | --- |
| rtexplorer.suprx | ur0:tai/, *NPXS10015 |
| rtexplorer_k.skprx | ur0:data/rtexplorer/ |
| rtexplorer_ui.suprx | ur0:data/rtexplorer/ |
| rtexplorer.rco | ur0:data/rtexplorer/ |
