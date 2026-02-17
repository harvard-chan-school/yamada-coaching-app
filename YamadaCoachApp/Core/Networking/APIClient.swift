import Foundation

/// Central API client for all backend communication.
///
/// Uses URLSession with async/await. Handles JWT token injection and refresh.
@MainActor
@Observable
final class APIClient {

    private let configuration: APIConfiguration
    private let tokenManager: TokenManager
    private let session: URLSession
    private let decoder: JSONDecoder
    private let encoder: JSONEncoder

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
            URLQueryItem(name: "timezone", value: configuration.timezone),
        ]
        if forceRefresh {
            components.queryItems?.append(URLQueryItem(name: "force_refresh", value: "true"))
        }

        return try await performRequest(url: components.url!, method: "GET")
    }

    // MARK: - Chat

    func sendChatMessage(_ message: String, messageType: String = "text") async throws -> ChatResponse {
        let body: [String: Any] = [
            "user_id": configuration.userId,
            "message": message,
            "message_type": messageType,
            "locale": configuration.locale,
            "timezone": configuration.timezone,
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
            URLQueryItem(name: "limit", value: "\(limit)"),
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
            URLQueryItem(name: "user_id", value: configuration.userId),
        ]
        return try await performRequest(url: components.url!, method: "GET")
    }

    func performTodoAction(todoId: String, action: String, dateLocal: String) async throws -> TodoActionResponse {
        let body: [String: Any] = [
            "user_id": configuration.userId,
            "action": action,
            "date_local": dateLocal,
        ]
        return try await performRequest(
            url: configuration.coachingBaseURL.appendingPathComponent("/todos/\(todoId)/action"),
            method: "POST",
            jsonBody: body
        )
    }

    // MARK: - Meal Analysis

    func analyzeMealImage(imageData: Data) async throws -> MealAnalysisResponse {
        let boundary = UUID().uuidString
        var body = Data()
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"file\"; filename=\"meal.jpg\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: image/jpeg\r\n\r\n".data(using: .utf8)!)
        body.append(imageData)
        body.append("\r\n--\(boundary)--\r\n".data(using: .utf8)!)

        let url = configuration.mealAnalysisBaseURL.appendingPathComponent("/api/v1/meal-analyses/complete")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        request.httpBody = body

        let (data, response) = try await session.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode) else {
            let statusCode = (response as? HTTPURLResponse)?.statusCode ?? -1
            throw APIError.serverError(statusCode: statusCode, message: nil)
        }
        do {
            return try decoder.decode(MealAnalysisResponse.self, from: data)
        } catch {
            throw APIError.decodingFailed(error)
        }
    }

    func searchFood(query: String, mode: String = "hybrid", limit: Int = 10) async throws -> FoodSearchResponse {
        var components = URLComponents(
            url: configuration.mealAnalysisBaseURL.appendingPathComponent("/api/v1/retrieve"),
            resolvingAgainstBaseURL: false
        )!
        components.queryItems = [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "mode", value: mode),
            URLQueryItem(name: "top_n", value: "\(limit)"),
        ]
        return try await performRequest(url: components.url!, method: "GET")
    }

    // MARK: - Onboarding

    func fetchOnboardingStatus() async throws -> OnboardingStatus {
        var components = URLComponents(
            url: configuration.coachingBaseURL.appendingPathComponent("/onboarding/status"),
            resolvingAgainstBaseURL: false
        )!
        components.queryItems = [
            URLQueryItem(name: "user_id", value: configuration.userId),
        ]
        return try await performRequest(url: components.url!, method: "GET")
    }

    func completeOnboardingStep(step: Int, data: [String: Any]? = nil) async throws -> OnboardingStatus {
        var body: [String: Any] = [
            "user_id": configuration.userId,
            "step_number": step,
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

    // MARK: - Private Helpers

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
