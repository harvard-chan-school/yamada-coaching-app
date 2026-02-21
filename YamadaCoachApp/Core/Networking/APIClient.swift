import Foundation
// swiftlint:disable file_length

/// Central API client for all backend communication.
///
/// Uses URLSession with async/await. Handles JWT token injection and refresh.
@MainActor
@Observable
// swiftlint:disable:next type_body_length
final class APIClient {

  private let configuration: APIConfiguration
  private let tokenManager: TokenManager
  private let session: URLSession
  private let decoder: JSONDecoder
  private let encoder: JSONEncoder
  private(set) var lastRequestTraceparent: String?
  private(set) var lastResponseTraceId: String?

  /// Guards against multiple concurrent refresh requests.
  private var refreshTask: Task<Void, Error>?

  init(
    configuration: APIConfiguration,
    tokenManager: TokenManager,
    session: URLSession = .shared
  ) {
    self.configuration = configuration
    self.tokenManager = tokenManager
    self.session = session

    self.decoder = JSONDecoder()
    decoder.keyDecodingStrategy = .convertFromSnakeCase
    decoder.dateDecodingStrategy = .iso8601

    self.encoder = JSONEncoder()
    encoder.keyEncodingStrategy = .convertToSnakeCase
    encoder.dateEncodingStrategy = .iso8601
  }

  // MARK: - Home State

  func fetchHomeState(forceRefresh: Bool = false) async throws -> HomeState {
    var components = URLComponents(
      url: configuration.coachingBaseURL.appendingPathComponent("/state/home"),
      resolvingAgainstBaseURL: false
    )!
    components.queryItems = [
      URLQueryItem(name: "user_id", value: configuration.userId),
      URLQueryItem(name: "locale", value: configuration.locale),
      URLQueryItem(name: "timezone", value: configuration.timezone)
    ]
    if forceRefresh {
      components.queryItems?.append(URLQueryItem(name: "force_refresh", value: "true"))
    }

    return try await performRequest(url: components.url!, method: "GET")
  }

  // MARK: - Chat

  func sendChatMessage(_ message: String, messageType: String = "text") async throws -> ChatResponse
  {
    let body: [String: Any] = [
      "user_id": configuration.userId,
      "message": message,
      "message_type": messageType,
      "locale": configuration.locale,
      "timezone": configuration.timezone
    ]
    return try await performRequest(
      url: configuration.coachingBaseURL.appendingPathComponent("/chat/send"),
      method: "POST",
      jsonBody: body
    )
  }

  func fetchChatHistory(limit: Int = 50) async throws -> ChatHistoryResponse {
    var components = URLComponents(
      url: configuration.coachingBaseURL.appendingPathComponent("/chat/history"),
      resolvingAgainstBaseURL: false
    )!
    components.queryItems = [
      URLQueryItem(name: "user_id", value: configuration.userId),
      URLQueryItem(name: "limit", value: "\(limit)")
    ]
    return try await performRequest(url: components.url!, method: "GET")
  }

  // MARK: - Journey

  func fetchJourneyPage() async throws -> JourneyPageResponse {
    var components = URLComponents(
      url: configuration.coachingBaseURL.appendingPathComponent("/state/page/journey"),
      resolvingAgainstBaseURL: false
    )!
    components.queryItems = [
      URLQueryItem(name: "user_id", value: configuration.userId),
      URLQueryItem(name: "locale", value: configuration.locale),
      URLQueryItem(name: "timezone", value: configuration.timezone)
    ]
    return try await performRequest(url: components.url!, method: "GET")
  }

  // MARK: - Events

  func sendEvent(_ envelope: EventEnvelope) async throws -> EventResponse {
    let data = try encoder.encode(envelope)
    return try await performRequest(
      url: configuration.coachingBaseURL.appendingPathComponent("/events"),
      method: "POST",
      body: data
    )
  }

  func sendEventBatch(_ events: [EventEnvelope]) async throws -> EventBatchResponse {
    let batchRequest = EventBatchRequest(userId: configuration.userId, events: events)
    let data = try encoder.encode(batchRequest)
    return try await performRequest(
      url: configuration.coachingBaseURL.appendingPathComponent("/events/batch"),
      method: "POST",
      body: data
    )
  }

