# Bluetooth Turbo v0.2.0

## 機能

Bluetoothの音がなめらかになり、ヘッドホンの電池とコーデックを表示します。

## 使い方

再起動して 設定 > 機器 > Bluetooth Turbo を開きます。電池を表示するにはペアリングし直してください。AAC、aptX、LDACは別プラグインなので、先にこれを導入します。

## 注意

aptX HDとLDAC Adaptiveは実験的です。

Vitaが起動しないときは、Lを押しながら電源を入れるとconfig.txtのプラグインを読み込みません。

## ファイル

| ファイル | セクション |
| --- | --- |
| ur0:tai/bluetoothturbo_kernel.skprx | *KERNEL |
| ur0:tai/bluetoothturbo.suprx | *main |
| ur0:tai/bluetoothturbo_settings.suprx | *NPXS10015 |
