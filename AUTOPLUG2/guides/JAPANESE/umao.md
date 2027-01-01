# UMAO! v1.0

## 用途

uma0にあるVitaのゲーム、homebrew、PSP、PS1をメモリの入れ替えなしで起動します。

## 使い方

- AutoPlugin Rt:3 3.7.0からはゲームのUMA0! Toolsetですべてできます。VPKの導入は不要です
- ゲームを選んで×を押すと、バブルとプラグインが自動で用意されます
- 暗号化されたゲームが止まる場合：START、暗号化されたゲーム、方式B。UMAO!アプリは単独で使いたい人向けにアプリのカタログに残ります

## 注意

バブルを削除するとux0のセーブも消えます。PSPとPS1にはAdrenalineとAdrBubbleBooterが必要です。3.65のPS Vita 1000で確認済みですが、全ゲームではありません。

Vitaが起動しない時は、Lを押しながら電源を入れるとconfig.txtのプラグインは読み込まれません。

## ファイル

| ファイル | セクション |
| --- | --- |
| ur0:tai/umabridge.skprx | *KERNEL |
