import SwiftUI

/// Displays USDA food search results as a selectable list.
///
/// Per SSOT §6.2: tapping a result creates a single-dish meal entry.
struct FoodSearchResultsView: View {
    let results: [FoodSearchResult]
    let isSearching: Bool
    let onSelect: (FoodSearchResult) -> Void

    var body: some View {
        if isSearching {
            VStack(spacing: YamadaTheme.Spacing.md) {
                ProgressView()
                Text("Searching foods...")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if results.isEmpty {
            ContentUnavailableView(
                "No results",
                systemImage: "magnifyingglass",
                description: Text("Try a different search term")
            )
        } else {
            List(results) { food in
                Button {
                    onSelect(food)
                } label: {
                    FoodSearchRow(food: food)
                }
                .frame(minHeight: YamadaTheme.minTouchTarget)
            }
            .listStyle(.plain)
        }
    }
}

// MARK: - Food Search Row

private struct FoodSearchRow: View {
    let food: FoodSearchResult

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(food.mainName ?? food.description)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.primary)
                .lineLimit(1)

            if let descriptors = food.descriptors, !descriptors.isEmpty {
                Text(descriptors)
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }

            if let nutrition = food.nutritionPer100G {
                HStack(spacing: YamadaTheme.Spacing.md) {
                    NutritionBadge(label: "Cal", value: nutrition.calories)
                    NutritionBadge(label: "P", value: nutrition.protein)
                    NutritionBadge(label: "F", value: nutrition.fat)
                    NutritionBadge(label: "C", value: nutrition.carbs)
                    Spacer()
                    Text("per 100g")
                        .font(.caption2)
                        .foregroundStyle(.quaternary)
                }
            }
        }
    }
}

private struct NutritionBadge: View {
    let label: String
    let value: Double?

    var body: some View {
        if let value {
            Text("\(label) \(Int(value))")
                .font(.caption2)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Color(.tertiarySystemFill))
                .clipShape(Capsule())
                .foregroundStyle(.secondary)
        }
    }
}