  // MARK: - Todos

  func fetchActiveTodos() async throws -> TodosResponse {
    var components = URLComponents(
      url: configuration.coachingBaseURL.appendingPathComponent("/todos/active"),
      resolvingAgainstBaseURL: false
    )!
    components.queryItems = [
      URLQueryItem(name: "user_id", value: configuration.userId)
    ]
    return try await performRequest(url: components.url!, method: "GET")
  }

  func performTodoAction(todoId: String, action: String, dateLocal: String) async throws
    -> TodoActionResponse
  {
    let body: [String: Any] = [
      "user_id": configuration.userId,
      "action": action,
      "date_local": dateLocal
    ]
    return try await performRequest(
      url: configuration.coachingBaseURL.appendingPathComponent("/todos/\(todoId)/action"),
      method: "POST",
      jsonBody: body
    )
  }

  // MARK: - Meal Analysis

  func searchFood(
    query: String, mode: String = "hybrid", limit: Int = 10, boostFoods: [String]? = nil
  ) async throws -> FoodSearchResponse {
    var components = URLComponents(
      url: configuration.mealAnalysisBaseURL.appendingPathComponent("/api/v1/retrieve"),
      resolvingAgainstBaseURL: false
    )!
    var queryItems = [
      URLQueryItem(name: "q", value: query),
      URLQueryItem(name: "mode", value: mode),
      URLQueryItem(name: "top_k", value: "\(limit)")
    ]
    // T157: Contextual food search — boost user's commonly eaten foods
    if let boostFoods, !boostFoods.isEmpty {
      queryItems.append(URLQueryItem(name: "boost_foods", value: boostFoods.joined(separator: ",")))
    }
    components.queryItems = queryItems
    return try await performRequest(url: components.url!, method: "GET")
  }

  // MARK: - Meal Analysis (Upload)

