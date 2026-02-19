import SwiftUI

/// Displays meal analysis results as a dish-by-dish accordion.
///
/// Per SSOT §6.2: shows meal title, total nutrition summary,
/// and expandable dish cards with ingredient details.
struct NutritionResultView: View {
    let response: MealAnalysisResponse
    let onConfirm: () -> Void
    let onRetry: () -> Void
    var onEditWeight: ((Int, Int, Double) -> Void)?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: YamadaTheme.Spacing.md) {

                // Header
                if let title = response.mealTitle {
                    Text(title)
                        .font(.title2.weight(.semibold))
                        .padding(.horizontal, YamadaTheme.Spacing.screenPadding)
                        .accessibilityAddTraits(.isHeader)
                }

                // Total nutrition card
                if let total = response.totalNutrition {
                    NutritionSummaryCard(nutrition: total)
                        .padding(.horizontal, YamadaTheme.Spacing.screenPadding)
                }

                // Dish accordion
                if let dishes = response.dishes {
                    VStack(spacing: YamadaTheme.Spacing.sm) {
                        Text("Dishes (\(dishes.count))")
                            .font(.headline)
                            .padding(.horizontal, YamadaTheme.Spacing.screenPadding)

                        ForEach(Array(dishes.enumerated()), id: \.element.id) { dishIndex, dish in
                            DishAccordionCard(dish: dish) { ingredientIndex, newWeight in
                                onEditWeight?(dishIndex, ingredientIndex, newWeight)
                            }
                            .padding(.horizontal, YamadaTheme.Spacing.screenPadding)
                        }
                    }
                }

                // Warnings
                if let warnings = response.warnings, !warnings.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(warnings, id: \.self) { warning in
                            Label(warning, systemImage: "exclamationmark.triangle")
                                .font(.caption)
                                .foregroundStyle(.orange)
                        }
                    }
                    .padding(.horizontal, YamadaTheme.Spacing.screenPadding)
                }

                // Action buttons
                VStack(spacing: YamadaTheme.Spacing.sm) {
                    Button(action: onConfirm) {
                        Text("Looks good!")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .frame(minHeight: YamadaTheme.minTouchTarget)
                    }
                    .buttonStyle(.borderedProminent)

                    Button(action: onRetry) {
                        Text("Try again")
                            .frame(maxWidth: .infinity)
                            .frame(minHeight: YamadaTheme.minTouchTarget)
                    }
                    .buttonStyle(.bordered)
                }
                .padding(.horizontal, YamadaTheme.Spacing.screenPadding)
                .padding(.bottom, YamadaTheme.Spacing.lg)
            }
            .padding(.top, YamadaTheme.Spacing.md)
        }
    }
}

// MARK: - Nutrition Summary Card

/// Compact macro nutrition display: calories, protein, fat, carbs.
struct NutritionSummaryCard: View {
    let nutrition: NutritionInfo

    var body: some View {
        VStack(spacing: YamadaTheme.Spacing.sm) {
            // Calories — hero number
            Text("\(Int(nutrition.calories ?? 0))")
                .font(.system(size: 44, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)
            Text("calories")
                .font(.caption)
                .foregroundStyle(.secondary)

            // PFC row
            HStack(spacing: YamadaTheme.Spacing.lg) {
                MacroColumn(label: "Protein", value: nutrition.protein ?? 0, unit: "g", color: .blue)
                MacroColumn(label: "Fat", value: nutrition.fat ?? 0, unit: "g", color: .orange)
                MacroColumn(label: "Carbs", value: nutrition.carbs ?? 0, unit: "g", color: .green)
            }
        }
        .padding(YamadaTheme.Spacing.cardPadding)
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: YamadaTheme.CornerRadius.card))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Nutrition summary: \(Int(nutrition.calories ?? 0)) calories, \(String(format: "%.0f", nutrition.protein ?? 0))g protein, \(String(format: "%.0f", nutrition.fat ?? 0))g fat, \(String(format: "%.0f", nutrition.carbs ?? 0))g carbs")
    }
}

