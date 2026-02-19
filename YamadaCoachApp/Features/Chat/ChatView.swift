import SwiftUI
import PhotosUI

/// AI Coach chat screen — message bubbles, typing indicator, quick replies, evidence cards.
struct ChatView: View {
    @Environment(AppState.self) private var appState
    @State private var viewModel = ChatViewModel()
    @State private var showPhotoAttachment = false
    @State private var showVoiceInput = false
    @State private var voiceViewModel = VoiceInputViewModel()
    @State private var scienceLibrarySourceId: String?
    @State private var showScienceLibrary = false
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var evidenceCardOpenTime: Date?

    var body: some View {
        VStack(spacing: 0) {
            // Safety disclaimer at top
            SafetyDisclaimerView(safety: viewModel.lastSafety)

            Divider()

            // Message list
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 8) {
                        ForEach(viewModel.messages) { message in
                            MessageBubble(
                                message: message,
                                onEvidenceTap: { source in
                                    viewModel.selectedEvidence = source
                                },
                                onFeedback: { rating in
                                    viewModel.submitFeedback(
                                        messageId: message.messageId,
                                        rating: rating,
                                        appState: appState
                                    )
                                },
                                feedbackGiven: viewModel.feedbackGivenMessageIds.contains(message.messageId)
                            )
                            .id(message.id)
                        }

                        // Typing indicator
                        if viewModel.isCoachTyping {
                            TypingIndicatorView()
                                .id("typing")
                                .transition(.opacity)
                        }
                    }
                    .padding()
                }
                .onChange(of: viewModel.messages.count) {
                    withAnimation {
                        scrollToBottom(proxy: proxy)
                    }
                }
                .onChange(of: viewModel.isCoachTyping) {
                    withAnimation {
                        if viewModel.isCoachTyping {
                            proxy.scrollTo("typing", anchor: .bottom)
                        }
                    }
                }
            }

            // Quick replies
            if let replies = viewModel.quickReplies, !replies.isEmpty {
                QuickRepliesView(replies: replies) { reply in
                    viewModel.sendQuickReply(reply, appState: appState)
                }
                .padding(.vertical, 4)
            }

            Divider()

            // Photo attachment preview (§5A)
            if viewModel.pendingPhotoData != nil {
                HStack {
                    Image(systemName: "photo.fill")
                        .foregroundStyle(.tint)
                    Text("Photo attached")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button {
                        viewModel.removePhotoAttachment()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .accessibilityLabel("Remove photo")
                }
                .padding(.horizontal)
                .padding(.vertical, 6)
                .background(.regularMaterial)
            }

            // Input bar (§5A: text + voice + photo)
            ChatInputBar(
                text: $viewModel.inputText,
                hasPhotoAttachment: viewModel.pendingPhotoData != nil,
                isDisabled: viewModel.isCoachTyping,
                onSend: { viewModel.sendMessage(appState: appState) },
                onVoiceTap: {
                    showVoiceInput = true
                },
                onPhotoTap: {
                    showPhotoAttachment = true
                }
            )
        }
        .navigationTitle("Coach")
        .sheet(item: $viewModel.selectedEvidence) { source in
            EvidenceCardView(source: source) {
                // Log duration on dismiss (§10D.4)
                if let openTime = evidenceCardOpenTime {
                    let durationMs = Int(Date().timeIntervalSince(openTime) * 1000)
                    appState.eventLogger.logEvidenceCardViewed(
                        sourceId: source.sourceId,
                        durationMs: durationMs,
                        userId: appState.apiConfiguration.userId
                    )
                }
                evidenceCardOpenTime = nil
                viewModel.selectedEvidence = nil
            } onExploreMore: { sourceId in
                evidenceCardOpenTime = nil
                viewModel.selectedEvidence = nil
                scienceLibrarySourceId = sourceId
                showScienceLibrary = true
            }
            .presentationDetents([.medium])
            .onAppear {
                // Log evidence card open (§10D.4) + start timing
                evidenceCardOpenTime = Date()
                appState.eventLogger.logEvidenceCardOpen(
                    sourceId: source.sourceId,
                    userId: appState.apiConfiguration.userId
                )
            }
        }
        .sheet(isPresented: $showScienceLibrary) {
            NavigationStack {
                ScienceLibraryView(initialSourceId: scienceLibrarySourceId)
                    .environment(appState)
            }
        }
        .sheet(isPresented: $showVoiceInput) {
            ChatVoiceInputSheet(voiceViewModel: voiceViewModel) { transcribedText in
                viewModel.inputText = transcribedText
                showVoiceInput = false
            } onCancel: {
                showVoiceInput = false
            }
            .presentationDetents([.medium])
        }
        .photosPicker(isPresented: $showPhotoAttachment, selection: $selectedPhotoItem, matching: .images)
        .onChange(of: selectedPhotoItem) {
            guard let item = selectedPhotoItem else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self) {
                    viewModel.attachPhoto(data: data)
                }
                selectedPhotoItem = nil
            }
        }
        .task {
            await viewModel.loadInitial(appState: appState)
        }
        .onAppear {
            appState.eventLogger.logScreenView("chat", userId: appState.apiConfiguration.userId)
        }
    }

    private func scrollToBottom(proxy: ScrollViewProxy) {
        if let last = viewModel.messages.last {
            proxy.scrollTo(last.id, anchor: .bottom)
        }
    }
}

