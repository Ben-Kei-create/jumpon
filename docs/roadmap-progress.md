# JumpOn P0（旧版、2026-12-30）

対象は `JumpOnApp → RootView → JumponGameView`。JumpOn 2 は変更しない。

- ゲームを1プレイの状態として管理し、開始・入力・終了を一度だけ処理。最大高度・モデル内の脱出速度到達・終了理由をまとめて結果画面に渡す。
- タイマーを画面離脱・非アクティブ・終了で停止し、復帰時のみ再開。遅延コールバックの世代チェックで前のプレイの処理を防止する。
- 再挑戦は新しいプレイ ID とクリーンな状態で始める。タイミングゲージと手動終了ボタンを追加、ミス・着地・目標到達を区別。
- 10 km はこのステージの目標と明記。脱出速度を第一宇宙速度と呼ばない。物理的に厳密な軌道計算ではないため、結果表示もモデル内での参考表示に限定。
- Stages.json を Xcode のリソースに登録（以前は未登録）。

## 検証
- `git diff --check`、プロジェクトの新規参照、リソース JSON を静的に確認。
- `swiftc JumpOn/Models/JumpRun.swift Tests/JumpRunChecks.swift -o /tmp/jumpon-run-checks && /tmp/jumpon-run-checks` と iOS Simulator ビルドを CI に追加。
- Linux 実行環境には Swift/Xcode がないため、上記 CI の実行結果・実機動作は未確認。

次は Simulator の実行・操作検証とステージ進行・記録の整合性を進める。
