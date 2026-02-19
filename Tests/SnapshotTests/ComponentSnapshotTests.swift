import SnapshotTesting
import SwiftUI
import XCTest

@testable import YamadaCoachApp

@MainActor
final class ComponentSnapshotTests: XCTestCase {

    override func setUp() {
        super.setUp()
        // 初回記録時はtrueに設定 → リファレンス生成後はfalseに戻す
        // isRecording = true
    }

    // MARK: - Chat Components

    func testTypingIndicator() {
        let view = TypingIndicatorView()
            .frame(width: 361)
            .padding()

        assertSnapshot(of: makeHostingController(view), as: .image)
    }

    func testQuickReplies() {
        let replies = [
            QuickReply(label: "Tell me more", value: "more_detail"),
            QuickReply(label: "Got it!", value: "acknowledge"),
            QuickReply(label: "Not now", value: "dismiss"),
        ]
        let view = QuickRepliesView(replies: replies) { _ in }
            .frame(width: 361)
            .padding()

        assertSnapshot(of: makeHostingController(view), as: .image)
    }

    func testSafetyDisclaimer() {
        let view = SafetyDisclaimerView(safety: nil)
            .frame(width: 361)
            .padding()

        assertSnapshot(of: makeHostingController(view), as: .image)
    }

    func testSafetyDisclaimerElevated() {
        let safety = SafetyInfo(
            level: "elevated",
            disclaimer: "Please consult your doctor before making dietary changes."
        )
        let view = SafetyDisclaimerView(safety: safety)
            .frame(width: 361)
            .padding()

        assertSnapshot(of: makeHostingController(view), as: .image)
    }

    // MARK: - MealLog Components

    func testSSEProgressScanning() {
        let view = SSEProgressView(progress: 5, message: "Scanning your meal...")
            .frame(width: 393, height: 400)

        assertSnapshot(of: makeHostingController(view), as: .image)
    }

    func testSSEProgressAnalyzing() {
        let view = SSEProgressView(progress: 30, message: "Analyzing ingredients...")
            .frame(width: 393, height: 400)

        assertSnapshot(of: makeHostingController(view), as: .image)
    }

    func testSSEProgressMatching() {
        let view = SSEProgressView(progress: 60, message: "Matching with USDA database...")
            .frame(width: 393, height: 400)

        assertSnapshot(of: makeHostingController(view), as: .image)
    }

    func testSSEProgressDone() {
        let view = SSEProgressView(progress: 100, message: "Analysis complete!")
            .frame(width: 393, height: 400)

        assertSnapshot(of: makeHostingController(view), as: .image)
    }

    // MARK: - Home Components

    func testProactiveSuggestion() {
        let suggestion = ProactiveSuggestion(
            type: "context_aware",
            confidenceLevel: "high",
            explanation: "Based on your meal patterns, you tend to skip lunch on Tuesdays.",
            text: "How about setting a lunch reminder for today?"
        )
        let view = ProactiveSuggestionView(suggestion: suggestion)
            .frame(width: 361)
            .padding()

        assertSnapshot(of: makeHostingController(view), as: .image)
    }

    func testProactiveSuggestionPreventive() {
        let suggestion = ProactiveSuggestion(
            type: "preventive_nudge",
            confidenceLevel: "moderate",
            explanation: "Your water intake has been low the past 2 days.",
            text: "Try keeping a water bottle nearby today."
        )
        let view = ProactiveSuggestionView(suggestion: suggestion)
            .frame(width: 361)
            .padding()

        assertSnapshot(of: makeHostingController(view), as: .image)
    }

    func testFocusCardRecovery() {
        let card = FocusCard(
            cardType: "recovery",
            priority: 1,
            content: [
                "text": .string("Missed a day? No worries — consistency beats perfection."),
            ],
            actions: [
                CardAction(label: "Let's get back on track", eventType: "resume", style: "primary"),
            ]
        )
        let view = FocusCardView(card: card)
            .frame(width: 361)
            .padding()

        assertSnapshot(of: makeHostingController(view), as: .image)
    }

    func testFocusCardSuggestion() {
        let card = FocusCard(
            cardType: "suggestion",
            priority: 2,
            content: [
                "text": .string("Try logging a meal with a photo today."),
            ],
            actions: [
                CardAction(label: "Open Camera", eventType: "open_camera", style: "primary"),
                CardAction(label: "Maybe later", eventType: "dismiss", style: "secondary"),
            ]
        )
        let view = FocusCardView(card: card)
            .frame(width: 361)
            .padding()

        assertSnapshot(of: makeHostingController(view), as: .image)
    }

    // MARK: - Skeleton Loading (F11)

    func testSkeletonCard() {
        let view = SkeletonCard()
            .frame(width: 361)
            .padding()

        assertSnapshot(of: makeHostingController(view), as: .image)
    }

