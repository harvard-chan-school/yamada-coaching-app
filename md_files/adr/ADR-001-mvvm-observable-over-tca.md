# ADR-001: MVVM + @Observable over TCA

## Status
Accepted

## Date
2026-02-17

## Context
iOS SwiftUIアプリのアーキテクチャ選定。バックエンドはState-Driven（/state/home APIが画面データの唯一のソース）であり、フロントエンド側の状態管理パターンを決定する必要があった。

## Decision
**MVVM + @Observable macro** を採用。TCA (The Composable Architecture) は不採用。

## Alternatives Considered
1. **TCA (Point-Free)** — 却下: 2026年の調査で、大規模アプリにおいてTCAのReducer chainが深刻なパフォーマンス問題（5行テキスト処理に9秒CPU）を引き起こすケースが報告されている。学習コストも高い。
2. **SwiftUI vanilla (no pattern)** — 却下: テスタビリティとDIが困難。
3. **MVVM + ObservableObject** — 却下: Swift 6.0の@Observableの方がproperty-levelの変更追跡ができ、パフォーマンスが優れる。

## Consequences
### Positive
- @Observableはproperty-level change tracking → 不要な再描画を防止
- SwiftUI標準のパターンであり、学習コストが低い
- テストではViewModelを直接インスタンス化してテスト可能
### Negative
- TCAのようなaction/effect分離がないため、副作用の管理はViewModel内で自律的に行う必要がある
- 複雑な状態遷移のデバッグにはカスタムログが必要
