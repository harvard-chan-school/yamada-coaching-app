import PhotosUI
import SwiftUI

/// Meal logging screen — 3 input modes: Photo, Voice, Text search.
///
/// Per SSOT §6: Minimum 2 taps to log. AI supplements the rest.
/// Flow: input → SSE progress → result review → confirmation.
struct MealLogView: View {
    @Environment(AppState.self) private var appState
    @State private var viewModel = MealLogViewModel()

    var body: some View {
        VStack(spacing: 0) {
            // Show result or analysis progress when active
            switch viewModel.analysisPhase {
            case .idle:
                inputSelectionView
            case .uploading, .analyzing:
                SSEProgressView(
                    progress: viewModel.currentProgress,
                    message: viewModel.currentProgressMessage
                )
            case .result(let response):
                NutritionResultView(
                    response: response,
                    onConfirm: {
                        Task { await viewModel.confirmMeal(appState: appState) }
                    },
                    onRetry: {
                        viewModel.resetState()
                    }
                )
            case .error(let message):
                errorView(message: message)
            }
        }
        .navigationTitle("Log Meal")
        .onChange(of: viewModel.selectedPhotoItem) {
            Task { await viewModel.handlePhotoSelection(appState: appState) }
        }
    }

    // MARK: - Input Selection

    @ViewBuilder
    private var inputSelectionView: some View {
        // Mode picker
        Picker("Input Mode", selection: $viewModel.selectedMode) {
            ForEach(MealInputMode.allCases) { mode in
                Label(mode.title, systemImage: mode.icon)
                    .tag(mode)
            }
        }
        .pickerStyle(.segmented)
        .padding()

        // Content based on mode
        switch viewModel.selectedMode {
        case .photo:
            photoInputView
        case .voice:
            voiceInputView
        case .search:
            textSearchView
        }
    }

    // MARK: - Photo Input (F20)

    private var photoInputView: some View {
        VStack(spacing: 20) {
            Spacer()
            Image(systemName: "camera.viewfinder")
                .font(.system(size: 80))
                .foregroundStyle(.secondary)
            Text("Take a photo of your meal")
                .font(.title3)
            Text("AI will analyze and estimate nutrition")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            HStack(spacing: 16) {
                // Camera button — opens native camera
                Button {
                    viewModel.showCamera = true
                } label: {
                    Label("Camera", systemImage: "camera.fill")
                }
                .buttonStyle(.borderedProminent)
                .frame(minHeight: YamadaTheme.minTouchTarget)

                // Gallery button — PhotosPicker
                PhotosPicker(
                    selection: $viewModel.selectedPhotoItem,
                    matching: .images,
                    photoLibrary: .shared()
                ) {
                    Label("Gallery", systemImage: "photo.on.rectangle")
                }
                .buttonStyle(.bordered)
                .frame(minHeight: YamadaTheme.minTouchTarget)
            }
            Spacer()
        }
        .padding()
    }

    // MARK: - Voice Input (F21 — placeholder until SFSpeechRecognizer integration)

    private var voiceInputView: some View {
        VStack(spacing: 20) {
            Spacer()
            Image(systemName: "waveform.circle.fill")
                .font(.system(size: 80))
                .foregroundStyle(.tint)
            Text("Describe your meal")
                .font(.title3)
            Text("\"I had grilled chicken with salad and rice\"")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .italic()
            Button {
                // TODO: SFSpeechRecognizer integration (F21)
            } label: {
                Label("Start Recording", systemImage: "mic.fill")
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .frame(minHeight: YamadaTheme.minTouchTarget)
            Spacer()
        }
        .padding()
    }

    // MARK: - Text Search (F22)

    @ViewBuilder
    private var textSearchView: some View {
        VStack(spacing: 0) {
            TextField("Search food...", text: $viewModel.searchText)
                .textFieldStyle(.roundedBorder)
                .padding()
                .onSubmit {
                    Task { await viewModel.searchFood(appState: appState) }
                }
                .onChange(of: viewModel.searchText) {
                    // Debounced search: trigger after user stops typing
                    Task {
                        try? await Task.sleep(for: .milliseconds(500))
                        guard !viewModel.searchText.isEmpty else { return }
                        await viewModel.searchFood(appState: appState)
                    }
                }

            if viewModel.searchText.isEmpty && viewModel.searchResults.isEmpty {
                ContentUnavailableView(
                    "Search for food",
                    systemImage: "magnifyingglass",
                    description: Text("Type a food name to find nutrition info")
                )
            } else {
                FoodSearchResultsView(
                    results: viewModel.searchResults,
                    isSearching: viewModel.isSearching,
                    onSelect: { food in
                        viewModel.selectFood(food)
                    }
                )
            }
        }
    }

    // MARK: - Error View

    private func errorView(message: String) -> some View {
        VStack(spacing: YamadaTheme.Spacing.md) {
            Spacer()
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 56))
                .foregroundStyle(.orange)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            Button("Try again") {
                viewModel.resetState()
            }
            .buttonStyle(.bordered)
            .frame(minHeight: YamadaTheme.minTouchTarget)
            Spacer()
        }
    }
}

// MARK: - MealInputMode

enum MealInputMode: String, CaseIterable, Identifiable {
    case photo, voice, search

    var id: String { rawValue }

    var title: String {
        switch self {
        case .photo: "Photo"
        case .voice: "Voice"
        case .search: "Search"
        }
    }

    var icon: String {
        switch self {
        case .photo: "camera.fill"
        case .voice: "mic.fill"
        case .search: "magnifyingglass"
        }
    }
}