    func testSkeletonView() {
        let view = VStack(spacing: 12) {
            SkeletonView(width: 200, height: 16)
            SkeletonView(height: 12)
            SkeletonView(width: 120, height: 12)
        }
        .frame(width: 361)
        .padding()

        assertSnapshot(of: makeHostingController(view), as: .image)
    }

    // MARK: - Evidence Card (F16)

    func testEvidenceCardStrong() {
        let source = EvidenceSource(
            sourceId: "SRC-001",
            institution: "Harvard T.H. Chan School of Public Health",
            institutionShort: "Harvard",
            claimSummary: "The Healthy Eating Plate emphasizes vegetables, whole grains, healthy protein, and healthy oils — and encourages consumers to stay active.",
            evidenceLevel: "strong",
            sourceUrl: "https://www.hsph.harvard.edu/nutritionsource/"
        )
        let view = EvidenceCardView(source: source, onDismiss: {})
            .frame(width: 361)
            .padding()

        assertSnapshot(of: makeHostingController(view), as: .image)
    }

    func testEvidenceCardEmerging() {
        let source = EvidenceSource(
            sourceId: "SRC-002",
            institution: "University of Sydney",
            institutionShort: "USyd",
            claimSummary: "Early studies suggest time-restricted eating may improve metabolic markers in some populations.",
            evidenceLevel: "emerging",
            sourceUrl: nil
        )
        let view = EvidenceCardView(source: source, onDismiss: {})
            .frame(width: 361)
            .padding()

        assertSnapshot(of: makeHostingController(view), as: .image)
    }

    // MARK: - Food Search Results (F22)

    func testFoodSearchResultsWithData() {
        let results = [
            FoodSearchResult(
                fdcId: "171077",
                description: "Chicken, breast, meat only, cooked, roasted",
                mainName: "Chicken Breast",
                descriptors: "Roasted, skinless",
                source: "USDA SR Legacy",
                score: 0.95,
                nutritionPer100G: NutritionInfo(
                    calories: 165, protein: 31, fat: 3.6, carbs: 0,
                    fiber: nil, sugar: nil, sodium: nil
                ),
                availableUnits: nil
            ),
            FoodSearchResult(
                fdcId: "174608",
                description: "Chicken, breast, meat and skin, cooked, fried",
                mainName: "Chicken Breast",
                descriptors: "Fried, with skin",
                source: "USDA SR Legacy",
                score: 0.88,
                nutritionPer100G: NutritionInfo(
                    calories: 222, protein: 28.6, fat: 11.1, carbs: 1.6,
                    fiber: nil, sugar: nil, sodium: nil
                ),
                availableUnits: nil
            ),
        ]
        let view = FoodSearchResultsView(results: results, isSearching: false, onSelect: { _ in })
            .frame(width: 393, height: 300)

        assertSnapshot(of: makeHostingController(view), as: .image)
    }

    func testFoodSearchResultsEmpty() {
        let view = FoodSearchResultsView(results: [], isSearching: false, onSelect: { _ in })
            .frame(width: 393, height: 300)

        assertSnapshot(of: makeHostingController(view), as: .image)
    }

    func testFoodSearchResultsSearching() {
        let view = FoodSearchResultsView(results: [], isSearching: true, onSelect: { _ in })
            .frame(width: 393, height: 300)

        assertSnapshot(of: makeHostingController(view), as: .image)
    }

    // MARK: - Nutrition Result (F24 + F25)

    func testNutritionResult() {
        let response = MealAnalysisResponse(
            analysisId: "ANAL-001",
            inputType: "image",
            mealTitle: "Grilled Chicken with Vegetables",
            totalDishes: 2,
            totalIngredients: 5,
            processingTimeSeconds: 25.3,
            dishes: [
                DishResult(
                    dishName: "Grilled Chicken Breast",
                    ingredients: [
                        IngredientResult(
                            ingredientName: "Chicken Breast",
                            vlmQuery: nil, matchedDbDescription: nil,
                            weightG: 150,
                            nutritionPer100G: nil,
                            calculatedNutrition: NutritionInfo(
                                calories: 248, protein: 46.5, fat: 5.4, carbs: 0,
                                fiber: nil, sugar: nil, sodium: nil
                            ),
                            sourceDb: "USDA", fdcId: "171077", calculationNotes: nil
                        ),
                    ],
                    totalNutrition: NutritionInfo(
                        calories: 248, protein: 46.5, fat: 5.4, carbs: 0,
                        fiber: nil, sugar: nil, sodium: nil
                    ),
                    calculationMetadata: nil
                ),
                DishResult(
                    dishName: "Steamed Broccoli",
                    ingredients: [
                        IngredientResult(
                            ingredientName: "Broccoli",
                            vlmQuery: nil, matchedDbDescription: nil,
                            weightG: 100,
                            nutritionPer100G: nil,
                            calculatedNutrition: NutritionInfo(
                                calories: 35, protein: 2.4, fat: 0.4, carbs: 7.2,
                                fiber: 2.6, sugar: nil, sodium: nil
                            ),
                            sourceDb: "USDA", fdcId: "170379", calculationNotes: nil
                        ),
                    ],
                    totalNutrition: NutritionInfo(
                        calories: 35, protein: 2.4, fat: 0.4, carbs: 7.2,
                        fiber: nil, sugar: nil, sodium: nil
                    ),
                    calculationMetadata: nil
                ),
            ],
            totalNutrition: NutritionInfo(
                calories: 283, protein: 48.9, fat: 5.8, carbs: 7.2,
                fiber: nil, sugar: nil, sodium: nil
            ),
            aiModelUsed: nil, matchRatePercent: nil, transcript: nil, warnings: nil
        )
        let view = NutritionResultView(response: response, onConfirm: {}, onRetry: {})
            .frame(width: 393, height: 700)

        assertSnapshot(of: makeHostingController(view), as: .image)
    }

