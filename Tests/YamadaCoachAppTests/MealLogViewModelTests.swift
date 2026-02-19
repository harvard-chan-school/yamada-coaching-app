import XCTest
@testable import YamadaCoachApp

@MainActor
final class MealLogViewModelTests: XCTestCase {

    // MARK: - Initial State

    func testInitialState() {
        let vm = MealLogViewModel()
        XCTAssertEqual(vm.selectedMode, .photo)
        XCTAssertTrue(vm.searchText.isEmpty)
        XCTAssertTrue(vm.searchResults.isEmpty)
        XCTAssertFalse(vm.isSearching)
        XCTAssertNil(vm.selectedPhotoItem)
        XCTAssertNil(vm.capturedImageData)
        XCTAssertFalse(vm.showCamera)
        XCTAssertNil(vm.analysisResult)
        XCTAssertFalse(vm.isAnalyzing)
        XCTAssertFalse(vm.showConfirmation)
    }

    // MARK: - Analysis Phase

    func testAnalysisPhaseIdle() {
        let vm = MealLogViewModel()
        if case .idle = vm.analysisPhase {
            XCTAssertTrue(true)
        } else {
            XCTFail("Expected idle phase")
        }
    }

    func testIsAnalyzingUploading() {
        let vm = MealLogViewModel()
        vm.analysisPhase = .uploading
        XCTAssertTrue(vm.isAnalyzing)
    }

    func testIsAnalyzingResult() {
        let vm = MealLogViewModel()
        vm.analysisPhase = .result(MockDataProvider.mealAnalysisResponse)
        XCTAssertFalse(vm.isAnalyzing)
        XCTAssertNotNil(vm.analysisResult)
    }

    func testIsAnalyzingError() {
        let vm = MealLogViewModel()
        vm.analysisPhase = .error("Test error")
        XCTAssertFalse(vm.isAnalyzing)
    }

    // MARK: - Search

    func testSearchFoodMock() async {
        let appState = AppState()
        appState.isMockDataActive = true

        let vm = MealLogViewModel()
        vm.searchText = "chicken"
        await vm.searchFood(appState: appState)

        XCTAssertFalse(vm.searchResults.isEmpty)
        XCTAssertFalse(vm.isSearching)
    }

    func testSearchFoodShortQuery() async {
        let appState = AppState()
        appState.isMockDataActive = true

        let vm = MealLogViewModel()
        vm.searchText = "a"
        await vm.searchFood(appState: appState)

        // Query too short (< 2 chars), should return empty
        XCTAssertTrue(vm.searchResults.isEmpty)
    }

    func testSearchFoodEmptyQuery() async {
        let appState = AppState()
        let vm = MealLogViewModel()
        vm.searchText = "  "
        await vm.searchFood(appState: appState)

        XCTAssertTrue(vm.searchResults.isEmpty)
    }

    // MARK: - Food Selection

    func testSelectFood() {
        let vm = MealLogViewModel()
        let food = FoodSearchResult(
            fdcId: "12345",
            description: "Grilled Chicken Breast",
            mainName: "Chicken Breast",
            descriptors: "Grilled",
            source: "usda",
            score: 0.95,
            nutritionPer100G: NutritionInfo(
                calories: 165.0,
                protein: 31.0,
                fat: 3.6,
                carbs: 0.0,
                fiber: nil,
                sugar: nil,
                sodium: nil
            ),
            availableUnits: []
        )

        vm.selectFood(food)

        XCTAssertNotNil(vm.analysisResult)
        XCTAssertEqual(vm.analysisResult?.mealTitle, "Grilled Chicken Breast")
        XCTAssertEqual(vm.analysisResult?.inputType, "search")
        XCTAssertEqual(vm.analysisResult?.totalDishes, 1)
    }

    // MARK: - Voice Transcript

    func testHandleVoiceTranscript() {
        let appState = AppState()
        appState.isMockDataActive = true

        let vm = MealLogViewModel()
        vm.handleVoiceTranscript("grilled chicken with rice", appState: appState)

        XCTAssertEqual(vm.searchText, "grilled chicken with rice")
        XCTAssertEqual(vm.selectedMode, .search)
    }

    // MARK: - Reset State

