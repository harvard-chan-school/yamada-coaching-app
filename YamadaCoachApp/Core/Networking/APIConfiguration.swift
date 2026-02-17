import Foundation

/// API connection configuration.
struct APIConfiguration: Sendable {
    let coachingBaseURL: URL
    let mealAnalysisBaseURL: URL
    let userId: String
    let locale: String
    let timezone: String

    static let development = APIConfiguration(
        coachingBaseURL: URL(string: "http://localhost:8000")!,
        mealAnalysisBaseURL: URL(string: "http://localhost:8001")!,
        userId: "dev_user_001",
        locale: "US",
        timezone: TimeZone.current.identifier
    )
}
