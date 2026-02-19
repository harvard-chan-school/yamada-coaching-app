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
    var mealTimeSlot: MealTimeSlot = MealTimeSlot.detectFromClock()
    var searchText = ""
    var searchResults: [FoodSearchResult] = []
    var isSearching = false

    // MARK: - Meal Context (T135/T138/T157)

    /// User's meal patterns from `/state/home` → `meal_context`.
    var mealContext: MealContext?

    // MARK: - Session Tracking (§11.2)

    private var sessionStartTime: Date?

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

    // MARK: - Contextual Jumpstart Prompts (§5A.1 + T135)

    /// Photo prompt based on time of day and user's meal context.
    var contextualPhotoPrompt: String {
        // T135: Use most_common_foods for personalized tips
        if let foods = mealContext?.mostCommonFoods, !foods.isEmpty {
            let foodList = foods.prefix(2).joined(separator: " and ")
            switch mealTimeSlot {
            case .breakfast:
                return "Tip: Having \(foodList) again? Snap a quick photo!"
            case .lunch:
                return "Tip: Capture everything — including sides and drinks"
            case .dinner:
                return "Tip: Good lighting helps AI accuracy"
            case .snack:
                return "Tip: Even small snacks add up — log them!"
            }
        }

        // T135: Use last_meal_time for time-aware tips
        if let lastTime = mealContext?.lastMealTime, !lastTime.isEmpty {
            let timeSinceHint = "It's been a while since your last meal"
            if mealTimeSlot == .snack {
                return "Tip: \(timeSinceHint) — a quick snack photo keeps you on track!"
            }
        }

        // Default fallback
        switch mealTimeSlot {
        case .breakfast: return "Tip: Include your drink — coffee and tea count too!"
        case .lunch: return "Tip: Try to capture all dishes in one frame"
        case .dinner: return "Tip: Good lighting helps AI accuracy"
        case .snack: return "Tip: Even small snacks add up — log them!"
        }
    }

    /// Voice prompt example based on time of day and user's meal context.
    var contextualVoicePrompt: String {
        // T135: Use most_common_foods for personalized examples
        if let foods = mealContext?.mostCommonFoods, foods.count >= 2 {
            let food1 = foods[0]
            let food2 = foods[1]
            switch mealTimeSlot {
            case .breakfast:
                return "\"I had \(food1) and \(food2) for breakfast\""
            case .lunch:
                return "\"I had \(food1) with \(food2) for lunch\""
            case .dinner:
                return "\"I had \(food1) and \(food2) for dinner\""
            case .snack:
                return "\"I had some \(food1)\""
            }
        }

        // Default fallback
        switch mealTimeSlot {
        case .breakfast: return "\"I had oatmeal with blueberries and coffee\""
        case .lunch: return "\"I had a turkey sandwich with chips and water\""
        case .dinner: return "\"I had grilled salmon with rice and broccoli\""
        case .snack: return "\"I had an apple and a handful of almonds\""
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

    // MARK: - Image Analysis (SSE Streaming)

    /// Whether to use real SSE streaming from the backend.
    /// Enabled by default — uses `/api/v1/meal-analyses/stream` for real-time progress.
    /// Falls back to simulated progress with `/complete` endpoint if SSE fails.
    var useSSEStreaming = true

    func analyzeImage(data: Data, appState: AppState) async {
        sessionStartTime = Date()
        appState.eventLogger.logMealLogStarted(inputType: "photo", userId: appState.apiConfiguration.userId)
        analysisPhase = .uploading
        currentProgress = 5
        currentProgressMessage = "Uploading photo..."

        #if DEBUG
        if appState.isMockDataActive {
            await simulateMockAnalysis()
            return
        }
        #endif

        let userId = appState.apiConfiguration.userId
        appState.eventLogger.logMealAnalysisStarted(inputType: "photo", userId: userId)

        if useSSEStreaming {
            await analyzeWithSSE(data: data, appState: appState, userId: userId)
        } else {
            await analyzeWithSimulatedProgress(data: data, appState: appState, userId: userId)
        }
    }

    /// Real SSE streaming from `/api/v1/meal-analyses/stream`.
    /// Falls back to non-streaming `/complete` endpoint on failure.
    private func analyzeWithSSE(data: Data, appState: AppState, userId: String) async {
        do {
            for try await event in appState.apiClient.streamMealAnalysis(imageData: data) {
                switch event {
                case .progress(let progressEvent):
                    let pct = progressEvent.progress ?? currentProgress
                    let msg = progressEvent.message ?? stageDisplayMessage(progressEvent.stage)
                    currentProgress = pct
                    currentProgressMessage = msg
                    analysisPhase = .analyzing(progress: pct, message: msg)

                case .complete(let response):
                    analysisPhase = .result(response)
                    appState.eventLogger.logMealAnalysisComplete(
                        analysisId: response.analysisId,
                        dishCount: response.dishes?.count ?? 0,
                        userId: userId
                    )
                    return
                }
            }

            // Stream ended without a .complete event — check if we already got result
            if case .result = analysisPhase { return }

            // Fallback to non-streaming endpoint
            await analyzeWithSimulatedProgress(data: data, appState: appState, userId: userId)
        } catch {
            // SSE failed — fallback to non-streaming endpoint
            await analyzeWithSimulatedProgress(data: data, appState: appState, userId: userId)
        }
    }

    /// Client-side progress simulation with non-streaming `/complete` endpoint.
    private func analyzeWithSimulatedProgress(data: Data, appState: AppState, userId: String) async {
        let progressTask = Task { @MainActor in
            let stages: [(Int, String, Double)] = [
                (10, "Analyzing image with AI...", 1.0),
                (30, "Identifying dishes...", 3.0),
                (50, "Searching food database...", 3.0),
                (65, "Matching ingredients...", 3.0),
                (80, "Calculating nutrition...", 3.0),
                (90, "Finalizing results...", 5.0),
            ]
            for (progress, message, delay) in stages {
                try? await Task.sleep(for: .seconds(delay))
                guard !Task.isCancelled else { return }
                if case .result = self.analysisPhase { return }
                if case .error = self.analysisPhase { return }
                self.currentProgress = progress
                self.currentProgressMessage = message
                self.analysisPhase = .analyzing(progress: progress, message: message)
            }
        }

        do {
            let response = try await appState.apiClient.uploadMealAnalysis(imageData: data)
            progressTask.cancel()
            analysisPhase = .result(response)
            appState.eventLogger.logMealAnalysisComplete(
                analysisId: response.analysisId,
                dishCount: response.dishes?.count ?? 0,
                userId: userId
            )
        } catch {
            progressTask.cancel()
            analysisPhase = .error("Analysis failed: \(error.localizedDescription)")
            appState.eventLogger.logMealAnalysisError(error: error.localizedDescription, userId: userId)
        }
    }

    /// Convert SSE stage string to user-friendly message.
    private func stageDisplayMessage(_ stage: String?) -> String {
        guard let stage, let analysisStage = AnalysisStage(rawValue: stage) else {
            return currentProgressMessage
        }
        return analysisStage.displayGroup.rawValue
    }

    // MARK: - Text Search

    func searchFood(appState: AppState) async {
        let query = searchText.trimmingCharacters(in: .whitespaces)
        guard query.count >= 2 else {
            searchResults = []
            return
        }

        if sessionStartTime == nil {
            sessionStartTime = Date()
            appState.eventLogger.logMealLogStarted(inputType: "search", userId: appState.apiConfiguration.userId)
        }
        isSearching = true
        appState.eventLogger.logSearchQuery(query: query, userId: appState.apiConfiguration.userId)

        #if DEBUG
        if appState.isMockDataActive {
            try? await Task.sleep(for: .milliseconds(300))
            searchResults = MockDataProvider.foodSearchResults
            isSearching = false
            return
        }
        #endif

        do {
            // T157: Pass boost_foods from meal context for contextual search reranking
            let response = try await appState.apiClient.searchFood(
                query: query,
                boostFoods: mealContext?.mostCommonFoods
            )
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

        // T139: Praise for search-based food selection (§1.1 Praise First)
        HapticManager.subtleNod()
    }

    // MARK: - Voice Input (F21)

    /// Handles a voice transcript by treating it as a text description for search.
    func handleVoiceTranscript(_ transcript: String, appState: AppState) {
        if sessionStartTime == nil {
            sessionStartTime = Date()
            appState.eventLogger.logMealLogStarted(inputType: "voice", userId: appState.apiConfiguration.userId)
        }
        let wordCount = transcript.split(separator: " ").count
        appState.eventLogger.logVoiceTranscriptReceived(
            wordCount: wordCount,
            userId: appState.apiConfiguration.userId
        )
        searchText = transcript
        selectedMode = .search
        Task { await searchFood(appState: appState) }
    }

    // MARK: - Confirmation

    /// Praise message shown after meal confirmation (§1.1 Praise First Pattern).
    private(set) var praiseMessage: String?

    func confirmMeal(appState: AppState) async {
        guard let result = analysisResult else { return }

        do {
            _ = try await appState.apiClient.confirmMeal(
                analysisId: result.analysisId,
                dishes: result.dishes ?? [],
                totalNutrition: result.totalNutrition
            )
        } catch {
            // Log but don't block — meal is still confirmed locally
        }

        appState.eventLogger.logMealConfirmed(userId: appState.apiConfiguration.userId)

        // Log meal_log_completed with duration (§11.2)
        let durationMs = sessionStartTime.map { Int(Date().timeIntervalSince($0) * 1000) }
        appState.eventLogger.logMealLogCompleted(durationMs: durationMs, userId: appState.apiConfiguration.userId)

        // Praise First fallback (§1.1): always show a positive message + Celebration Tier 1 (§4.4)
        let praise = Self.praiseFirstMessage(for: result)
        praiseMessage = praise

        // T145: Log praise content for Praise First Rate KPI (§11.3)
        appState.eventLogger.logPraiseShown(praiseContent: praise, userId: appState.apiConfiguration.userId)
        HapticManager.subtleNod()
        appState.eventLogger.logCelebrationView(tier: "subtleNod", userId: appState.apiConfiguration.userId)

        // Cross-screen feedback: pass to Home Coach Feedback Card (§4.4/§6.1)
        let dishNames = (result.dishes ?? []).compactMap { $0.dishName }
        appState.lastMealFeedback = AppState.MealFeedback(
            praiseMessage: praise,
            dishNames: dishNames,
            timestamp: Date()
        )
    }

    func dismissPraise() {
        praiseMessage = nil
        resetState()
    }

    // MARK: - Praise First Fallback (§1.1)

    /// Generates a praise message based on the meal logged.
    ///
    /// Per SSOT §1.1: "Every interaction starts with acknowledging effort."
    /// This is a client-side fallback in case the backend doesn't include praise.
    /// Uses food-specific details to make praise feel personal and contextual.
    static func praiseFirstMessage(for meal: MealAnalysisResponse) -> String {
        let dishCount = meal.dishes?.count ?? 0
        let mealTitle = meal.mealTitle ?? "your meal"
        let hasProtein = meal.totalNutrition?.protein ?? 0 > 15
        let hasVegetable = meal.dishes?.contains { dish in
            let name = (dish.dishName ?? "").lowercased()
            return name.contains("salad") || name.contains("vegetable") || name.contains("broccoli")
                || name.contains("spinach") || name.contains("kale")
        } ?? false

        if dishCount >= 3 {
            if hasProtein && hasVegetable {
                return "Great balance! \(dishCount) items with solid protein and veggies."
            }
            return "Nice variety! You logged \(dishCount) items — great detail."
        } else if hasProtein {
            return "Good protein choice with \(mealTitle). Logged!"
        } else if hasVegetable {
            return "Love the greens in \(mealTitle)! Logged."
        } else if dishCount == 0 {
            return "Logged! Every entry helps build your picture."
        } else {
            return "Got it — \(mealTitle) logged. Keep it up!"
        }
    }

    // MARK: - Ingredient Edit (T132: §6.2 Accordion Edit)

    /// Adjusts an ingredient's weight and recalculates nutrition proportionally.
    func adjustIngredientWeight(dishIndex: Int, ingredientIndex: Int, newWeightG: Double) {
        guard case .result(let response) = analysisPhase,
              var dishes = response.dishes,
              dishIndex < dishes.count,
              var ingredients = dishes[dishIndex].ingredients,
              ingredientIndex < ingredients.count else { return }

        let oldIngredient = ingredients[ingredientIndex]
        let oldWeight = oldIngredient.weightG ?? 100
        let ratio = oldWeight > 0 ? newWeightG / oldWeight : 1.0

        // Recalculate nutrition proportionally
        let scaledNutrition = scaleNutrition(oldIngredient.calculatedNutrition, by: ratio)

        let updatedIngredient = IngredientResult(
            ingredientName: oldIngredient.ingredientName,
            vlmQuery: oldIngredient.vlmQuery,
            matchedDbDescription: oldIngredient.matchedDbDescription,
            weightG: newWeightG,
            nutritionPer100G: oldIngredient.nutritionPer100G,
            calculatedNutrition: scaledNutrition,
            sourceDb: oldIngredient.sourceDb,
            fdcId: oldIngredient.fdcId,
            calculationNotes: oldIngredient.calculationNotes
        )
        ingredients[ingredientIndex] = updatedIngredient

        // Recalculate dish total
        let dishTotal = sumNutrition(ingredients.map { $0.calculatedNutrition })
        let updatedDish = DishResult(
            dishName: dishes[dishIndex].dishName,
            ingredients: ingredients,
            totalNutrition: dishTotal,
            calculationMetadata: dishes[dishIndex].calculationMetadata
        )
        dishes[dishIndex] = updatedDish

        // Recalculate meal total
        let mealTotal = sumNutrition(dishes.map { $0.totalNutrition })
        let updatedResponse = MealAnalysisResponse(
            analysisId: response.analysisId,
            inputType: response.inputType,
            mealTitle: response.mealTitle,
            totalDishes: response.totalDishes,
            totalIngredients: response.totalIngredients,
            processingTimeSeconds: response.processingTimeSeconds,
            dishes: dishes,
            totalNutrition: mealTotal,
            aiModelUsed: response.aiModelUsed,
            matchRatePercent: response.matchRatePercent,
            transcript: response.transcript,
            warnings: response.warnings
        )
        analysisPhase = .result(updatedResponse)
    }

    private func scaleNutrition(_ nutrition: NutritionInfo?, by ratio: Double) -> NutritionInfo? {
        guard let n = nutrition else { return nil }
        return NutritionInfo(
            calories: n.calories.map { $0 * ratio },
            protein: n.protein.map { $0 * ratio },
            fat: n.fat.map { $0 * ratio },
            carbs: n.carbs.map { $0 * ratio },
            fiber: n.fiber.map { $0 * ratio },
            sugar: n.sugar.map { $0 * ratio },
            sodium: n.sodium.map { $0 * ratio }
        )
    }

    private func sumNutrition(_ items: [NutritionInfo?]) -> NutritionInfo {
        var cal = 0.0, pro = 0.0, fat = 0.0, carbs = 0.0
        var fiber = 0.0, sugar = 0.0, sodium = 0.0
        for n in items.compactMap({ $0 }) {
            cal += n.calories ?? 0
            pro += n.protein ?? 0
            fat += n.fat ?? 0
            carbs += n.carbs ?? 0
            fiber += n.fiber ?? 0
            sugar += n.sugar ?? 0
            sodium += n.sodium ?? 0
        }
        return NutritionInfo(
            calories: cal, protein: pro, fat: fat, carbs: carbs,
            fiber: fiber, sugar: sugar, sodium: sodium
        )
    }

    func resetState() {
        sessionStartTime = nil
        analysisPhase = .idle
        currentProgress = 0
        currentProgressMessage = ""
        capturedImageData = nil
        selectedPhotoItem = nil
        searchText = ""
        searchResults = []
        showConfirmation = false
        mealTimeSlot = MealTimeSlot.detectDynamic(from: mealContext)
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
