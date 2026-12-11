# Cinematic DoF Standalone 1.0.14

## 日本語

- プレイヤー自動追従中、身体がカメラの視野外に出ると手前ボケを滑らかに抑える機能を追加しました。画面へ戻ると元の手前ボケに復帰します。初期設定はONです。
- 設定は「詳細設定」→「ピントの詳細」→「プレイヤーが画面外なら手前ボケを抑える」で変更できます。遮蔽物による隠れは判定しません。コンソール対象・会話・ロックオンなどの専用追従には適用しません。プリセットの手前ボケ値は書き換えません。
- 条件付きレターボックスの専用シェーダーと描画領域を非表示時に事前準備し、初回会話時の引っ掛かりを軽減しました。
- 既存のHDR・アップスケール対応、撮影モード、Pop Out of Frame表記を維持しています。

新規導入には Full、設定を維持する更新には Update を使用し、試作版・診断版を無効にしてください。試作版でこの設定を保存済みの場合、その値を引き継ぎます。

## English

- Added smooth near-blur suppression when the player body leaves the camera frustum during automatic player tracking. Near blur returns when the player comes back into view. Enabled by default.
- Toggle it under Advanced Settings > Focus Details > Reduce Near Blur When Player Is Offscreen. This checks the camera frustum, not occlusion. Dedicated console-target, dialogue and target-lock focus modes are unaffected. Preset near-blur values are preserved.
- Prepares conditional Depth Frame shaders and render resources while the frame is hidden, reducing the hitch on the first conversation.
- Retains existing HDR/upscaling compatibility, Photography Mode, and the Pop Out of Frame label.

Use Full for a new installation or Update to preserve your INI. Disable trial and diagnostic overlays. Values already saved by a trial version remain in effect.