// MARK: - Chat Input Bar

private struct ChatInputBar: View {
    @Binding var text: String
    var hasPhotoAttachment: Bool = false
    let isDisabled: Bool
    let onSend: () -> Void
    var onVoiceTap: (() -> Void)?
    var onPhotoTap: (() -> Void)?

    private var canSend: Bool {
        !isDisabled && (!text.trimmingCharacters(in: .whitespaces).isEmpty || hasPhotoAttachment)
    }

    var body: some View {
        HStack(spacing: 8) {
            // Photo attachment button (§5A)
            if let onPhotoTap {
                Button(action: onPhotoTap) {
                    Image(systemName: "camera.fill")
                        .font(.body)
                        .foregroundStyle(.secondary)
                }
                .disabled(isDisabled)
                .frame(minWidth: YamadaTheme.minTouchTarget, minHeight: YamadaTheme.minTouchTarget)
                .accessibilityLabel("Attach photo")
            }

            TextField("Message your coach...", text: $text)
                .textFieldStyle(.roundedBorder)
                .submitLabel(.send)
                .onSubmit { if canSend { onSend() } }

            // Voice input button (§5A)
            if text.trimmingCharacters(in: .whitespaces).isEmpty && !hasPhotoAttachment, let onVoiceTap {
                Button(action: onVoiceTap) {
                    Image(systemName: "mic.fill")
                        .font(.body)
                        .foregroundStyle(.secondary)
                }
                .disabled(isDisabled)
                .frame(minWidth: YamadaTheme.minTouchTarget, minHeight: YamadaTheme.minTouchTarget)
                .accessibilityLabel("Voice input")
            }

            Button {
                onSend()
            } label: {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.title2)
            }
            .disabled(!canSend)
            .frame(minWidth: YamadaTheme.minTouchTarget, minHeight: YamadaTheme.minTouchTarget)
            .accessibilityLabel("Send message")
        }
        .padding()
    }
}

// MARK: - Message Bubble