    func testResetState() {
        let vm = MealLogViewModel()
        vm.analysisPhase = .result(MockDataProvider.mealAnalysisResponse)
        vm.currentProgress = 95
        vm.currentProgressMessage = "Done"
        vm.searchText = "test"
        vm.showConfirmation = true

        vm.resetState()

        if case .idle = vm.analysisPhase {
            XCTAssertTrue(true)
        } else {
            XCTFail("Expected idle after reset")
        }
        XCTAssertEqual(vm.currentProgress, 0)
        XCTAssertTrue(vm.currentProgressMessage.isEmpty)
        XCTAssertTrue(vm.searchText.isEmpty)
        XCTAssertTrue(vm.searchResults.isEmpty)
        XCTAssertFalse(vm.showConfirmation)
    }

    // MARK: - Confirm Meal

    func testConfirmMealShowsPraiseThenResets() async {
        let appState = AppState()
        appState.isMockDataActive = true

        let vm = MealLogViewModel()
        vm.analysisPhase = .result(MockDataProvider.mealAnalysisResponse)

        await vm.confirmMeal(appState: appState)

        // After confirm, praise message should be set (§1.1 Praise First)
        XCTAssertNotNil(vm.praiseMessage, "Expected praise message after confirm")

        // Dismissing praise resets state
        vm.dismissPraise()

        if case .idle = vm.analysisPhase {
            XCTAssertTrue(true)
        } else {
            XCTFail("Expected idle after dismissPraise")
        }
        XCTAssertNil(vm.praiseMessage, "Praise should be nil after dismiss")
    }

    func testConfirmMealWithNoResultNoOp() async {
        let appState = AppState()
        let vm = MealLogViewModel()
        // No result set — should be no-op
        await vm.confirmMeal(appState: appState)

        if case .idle = vm.analysisPhase {
            XCTAssertTrue(true)
        } else {
            XCTFail("Expected idle")
        }
    }

    // MARK: - MealInputMode

    func testMealInputModeAllCases() {
        XCTAssertEqual(MealInputMode.allCases.count, 3)
    }

    func testMealInputModeTitles() {
        XCTAssertEqual(MealInputMode.photo.title, "Photo")
        XCTAssertEqual(MealInputMode.voice.title, "Voice")
        XCTAssertEqual(MealInputMode.search.title, "Search")
    }

    func testMealInputModeIcons() {
        XCTAssertEqual(MealInputMode.photo.icon, "camera.fill")
        XCTAssertEqual(MealInputMode.voice.icon, "mic.fill")
        XCTAssertEqual(MealInputMode.search.icon, "magnifyingglass")
    }

    // MARK: - Mock Analysis

    func testMockAnalysisResponse() {
        let response = MockDataProvider.mealAnalysisResponse
        XCTAssertNotNil(response.analysisId)
        XCTAssertNotNil(response.dishes)
        XCTAssertFalse(response.dishes?.isEmpty ?? true)
        XCTAssertNotNil(response.totalNutrition)
    }
}

// MARK: - SSE Stream Event Tests

@MainActor
final class SSEStreamEventTests: XCTestCase {

    func testSSEProgressEventProperties() {
        let event = SSEProgressEvent(stage: "vlm_start", progress: 25, message: "AI analyzing...", timestamp: 1234567890.0)
        XCTAssertEqual(event.stage, "vlm_start")
        XCTAssertEqual(event.progress, 25)
        XCTAssertEqual(event.message, "AI analyzing...")
        XCTAssertEqual(event.timestamp, 1234567890.0)
    }

    func testSSEStreamEventProgress() {
        let progress = SSEProgressEvent(stage: "upload", progress: 5, message: "Uploading...", timestamp: nil)
        let event = SSEStreamEvent.progress(progress)
        if case .progress(let p) = event {
            XCTAssertEqual(p.stage, "upload")
            XCTAssertEqual(p.progress, 5)
        } else {
            XCTFail("Expected progress event")
        }
    }

    func testSSEStreamEventComplete() {
        let response = MockDataProvider.mealAnalysisResponse
        let event = SSEStreamEvent.complete(response)
        if case .complete(let r) = event {
            XCTAssertEqual(r.analysisId, response.analysisId)
        } else {
            XCTFail("Expected complete event")
        }
    }

    func testSSEProgressDataDecoding() throws {
        let json = """
        {"stage": "vlm_start", "progress": 30, "message": "Analyzing image...", "timestamp": 1708300000.0}
        """.data(using: .utf8)!
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let data = try decoder.decode(SSEProgressData.self, from: json)
        XCTAssertEqual(data.stage, "vlm_start")
        XCTAssertEqual(data.progress, 30)
        XCTAssertEqual(data.message, "Analyzing image...")
        XCTAssertEqual(data.timestamp, 1708300000.0)
    }

