# NoNpDrm Unofficial v1.5

## 用途

TheFloWのNoNpDrmに機能を加えたものです。基本は同じで、PS Vitaのコンテンツを起動するためのライセンスを生成します。

- テーマ：元のものにはない、テーマ用ライセンスの生成（1.3、LMAN）
- ライセンス：作る前に、すでにあるか確認します（1.3、LMAN）
- 共有DLC：ライセンスの生成を修正（1.4、Fumu-no-Kagomeko）
- TheFloWの最後の修正を含み、新しいSDKでビルド（1.5、SuleMareVientu）

## 使い方

- ゲーム、アップデート、通常のDLCでは元のものと同じ動作です
- インストールして本体を再起動すると、NoNpDrmと入れ替わります
- ライセンスは同じフォルダー ux0:nonpdrm/license にあります

## 注意

有効にできるのはどちらか一つだけです。PSPとPS1のゲームには使えません。

Vitaが起動しない時は、Lを押しながら電源を入れるとconfig.txtのプラグインは読み込まれません。

## ファイル

| ファイル | セクション |
| --- | --- |
| ur0:tai/nonpdrm_un.skprx | *KERNEL |
