import Foundation
import XCTest
@testable import YamadaCoachApp

// swiftlint:disable static_over_final_class
final class FaultProfileMockURLProtocol: URLProtocol, @unchecked Sendable {
  private static let lock = NSLock()
  nonisolated(unsafe) private static var _requestHandler:
    (@Sendable (URLRequest) throws -> (HTTPURLResponse, Data))?

  static var requestHandler: (@Sendable (URLRequest) throws -> (HTTPURLResponse, Data))? {
    get {
      lock.lock()
      defer { lock.unlock() }
      return _requestHandler
    }
    set {
      lock.lock()
      _requestHandler = newValue
      lock.unlock()
    }
  }

  override class func canInit(with request: URLRequest) -> Bool { true }
  override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

  override func startLoading() {
    guard let handler = Self.requestHandler else {
      client?.urlProtocol(self, didFailWithError: URLError(.unknown))
      return
    }

    do {
      let (response, data) = try handler(request)
      client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
      client?.urlProtocol(self, didLoad: data)
      client?.urlProtocolDidFinishLoading(self)
    } catch {
      client?.urlProtocol(self, didFailWithError: error)
    }
  }

  override func stopLoading() {}
}
// swiftlint:enable static_over_final_class

final class LockedCounter: @unchecked Sendable {
  private let lock = NSLock()
  private var value: Int = 0

  func increment() {
    lock.lock()
    value += 1
    lock.unlock()
  }

  func currentValue() -> Int {
    lock.lock()
    defer { lock.unlock() }
    return value
  }
}

@MainActor
final class APIFaultProfileTests: XCTestCase {
  nonisolated(unsafe) private var apiClient: APIClient!
  nonisolated(unsafe) private var tokenManager: TokenManager!
  nonisolated(unsafe) private var session: URLSession!

  override func setUp() {
    super.setUp()
    let config = URLSessionConfiguration.ephemeral
    config.protocolClasses = [FaultProfileMockURLProtocol.self]
    session = URLSession(configuration: config)

    tokenManager = TokenManager()
    tokenManager.setTokens(access: "fault_access_token", refresh: "fault_refresh_token")

    let apiConfig = APIConfiguration(
      environment: .development,
      coachingBaseURL: URL(string: "http://localhost:8000")!,
      mealAnalysisBaseURL: URL(string: "http://localhost:8001")!,
      userId: "fault_test_user",
      locale: "US",
      timezone: "UTC",
      authSecret: "fault-test-secret"
    )

    apiClient = APIClient(configuration: apiConfig, tokenManager: tokenManager, session: session)
  }

  override func tearDown() {
    FaultProfileMockURLProtocol.requestHandler = nil
    tokenManager.clearTokens()
    super.tearDown()
  }

  func testTimeoutFaultProfile() async {
    FaultProfileMockURLProtocol.requestHandler = { _ in
      throw URLError(.timedOut)
    }

    do {
      let _: HomeState = try await apiClient.fetchHomeState()
      XCTFail("Expected timeout error")
    } catch let error as URLError {
      XCTAssertEqual(error.code, .timedOut)
    } catch {
      XCTFail("Unexpected error type: \(error)")
    }
  }

  func testServer5xxFaultProfile() async {
    FaultProfileMockURLProtocol.requestHandler = { request in
      let response = HTTPURLResponse(
        url: request.url!,
        statusCode: 503,
        httpVersion: nil,
        headerFields: nil
      )!
      let body = Data("Service Unavailable".utf8)
      return (response, body)
    }

    do {
      let _: HomeState = try await apiClient.fetchHomeState()
      XCTFail("Expected server error")
    } catch let error as APIError {
      if case .serverError(let status, _) = error {
        XCTAssertEqual(status, 503)
      } else {
        XCTFail("Expected .serverError, got \(error)")
      }
    } catch {
      XCTFail("Unexpected error type: \(error)")
    }
  }

  func testSlowResponseFaultProfile() async throws {
    let homeJSON = Data(
      """
      {
        "schema_version": "3.0",
        "user_id": "fault_test_user",
        "trust_stage": "building",
        "greeting": {"text": "Hi", "time_context": "morning"}
      }
      """.utf8
    )

    FaultProfileMockURLProtocol.requestHandler = { request in
      Thread.sleep(forTimeInterval: 1.0)
      let response = HTTPURLResponse(
        url: request.url!,
        statusCode: 200,
        httpVersion: nil,
        headerFields: nil
      )!
      return (response, homeJSON)
    }

    let start = Date()
    let home = try await apiClient.fetchHomeState()
    let elapsed = Date().timeIntervalSince(start)

    XCTAssertEqual(home.userId, "fault_test_user")
    XCTAssertGreaterThanOrEqual(elapsed, 0.8)
  }

  // swiftlint:disable function_body_length
  func testRetryStormFaultProfile() async {
    let homeRequestCount = LockedCounter()
    let refreshRequestCount = LockedCounter()

    FaultProfileMockURLProtocol.requestHandler = { request in
      let path = request.url?.path ?? ""
      if path == "/state/home" {
        homeRequestCount.increment()
        let response = HTTPURLResponse(
          url: request.url!,
          statusCode: 401,
          httpVersion: nil,
          headerFields: nil
        )!
        return (response, Data("{\"detail\":\"unauthorized\"}".utf8))
      }

      if path == "/auth/token/refresh" {
        refreshRequestCount.increment()
        let response = HTTPURLResponse(
          url: request.url!,
          statusCode: 200,
          httpVersion: nil,
          headerFields: nil
        )!
        let body = Data(
          """
          {
            "access_token": "refreshed_access_token",
            "refresh_token": "refreshed_refresh_token",
            "token_type": "bearer"
          }
          """.utf8
        )
        return (response, body)
      }

      let response = HTTPURLResponse(
        url: request.url!,
        statusCode: 500,
        httpVersion: nil,
        headerFields: nil
      )!
      return (response, Data())
    }

    do {
      let _: HomeState = try await apiClient.fetchHomeState()
      XCTFail("Expected sessionExpired")
    } catch let error as APIError {
      if case .sessionExpired = error {
        XCTAssertEqual(refreshRequestCount.currentValue(), 1)
        XCTAssertEqual(homeRequestCount.currentValue(), 2)
      } else {
        XCTFail("Expected .sessionExpired, got \(error)")
      }
    } catch {
      XCTFail("Unexpected error type: \(error)")
    }
  }
  // swiftlint:enable function_body_length
}
