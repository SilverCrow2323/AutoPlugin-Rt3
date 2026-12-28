# SettingsDeploy 1.1

## できること

VitaDeploy(SKGleba作)のメニューをVitaの「設定」の最後に追加します: **VitaDeploy**。

## 使い方

- **Install HENkaku** はブラウザーで jailbreak.psp2.dev を開きます
- **File Manager**、**Install a Different OS**、**App Downloader**: VitaDeployが開いて実行します
- **Miscellaneous**: SD2Vitaをgrw0:に、フォーマット、内蔵メモリーカード、バッテリー、音量制限、デモモード

## 1.1

- 導入済みでもVitaDeployがないと表示されていました。設定はアプリのフォルダーを見られないためです。今はカーネルが確認します。
- SKGleba氏のVitaDeployのカーネル部品を同梱：grw0:へのSD2Vita、電池、音量制限、フォーマットはアプリなしで動きます。別ファームウェア、App Downloader、内蔵カード作成はアプリを開きます。
- File ManagerはVitaShellを開きます。失敗時は本体が返した番号を表示します。

PS Vita 1000（有機EL）3.65 Ensōで開発・動作確認。まだ開発中で、今回の新機能は実機確認前です。起動しないときはLを押しながら電源を入れてください。

## 注意

SKGleba氏のVitaDeployのカーネル部品を同梱：grw0:へのSD2Vita、電池、音量制限、フォーマットはアプリなしで動きます。別ファームウェア、App Downloader、内蔵カード作成はアプリを開きます。**!** の項目はメモリーの消去やファームウェアの変更を行うため、*I Know What I Am Doing* をオンにしたときだけ動きます。PS Vita 1000 (OLED), 3.65 Ensō で動作確認済みです。項目が出ないときは、config.txtの2行を確認してVitaを再起動してください。

## ファイル

| ファイル | セクション |
| --- | --- |
| ur0:tai/settingsdeploy.suprx | *NPXS10015, *NPXS10016 |
