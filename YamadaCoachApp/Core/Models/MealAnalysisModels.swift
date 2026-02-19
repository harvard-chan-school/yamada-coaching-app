import Foundation

// MARK: - Meal Analysis Response (POST /api/v1/meal-analyses/complete)

/// Full response from the Meal Analysis API after image or voice analysis.
struct MealAnalysisResponse: Codable, Sendable {
    let analysisId: String
    let inputType: String
    let mealTitle: String?
    let totalDishes: Int?
    let totalIngredients: Int?
    let processingTimeSeconds: Double?
    let dishes: [DishResult]?
    let totalNutrition: NutritionInfo?
    let aiModelUsed: String?
    let matchRatePercent: Double?
    let transcript: String?
    let warnings: [String]?
}

// MARK: - Dish & Ingredient

struct DishResult: Codable, Sendable, Identifiable {
    let dishName: String?
    let ingredients: [IngredientResult]?
    let totalNutrition: NutritionInfo?
    let calculationMetadata: CalculationMetadata?

    var id: String { dishName ?? UUID().uuidString }
}

struct IngredientResult: Codable, Sendable, Identifiable {
    let ingredientName: String
    let vlmQuery: String?
    let matchedDbDescription: String?
    let weightG: Double?
    let nutritionPer100G: NutritionInfo?
    let calculatedNutrition: NutritionInfo?
    let sourceDb: String?
    let fdcId: String?
    let calculationNotes: [String]?

    var id: String { ingredientName + (fdcId ?? "") }
}

struct NutritionInfo: Codable, Sendable {
    let calories: Double?
    let protein: Double?
    let fat: Double?
    let carbs: Double?
    let fiber: Double?
    let sugar: Double?
    let sodium: Double?
}

struct CalculationMetadata: Codable, Sendable {
    let ingredientCount: Int?
    let totalWeightG: Double?
    let calculationMethod: String?
}

// MARK: - Food Search Response (GET /api/v1/retrieve)

struct FoodSearchResponse: Codable, Sendable {
    let query: String?
    let mode: String?
    let results: [FoodSearchResult]?
    let metadata: SearchMetadata?
    let status: SearchStatus?
}

struct FoodSearchResult: Codable, Sendable, Identifiable {
    let fdcId: String
    let description: String
    let mainName: String?
    let descriptors: String?
    let source: String?
    let score: Double?
    let nutritionPer100G: NutritionInfo?
    let availableUnits: [FoodUnit]?

    var id: String { fdcId }
}

struct FoodUnit: Codable, Sendable, Identifiable {
    let name: String
    let abbreviation: String?
    let gramsPerUnit: Double?
    let originalDescription: String?
    let isBaseUnit: Bool?

    var id: String { name }
}

struct SearchMetadata: Codable, Sendable {
    let totalResults: Int?
    let searchTimeMs: Int?
    let offset: Int?
    let hasMore: Bool?
    let totalAvailable: Int?
}

struct SearchStatus: Codable, Sendable {
    let success: Bool?
    let message: String?
}

// MARK: - SSE Progress Event

/// Represents a single progress event from SSE streaming.
struct SSEProgressEvent: Sendable {
    let stage: String
    let progress: Int
    let message: String
    let timestamp: Double?
}

/// Typed SSE stream event: either a progress update or the final complete result.
enum SSEStreamEvent: Sendable {
    case progress(SSEProgressEvent)
    case complete(MealAnalysisResponse)
}

/// Raw JSON shape for SSE progress data lines.
struct SSEProgressData: Codable, Sendable {
    let stage: String?
    let progress: Int?
    let message: String?
    let timestamp: Double?
}

// MARK: - Meal Confirm Response

struct MealConfirmResponse: Codable, Sendable {
    let status: String?
    let mealId: String?
    let message: String?
}

/// All possible SSE analysis stages for UI display.
enum AnalysisStage: String, CaseIterable, Sendable {
    case upload
    case vlmStart = "vlm_start"
    case vlmComplete = "vlm_complete"
    case sttStart = "stt_start"
    case sttComplete = "stt_complete"
    case llmStart = "llm_start"
    case llmComplete = "llm_complete"
    case queryExtraction = "query_extraction"
    case embeddingStart = "embedding_start"
    case embeddingComplete = "embedding_complete"
    case searchStart = "search_start"
    case searchComplete = "search_complete"
    case rerankStart = "rerank_start"
    case rerankComplete = "rerank_complete"
    case nutritionStart = "nutrition_start"
    case nutritionComplete = "nutrition_complete"
    case complete

    /// User-friendly display group for progress UI.
    var displayGroup: AnalysisDisplayGroup {
        switch self {
        case .upload: .scanning
        case .vlmStart, .vlmComplete, .sttStart, .sttComplete, .llmStart, .llmComplete: .analyzing
        case .queryExtraction, .embeddingStart, .embeddingComplete,
             .searchStart, .searchComplete, .rerankStart, .rerankComplete: .matching
        case .nutritionStart, .nutritionComplete: .calculating
        case .complete: .done
        }
    }
}

/// Simplified display groups for the SSE progress UI (4 stages per SSOT).
enum AnalysisDisplayGroup: String, CaseIterable, Sendable {
    case scanning = "Scanning your meal..."
    case analyzing = "AI analyzing..."
    case matching = "Matching foods..."
    case calculating = "Calculating nutrition..."
    case done = "Done!"

    var icon: String {
        switch self {
        case .scanning: "camera.viewfinder"
        case .analyzing: "brain"
        case .matching: "magnifyingglass"
        case .calculating: "function"
        case .done: "checkmark.circle.fill"
        }
    }
}
