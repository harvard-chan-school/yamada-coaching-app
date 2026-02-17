import XCTest
@testable import YamadaCoachApp

final class AuthTests: XCTestCase {

    // MARK: - AuthTokenResponse Decoding

    func testAuthTokenResponseDecoding() throws {
        let json = """
        {
            "access_token": "eyJ0eXAiOiJKV1Q...",
            "refresh_token": "dGhpcyBpcyBhIHJlZnJlc2g...",
            "token_type": "bearer"
        }
        """.data(using: .utf8)!

        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase

        let response = try decoder.decode(AuthTokenResponse.self, from: json)
        XCTAssertEqual(response.accessToken, "eyJ0eXAiOiJKV1Q...")
        XCTAssertEqual(response.refreshToken, "dGhpcyBpcyBhIHJlZnJlc2g...")
        XCTAssertEqual(response.tokenType, "bearer")
    }

    // MARK: - RefreshTokenRequest Encoding

    func testRefreshTokenRequestEncoding() throws {
        let request = RefreshTokenRequest(refreshToken: "my_refresh_token")

        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        let data = try encoder.encode(request)

        let dict = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        XCTAssertEqual(dict?["refresh_token"] as? String, "my_refresh_token")
    }

    // MARK: - AuthTokenRequest Encoding

    func testAuthTokenRequestEncoding() throws {
        let request = AuthTokenRequest(userId: "user_123", token: "legacy_token")

        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        let data = try encoder.encode(request)

        let dict = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        XCTAssertEqual(dict?["user_id"] as? String, "user_123")
        XCTAssertEqual(dict?["token"] as? String, "legacy_token")
    }

    // MARK: - APIError sessionExpired

    func testSessionExpiredErrorDescription() {
        let error = APIError.sessionExpired
        XCTAssertEqual(error.errorDescription, "Session expired — please sign in again")
    }

    func testUnauthorizedErrorDescription() {
        let error = APIError.unauthorized
        XCTAssertEqual(error.errorDescription, "Authentication required")
    }
}
