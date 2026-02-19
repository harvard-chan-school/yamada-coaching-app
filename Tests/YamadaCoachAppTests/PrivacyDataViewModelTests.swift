import XCTest
@testable import YamadaCoachApp

@MainActor
final class PrivacyDataViewModelTests: XCTestCase {

    // MARK: - Initial State

    func testInitialState() {
        let vm = PrivacyDataViewModel()
        XCTAssertFalse(vm.isExporting)
        XCTAssertFalse(vm.exportSuccess)
        XCTAssertNil(vm.exportDownloadUrl)
        XCTAssertFalse(vm.isDeleting)
        XCTAssertFalse(vm.deleteCompleted)
        XCTAssertNil(vm.error)
    }

    // MARK: - Clear Methods

    func testClearError() {
        let vm = PrivacyDataViewModel()
        vm.clearError()
        XCTAssertNil(vm.error)
    }

    func testClearExportSuccess() {
        let vm = PrivacyDataViewModel()
        vm.clearExportSuccess()
        XCTAssertFalse(vm.exportSuccess)
    }

    // MARK: - Account Models

    func testAccountExportResponseDecoding() throws {
        let json = """
        {
            "status": "ok",
            "download_url": "https://example.com/export.zip",
            "expires_at": "2026-02-20T00:00:00Z"
        }
        """.data(using: .utf8)!

        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let response = try decoder.decode(AccountExportResponse.self, from: json)

        XCTAssertEqual(response.status, "ok")
        XCTAssertEqual(response.downloadUrl, "https://example.com/export.zip")
        XCTAssertEqual(response.expiresAt, "2026-02-20T00:00:00Z")
    }

    func testAccountExportResponseMinimal() throws {
        let json = """
        {"status": "processing"}
        """.data(using: .utf8)!

        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let response = try decoder.decode(AccountExportResponse.self, from: json)

        XCTAssertEqual(response.status, "processing")
        XCTAssertNil(response.downloadUrl)
    }

    func testAccountDeleteResponseDecoding() throws {
        let json = """
        {"status": "deleted"}
        """.data(using: .utf8)!

        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let response = try decoder.decode(AccountDeleteResponse.self, from: json)

        XCTAssertEqual(response.status, "deleted")
    }
}
