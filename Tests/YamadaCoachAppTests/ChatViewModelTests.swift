import XCTest

@testable import YamadaCoachApp

@MainActor
final class ChatViewModelTests: XCTestCase {

  // MARK: - Initial State

  func testInitialState() {
    let vm = ChatViewModel()
    XCTAssertTrue(vm.messages.isEmpty)
    XCTAssertTrue(vm.inputText.isEmpty)
    XCTAssertFalse(vm.isCoachTyping)
    XCTAssertNil(vm.continuitySignal)
    XCTAssertNil(vm.quickReplies)
    XCTAssertNil(vm.lastSafety)
    XCTAssertNil(vm.selectedEvidence)
  }

  // MARK: - Mock Data Loading

  func testLoadMockData() async {
    let appState = AppState()
    appState.isMockDataActive = true

    let vm = ChatViewModel()
    await vm.loadInitial(appState: appState)

    XCTAssertFalse(vm.messages.isEmpty)
    XCTAssertEqual(vm.messages.count, 1)
    XCTAssertEqual(vm.messages.first?.role, "assistant")
    XCTAssertNotNil(vm.quickReplies)
    XCTAssertEqual(vm.quickReplies?.count, 2)
    XCTAssertNotNil(vm.lastSafety)
  }

  // MARK: - Send Message

  func testSendMessageAppendsUserMessage() {
    let appState = AppState()
    appState.isMockDataActive = true

    let vm = ChatViewModel()
    vm.inputText = "Hello coach!"
    vm.sendMessage(appState: appState)

    // Input should be cleared
    XCTAssertTrue(vm.inputText.isEmpty)
    // User message should be appended
    XCTAssertEqual(vm.messages.count, 1)
    XCTAssertEqual(vm.messages.first?.role, "user")
    XCTAssertEqual(vm.messages.first?.content, "Hello coach!")
  }

  func testSendEmptyMessageDoesNothing() {
    let appState = AppState()
    let vm = ChatViewModel()
    vm.inputText = "   "
    vm.sendMessage(appState: appState)

    XCTAssertTrue(vm.messages.isEmpty)
  }

  func testSendMessageClearsQuickReplies() {
    let appState = AppState()
    let vm = ChatViewModel()
    vm.quickReplies = [QuickReply(label: "Test", value: "test")]
    vm.inputText = "Hello"
    vm.sendMessage(appState: appState)

    XCTAssertNil(vm.quickReplies)
  }

  // MARK: - Quick Reply

  func testSendQuickReply() {
    let appState = AppState()
    appState.isMockDataActive = true

    let vm = ChatViewModel()
    vm.quickReplies = [
      QuickReply(label: "Tell me more", value: "more_detail")
    ]

    let reply = QuickReply(label: "Tell me more", value: "more_detail")
    vm.sendQuickReply(reply, appState: appState)

    // Quick replies should be cleared
    XCTAssertNil(vm.quickReplies)
    // User message with the label should be appended
    XCTAssertEqual(vm.messages.count, 1)
    XCTAssertEqual(vm.messages.first?.content, "Tell me more")
  }

  // MARK: - Chat Models Decoding

  func testChatResponseDecoding() throws {
    let json = """
      {
          "messages": [
              {"role": "coach", "content": "Hello!", "message_type": "text"},
              {"role": "coach", "content": "How are you?", "message_type": "text"}
          ],
          "split_count": 2,
          "typing_delay_ms": 800
      }
      """.data(using: .utf8)!

    let decoder = JSONDecoder()
    decoder.keyDecodingStrategy = .convertFromSnakeCase
    let response = try decoder.decode(ChatResponse.self, from: json)

    XCTAssertEqual(response.messages?.count, 2)
    XCTAssertEqual(response.splitCount, 2)
    XCTAssertEqual(response.typingDelayMs, 800)
  }

  func testChatHistoryResponseDecoding() throws {
    let json = """
      {
          "messages": [
              {
                  "message_id": "MSG-001",
                  "role": "user",
                  "content": "Hello!",
                  "message_type": "text",
                  "created_at": "2026-02-18T10:00:00Z"
              }
          ],
          "has_more": false,
          "limit": 50
      }
      """.data(using: .utf8)!

    let decoder = JSONDecoder()
    decoder.keyDecodingStrategy = .convertFromSnakeCase
    let response = try decoder.decode(ChatHistoryResponse.self, from: json)

    XCTAssertEqual(response.messages?.count, 1)
    XCTAssertEqual(response.messages?.first?.role, "user")
    XCTAssertEqual(response.hasMore, false)
  }

  func testChatHistoryMessageIdentifiable() {
    let msg = ChatHistoryMessage(
      messageId: "MSG-001",
      role: "user",
      content: "Test",
      messageType: "text",
      exposureId: nil,
      institutionShort: nil,
      createdAt: nil
    )
    XCTAssertEqual(msg.id, "MSG-001")
  }

  // MARK: - Mock Chat History

  func testMockChatHistoryMessages() {
    let history = MockDataProvider.chatHistory
    XCTAssertEqual(history.count, 6)

    // First message is from coach
    XCTAssertEqual(history.first?.role, "coach")
    // Last message is from coach (morning greeting)
    XCTAssertEqual(history.last?.role, "coach")

    // Contains user messages
    let userMessages = history.filter { $0.role == "user" }
    XCTAssertEqual(userMessages.count, 2)
  }

  // MARK: - Continuity Signal (§15.1)

  func testBuildContinuitySignalUsesLatestUserMessage() {
    let messages = [
      ChatHistoryMessage(
        messageId: "A1", role: "coach", content: "How was your week?", messageType: "text",
        exposureId: nil, institutionShort: nil, createdAt: nil
      ),
      ChatHistoryMessage(
        messageId: "A2", role: "user", content: "I keep skipping breakfast on weekdays.",
        messageType: "text", exposureId: nil, institutionShort: nil, createdAt: nil
      ),
      ChatHistoryMessage(
        messageId: "A3", role: "coach", content: "Thanks for sharing.", messageType: "text",
        exposureId: nil, institutionShort: nil, createdAt: nil
      )
    ]

    let signal = ChatViewModel.buildContinuitySignal(from: messages)
    XCTAssertEqual(signal, "Last time you mentioned \"I keep skipping breakfast on weekdays.\"")
  }

  func testBuildContinuitySignalExcludesCurrentUserMessage() {
    let messages = [
      ChatHistoryMessage(
        messageId: "B1", role: "user", content: "Protein at lunch helps me.", messageType: "text",
        exposureId: nil, institutionShort: nil, createdAt: nil
      ),
      ChatHistoryMessage(
        messageId: "B2", role: "user", content: "Today I had salad.", messageType: "text",
        exposureId: nil, institutionShort: nil, createdAt: nil
      )
    ]

    let signal = ChatViewModel.buildContinuitySignal(
      from: messages,
      excludingMostRecentUserMessage: true
    )
    XCTAssertEqual(signal, "Last time you mentioned \"Protein at lunch helps me.\"")
  }

  func testBuildContinuitySignalReturnsNilWithoutUserMessage() {
    let messages = [
      ChatHistoryMessage(
        messageId: "C1", role: "coach", content: "How can I help?", messageType: "text",
        exposureId: nil, institutionShort: nil, createdAt: nil
      )
    ]

    XCTAssertNil(ChatViewModel.buildContinuitySignal(from: messages))
  }
}
