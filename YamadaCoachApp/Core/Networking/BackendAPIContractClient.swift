import Foundation

/// Contract-first API client surface.
///
/// In the near term this is implemented by `APIClient`.
/// The long-term plan is to swap in a generated OpenAPI client adapter
/// without changing feature-layer call sites.
@MainActor
protocol BackendAPIContractClient: AnyObject {
  func fetchHomeState(forceRefresh: Bool) async throws -> HomeState
  func sendChatMessage(_ message: String, messageType: String) async throws -> ChatResponse
  func fetchChatHistory(limit: Int) async throws -> ChatHistoryResponse
  func fetchJourneyPage() async throws -> JourneyPageResponse
  func sendEvent(_ envelope: EventEnvelope) async throws -> EventResponse
  func sendEventBatch(_ events: [EventEnvelope]) async throws -> EventBatchResponse
  func fetchActiveTodos() async throws -> TodosResponse
}

extension APIClient: BackendAPIContractClient {}