private struct MessageBubble: View {
    let message: ChatHistoryMessage
    let onEvidenceTap: (EvidenceSource) -> Void
    var onFeedback: ((Int) -> Void)?
    var feedbackGiven: Bool = false
    @State private var showNegativeReasons = false
    @State private var negativeReasonGiven = false
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.colorScheme) private var colorScheme

    private var isUser: Bool { message.role == "user" }

    /// Authority hint text — uses specific institution name when available (§8.1)
    private var authorityHintText: String {
        if let institution = message.institutionShort, !institution.isEmpty {
            return "Based on \(institution)"
        }
        return "Based on research"
    }

    var body: some View {
        HStack {
            if isUser { Spacer(minLength: 60) }

            VStack(alignment: isUser ? .trailing : .leading, spacing: 4) {
                Text(message.content)
                    .padding(12)
                    .background(isUser ? YamadaTheme.Colors.userBubble : YamadaTheme.Colors.coachBubbleAdaptive(contrast: contrast, colorScheme: colorScheme))
                    .foregroundStyle(isUser ? YamadaTheme.Colors.userBubbleText : YamadaTheme.Colors.coachBubbleText)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .accessibilityLabel("\(isUser ? "You" : "Coach"): \(message.content)")

                // Authority hint for coach messages (Layer 1, §8.1)
                if !isUser, let exposureId = message.exposureId, !exposureId.isEmpty {
                    Button {
                        let source = EvidenceSource(
                            sourceId: exposureId,
                            institution: message.institution,
                            institutionShort: message.institutionShort,
                            claimSummary: message.claimSummary,
                            evidenceLevel: message.evidenceLevel,
                            sourceUrl: message.sourceUrl
                        )
                        onEvidenceTap(source)
                        HapticManager.evidenceTap()
                    } label: {
                        Text(authorityHintText)
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }
                    .accessibilityLabel("View research evidence")
                    .accessibilityHint("Opens evidence card with scientific source")
                }

                // CSAT feedback (§5.6) — thumbs up/down for coach messages
                if !isUser, message.messageType != "error" {
                    if feedbackGiven {
                        if showNegativeReasons && !negativeReasonGiven {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("What could be better?")
                                    .font(.caption2)
                                    .foregroundStyle(.tertiary)
                                HStack(spacing: 6) {
                                    ForEach(["Not relevant", "Inaccurate", "Too generic"], id: \.self) { reason in
                                        Button(reason) {
                                            negativeReasonGiven = true
                                        }
                                        .font(.caption2)
                                        .buttonStyle(.bordered)
                                        .controlSize(.mini)
                                    }
                                }
                            }
                        } else {
                            Text("Thanks for the feedback!")
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }
                    } else if let onFeedback {
                        HStack(spacing: 12) {
                            Button { onFeedback(1) } label: {
                                Image(systemName: "hand.thumbsup")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .accessibilityLabel("Helpful")
                            Button {
                                onFeedback(-1)
                                showNegativeReasons = true
                            } label: {
                                Image(systemName: "hand.thumbsdown")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .accessibilityLabel("Not helpful")
                        }
                    }
                }
            }

            if !isUser { Spacer(minLength: 60) }
        }
    }
}

// MARK: - Chat Voice Input Sheet (§5A)

/// Voice input modal for Chat — records, transcribes, and passes text back.
/// Includes Jumpstart Prompts (§5A.1) and Say-it-then-confirm flow (§5A.2).
private struct ChatVoiceInputSheet: View {
    @Bindable var voiceViewModel: VoiceInputViewModel
    let onConfirm: (String) -> Void
    let onCancel: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Jumpstart prompt examples for Chat voice input (§5A.1)
    private static let jumpstartPrompts = [
        "What should I eat for lunch?",
        "How am I doing this week?",
        "Give me a healthy snack idea",
        "What's my next habit to work on?",
    ]

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Spacer()

