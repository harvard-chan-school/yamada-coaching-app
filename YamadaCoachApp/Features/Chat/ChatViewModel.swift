import Foundation
import Observation

/// ViewModel for the Chat screen.
///
/// Handles message history, sending, typing indicator with 0.8s delay
/// between split messages (per SSOT §4.3), quick replies, and evidence state.
@MainActor
@Observable
// swiftlint:disable:next type_body_length
final class ChatViewModel {

  var messages: [ChatHistoryMessage] = []
  var inputText = ""
  var isCoachTyping = false
  var continuitySignal: String?
  var quickReplies: [QuickReply]?
  var lastSafety: SafetyInfo?
  var selectedEvidence: EvidenceSource?
  private(set) var feedbackGivenMessageIds: Set<String> = []
  /// Pending photo attachment data (§5A: photo input in Chat)
  var pendingPhotoData: Data?
  /// Session-level evidence hint counter (§10D.2: max 3 per session)
  private var evidenceHintsShownCount = 0
  private static let maxEvidenceHintsPerSession = 3
  private static let continuitySnippetMaxLength = 72

  func loadInitial(appState: AppState) async {
    #if DEBUG
      if appState.isMockDataActive {
        // Mock: コーチからのウェルカムメッセージのみ（フル履歴ではなく新鮮な体験）
        messages = [
          ChatHistoryMessage(
            messageId: UUID().uuidString,
            role: "assistant",
            content:
              "Hi! I'm your coach. I'm here to help you build healthy habits, one step at a time. What would you like to work on today?",
            messageType: "text",
            exposureId: nil,
            institutionShort: nil,
            createdAt: Date().ISO8601Format()
          )
        ]
        lastSafety = SafetyInfo(level: "normal", disclaimer: nil)
        quickReplies = [
          QuickReply(label: "Log a meal", value: "log_meal"),
          QuickReply(label: "What should I focus on?", value: "next_focus")
        ]
        continuitySignal = nil
        return
      }
    #endif

    do {
      let response = try await appState.apiClient.fetchChatHistory()
      if let history = response.messages {
        messages = history
        continuitySignal = Self.buildContinuitySignal(from: history)
      }
    } catch {
      // Silently fail — user can still send new messages
    }
  }

  func sendMessage(appState: AppState) {
    let text = inputText.trimmingCharacters(in: .whitespaces)
    let hasPhoto = pendingPhotoData != nil
    guard !text.isEmpty || hasPhoto else { return }

    let messageText = text.isEmpty ? "What's in this photo?" : text
    let photoData = pendingPhotoData
    inputText = ""
    pendingPhotoData = nil
    quickReplies = nil

    appendUserMessage(messageText, hasPhoto: hasPhoto)
    continuitySignal = Self.buildContinuitySignal(
      from: messages,
      excludingMostRecentUserMessage: true
    )
    let messageType = hasPhoto ? "photo" : "text"
    appState.eventLogger.logMessageSent(
      messageType: messageType, userId: appState.apiConfiguration.userId)

    Task {
      await sendAndReceive(text: messageText, photoData: photoData, appState: appState)
    }
  }

  func sendQuickReply(_ reply: QuickReply, appState: AppState) {
    quickReplies = nil
    appendUserMessage(reply.label)
    continuitySignal = Self.buildContinuitySignal(
      from: messages,
      excludingMostRecentUserMessage: true
    )
    appState.eventLogger.logQuickReplyTap(
      value: reply.value, userId: appState.apiConfiguration.userId)

    Task {
      await sendAndReceive(text: reply.value, appState: appState)
    }
  }

  // MARK: - Photo Attachment (§5A)

  /// Stores photo data for the next message.
  func attachPhoto(data: Data) {
    pendingPhotoData = data
  }

  /// Removes a pending photo attachment.
  func removePhotoAttachment() {
    pendingPhotoData = nil
  }

  // MARK: - CSAT Feedback (§5.6)

  /// Submits thumbs up/down feedback for a coach message.
  func submitFeedback(messageId: String, rating: Int, appState: AppState) {
    feedbackGivenMessageIds.insert(messageId)
    appState.eventLogger.logChatFeedback(
      messageId: messageId,
      rating: rating,
      userId: appState.apiConfiguration.userId
    )
    Task {
      try? await appState.apiClient.sendFeedback(
        messageId: messageId,
        rating: rating
      )
    }
  }

