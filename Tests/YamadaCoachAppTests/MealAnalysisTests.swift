import XCTest
@testable import YamadaCoachApp

final class MealAnalysisTests: XCTestCase {

    private let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.keyDecodingStrategy = .convertFromSnakeCase
        return d
    }()

    // MARK: - MealAnalysisResponse

    func testMealAnalysisResponseDecoding() throws {
        let json = """
        {
            "analysis_id": "abc123",
            "input_type": "image",
            "meal_title": "Grilled Chicken",
            "total_dishes": 1,
            "total_ingredients": 2,
            "processing_time_seconds": 12.5,
            "dishes": [
                {
                    "dish_name": "Grilled Chicken Breast",
                    "ingredients": [
                        {
                            "ingredient_name": "Chicken breast",
                            "weight_g": 150.0,
                            "fdc_id": "167782",
                            "calculated_nutrition": {
                                "calories": 248,
                                "protein": 46.5,
                                "fat": 5.4,
                                "carbs": 0
                            }
                        }
                    ],
                    "total_nutrition": {
                        "calories": 248,
                        "protein": 46.5,
                        "fat": 5.4,
                        "carbs": 0
                    }
                }
            ],
            "total_nutrition": {
                "calories": 248,
                "protein": 46.5,
                "fat": 5.4,
                "carbs": 0
            },
            "match_rate_percent": 100.0,
            "warnings": []
        }
        """.data(using: .utf8)!

        let response = try decoder.decode(MealAnalysisResponse.self, from: json)
        XCTAssertEqual(response.analysisId, "abc123")
        XCTAssertEqual(response.inputType, "image")
        XCTAssertEqual(response.mealTitle, "Grilled Chicken")
        XCTAssertEqual(response.totalDishes, 1)
        XCTAssertEqual(response.dishes?.count, 1)
        XCTAssertEqual(response.dishes?.first?.dishName, "Grilled Chicken Breast")
        XCTAssertEqual(response.dishes?.first?.ingredients?.count, 1)
        XCTAssertEqual(response.dishes?.first?.ingredients?.first?.weightG, 150.0)
        XCTAssertEqual(response.totalNutrition?.calories, 248)
        XCTAssertEqual(response.totalNutrition?.protein, 46.5)
    }

    // MARK: - FoodSearchResponse

    func testFoodSearchResponseDecoding() throws {
        let json = """
        {
            "query": "chicken breast",
            "mode": "hybrid",
            "results": [
                {
                    "fdc_id": "167782",
                    "description": "Chicken, broilers or fryers, breast, grilled",
                    "main_name": "Chicken breast",
                    "descriptors": "grilled",
                    "source": "survey",
                    "score": 0.95,
                    "nutrition_per_100g": {
                        "calories": 165,
                        "protein": 31,
                        "fat": 3.6,
                        "carbs": 0
                    },
                    "available_units": [
                        {
                            "name": "g",
                            "abbreviation": "g",
                            "grams_per_unit": 1.0,
                            "is_base_unit": true
                        }
                    ]
                }
            ],
            "metadata": {
                "total_results": 10,
                "search_time_ms": 250,
                "has_more": true
            },
            "status": {
                "success": true,
                "message": "Search completed"
            }
        }
        """.data(using: .utf8)!

        let response = try decoder.decode(FoodSearchResponse.self, from: json)
        XCTAssertEqual(response.query, "chicken breast")
        XCTAssertEqual(response.results?.count, 1)
        XCTAssertEqual(response.results?.first?.fdcId, "167782")
        XCTAssertEqual(response.results?.first?.score, 0.95)
        XCTAssertEqual(response.results?.first?.nutritionPer100G?.calories, 165)
        XCTAssertEqual(response.results?.first?.availableUnits?.count, 1)
        XCTAssertEqual(response.results?.first?.availableUnits?.first?.gramsPerUnit, 1.0)
        XCTAssertEqual(response.metadata?.totalResults, 10)
        XCTAssertEqual(response.status?.success, true)
    }

    // MARK: - NutritionInfo

    func testNutritionInfoPartialDecoding() throws {
        let json = """
        {
            "calories": 165,
            "protein": 31
        }
        """.data(using: .utf8)!

        let info = try decoder.decode(NutritionInfo.self, from: json)
        XCTAssertEqual(info.calories, 165)
        XCTAssertEqual(info.protein, 31)
        XCTAssertNil(info.fat)
        XCTAssertNil(info.carbs)
        XCTAssertNil(info.fiber)
    }

    // MARK: - AnalysisStage

    func testAnalysisStageDisplayGroups() {
        XCTAssertEqual(AnalysisStage.upload.displayGroup, .scanning)
        XCTAssertEqual(AnalysisStage.vlmStart.displayGroup, .analyzing)
        XCTAssertEqual(AnalysisStage.searchStart.displayGroup, .matching)
        XCTAssertEqual(AnalysisStage.nutritionComplete.displayGroup, .calculating)
        XCTAssertEqual(AnalysisStage.complete.displayGroup, .done)
    }

    // MARK: - DishResult Identifiable

    func testDishResultIdentifiable() {
        let dish = DishResult(
            dishName: "Salad",
            ingredients: nil,
            totalNutrition: nil,
            calculationMetadata: nil
        )
        XCTAssertEqual(dish.id, "Salad")
    }
}
