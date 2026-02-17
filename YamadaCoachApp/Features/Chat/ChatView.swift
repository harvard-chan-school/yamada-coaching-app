import SwiftUI

/// AI Coach chat screen — message bubbles, typing indicator, quick replies, evidence cards.
struct ChatView: View {
    @Environment(AppState.self) private var appState
    @State private var viewModel = ChatViewModel()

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
                                }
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

            // Input bar
            ChatInputBar(
                text: $viewModel.inputText,
                isDisabled: viewModel.isCoachTyping,
                onSend: { viewModel.sendMessage(appState: appState) }
            )
        }
        .navigationTitle("Coach")
        .sheet(item: $viewModel.selectedEvidence) { source in
            EvidenceCardView(source: source) {
                viewModel.selectedEvidence = nil
            }
            .presentationDetents([.medium])
        }
        .task {
            await viewModel.loadInitial(appState: appState)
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
    let isDisabled: Bool
    let onSend: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            TextField("Message your coach...", text: $text)
                .textFieldStyle(.roundedBorder)
                .submitLabel(.send)
                .onSubmit { if !isDisabled { onSend() } }

            Button {
                onSend()
            } label: {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.title2)
            }
            .disabled(text.trimmingCharacters(in: .whitespaces).isEmpty || isDisabled)
            .frame(minWidth: YamadaTheme.minTouchTarget, minHeight: YamadaTheme.minTouchTarget)
        }
        .padding()
    }
}

// MARK: - Message Bubble

private struct MessageBubble: View {
    let message: ChatHistoryMessage
    let onEvidenceTap: (EvidenceSource) -> Void

    private var isUser: Bool { message.role == "user" }

    var body: some View {
        HStack {
            if isUser { Spacer(minLength: 60) }

            VStack(alignment: isUser ? .trailing : .leading, spacing: 4) {
                Text(message.content)
                    .padding(12)
                    .background(isUser ? Color.accentColor : Color(.systemGray5))
                    .foregroundStyle(isUser ? .white : .primary)
                    .clipShape(RoundedRectangle(cornerRadius: 16))

                // Authority hint for coach messages (Layer 1)
                if !isUser, let exposureId = message.exposureId, !exposureId.isEmpty {
                    Button {
                        let mockSource = EvidenceSource(
                            sourceId: exposureId,
                            institution: nil,
                            institutionShort: nil,
                            claimSummary: nil,
                            evidenceLevel: nil,
                            sourceUrl: nil
                        )
                        onEvidenceTap(mockSource)
                        HapticManager.evidenceTap()
                    } label: {
                        Text("Based on research")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }
                }
            }

            if !isUser { Spacer(minLength: 60) }
        }
    }
}
