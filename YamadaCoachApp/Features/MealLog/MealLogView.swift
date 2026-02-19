import PhotosUI
import SwiftUI

/// Meal logging screen — 3 input modes: Photo, Voice, Text search.
///
/// Per SSOT §6: Minimum 2 taps to log. AI supplements the rest.
/// Flow: input → SSE progress → result review → confirmation.
struct MealLogView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var viewModel = MealLogViewModel()
    @State private var voiceViewModel = VoiceInputViewModel()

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
                    },
                    onEditWeight: { dishIndex, ingredientIndex, newWeight in
                        viewModel.adjustIngredientWeight(
                            dishIndex: dishIndex,
                            ingredientIndex: ingredientIndex,
                            newWeightG: newWeight
                        )
                    }
                )
            case .error(let message):
                errorView(message: message)
            }
        }
        .navigationTitle("Log Meal")
        .onAppear {
            appState.eventLogger.logScreenView("meal_log", userId: appState.apiConfiguration.userId)
            // T138: Apply dynamic meal time detection from user's meal context
            if viewModel.mealContext == nil, let context = appState.mealContext {
                viewModel.mealContext = context
                viewModel.mealTimeSlot = MealTimeSlot.detectDynamic(from: context)
            }
        }
        .onChange(of: viewModel.selectedPhotoItem) {
            Task {
                appState.eventLogger.logPhotoTaken(source: "gallery", userId: appState.apiConfiguration.userId)
                await viewModel.handlePhotoSelection(appState: appState)
            }
        }
        // Praise message overlay (§1.1 Praise First — immediate ACK with auto-dismiss)
        .overlay {
            if let praise = viewModel.praiseMessage {
                ZStack {
                    Color.black.opacity(0.3)
                        .ignoresSafeArea()
                        .onTapGesture {
                            viewModel.dismissPraise()
                            appState.selectedTab = .home
                        }
                    VStack(spacing: 16) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.largeTitle)
                            .foregroundStyle(.green)
                        Text(praise)
                            .font(.title3.bold())
                            .multilineTextAlignment(.center)
                        Text("Tap anywhere or wait...")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(32)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20))
                    .padding()
                    .accessibilityLabel("Meal logged. \(praise)")
                    .accessibilityHint("Tap anywhere to dismiss")
                    .accessibilityAddTraits(.isModal)
                }
                .transition(.opacity)
                .task {
                    try? await Task.sleep(for: .seconds(4))
                    if viewModel.praiseMessage != nil {
                        viewModel.dismissPraise()
                        appState.selectedTab = .home
                    }
                }
            }
        }
        .fullScreenCover(isPresented: $viewModel.showCamera, onDismiss: {
            guard let data = viewModel.capturedImageData, !data.isEmpty else { return }
            Task {
                appState.eventLogger.logPhotoTaken(source: "camera", userId: appState.apiConfiguration.userId)
                await viewModel.analyzeImage(data: data, appState: appState)
            }
        }) {
            CameraView(imageData: $viewModel.capturedImageData)
                .ignoresSafeArea()
        }
    }

    // MARK: - Input Selection

    @ViewBuilder
    private var inputSelectionView: some View {
        VStack(spacing: 0) {
            // Meal time slot (§6: auto-detected, user-editable)
            HStack(spacing: 8) {
                ForEach(MealTimeSlot.allCases) { slot in
                    Button {
                        viewModel.mealTimeSlot = slot
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: slot.icon)
                                .font(.caption2)
                            Text(slot.title)
                                .font(.caption)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(
                            viewModel.mealTimeSlot == slot
                                ? Color.accentColor.opacity(0.15)
                                : Color(.systemGray6),
                            in: Capsule()
                        )
                        .foregroundStyle(viewModel.mealTimeSlot == slot ? .primary : .secondary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(slot.title) meal time")
                    .accessibilityAddTraits(viewModel.mealTimeSlot == slot ? .isSelected : [])
                }
                Spacer()
            }
            .padding(.horizontal)
            .padding(.top, 8)

            // Mode picker
            Picker("Input Mode", selection: $viewModel.selectedMode) {
                ForEach(MealInputMode.allCases) { mode in
                    Label(mode.title, systemImage: mode.icon)
                        .tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .padding()
        }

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
                .font(.largeTitle)
                .imageScale(.large)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            Text("Take a photo of your meal")
                .font(.title3)
                .accessibilityAddTraits(.isHeader)
            Text("AI will analyze and estimate nutrition")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            // Permission priming for camera (T137: §10.5)
            VStack(alignment: .leading, spacing: 8) {
                PermissionBenefitRow(icon: "camera.fill", text: "Snap a photo — AI handles the rest")
                PermissionBenefitRow(icon: "chart.bar.fill", text: "Get instant calorie and macro breakdown")
                PermissionBenefitRow(icon: "lock.fill", text: "Photos are analyzed, never stored on our servers")
            }
            .padding()
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
            .padding(.horizontal)

            // Contextual prompt (§5A.1)
            Text(viewModel.contextualPhotoPrompt)
                .font(.caption)
                .foregroundStyle(.tertiary)
                .italic()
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

    // MARK: - Voice Input (F21 — SFSpeechRecognizer)

    private var voiceInputView: some View {
        VStack(spacing: 20) {
            Spacer()

            // Microphone icon with recording indicator
            ZStack {
                Circle()
                    .fill(voiceViewModel.isRecording ? Color.red.opacity(0.15) : Color.clear)
                    .frame(width: 120, height: 120)
                Image(systemName: voiceViewModel.isRecording ? "waveform" : "waveform.circle.fill")
                    .font(.largeTitle)
                .imageScale(.large)
                    .foregroundStyle(voiceViewModel.isRecording ? Color.red : Color.accentColor)
                    .symbolEffect(.pulse, isActive: voiceViewModel.isRecording && !reduceMotion)
            }
            .accessibilityLabel(voiceViewModel.isRecording ? "Recording in progress" : "Microphone ready")
            .accessibilityHint(voiceViewModel.isRecording ? "Tap stop to finish recording" : "Tap start recording to begin")

            Text(voiceViewModel.isProcessing ? "Transcribing..." : voiceViewModel.isRecording ? "Listening..." : "Describe your meal")
                .font(.title3)
                .accessibilityAddTraits(.isHeader)

            // Permission priming (§3.7) — show value explanation before native dialog
            if !voiceViewModel.isAuthorized && !voiceViewModel.isRecording && voiceViewModel.transcript.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    PermissionBenefitRow(icon: "waveform", text: "Describe meals naturally — no typing needed")
                    PermissionBenefitRow(icon: "bolt.fill", text: "AI transcribes and analyzes in seconds")
                    PermissionBenefitRow(icon: "lock.fill", text: "Audio is processed on-device, never stored")
                }
                .padding()
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
                .padding(.horizontal)
            }

            if !voiceViewModel.transcript.isEmpty {
                Text(voiceViewModel.transcript)
                    .font(.body)
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
            } else if !voiceViewModel.isRecording {
                Text(viewModel.contextualVoicePrompt)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .italic()
            }

            if let error = voiceViewModel.errorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
            }

            // Action buttons
            HStack(spacing: 16) {
                if voiceViewModel.isRecording {
                    Button {
                        voiceViewModel.stopRecording()
                    } label: {
                        Label("Stop", systemImage: "stop.fill")
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Color.red)
                    .controlSize(.large)
                    .frame(minHeight: YamadaTheme.minTouchTarget)
                } else if voiceViewModel.isDone {
                    Button {
                        // Send transcript for analysis
                        viewModel.handleVoiceTranscript(voiceViewModel.transcript, appState: appState)
                    } label: {
                        Label("Analyze", systemImage: "sparkles")
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .frame(minHeight: YamadaTheme.minTouchTarget)

                    Button {
                        voiceViewModel.reset()
                    } label: {
                        Label("Retry", systemImage: "arrow.counterclockwise")
                    }
                    .buttonStyle(.bordered)
                    .frame(minHeight: YamadaTheme.minTouchTarget)
                } else {
                    Button {
                        if voiceViewModel.isAuthorized {
                            voiceViewModel.startRecording()
                            appState.eventLogger.logVoiceStart(userId: appState.apiConfiguration.userId)
                        } else {
                            Task { await voiceViewModel.requestAuthorization() }
                        }
                    } label: {
                        Label(
                            voiceViewModel.isAuthorized ? "Start Recording" : "Enable Microphone",
                            systemImage: voiceViewModel.isAuthorized ? "mic.fill" : "mic.slash"
                        )
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .frame(minHeight: YamadaTheme.minTouchTarget)
                }
            }

            Spacer()
        }
        .padding()
        .onAppear {
            voiceViewModel.checkAuthorization()
        }
        .onChange(of: voiceViewModel.shouldFallbackToSearch) {
            if voiceViewModel.shouldFallbackToSearch {
                // Auto-switch to text search after 2 voice failures (§5A.1)
                viewModel.selectedMode = .search
                voiceViewModel.reset()
            }
        }
    }

    // MARK: - Text Search (F22)

    @ViewBuilder
    private var textSearchView: some View {
        VStack(spacing: 0) {
            TextField("Search food...", text: $viewModel.searchText)
                .textFieldStyle(.roundedBorder)
                .padding()
                .accessibilityLabel("Food search")
                .accessibilityHint("Type a food name to search nutrition information")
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
                .font(.largeTitle)
                .foregroundStyle(.orange)
                .accessibilityHidden(true)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
                .accessibilityLabel("Error: \(message)")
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

// MARK: - Meal Time Slot (§6)

enum MealTimeSlot: String, CaseIterable, Identifiable {
    case breakfast, lunch, dinner, snack

    var id: String { rawValue }

    var title: String {
        switch self {
        case .breakfast: "Breakfast"
        case .lunch: "Lunch"
        case .dinner: "Dinner"
        case .snack: "Snack"
        }
    }

    var icon: String {
        switch self {
        case .breakfast: "sun.horizon.fill"
        case .lunch: "sun.max.fill"
        case .dinner: "moon.stars.fill"
        case .snack: "leaf.fill"
        }
    }

    /// Auto-detect meal time slot from current clock (§6).
    static func detectFromClock() -> MealTimeSlot {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<11: return .breakfast
        case 11..<15: return .lunch
        case 15..<17: return .snack
        case 17..<22: return .dinner
        default: return .snack
        }
    }

    /// Dynamic meal time detection using user's typical meal times (T138: §6.2).
    ///
    /// Uses `meal_context.typical_*_time` from backend to find the closest
    /// meal time to the current hour. Falls back to clock-based detection.
    static func detectDynamic(from context: MealContext?, at date: Date = .now) -> MealTimeSlot {
        guard let context else { return detectFromClock() }

        let calendar = Calendar.current
        let currentHour = calendar.component(.hour, from: date)
        let currentMinute = calendar.component(.minute, from: date)
        let currentMinutes = currentHour * 60 + currentMinute

        // Build list of (slot, midpoint in minutes) from user's typical times
        var slots: [(slot: MealTimeSlot, minutes: Int)] = []
        if let t = MealContext.parseTime(context.typicalBreakfastTime) {
            slots.append((.breakfast, t.hour * 60 + t.minute))
        }
        if let t = MealContext.parseTime(context.typicalLunchTime) {
            slots.append((.lunch, t.hour * 60 + t.minute))
        }
        if let t = MealContext.parseTime(context.typicalDinnerTime) {
            slots.append((.dinner, t.hour * 60 + t.minute))
        }

        guard !slots.isEmpty else { return detectFromClock() }

        // Find the closest meal time within a 90-minute window
        let maxDiffMinutes = 90
        var bestSlot: MealTimeSlot?
        var bestDiff = Int.max

        for (slot, minutes) in slots {
            let diff = abs(currentMinutes - minutes)
            if diff < bestDiff && diff <= maxDiffMinutes {
                bestDiff = diff
                bestSlot = slot
            }
        }

        return bestSlot ?? detectFromClock()
    }
}

// MARK: - Permission Priming (§3.7)

/// Reusable benefit row for permission priming screens.
private struct PermissionBenefitRow: View {
    let icon: String
    let text: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(Color.accentColor)
                .frame(width: 24)
            Text(text)
                .font(.subheadline)
        }
    }
}