    func testSSEProgressDataPartialDecoding() throws {
        let json = """
        {"stage": "upload"}
        """.data(using: .utf8)!
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let data = try decoder.decode(SSEProgressData.self, from: json)
        XCTAssertEqual(data.stage, "upload")
        XCTAssertNil(data.progress)
        XCTAssertNil(data.message)
        XCTAssertNil(data.timestamp)
    }

    func testMealConfirmResponseDecoding() throws {
        let json = """
        {"status": "ok", "meal_id": "meal_abc123", "message": "Meal confirmed"}
        """.data(using: .utf8)!
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let response = try decoder.decode(MealConfirmResponse.self, from: json)
        XCTAssertEqual(response.status, "ok")
        XCTAssertEqual(response.mealId, "meal_abc123")
        XCTAssertEqual(response.message, "Meal confirmed")
    }

    func testAnalysisStageDisplayGroups() {
        XCTAssertEqual(AnalysisStage.upload.displayGroup, .scanning)
        XCTAssertEqual(AnalysisStage.vlmStart.displayGroup, .analyzing)
        XCTAssertEqual(AnalysisStage.vlmComplete.displayGroup, .analyzing)
        XCTAssertEqual(AnalysisStage.searchStart.displayGroup, .matching)
        XCTAssertEqual(AnalysisStage.rerankComplete.displayGroup, .matching)
        XCTAssertEqual(AnalysisStage.nutritionStart.displayGroup, .calculating)
        XCTAssertEqual(AnalysisStage.nutritionComplete.displayGroup, .calculating)
        XCTAssertEqual(AnalysisStage.complete.displayGroup, .done)
    }

    func testAnalysisDisplayGroupIcons() {
        XCTAssertEqual(AnalysisDisplayGroup.scanning.icon, "camera.viewfinder")
        XCTAssertEqual(AnalysisDisplayGroup.analyzing.icon, "brain")
        XCTAssertEqual(AnalysisDisplayGroup.matching.icon, "magnifyingglass")
        XCTAssertEqual(AnalysisDisplayGroup.calculating.icon, "function")
        XCTAssertEqual(AnalysisDisplayGroup.done.icon, "checkmark.circle.fill")
    }
}

// MARK: - Confirm Meal API Tests

@MainActor
final class ConfirmMealAPITests: XCTestCase {

    private var session: URLSession!
    private var apiClient: APIClient!

    override func setUp() {
        super.setUp()
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockURLProtocol.self]
        session = URLSession(configuration: config)
        let apiConfig = APIConfiguration.development
        apiClient = APIClient(
            configuration: apiConfig,
            tokenManager: TokenManager(),
            session: session
        )
    }

    override func tearDown() {
        MockURLProtocol.requestHandler = nil
        super.tearDown()
    }

    func testConfirmMealSuccess() async throws {
        MockURLProtocol.requestHandler = { request in
            XCTAssertTrue(request.url?.path.contains("/nutrition/confirm") ?? false)
            XCTAssertEqual(request.httpMethod, "POST")
            let json = """
            {"status": "ok", "meal_id": "meal_123", "message": "Confirmed"}
            """.data(using: .utf8)!
            let response = HTTPURLResponse(
                url: request.url!, statusCode: 200,
                httpVersion: nil, headerFields: nil
            )!
            return (response, json)
        }

        let response = try await apiClient.confirmMeal(
            analysisId: "test_analysis_1",
            dishes: [],
            totalNutrition: NutritionInfo(
                calories: 500, protein: 30, fat: 20,
                carbs: 50, fiber: nil, sugar: nil, sodium: nil
            )
        )
        XCTAssertEqual(response.status, "ok")
        XCTAssertEqual(response.mealId, "meal_123")
    }

    func testConfirmMealServerError() async {
        MockURLProtocol.requestHandler = { request in
            let response = HTTPURLResponse(
                url: request.url!, statusCode: 500,
                httpVersion: nil, headerFields: nil
            )!
            return (response, Data())
        }

        do {
            _ = try await apiClient.confirmMeal(
                analysisId: "test",
                dishes: [],
                totalNutrition: nil
            )
            XCTFail("Expected error")
        } catch {
            if case APIError.serverError(let code, _) = error {
                XCTAssertEqual(code, 500)
            } else {
                XCTFail("Expected server error, got: \(error)")
            }
        }
    }
}
