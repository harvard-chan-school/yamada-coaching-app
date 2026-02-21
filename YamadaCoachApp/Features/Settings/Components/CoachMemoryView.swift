import SwiftUI

/// Transparent "What I Know About You" view showing coach's learned knowledge.
///
/// Per SSOT §9.2: Memory Transparency — users see what the AI has learned.
struct CoachMemoryView: View {
  @Environment(AppState.self) private var appState
  @State private var viewModel = CoachMemoryViewModel()

  var body: some View {
    Group {
      if viewModel.isLoading && viewModel.memory == nil {
        ProgressView("Loading memories...")
          .frame(maxWidth: .infinity, maxHeight: .infinity)
      } else if !viewModel.recentContextItems.isEmpty || !viewModel.longTermItems.isEmpty {
        List {
          if !viewModel.recentContextItems.isEmpty {
            Section {
              ForEach(viewModel.recentContextItems) { item in
                memoryRow(for: item)
              }
            } header: {
              Text("Recent Context")
            } footer: {
              Text(
                "Short-term context from the last 1-3 weeks. "
                  + "This section updates as situations change.")
            }
          }

          if !viewModel.longTermItems.isEmpty {
            Section {
              ForEach(viewModel.longTermItems) { item in
                memoryRow(for: item)
              }
            } header: {
              Text("What I Know About You")
            } footer: {
              Text(
                "Long-term preferences, goals, and stable patterns "
                  + "used for personalization.")
            }
          }

          Section {
            Text(
              "Current conversation context is used in-session only "
                + "and is not shown here."
            )
            .font(.footnote)
            .foregroundStyle(.secondary)
          } header: {
            Text("Session Memory")
          }
        }
        .listStyle(.insetGrouped)
      } else {
        ContentUnavailableView(
          "No memories yet",
          systemImage: "brain",
          description: Text(
            "As you chat with your coach, they'll learn about your preferences and habits")
        )
      }
    }
    .navigationTitle("Coach Memory")
    .toolbar {
      ToolbarItem(placement: .primaryAction) {
        Button {
          viewModel.showAddMemory = true
        } label: {
          Image(systemName: "plus")
        }
        .accessibilityLabel("Add memory")
      }
      if !viewModel.items.isEmpty {
        ToolbarItem(placement: .bottomBar) {
          Button("Clear All", role: .destructive) {
            viewModel.showClearAllConfirmation = true
          }
          .foregroundStyle(.red)
        }
      }
    }
    .task { await viewModel.loadMemory(appState: appState) }
    .refreshable { await viewModel.refresh(appState: appState) }
    .onAppear {
      appState.eventLogger.logMemoryView(userId: appState.apiConfiguration.userId)
    }
    .alert("Add Memory", isPresented: $viewModel.showAddMemory) {
      TextField("What should your coach remember?", text: $viewModel.newMemoryText)
      Button("Add") {
        Task { await viewModel.addMemory(appState: appState) }
      }
      Button("Cancel", role: .cancel) {
        viewModel.newMemoryText = ""
      }
    } message: {
      Text("Tell your coach something to remember about you.")
    }
    .confirmationDialog("Clear All Memories?", isPresented: $viewModel.showClearAllConfirmation) {
      Button("Clear All", role: .destructive) {
        Task { await viewModel.clearAllMemories(appState: appState) }
      }
      Button("Cancel", role: .cancel) {}
    } message: {
      Text("This will remove all memories your coach has learned. This cannot be undone.")
    }
    .alert(
      "Edit Memory",
      isPresented: .init(
        get: { viewModel.editingItem != nil },
        set: { if !$0 { viewModel.cancelEditing() } }
      )
    ) {
      TextField("Memory content", text: $viewModel.editText)
      Button("Save") {
        Task { await viewModel.saveEdit(appState: appState) }
      }
      Button("Cancel", role: .cancel) {
        viewModel.cancelEditing()
      }
    } message: {
      Text("Update what your coach remembers.")
    }
  }

  @ViewBuilder
  private func memoryRow(for item: CoachMemoryItem) -> some View {
    CoachMemoryItemRow(
      item: item,
      isDeleting: viewModel.isDeletingId == item.memoryId
    )
    .swipeActions(edge: .trailing) {
      Button(role: .destructive) {
        if let memoryId = item.memoryId {
          Task { await viewModel.deleteItem(memoryId: memoryId, appState: appState) }
        }
      } label: {
        Label("Delete", systemImage: "trash")
      }
    }
    .swipeActions(edge: .leading) {
      Button {
        viewModel.startEditing(item)
      } label: {
        Label("Edit", systemImage: "pencil")
      }
      .tint(.blue)
    }
  }
}

// MARK: - Memory Item Row

struct CoachMemoryItemRow: View {
  let item: CoachMemoryItem
  var isDeleting: Bool = false

  private var categoryIcon: String {
    switch item.category {
    case "preference", "preferences": "heart.fill"
    case "goal": "target"
    case "dietary": "leaf.fill"
    case "schedule": "clock.fill"
    case "wins": "star.fill"
    case "frictions": "exclamationmark.triangle.fill"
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
          HStack(spacing: 4) {
            Image(systemName: sourceIcon(for: source))
              .font(.caption2)
            Text(sourceLabel(for: source))
              .font(.caption2)
          }
          .foregroundStyle(.tertiary)
        }
      }

      if isDeleting {
        Spacer()
        ProgressView()
      }
    }
    .opacity(isDeleting ? 0.5 : 1)
    .accessibilityElement(children: .combine)
    .accessibilityLabel("\(item.category?.capitalized ?? "Memory"): \(item.content ?? "")")
    .accessibilityHint("Swipe left to delete, swipe right to edit")
  }

  private func sourceIcon(for source: String) -> String {
    switch source {
    case "user_added": return "person.fill"
    case "chat_inferred": return "bubble.left.fill"
    case "ai_learned": return "brain"
    default: return "info.circle"
    }
  }

  private func sourceLabel(for source: String) -> String {
    switch source {
    case "user_added": return "Added by you"
    case "chat_inferred": return "From conversation"
    case "ai_learned": return "AI learned"
    default: return "Learned from: \(source)"
    }
  }
}
