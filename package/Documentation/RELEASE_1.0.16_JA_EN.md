# Cinematic DoF Standalone 1.0.16

## 日本語

- Bottled Shadersなど、描画メソッドの接続先が動作中に切り替わる環境で、Pop Out of Frameの人物マスク取得が停止する問題を修正しました。ReShadeを導入していない環境でも捕捉を継続できるよう対応しています。
- Outfit Gallery 2.6.3との任意連携を追加しました。Galleryのプレビュー中だけ選択人物へピントを追従し、閉じると従来の設定へ戻ります。一人称・三人称からの開始、プレイヤー・フォロワーに対応する設計です。コンソール選択や追加設定は不要です。
- 連携は両MODが対応版の場合のみ自動で動作します。Outfit Galleryは必須ではありません。DoFの主スイッチがOFFなら連携によってONにはしません。保存済みのレンズ値・追従設定・プリセットは変更しません。
- 1.0.15のHDR色褪せ修正、ハイライトのデフォルトOFF、ショートカットを維持しています。

既存INIを保持する更新にはUpdate、新規導入にはFullを使用してください。旧試験版を無効にし、公開版DLLとシェーダーを優先してください。Gallery連携を使う場合はOutfit Galleryも2.6.3へ更新します。

検証：試験版にてユーザー実機でReShadeなしのPop Out改善とGalleryプレビューのピント改善を確認。公開版DLLをMSVCでビルド。連携APIの対象切り替え・終了・再開テスト済み。すべてのゲーム実行ファイル・描画MOD構成での検証を意味するものではありません。

## English

- Fixed Pop Out of Frame losing its subject mask when another rendering component changes Direct3D draw-method bindings at runtime, as observed with Bottled Shaders without ReShade. Draw capture now reconnects while preserving existing call chains and preventing duplicate mask replays.
- Added optional integration with Outfit Gallery 2.6.3. During a Gallery preview, focus follows the selected actor and returns to the normal configuration when the Gallery closes. Designed for player/follower previews entered from first or third person; no console selection or extra setup is required.
- Both updated mods are needed only for this optional integration. Outfit Gallery is not a requirement. The integration respects the DoF master switch and does not modify saved lens settings, focus targets or presets.
- Retains the 1.0.15 HDR fix, default-OFF highlights, and shortcuts.

Use Update to preserve your INI, or Full for a new installation. Disable older trial overlays. Update Outfit Gallery to 2.6.3 to use preview focus integration.

Validation: the user confirmed the Pop Out fix without ReShade and improved Gallery preview focus using trial builds. Release DLL built with MSVC; optional API target-switch/close/reopen tests passed. Other runtime and rendering-mod combinations remain unverified.
