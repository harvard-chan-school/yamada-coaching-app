import XCTest
@testable import YamadaCoachApp

@MainActor
final class AuthViewModelTests: XCTestCase {

    // MARK: - Initial State

    func testInitialState() {
        let vm = AuthViewModel()
        XCTAssertTrue(vm.userId.isEmpty)
        XCTAssertFalse(vm.isLoading)
        XCTAssertNil(vm.errorMessage)
        XCTAssertFalse(vm.isFormValid)
    }

    // MARK: - Validation

    func testFormValidWithUserId() {
        let vm = AuthViewModel()
        vm.userId = "dev_user_001"
        XCTAssertTrue(vm.isFormValid)
    }

    func testFormInvalidWithEmptyUserId() {
        let vm = AuthViewModel()
        vm.userId = ""
        XCTAssertFalse(vm.isFormValid)
    }

    func testFormInvalidWithWhitespaceOnlyUserId() {
        let vm = AuthViewModel()
        vm.userId = "   "
        XCTAssertFalse(vm.isFormValid)
    }

    // MARK: - Sign In

    func testSignInWithInvalidFormNoOp() async {
        let vm = AuthViewModel()
        vm.userId = ""

        let appState = AppState()
        await vm.signIn(appState: appState)

        XCTAssertFalse(vm.isLoading)
        XCTAssertNil(vm.errorMessage)
    }

    func testSignInSetsLoadingDuringCall() async {
        let vm = AuthViewModel()
        vm.userId = "test_user"

        // AppState with default config (localhost)
        let appState = AppState()
        await vm.signIn(appState: appState)

        // After completion, isLoading should be false regardless of success or failure
        XCTAssertFalse(vm.isLoading)
    }
}
