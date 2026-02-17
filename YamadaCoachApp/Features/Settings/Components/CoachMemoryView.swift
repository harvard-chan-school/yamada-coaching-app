import SwiftUI

/// Transparent "What I Know About You" view showing coach's learned knowledge.
///
/// Per SSOT §9.2: Memory Transparency — users see what the AI has learned.
struct CoachMemoryView: View {
    @Environment(AppState.self) private var appState
    @State private var memory: CoachMemory?
    @State private var isLoading = true

    var body: some View {
        Group {
            if isLoading {
                ProgressView("Loading memories...")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let items = memory?.items, !items.isEmpty {
                List {
                    ForEach(items) { item in
                        CoachMemoryItemRow(item: item)
                    }
                }
                .listStyle(.insetGrouped)
            } else {
                ContentUnavailableView(
                    "No memories yet",
                    systemImage: "brain",
                    description: Text("As you chat with your coach, they'll learn about your preferences and habits")
                )
            }
        }
        .navigationTitle("Coach Memory")
        .task { await loadMemory() }
    }

    private func loadMemory() async {
        #if DEBUG
        if appState.isMockDataActive {
            memory = MockDataProvider.coachMemory
            isLoading = false
            return
        }
        #endif
        // TODO: API integration — GET /memory
        isLoading = false
    }
}

// MARK: - Memory Item Row

struct CoachMemoryItemRow: View {
    let item: CoachMemoryItem

    private var categoryIcon: String {
        switch item.category {
        case "preference": "heart.fill"
        case "goal": "target"
        case "dietary": "leaf.fill"
        case "schedule": "clock.fill"
        case "health": "cross.fill"
        default: "brain"
        }
    }

    var body: some View {
        HStack(alignment: .top, spacing: YamadaTheme.Spacing.sm) {
            Image(systemName: categoryIcon)
                .foregroundStyle(Color.accentColor)
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 4) {
                if let category = item.category {
                    Text(category.capitalized)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                }
                Text(item.content ?? "")
                    .font(.subheadline)

                if let source = item.source {
                    Text("Learned from: \(source)")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            }
        }
    }
}
