import Foundation
import Observation

/// ViewModel for the Chat screen.
///
/// Handles message history, sending, typing indicator with 0.8s delay
/// between split messages (per SSOT §4.3), quick replies, and evidence state.
@MainActor
@Observable
final class ChatViewModel {

    var messages: [ChatHistoryMessage] = []
    var inputText = ""
    var isCoachTyping = false
    var quickReplies: [QuickReply]?
    var lastSafety: SafetyInfo?
    var selectedEvidence: EvidenceSource?

    func loadInitial(appState: AppState) async {
        #if DEBUG
        if appState.isMockDataActive {
            messages = MockDataProvider.chatHistory
            lastSafety = SafetyInfo(level: "normal", disclaimer: nil)
            quickReplies = [
                QuickReply(label: "Tell me more", value: "more_detail"),
                QuickReply(label: "What should I focus on?", value: "next_focus"),
            ]
            return
        }
        #endif

        do {
            let response = try await appState.apiClient.fetchChatHistory()
            if let history = response.messages {
                messages = history
            }
        } catch {
            // Silently fail — user can still send new messages
        }
    }

    func sendMessage(appState: AppState) {
        let text = inputText.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return }
        inputText = ""
        quickReplies = nil

        appendUserMessage(text)

        Task {
            await sendAndReceive(text: text, appState: appState)
        }
    }

    func sendQuickReply(_ reply: QuickReply, appState: AppState) {
        quickReplies = nil
        appendUserMessage(reply.label)

        Task {
            await sendAndReceive(text: reply.value, appState: appState)
        }
    }

    // MARK: - Private

    private func appendUserMessage(_ text: String) {
        let userMsg = ChatHistoryMessage(
            messageId: UUID().uuidString,
            role: "user",
            content: text,
            messageType: "text",
            exposureId: nil,
            createdAt: ISO8601DateFormatter().string(from: Date())
        )
        messages.append(userMsg)
    }

    private func sendAndReceive(text: String, appState: AppState) async {
        isCoachTyping = true

        do {
            let response = try await appState.apiClient.sendChatMessage(text)

            // Update safety and quick replies from response
            lastSafety = response.evidence != nil
                ? SafetyInfo(level: "normal", disclaimer: nil)
                : lastSafety

            if let responseMessages = response.messages {
                // Deliver messages with 0.8s typing indicator between splits (§4.3)
                for (index, msg) in responseMessages.enumerated() {
                    if index > 0 {
                        // Show typing indicator between split messages
                        isCoachTyping = true
                        try? await Task.sleep(for: .milliseconds(YamadaTheme.Message.typingDelayMs))
                    }

                    isCoachTyping = false

                    let historyMsg = ChatHistoryMessage(
                        messageId: UUID().uuidString,
                        role: msg.role ?? "coach",
                        content: msg.content ?? "",
                        messageType: msg.messageType,
                        exposureId: nil,
                        createdAt: ISO8601DateFormatter().string(from: Date())
                    )
                    messages.append(historyMsg)
                }
            }

            // Show quick replies from chat response displayHints or keep existing
            quickReplies = nil

            isCoachTyping = false
        } catch {
            isCoachTyping = false
            let errorMsg = ChatHistoryMessage(
                messageId: UUID().uuidString,
                role: "system",
                content: "Failed to send message. Please try again.",
                messageType: "error",
                exposureId: nil,
                createdAt: nil
            )
            messages.append(errorMsg)
        }
    }
}