                // Status icon
                Group {
                    switch voiceViewModel.recordingState {
                    case .idle, .requesting:
                        Image(systemName: "mic.circle.fill")
                            .font(.system(size: 64))
                            .foregroundStyle(.tint)
                    case .recording:
                        Image(systemName: "waveform.circle.fill")
                            .font(.system(size: 64))
                            .foregroundStyle(.red)
                            .symbolEffect(.pulse, isActive: !reduceMotion)
                    case .processing:
                        ProgressView()
                            .controlSize(.large)
                    case .done:
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 64))
                            .foregroundStyle(.green)
                    case .error:
                        Image(systemName: "exclamationmark.circle.fill")
                            .font(.system(size: 64))
                            .foregroundStyle(.red)
                    }
                }
                .accessibilityHidden(true)

                // Status text
                Group {
                    switch voiceViewModel.recordingState {
                    case .idle:
                        Text("Tap to start speaking")
                            .foregroundStyle(.secondary)
                    case .requesting:
                        Text("Requesting permission...")
                            .foregroundStyle(.secondary)
                    case .recording:
                        Text("Listening...")
                            .foregroundStyle(.red)
                    case .processing:
                        Text("Transcribing...")
                            .foregroundStyle(.secondary)
                    case .done(let text):
                        Text(text)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    case .error(let msg):
                        Text(msg)
                            .foregroundStyle(.red)
                            .font(.callout)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                }
                .font(.body)

                // Jumpstart prompts — shown in idle/error states (§5A.1)
                if case .idle = voiceViewModel.recordingState {
                    jumpstartPromptsView
                } else if case .error = voiceViewModel.recordingState {
                    jumpstartPromptsView
                }

                Spacer()

                // Action buttons
                HStack(spacing: 20) {
                    switch voiceViewModel.recordingState {
                    case .idle, .error:
                        Button {
                            if voiceViewModel.isAuthorized {
                                voiceViewModel.startRecording()
                            } else {
                                Task { await voiceViewModel.requestAuthorization() }
                            }
                        } label: {
                            Label("Record", systemImage: "mic.fill")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)

                    case .recording:
                        Button {
                            voiceViewModel.stopRecording()
                        } label: {
                            Label("Stop", systemImage: "stop.fill")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.red)
                        .controlSize(.large)

                    case .done(let text):
                        Button {
                            voiceViewModel.reset()
                        } label: {
                            Label("Retry", systemImage: "arrow.counterclockwise")
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.large)

                        Button {
                            onConfirm(text)
                            voiceViewModel.reset()
                        } label: {
                            Label("Use this", systemImage: "checkmark")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)

                    case .requesting, .processing:
                        EmptyView()
                    }
                }
                .padding(.horizontal)
                .padding(.bottom)
            }
            .navigationTitle("Voice Input")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        voiceViewModel.reset()
                        onCancel()
                    }
                }
            }
            .onAppear {
                voiceViewModel.checkAuthorization()
            }
        }
    }

    /// Jumpstart prompt suggestions — tappable chips that send text directly
    private var jumpstartPromptsView: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Try saying:")
                .font(.caption)
                .foregroundStyle(.tertiary)
            FlowLayout(spacing: 8) {
                ForEach(Self.jumpstartPrompts, id: \.self) { prompt in
                    Button {
                        onConfirm(prompt)
                        voiceViewModel.reset()
                    } label: {
                        Text(prompt)
                            .font(.caption)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(.regularMaterial, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.horizontal)
    }
}

/// Simple flow layout for wrapping chips horizontally.
private struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = arrange(proposal: proposal, subviews: subviews)
        return result.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = arrange(proposal: proposal, subviews: subviews)
        for (index, position) in result.positions.enumerated() {
            subviews[index].place(
                at: CGPoint(x: bounds.minX + position.x, y: bounds.minY + position.y),
                proposal: .unspecified
            )
        }
    }

    private func arrange(proposal: ProposedViewSize, subviews: Subviews) -> (size: CGSize, positions: [CGPoint]) {
        let maxWidth = proposal.width ?? .infinity
        var positions: [CGPoint] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var maxX: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth && x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            positions.append(CGPoint(x: x, y: y))
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
            maxX = max(maxX, x - spacing)
        }

        return (CGSize(width: maxX, height: y + rowHeight), positions)
    }
}
