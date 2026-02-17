# ADR-002: GRDB over SwiftData

## Status
Accepted

## Date
2026-02-17

## Context
ローカルデータ永続化レイヤーの選定。オフラインキャッシュ、HomeStateのキャッシュ、イベントキュー、チャット履歴のローカル保存が必要。

## Decision
**GRDB.swift 7.x** を採用。SwiftDataは不採用。

## Alternatives Considered
1. **SwiftData** — 却下: iOS 17.0では安定性の問題が報告されている。マイグレーションの制御が困難。SQLの直接実行ができない。
2. **Core Data** — 却下: ボイラープレートが多い。SwiftUIとの統合がSwiftDataより劣る。
3. **Realm** — 却下: サードパーティ依存が大きい。MongoDB買収後の方向性が不明確。

## Consequences
### Positive
- SQLite WAL modeで高パフォーマンス
- ValueObservationでリアクティブクエリ（SwiftUI対応）
- マイグレーションの完全制御
- バックエンド（Python SQLAlchemy）と同じSQLiteで開発・デバッグ体験が統一
### Negative
- SwiftDataに比べてセットアップコードが多い
- Apple純正ではないため、将来のSwiftUI統合で不利になる可能性
