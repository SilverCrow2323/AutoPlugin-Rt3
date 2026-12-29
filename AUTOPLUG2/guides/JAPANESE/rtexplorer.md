# Esplora Risorse (ファイルエクスプローラー) 1.0 ベータ

## できること

「設定」からVitaのフォルダを開きます。画面はSony風です。「設定」の一番下の**ファイルエクスプローラー**です。中のメニューは英語です。

## 使い方

*All the Memories* を選ぶか、`ux0:data` または `ur0:tai` へ直接進みます。*Show System Partitions* でSonyの領域も表示します(読み取り専用)。

| ボタン | 動作 |
| --- | --- |
| X | 開く |
| □ | 選択: その後はタッチでも選択 |
| △ | メニュー: コピー、切り取り、貼り付け、削除、名前変更、詳細、新規フォルダ、並べ替え |
| O | 戻る。選択中は選択解除 |
| L / R | 最初と最後 |

## できないこと

開けるのはフォルダとテキストです。画像、音楽、動画、圧縮ファイル、VPKはFile ManagerアプリかVitaShellを使ってください。FTPはありません。ゲームのファイルは暗号化されたままです。

## 注意

ゴミ箱はありません。`ur0:tai`、`ux0:app` など本体に必要なフォルダは削除、移動、名前変更ができません。中身は確認のあとで可能です。上書きはせず、2つ目のコピーは *名前 (2)* になります。**ベータ版: PCでのテストだけで、実機では一度も試していません。大事なデータはコピーを取ってください。** 問題があれば記録は `ur0:data/rtexplorer/log.txt` にあります。

## ファイル

| ファイル | 場所 |
| --- | --- |
| rtexplorer.suprx | ur0:tai/, *NPXS10015 |
| rtexplorer_k.skprx | ur0:data/rtexplorer/ |
| rtexplorer_ui.suprx | ur0:data/rtexplorer/ |
| rtexplorer.rco | ur0:data/rtexplorer/ |