private struct MacroColumn: View {
    let label: String
    let value: Double
    let unit: String
    let color: Color

    var body: some View {
        VStack(spacing: 2) {
            Text(String(format: "%.1f", value))
                .font(.headline)
                .foregroundStyle(color)
            Text("\(unit) \(label.lowercased())")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }
}

// MARK: - Dish Accordion Card

/// Expandable card showing a single dish with ingredient breakdown.
struct DishAccordionCard: View {
    let dish: DishResult
    var onWeightEdit: ((Int, Double) -> Void)?
    @State private var isExpanded = false
    @State private var isEditing = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header — always visible
            Button {
                withAnimation(YamadaTheme.Animation.standard) {
                    isExpanded.toggle()
                }
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(dish.dishName ?? "Unknown Dish")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.primary)
                        if let cal = dish.totalNutrition?.calories {
                            Text("\(Int(cal)) cal")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                        .rotationEffect(.degrees(isExpanded ? 90 : 0))
                }
                .padding(YamadaTheme.Spacing.cardPadding)
                .frame(minHeight: YamadaTheme.minTouchTarget)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(dish.dishName ?? "Dish"), \(Int(dish.totalNutrition?.calories ?? 0)) calories")
            .accessibilityHint(isExpanded ? "Collapse ingredients" : "Expand to see ingredients")

            // Ingredients — expanded
            if isExpanded, let ingredients = dish.ingredients {
                Divider()
                    .padding(.horizontal, YamadaTheme.Spacing.cardPadding)

                VStack(alignment: .leading, spacing: YamadaTheme.Spacing.sm) {
                    // Edit toggle (T132: §6.2)
                    if onWeightEdit != nil {
                        HStack {
                            Spacer()
                            Button {
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    isEditing.toggle()
                                }
                            } label: {
                                Text(isEditing ? "Done" : "Edit")
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(Color.accentColor)
                            }
                        }
                    }

                    ForEach(Array(ingredients.enumerated()), id: \.element.id) { index, ingredient in
                        IngredientRow(
                            ingredient: ingredient,
                            isEditing: isEditing,
                            onWeightChange: { newWeight in
                                onWeightEdit?(index, newWeight)
                            }
                        )
                    }
                }
                .padding(YamadaTheme.Spacing.cardPadding)
            }
        }
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: YamadaTheme.CornerRadius.medium))
    }
}

// MARK: - Ingredient Row

private struct IngredientRow: View {
    let ingredient: IngredientResult
    var isEditing: Bool = false
    var onWeightChange: ((Double) -> Void)?
    @State private var weightText = ""

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(ingredient.ingredientName)
                    .font(.caption)
                    .foregroundStyle(.primary)
                if isEditing {
                    HStack(spacing: 4) {
                        TextField("g", text: $weightText)
                            .font(.caption2)
                            .keyboardType(.decimalPad)
                            .frame(width: 50)
                            .textFieldStyle(.roundedBorder)
                            .onSubmit { submitWeight() }
                            .onChange(of: weightText) {
                                submitWeight()
                            }
                        Text("g")
                            .font(.caption2)
                            .accessibleTertiaryForeground()
                    }
                } else if let weight = ingredient.weightG {
                    Text("\(Int(weight))g")
                        .font(.caption2)
                        .accessibleTertiaryForeground()
                }
            }
            Spacer()
            if let cal = ingredient.calculatedNutrition?.calories {
                Text("\(Int(cal)) cal")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .onAppear {
            if let weight = ingredient.weightG {
                weightText = "\(Int(weight))"
            }
        }
    }

    private func submitWeight() {
        guard let newWeight = Double(weightText), newWeight > 0 else { return }
        onWeightChange?(newWeight)
    }
}