    func testNutritionResultWithWarnings() {
        let response = MealAnalysisResponse(
            analysisId: "ANAL-002",
            inputType: "voice",
            mealTitle: "Quick Lunch",
            totalDishes: 1,
            totalIngredients: 1,
            processingTimeSeconds: 12.5,
            dishes: [
                DishResult(
                    dishName: "Pasta with Sauce",
                    ingredients: nil,
                    totalNutrition: NutritionInfo(
                        calories: 450, protein: 15, fat: 12, carbs: 65,
                        fiber: nil, sugar: nil, sodium: nil
                    ),
                    calculationMetadata: nil
                ),
            ],
            totalNutrition: NutritionInfo(
                calories: 450, protein: 15, fat: 12, carbs: 65,
                fiber: nil, sugar: nil, sodium: nil
            ),
            aiModelUsed: nil, matchRatePercent: nil, transcript: nil,
            warnings: ["Portion size estimated from voice description", "Some ingredients may not be captured"]
        )
        let view = NutritionResultView(response: response, onConfirm: {}, onRetry: {})
            .frame(width: 393, height: 600)

        assertSnapshot(of: makeHostingController(view), as: .image)
    }

    // MARK: - Celebration (F35)

    func testCelebrationWarm() {
        let view = CelebrationView(
            tier: .warm,
            message: "3-day streak! Keep it going!",
            onDismiss: {}
        )
        .frame(width: 393, height: 852)

        assertSnapshot(of: makeHostingController(view), as: .image)
    }

    // MARK: - Evidence Strength Indicator

    func testEvidenceStrengthStrong() {
        let view = EvidenceStrengthIndicator(level: "strong")
            .frame(width: 361)
            .padding()

        assertSnapshot(of: makeHostingController(view), as: .image)
    }

    func testEvidenceStrengthModerate() {
        let view = EvidenceStrengthIndicator(level: "moderate")
            .frame(width: 361)
            .padding()

        assertSnapshot(of: makeHostingController(view), as: .image)
    }

    func testEvidenceStrengthEmerging() {
        let view = EvidenceStrengthIndicator(level: "emerging")
            .frame(width: 361)
            .padding()

        assertSnapshot(of: makeHostingController(view), as: .image)
    }

    // MARK: - Nutrition Summary Card

    func testNutritionSummaryCard() {
        let nutrition = NutritionInfo(
            calories: 520, protein: 35, fat: 18, carbs: 55,
            fiber: 8, sugar: 12, sodium: 480
        )
        let view = NutritionSummaryCard(nutrition: nutrition)
            .frame(width: 361)
            .padding()

        assertSnapshot(of: makeHostingController(view), as: .image)
    }

    // MARK: - Focus Card Additional Types

    func testFocusCardCoachFeedback() {
        let card = FocusCard(
            cardType: "coach_feedback",
            priority: 1,
            content: [
                "text": .string("Great progress yesterday! Let's build on that momentum today."),
            ],
            actions: [
                CardAction(label: "Got it", eventType: "dismiss", style: "primary"),
            ]
        )
        let view = FocusCardView(card: card)
            .frame(width: 361)
            .padding()

        assertSnapshot(of: makeHostingController(view), as: .image)
    }

    func testFocusCardCelebration() {
        let card = FocusCard(
            cardType: "celebration",
            priority: 1,
            content: [
                "text": .string("You've hit your 3-day streak!"),
                "celebration_tier": .string("warm"),
            ],
            actions: nil
        )
        let view = FocusCardView(card: card)
            .frame(width: 361)
            .padding()

        assertSnapshot(of: makeHostingController(view), as: .image)
    }

    // MARK: - Helpers

    private func makeHostingController<V: View>(_ view: V) -> UIHostingController<V> {
        let controller = UIHostingController(rootView: view)
        controller.view.frame = CGRect(x: 0, y: 0, width: 393, height: 852)
        controller.view.layoutIfNeeded()
        return controller
    }
}
