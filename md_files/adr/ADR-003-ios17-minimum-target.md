# ADR-003: iOS 17.0 Minimum Deployment Target

## Status
Accepted

## Date
2026-02-17

## Context
最小iOSバージョンの決定。@Observable、NavigationStack、Live Activities、WidgetKitなどの機能要件とユーザーカバレッジのバランス。

## Decision
**iOS 17.0** を最小デプロイメントターゲットとする。

## Alternatives Considered
1. **iOS 18.0** — 却下: Tab API等の新機能は魅力的だが、ユーザーカバレッジが70-80%に低下。
2. **iOS 16.0** — 却下: @Observableが使えない。NavigationStackの初期バグ多数。

## Consequences
### Positive
- ユーザーカバレッジ90%以上
- @Observable、NavigationStack、WidgetKit、Live Activities全て利用可能
- iOS 18のTab API等はiOS 17互換パターンで代替可能（.tabItem + .tag）
### Negative
- iOS 18+ 専用API（Tab builder, SpeechAnalyzer等）は条件分岐で対応が必要
- SwiftUI の一部バグ（iOS 17.0-17.2）への回避策が必要な場合がある
