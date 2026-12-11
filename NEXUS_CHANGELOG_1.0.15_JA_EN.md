# Cinematic DoF Standalone 1.0.15

## 日本語

- CSのHDR有効時、Cinematic DoFを有効にしてPhoto ModeやtmでHUDを非表示にすると色が褪せる問題を修正しました。描画後にCSの共有定数バッファの接続を復元し、HDR出力の色空間判定を維持します。
- 「ハイライトと光のにじみ」を独立機能として追加しました。反射ハイライトの強調・光のにじみ・広がり・反応する明るさを専用窓で調整できます。DoFがOFFでも使用できます。
- メイン画面の星ボタンで設定窓を開きます。星ボタン自体はON/OFFを切り替えません。有効中は色で示します。
- ON/OFFは窓内チェックまたはショートカットで操作します。任意のサブキーを押しながら使う組み合わせにも対応。初期状態は未割り当てです。キー設定は即保存、Escで登録中止、Backspace/Deleteで解除できます。
- 光の設定はレンズプリセットから独立し、専用窓の「次回起動設定を保存」で保存できます。ショートカットによるON/OFFは自動保存しません。
- 新規時の光の設定：無効、反射強調0.40、にじみ0.70、広がり13px、明るさ閾値0.70。以前のハイライトON設定も一度OFFへ戻します。改訂版で有効にして保存した設定は以降保持します。その他の設定値は保持します。

新規導入にはFull、既存INIを保持する更新にはUpdateを使用してください。以前の試験版・診断版を無効にし、今回のDLLとシェーダーをすべて優先してください。

検証：MSVCビルド、全61シェーダーエントリのコンパイル、D3D11 WARPによるHDR共有バッファ復元と光の合成、設定の保存・再読込・プリセット分離テスト。ユーザー実機でHDRの色褪せ改善、光の効果、ショートカットの正常動作を確認済みです。報告者のCS 2.0.5環境での確認はまだです。

## English

- Fixed washed-out colors when CS HDR and Cinematic DoF were enabled and the HUD was hidden using Photo Mode or tm. Restore CS's shared constant-buffer binding after rendering so HDR output keeps the correct color-space selection.
- Added independent Highlights and Glow, with controls for reflection boost, glow strength, radius, and brightness threshold. Works with DoF disabled.
- The star button opens the settings window without toggling the effect. Its active color indicates the enabled state.
- Toggle via the window checkbox or an optional keyboard shortcut, with an optional held sub key. Both keys are unassigned by default. Assignments save immediately; Esc cancels assignment and Backspace/Delete clears it.
- Highlight settings are separate from lens presets. Save Startup Settings in the highlight window saves them; shortcut toggles are not saved automatically.
- New-install defaults: disabled, reflection boost 0.40, glow 0.70, radius 13px, brightness threshold 0.70. Earlier saved highlight ON states are reset to OFF once. Explicitly enabling and saving in this revised build persists the choice. Other saved settings are preserved.

Use Full for a new installation, or Update to preserve your INI. Disable older trial/diagnostic overlays and ensure every included DLL/shader wins conflicts.

Validation: MSVC build, 61 shader entry-point compilations, D3D11 WARP tests for shared-buffer restoration and highlight composition, and settings persistence/preset-isolation tests. The user confirmed the HDR fix, highlight effect, and shortcut behavior in game. The reporter's CS 2.0.5 environment has not yet been retested.
