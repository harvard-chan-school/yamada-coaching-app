import SnapshotTesting
import SwiftUI
import XCTest

@testable import YamadaCoachApp

@MainActor
final class ChatViewSnapshotTests: XCTestCase {

    func testChatMessageBubbles() {
        let messages = MockDataProvider.chatHistory
        let view = ChatSnapshotWrapper(messages: messages)
            .frame(width: 393, height: 852)

        assertSnapshot(of: makeHostingController(view), as: .image)
    }

    // MARK: - Helpers

    private func makeHostingController<V: View>(_ view: V) -> UIHostingController<V> {
        let controller = UIHostingController(rootView: view)
        controller.view.frame = CGRect(x: 0, y: 0, width: 393, height: 852)
        controller.view.layoutIfNeeded()
        return controller
    }
}

/// Test-only wrapper that renders chat messages without async loading.
private struct ChatSnapshotWrapper: View {
    let messages: [ChatHistoryMessage]

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView {
                    LazyVStack(spacing: 8) {
                        ForEach(messages) { message in
                            ChatBubbleSnapshot(message: message)
                        }
                    }
                    .padding()
                }

                Divider()

                HStack(spacing: 12) {
                    TextField("Message your coach...", text: .constant(""))
                        .textFieldStyle(.roundedBorder)

                    Image(systemName: "arrow.up.circle.fill")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                }
                .padding()
            }
            .navigationTitle("Coach")
        }
    }
}

private struct ChatBubbleSnapshot: View {
    let message: ChatHistoryMessage
    private var isUser: Bool { message.role == "user" }

    var body: some View {
        HStack {
            if isUser { Spacer(minLength: 60) }
            Text(message.content)
                .padding(12)
                .background(isUser ? Color.accentColor : Color(.systemGray5))
                .foregroundStyle(isUser ? .white : .primary)
                .clipShape(RoundedRectangle(cornerRadius: 16))
            if !isUser { Spacer(minLength: 60) }
        }
    }
}
