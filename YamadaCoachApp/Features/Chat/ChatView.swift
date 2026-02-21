import PhotosUI
import SwiftUI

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

  private var isVoiceInputEnabled: Bool {
    appState.voiceDataSettings.voiceDataEnabled
  }

  var body: some View {
    VStack(spacing: 0) {
      // Safety disclaimer at top
      SafetyDisclaimerView(safety: viewModel.lastSafety)

      Divider()

      if let continuitySignal = viewModel.continuitySignal {
        ContinuitySignalView(text: continuitySignal)
          .padding(.horizontal)
          .padding(.top, 8)
      }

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
        onVoiceTap: isVoiceInputEnabled
          ? {
            showVoiceInput = true
          } : nil,
        onPhotoTap: {
          showPhotoAttachment = true
        }
      )
    }
    .accessibilityIdentifier("screen.chat")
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
    .photosPicker(
      isPresented: $showPhotoAttachment, selection: $selectedPhotoItem, matching: .images
    )
    .onChange(of: selectedPhotoItem) {
      guard let item = selectedPhotoItem else { return }
      Task {
        if let data = try? await item.loadTransferable(type: Data.self) {
          viewModel.attachPhoto(data: data)
        }
        selectedPhotoItem = nil
      }
    }
    .onChange(of: appState.voiceDataSettings.voiceDataEnabled) { _, enabled in
      if !enabled {
        showVoiceInput = false
        voiceViewModel.reset()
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
