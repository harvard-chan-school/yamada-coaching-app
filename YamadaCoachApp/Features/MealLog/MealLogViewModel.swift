import Foundation
import Observation
import PhotosUI
import SwiftUI

/// ViewModel for the Meal Log screen.
///
/// Manages the full meal logging lifecycle:
/// input selection → analysis → result review → confirmation.
@MainActor
@Observable
final class MealLogViewModel {

    // MARK: - Input State

    var selectedMode: MealInputMode = .photo
    var searchText = ""
    var searchResults: [FoodSearchResult] = []
    var isSearching = false

    // MARK: - Photo State

    var selectedPhotoItem: PhotosPickerItem?
    var capturedImageData: Data?
    var showCamera = false

    // MARK: - Analysis State

    enum AnalysisPhase: Sendable {
        case idle
        case uploading
        case analyzing(progress: Int, message: String)
        case result(MealAnalysisResponse)
        case error(String)
    }

    var analysisPhase: AnalysisPhase = .idle
    var currentProgress: Int = 0
    var currentProgressMessage: String = ""

    // MARK: - Confirmation State

    var showConfirmation = false

    var analysisResult: MealAnalysisResponse? {
        if case .result(let response) = analysisPhase { return response }
        return nil
    }

    var isAnalyzing: Bool {
        switch analysisPhase {
        case .uploading, .analyzing: true
        default: false
        }
    }

    // MARK: - Photo Selection

    func handlePhotoSelection(appState: AppState) async {
        guard let item = selectedPhotoItem else { return }

        do {
            guard let data = try await item.loadTransferable(type: Data.self) else {
                analysisPhase = .error("Could not load photo data.")
                return
            }
            capturedImageData = data
            await analyzeImage(data: data, appState: appState)
        } catch {
            analysisPhase = .error("Failed to load photo: \(error.localizedDescription)")
        }
    }

    // MARK: - Image Analysis

    func analyzeImage(data: Data, appState: AppState) async {
        analysisPhase = .uploading
        currentProgress = 5
        currentProgressMessage = "Uploading photo..."

        #if DEBUG
        if appState.isMockDataActive {
            await simulateMockAnalysis()
            return
        }
        #endif

        do {
            let response = try await appState.apiClient.analyzeMealImage(imageData: data)
            analysisPhase = .result(response)
        } catch {
            analysisPhase = .error("Analysis failed: \(error.localizedDescription)")
        }
    }

    // MARK: - Text Search

    func searchFood(appState: AppState) async {
        let query = searchText.trimmingCharacters(in: .whitespaces)
        guard query.count >= 2 else {
            searchResults = []
            return
        }

        isSearching = true

        #if DEBUG
        if appState.isMockDataActive {
            try? await Task.sleep(for: .milliseconds(300))
            searchResults = MockDataProvider.foodSearchResults
            isSearching = false
            return
        }
        #endif

        do {
            let response = try await appState.apiClient.searchFood(query: query)
            searchResults = response.results ?? []
        } catch {
            searchResults = []
        }
        isSearching = false
    }

    // MARK: - Food Selection (from search)

    func selectFood(_ food: FoodSearchResult) {
        let dish = DishResult(
            dishName: food.description,
            ingredients: [
                IngredientResult(
                    ingredientName: food.description,
                    vlmQuery: nil,
                    matchedDbDescription: food.description,
                    weightG: 100,
                    nutritionPer100G: food.nutritionPer100G,
                    calculatedNutrition: food.nutritionPer100G,
                    sourceDb: food.source,
                    fdcId: food.fdcId,
                    calculationNotes: nil
                )
            ],
            totalNutrition: food.nutritionPer100G,
            calculationMetadata: CalculationMetadata(
                ingredientCount: 1,
                totalWeightG: 100,
                calculationMethod: "manual_search"
            )
        )

        let response = MealAnalysisResponse(
            analysisId: UUID().uuidString,
            inputType: "search",
            mealTitle: food.description,
            totalDishes: 1,
            totalIngredients: 1,
            processingTimeSeconds: nil,
            dishes: [dish],
            totalNutrition: food.nutritionPer100G,
            aiModelUsed: nil,
            matchRatePercent: nil,
            transcript: nil,
            warnings: nil
        )

        analysisPhase = .result(response)
    }

    // MARK: - Confirmation

    func confirmMeal(appState: AppState) async {
        guard let result = analysisResult else { return }

        // TODO: POST confirmed meal to backend
        _ = result

        resetState()
    }

    func resetState() {
        analysisPhase = .idle
        currentProgress = 0
        currentProgressMessage = ""
        capturedImageData = nil
        selectedPhotoItem = nil
        searchText = ""
        searchResults = []
        showConfirmation = false
    }

    // MARK: - Mock Analysis Simulation

    #if DEBUG
    private func simulateMockAnalysis() async {
        let stages: [(Int, String)] = [
            (10, "AI analyzing your photo..."),
            (40, "Image analysis complete"),
            (60, "Searching food database..."),
            (85, "Ranking results..."),
            (95, "Calculating nutrition..."),
        ]

        for (progress, message) in stages {
            try? await Task.sleep(for: .milliseconds(400))
            currentProgress = progress
            currentProgressMessage = message
            analysisPhase = .analyzing(progress: progress, message: message)
        }

        try? await Task.sleep(for: .milliseconds(300))
        analysisPhase = .result(MockDataProvider.mealAnalysisResponse)
    }
    #endif
}
