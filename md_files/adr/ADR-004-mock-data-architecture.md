# ADR-004: MockData Architecture for AI-Assisted UI Development

## Status
Accepted

## Date
2026-02-17

## Context
Claude Codeが自律的にUIを開発・確認するためには、バックエンドなしでリアルなデータを画面に表示する仕組みが必要。スナップショットテストでも同期的にデータを注入する必要がある。

## Decision
**Launch Arguments + MockDataProvider + ViewModelインジェクション** の3層構造を採用。

1. `--mock-data` launch argumentでモード切替
2. `MockDataProvider` enumが全画面のリアルなサンプルデータを提供
3. ViewModel に `init(preloaded:)` を用意し、スナップショットテストで同期注入

## Alternatives Considered
1. **#Preview macroのみ** — 却下: シミュレータでの実行確認ができない。スクリーンショット取得不可。
2. **環境変数ベース** — 却下: simctl launchでは環境変数渡しが複雑。
3. **ネットワークモック (URLProtocol)** — 却下: セットアップが重い。非同期のためスナップショットテストで不安定。

## Consequences
### Positive
- `xcrun simctl launch booted com.yamadacoach.app --mock-data --screen home` で即座にUI確認可能
- スナップショットテストが高速かつ決定的
- 複数バリアント（celebration, evening等）で異なるUI状態を検証可能
### Negative
- MockDataProviderの維持コスト（新フィールド追加時に更新が必要）
- `#if DEBUG` ガードが必要（リリースビルドに含めない）