  // MARK: - Private

  /// Splits text at sentence boundaries, respecting max character length.
  ///
  /// Per §5.1: iOS-side fallback when backend doesn't split long messages.
  /// Splits at ". " or "! " or "? " boundaries, keeping chunks ≤ maxChars.
  static func splitAtSentenceBoundaries(_ text: String, maxChars: Int) -> [String] {
    guard text.count > maxChars else { return [text] }

    var chunks: [String] = []
    var remaining = text

    while !remaining.isEmpty {
      if remaining.count <= maxChars {
        chunks.append(remaining.trimmingCharacters(in: .whitespaces))
        break
      }

      let searchRange = remaining.prefix(maxChars)
      // Find last sentence boundary within limit
      var splitIndex: String.Index?
      for separator in [". ", "! ", "? "] {
        if let range = searchRange.range(of: separator, options: .backwards) {
          let candidate = range.upperBound
          if splitIndex == nil || candidate > splitIndex! {
            splitIndex = candidate
          }
        }
      }

      if let idx = splitIndex {
        let chunk = String(remaining[remaining.startIndex..<idx])
          .trimmingCharacters(in: .whitespaces)
        chunks.append(chunk)
        remaining = String(remaining[idx...]).trimmingCharacters(in: .whitespaces)
      } else {
        // No sentence boundary: break at word boundary
        let limit = remaining.index(remaining.startIndex, offsetBy: maxChars)
        if let spaceIdx = remaining[..<limit].lastIndex(of: " ") {
          chunks.append(String(remaining[..<spaceIdx]).trimmingCharacters(in: .whitespaces))
          remaining = String(remaining[remaining.index(after: spaceIdx)...])
            .trimmingCharacters(in: .whitespaces)
        } else {
          // No spaces — hard break
          chunks.append(String(remaining.prefix(maxChars)))
          remaining = String(remaining.dropFirst(maxChars))
        }
      }
    }

    return chunks.filter { !$0.isEmpty }
  }

  /// T128: Finds the chunk index most likely to contain scientific content.
  /// Returns nil if no chunk matches, in which case the last chunk is used.
  private static let scienceKeywords = [
    "study", "research", "evidence", "according to", "found that",
    "published", "journal", "scientists", "data shows", "trial",
    "meta-analysis", "systematic review", "randomized", "cohort"
  ]

  /// Builds continuity microcopy from the previous user message (§15.1).
  /// Example output: Last time you mentioned "late-night snacking after work"
  static func buildContinuitySignal(
    from messages: [ChatHistoryMessage],
    excludingMostRecentUserMessage: Bool = false
  ) -> String? {
    var userMessages = messages.filter { $0.role == "user" }
    if excludingMostRecentUserMessage, !userMessages.isEmpty {
      userMessages.removeLast()
    }
    guard let lastUserMessage = userMessages.last else {
      return nil
    }

    let normalized = normalizeContinuitySource(lastUserMessage.content)
    guard !normalized.isEmpty else {
      return nil
    }
    let snippet = truncateContinuitySnippet(normalized, maxLength: continuitySnippetMaxLength)
    return "Last time you mentioned \"\(snippet)\""
  }

  private static func normalizeContinuitySource(_ content: String) -> String {
    // Chat photo messages are prefixed with a camera icon on the client side.
    let withoutAttachmentPrefix = content.replacingOccurrences(of: "📷", with: "")
    let collapsedWhitespace =
      withoutAttachmentPrefix
      .split(whereSeparator: { $0.isWhitespace })
      .joined(separator: " ")
      .trimmingCharacters(in: .whitespacesAndNewlines)
    return collapsedWhitespace
  }

  private static func truncateContinuitySnippet(_ text: String, maxLength: Int) -> String {
    guard text.count > maxLength else {
      return text
    }

    let limitIndex = text.index(text.startIndex, offsetBy: maxLength)
    var truncated = String(text[..<limitIndex])
    if let lastSpace = truncated.lastIndex(of: " ") {
      truncated = String(truncated[..<lastSpace])
    }
    return "\(truncated)..."
  }

  static func findEvidenceChunkIndex(_ messages: [ChatMessageResponse]) -> Int? {
    for (index, msg) in messages.enumerated() {
      let content = (msg.content ?? "").lowercased()
      if scienceKeywords.contains(where: { content.contains($0) }) {
        return index
      }
    }
    return nil
  }