  /// Analyzes a meal image using the non-streaming complete endpoint.
  ///
  /// Uses `URLSession.upload(for:from:)` which reliably sends the POST body.
  /// Note: `URLSession.bytes(for:)` silently drops httpBody on iOS,
  /// making SSE streaming via that API unusable for POST uploads.
  func uploadMealAnalysis(imageData: Data) async throws -> MealAnalysisResponse {
    let boundary = UUID().uuidString
    var body = Data()
    body.append("--\(boundary)\r\n".data(using: .utf8)!)
    body.append(
      "Content-Disposition: form-data; name=\"image\"; filename=\"meal.jpg\"\r\n".data(
        using: .utf8)!)
    body.append("Content-Type: image/jpeg\r\n\r\n".data(using: .utf8)!)
    body.append(imageData)
    body.append("\r\n--\(boundary)--\r\n".data(using: .utf8)!)

    let url = configuration.mealAnalysisBaseURL.appendingPathComponent(
      "/api/v1/meal-analyses/complete")
    var request = URLRequest(url: url)
    request.httpMethod = "POST"
    request.setValue(
      "multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
    request.timeoutInterval = 120

    let (data, response) = try await session.upload(for: request, from: body)
    guard let httpResponse = response as? HTTPURLResponse,
      (200...299).contains(httpResponse.statusCode)
    else {
      let statusCode = (response as? HTTPURLResponse)?.statusCode ?? -1
      let message = String(data: data, encoding: .utf8)
      throw APIError.serverError(statusCode: statusCode, message: message)
    }

    do {
      return try decoder.decode(MealAnalysisResponse.self, from: data)
    } catch {
      throw APIError.decodingFailed(error)
    }
  }

  /// Streams meal analysis via SSE from `/api/v1/meal-analyses/stream`.
  ///
  /// Uses `URLSession.bytes(for:)` with a multipart upload workaround:
  /// since `bytes(for:)` drops httpBody on iOS, we first upload the image
  /// via a separate mechanism and then consume the SSE stream.
  ///
  /// **Important iOS constraint**: `URLSession.bytes(for:)` silently ignores httpBody.
  /// We use `URLSession.upload(for:from:)` to get the full SSE response as Data,
  /// then parse SSE events from the complete response body.
  func streamMealAnalysis(imageData: Data) -> AsyncThrowingStream<SSEStreamEvent, Error> {
    AsyncThrowingStream { continuation in
      Task { @MainActor in
        let boundary = UUID().uuidString
        var body = Data()
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append(
          "Content-Disposition: form-data; name=\"image\"; filename=\"meal.jpg\"\r\n".data(
            using: .utf8)!)
        body.append("Content-Type: image/jpeg\r\n\r\n".data(using: .utf8)!)
        body.append(imageData)
        body.append("\r\n--\(boundary)--\r\n".data(using: .utf8)!)

        let url = configuration.mealAnalysisBaseURL.appendingPathComponent(
          "/api/v1/meal-analyses/stream")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue(
          "multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        request.setValue("text/event-stream", forHTTPHeaderField: "Accept")
        request.timeoutInterval = 120

        do {
          let (data, response) = try await session.upload(for: request, from: body)
          guard let httpResponse = response as? HTTPURLResponse,
            (200...299).contains(httpResponse.statusCode)
          else {
            let statusCode = (response as? HTTPURLResponse)?.statusCode ?? -1
            let message = String(data: data, encoding: .utf8)
            continuation.finish(
              throwing: APIError.serverError(statusCode: statusCode, message: message))
            return
          }

          // Parse SSE events from response body
          let events = Self.parseSSEEvents(from: data, decoder: decoder)
          for event in events {
            continuation.yield(event)
          }
          continuation.finish()
        } catch {
          continuation.finish(throwing: error)
        }
      }
    }
  }

  /// Parse SSE event lines from raw Data.
  ///
  /// SSE format: `data: {json}\n\n` or `data: {json}\r\n\r\n`
  /// Events may be "progress" or "complete".
  static func parseSSEEvents(from data: Data, decoder: JSONDecoder) -> [SSEStreamEvent] {
    guard let text = String(data: data, encoding: .utf8) else { return [] }

    var events: [SSEStreamEvent] = []

    // Split by double-newline (SSE event boundary), handling both \n\n and \r\n\r\n
    let eventBlocks = text.components(separatedBy: "\n\n")
      .flatMap { $0.components(separatedBy: "\r\n\r\n") }
      .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
      .filter { !$0.isEmpty }

    for block in eventBlocks {
      var eventType: String?
      var dataLine: String?

      for line in block.components(separatedBy: .newlines) {
        let trimmed = line.trimmingCharacters(in: .init(charactersIn: "\r"))
        if trimmed.hasPrefix("event:") {
          eventType = trimmed.dropFirst(6).trimmingCharacters(in: .whitespaces)
        } else if trimmed.hasPrefix("data:") {
          dataLine = String(trimmed.dropFirst(5)).trimmingCharacters(in: .whitespaces)
        }
      }

      guard let jsonString = dataLine,
        let jsonData = jsonString.data(using: .utf8)
      else { continue }

      if eventType == "complete" || eventType == "result" {
        if let result = try? decoder.decode(MealAnalysisResponse.self, from: jsonData) {
          events.append(.complete(result))
        }
      } else {
        // Default: treat as progress event
        if let progress = try? decoder.decode(SSEProgressData.self, from: jsonData) {
          let progressEvent = SSEProgressEvent(
            stage: progress.stage ?? "unknown",
            progress: progress.progress ?? 0,
            message: progress.message ?? "",
            timestamp: progress.timestamp
          )
          events.append(.progress(progressEvent))
        }
      }
    }

    return events
  }

  /// Confirms a meal and sends it to the coaching backend.
  func confirmMeal(analysisId: String, dishes: [DishResult], totalNutrition: NutritionInfo?)
    async throws -> MealConfirmResponse
  {
    var body: [String: Any] = [
      "user_id": configuration.userId,
      "analysis_id": analysisId
    ]
    if let nutrition = totalNutrition {
      body["total_calories"] = nutrition.calories
      body["total_protein"] = nutrition.protein
      body["total_fat"] = nutrition.fat
      body["total_carbs"] = nutrition.carbs
    }
    body["dish_count"] = dishes.count
    return try await performRequest(
      url: configuration.coachingBaseURL.appendingPathComponent("/nutrition/confirm"),
      method: "POST",
      jsonBody: body
    )
  }

  // MARK: - Coach Memory

  func fetchCoachMemory() async throws -> CoachMemory {
    var components = URLComponents(
      url: configuration.coachingBaseURL.appendingPathComponent("/memory"),
      resolvingAgainstBaseURL: false
    )!
    components.queryItems = [
      URLQueryItem(name: "user_id", value: configuration.userId)
    ]
    return try await performRequest(url: components.url!, method: "GET")
  }

  func deleteMemoryItem(memoryId: String) async throws {
    var components = URLComponents(
      url: configuration.coachingBaseURL.appendingPathComponent("/memory/\(memoryId)"),
      resolvingAgainstBaseURL: false
    )!
    components.queryItems = [
      URLQueryItem(name: "user_id", value: configuration.userId)
    ]
    let _: [String: AnyCodable] = try await performRequest(url: components.url!, method: "DELETE")
  }

  func editMemoryItem(memoryId: String, content: String) async throws {
    let url = configuration.coachingBaseURL.appendingPathComponent("/memory/\(memoryId)")
    let jsonBody: [String: Any] = [
      "user_id": configuration.userId,
      "content": content
    ]
    let _: [String: AnyCodable] = try await performRequest(
      url: url, method: "PUT", jsonBody: jsonBody)
  }

  func addMemoryItem(content: String) async throws {
    let url = configuration.coachingBaseURL.appendingPathComponent("/memory")
    let jsonBody: [String: Any] = [
      "user_id": configuration.userId,
      "content": content,
      "source": "user_added"
    ]
    let _: [String: AnyCodable] = try await performRequest(
      url: url, method: "POST", jsonBody: jsonBody)
  }

  // MARK: - Profile

  func fetchProfile() async throws -> UserProfile {
    var components = URLComponents(
      url: configuration.coachingBaseURL.appendingPathComponent("/account/profile"),
      resolvingAgainstBaseURL: false
    )!
    components.queryItems = [
      URLQueryItem(name: "user_id", value: configuration.userId)
    ]
    let response: ProfileResponse = try await performRequest(url: components.url!, method: "GET")
    return response.profile ?? UserProfile()
  }

  func updateProfile(_ profile: UserProfile) async throws -> ProfileResponse {
    var body: [String: Any] = [
      "user_id": configuration.userId
    ]
    if let name = profile.name { body["name"] = name }
    if let age = profile.age { body["age"] = age }
    if let heightCm = profile.heightCm { body["height_cm"] = heightCm }
    if let weightLbs = profile.weightLbs { body["weight_lbs"] = weightLbs }
    if let goalWeight = profile.goalWeightLbs { body["goal_weight_lbs"] = goalWeight }
    if let activityLevel = profile.activityLevel { body["activity_level"] = activityLevel }
    if let goal = profile.goal { body["goal"] = goal }
    if let dietaryPreferences = profile.dietaryPreferences {
      body["dietary_preferences"] = dietaryPreferences
    }
    if let dietaryNote = profile.dietaryNote {
      body["dietary_note"] = dietaryNote
    }

    return try await performRequest(
      url: configuration.coachingBaseURL.appendingPathComponent("/account/profile"),
      method: "PUT",
      jsonBody: body
    )
  }

  func fetchVoiceSettings() async throws -> VoiceDataSettings {
    var components = URLComponents(
      url: configuration.coachingBaseURL.appendingPathComponent("/account/voice-settings"),
      resolvingAgainstBaseURL: false
    )!
    components.queryItems = [
      URLQueryItem(name: "user_id", value: configuration.userId)
    ]
    let response: VoiceDataSettingsResponse = try await performRequest(
      url: components.url!,
      method: "GET"
    )
    return response.settings
  }

  func updateVoiceSettings(_ settings: VoiceDataSettings) async throws -> VoiceDataSettings {
    let body: [String: Any] = [
      "user_id": configuration.userId,
      "voice_data_enabled": settings.voiceDataEnabled,
      "voice_meta_enabled": settings.voiceMetaEnabled
    ]
    let response: VoiceDataSettingsResponse = try await performRequest(
      url: configuration.coachingBaseURL.appendingPathComponent("/account/voice-settings"),
      method: "PUT",
      jsonBody: body
    )
    return response.settings
  }

  // MARK: - Push Token Registration

  func registerPushToken(userId: String, deviceToken: String, environment: String) async throws
    -> PushTokenRegistrationResponse
  {
    let body: [String: Any] = [
      "user_id": userId,
      "device_token": deviceToken,
      "platform": "ios",
      "apns_env": environment,
      "environment": environment
    ]
    return try await performRequest(
      url: configuration.coachingBaseURL.appendingPathComponent("/push/register"),
      method: "POST",
      jsonBody: body
    )
  }

  // MARK: - Live Activity

  func registerLiveActivity(activityType: String, pushToken: String) async throws
    -> LiveActivityRegistrationResponse
  {
    let body: [String: Any] = [
      "user_id": configuration.userId,
      "activity_type": activityType,
      "push_token": pushToken
    ]
    return try await performRequest(
      url: configuration.coachingBaseURL.appendingPathComponent("/live-activity/register"),
      method: "POST",
      jsonBody: body
    )
  }

  func updateLiveActivity(
    registrationId: String?,
    contentState: LiveActivityContentStatePayload
  ) async throws -> LiveActivityUpdateResponse {
    var body: [String: Any] = [
      "user_id": configuration.userId,
      "content_state": [
        "progress_pct": contentState.progressPct,
        "meals_logged": contentState.mealsLogged,
        "status_text": contentState.statusText
      ]
    ]
    if let registrationId, !registrationId.isEmpty {
      body["registration_id"] = registrationId
    }
    return try await performRequest(
      url: configuration.coachingBaseURL.appendingPathComponent("/live-activity/update"),
      method: "PATCH",
      jsonBody: body
    )
  }

  // MARK: - Feedback (§5.6)

  func sendFeedback(messageId: String, rating: Int) async throws {
    let body: [String: Any] = [
      "user_id": configuration.userId,
      "request_id": messageId,
      "rating": rating
    ]
    let _: [String: AnyCodable] = try await performRequest(
      url: configuration.coachingBaseURL.appendingPathComponent("/feedback"),
      method: "POST",
      jsonBody: body
    )
  }

  // MARK: - Account Management

  func exportAccountData() async throws -> AccountExportResponse {
    var components = URLComponents(
      url: configuration.coachingBaseURL.appendingPathComponent("/account/export"),
      resolvingAgainstBaseURL: false
    )!
    components.queryItems = [
      URLQueryItem(name: "user_id", value: configuration.userId)
    ]
    return try await performRequest(url: components.url!, method: "GET")
  }

  func deleteAccount() async throws -> AccountDeleteResponse {
    var components = URLComponents(
      url: configuration.coachingBaseURL.appendingPathComponent("/account"),
      resolvingAgainstBaseURL: false
    )!
    components.queryItems = [
      URLQueryItem(name: "user_id", value: configuration.userId)
    ]
    return try await performRequest(
      url: components.url!,
      method: "DELETE"
    )
  }

  // MARK: - Onboarding

  func fetchOnboardingStatus() async throws -> OnboardingStatus {
    var components = URLComponents(
      url: configuration.coachingBaseURL.appendingPathComponent("/onboarding/status"),
      resolvingAgainstBaseURL: false
    )!
    components.queryItems = [
      URLQueryItem(name: "user_id", value: configuration.userId)
    ]
    return try await performRequest(url: components.url!, method: "GET")
  }

  func completeOnboardingStep(step: Int, data: [String: Any]? = nil) async throws
    -> OnboardingStatus
  {
    var body: [String: Any] = [
      "user_id": configuration.userId,
      "step_number": step
    ]
    if let data {
      body["step_data"] = data
    }
    return try await performRequest(
      url: configuration.coachingBaseURL.appendingPathComponent("/onboarding/step"),
      method: "POST",
      jsonBody: body
    )
  }

  // MARK: - Science Library (F29)

  func fetchScienceLibrary(domain: String? = nil) async throws -> ScienceLibraryResponse {
    var components = URLComponents(
      url: configuration.coachingBaseURL.appendingPathComponent("/state/page/settings"),
      resolvingAgainstBaseURL: false
    )!
    var queryItems = [
      URLQueryItem(name: "user_id", value: configuration.userId),
      URLQueryItem(name: "page_id", value: "settings"),
      URLQueryItem(name: "view", value: "science_library")
    ]
    if let domain {
      queryItems.append(URLQueryItem(name: "category", value: domain))
    }
    components.queryItems = queryItems
    return try await performRequest(url: components.url!, method: "GET")
  }

  // MARK: - Celebration (F35)

  func reportCelebration(tier: String, message: String) async throws -> CelebrationReportResponse {
    let body: [String: Any] = [
      "user_id": configuration.userId,
      "tier": tier,
      "message": message
    ]
    return try await performRequest(
      url: configuration.coachingBaseURL.appendingPathComponent("/events"),
      method: "POST",
      jsonBody: body
    )
  }

  // MARK: - Authentication

  /// Authenticates with the backend using user_id + legacy HMAC token.
  ///
  /// Backend `POST /auth/token` expects `{user_id, token}` where token is
  /// HMAC-SHA256(user_id, AUTH_SECRET). When `REQUIRE_AUTH=false` on backend,
  /// any token value is accepted.
  func authenticate(userId: String, token: String) async throws -> AuthTokenResponse {
    let request = AuthTokenRequest(userId: userId, token: token)
    let data = try encoder.encode(request)
    return try await performRequest(
      url: configuration.coachingBaseURL.appendingPathComponent("/auth/token"),
      method: "POST",
      body: data
    )
  }

  // MARK: - Private Helpers

  // swiftlint:disable cyclomatic_complexity
  private func performRequest<T: Decodable>(
    url: URL,
    method: String,
    body: Data? = nil,
    jsonBody: [String: Any]? = nil,
    isRetry: Bool = false
  ) async throws -> T {
    var request = URLRequest(url: url)
    request.httpMethod = method
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    let traceparent = HTTPTraceContext.makeTraceparent()
    request.setValue(traceparent, forHTTPHeaderField: "traceparent")
    lastRequestTraceparent = traceparent

    if let token = tokenManager.accessToken {
      request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
    }

    if let jsonBody {
      request.httpBody = try JSONSerialization.data(withJSONObject: jsonBody)
    } else if let body {
      request.httpBody = body
    }

    let (data, response) = try await session.data(for: request)

    guard let httpResponse = response as? HTTPURLResponse else {
      throw APIError.invalidResponse(statusCode: -1)
    }
    if let traceId = httpResponse.value(forHTTPHeaderField: "X-Trace-Id"), !traceId.isEmpty {
      lastResponseTraceId = traceId
    }

    switch httpResponse.statusCode {
    case 200...299:
      do {
        return try decoder.decode(T.self, from: data)
      } catch {
        throw APIError.decodingFailed(error)
      }
    case 401:
      if isRetry {
        throw APIError.sessionExpired
      }
      try await attemptTokenRefresh()
      return try await performRequest(
        url: url,
        method: method,
        body: body,
        jsonBody: jsonBody,
        isRetry: true
      )
    case 400...499:
      let message = String(data: data, encoding: .utf8)
      throw APIError.serverError(statusCode: httpResponse.statusCode, message: message)
    default:
      let message = String(data: data, encoding: .utf8)
      throw APIError.serverError(statusCode: httpResponse.statusCode, message: message)
    }
  }
  // swiftlint:enable cyclomatic_complexity

  // MARK: - Token Refresh

  /// Attempts to refresh the access token. Coalesces concurrent refresh requests.
  private func attemptTokenRefresh() async throws {
    if let existingTask = refreshTask {
      try await existingTask.value
      return
    }

    let task = Task {
      try await tokenManager.refreshTokens(
        baseURL: configuration.coachingBaseURL,
        session: session,
        encoder: encoder,
        decoder: decoder
      )
    }
    refreshTask = task

    do {
      try await task.value
      refreshTask = nil
    } catch {
      refreshTask = nil
      throw error
    }
  }
}