  private func appendUserMessage(_ text: String, hasPhoto: Bool = false) {
    let userMsg = ChatHistoryMessage(
      messageId: UUID().uuidString,
      role: "user",
      content: hasPhoto ? "📷 \(text)" : text,
      messageType: hasPhoto ? "photo" : "text",
      exposureId: nil,
      institutionShort: nil,
      createdAt: ISO8601DateFormatter().string(from: Date())
    )
    messages.append(userMsg)
  }

  private func sendAndReceive(text: String, photoData: Data? = nil, appState: AppState) async {
    isCoachTyping = true

    do {
      let response = try await appState.apiClient.sendChatMessage(text)

      // Extract evidence data from response (§10D: authority hint + evidence card)
      // Frequency guard: max 3 evidence hints per session (§10D.2)
      // T129: Hallucination safeguard — only show evidence if source_id is non-empty
      let hasValidSource = response.evidence?.primarySource?.sourceId?.isEmpty == false
      let shouldShowEvidence =
        response.evidence != nil
        && hasValidSource
        && evidenceHintsShownCount < Self.maxEvidenceHintsPerSession
      let exposureId = shouldShowEvidence ? response.evidence?.sourceIds?.first : nil
      let primarySource = shouldShowEvidence ? response.evidence?.primarySource : nil
      let institutionShort = primarySource?.institutionShort
      let institution = primarySource?.institution
      let claimSummary = primarySource?.claimSummary
      let evidenceLevel = primarySource?.evidenceLevel
      let sourceUrl = primarySource?.sourceUrl
      let additionalSourceIds: [String]? =
        if shouldShowEvidence,
          let ids = response.evidence?.sourceIds, ids.count > 1
        {
          Array(ids.dropFirst())
        } else {
          nil
        }
      if shouldShowEvidence { evidenceHintsShownCount += 1 }

      // Update safety and quick replies from response
      lastSafety =
        response.evidence != nil
        ? SafetyInfo(level: "normal", disclaimer: nil)
        : lastSafety

      if let responseMessages = response.messages {
        // iOS-side split fallback (§5.1): if backend didn't split,
        // break long messages at sentence boundaries (max 150 chars).
        let processedMessages = responseMessages.flatMap { msg -> [ChatMessageResponse] in
          guard let content = msg.content,
            content.count > YamadaTheme.Message.maxCharacters
          else {
            return [msg]
          }
          return Self.splitAtSentenceBoundaries(
            content, maxChars: YamadaTheme.Message.maxCharacters
          )
          .map { chunk in
            ChatMessageResponse(
              role: msg.role,
              content: chunk,
              messageType: msg.messageType,
              index: nil,
              isLast: nil
            )
          }
        }

        // Deliver messages with 0.8s typing indicator between splits (§4.3)
        // T128: Attach evidence to chunk containing scientific keywords, not just the last
        let evidenceChunkIndex =
          Self.findEvidenceChunkIndex(processedMessages)
          ?? processedMessages.count - 1

        for (index, msg) in processedMessages.enumerated() {
          if index > 0 {
            isCoachTyping = true
            try? await Task.sleep(for: .milliseconds(YamadaTheme.Message.typingDelayMs))
          }

          isCoachTyping = false

          // Attach evidence data to the science-containing chunk (§10D + T128)
          let isEvidenceMsg = index == evidenceChunkIndex
          // T143/T144: Content safety filter (§1.5/§13.2)
          let safeContent = ContentGuard.sanitize(msg.content ?? "")

          let historyMsg = ChatHistoryMessage(
            messageId: UUID().uuidString,
            role: msg.role ?? "coach",
            content: safeContent,
            messageType: msg.messageType,
            exposureId: isEvidenceMsg ? exposureId : nil,
            institutionShort: isEvidenceMsg ? institutionShort : nil,
            institution: isEvidenceMsg ? institution : nil,
            claimSummary: isEvidenceMsg ? claimSummary : nil,
            evidenceLevel: isEvidenceMsg ? evidenceLevel : nil,
            sourceUrl: isEvidenceMsg ? sourceUrl : nil,
            additionalSourceIds: isEvidenceMsg ? additionalSourceIds : nil,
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
        institutionShort: nil,
        createdAt: nil
      )
      messages.append(errorMsg)
    }
  }
}
