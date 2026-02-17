import SwiftUI

/// Horizontally scrollable quick reply chips shown after coach messages.
///
/// Per SSOT §4.4: tapping a chip auto-sends that reply as a user message.
struct QuickRepliesView: View {
    let replies: [QuickReply]
    let onTap: (QuickReply) -> Void

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(replies) { reply in
                    Button {
                        onTap(reply)
                    } label: {
                        Text(reply.label)
                            .font(.subheadline)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(Color.accentColor.opacity(0.1))
                            .foregroundStyle(Color.accentColor)
                            .clipShape(Capsule())
                    }
                    .frame(minHeight: YamadaTheme.minTouchTarget)
                }
            }
            .padding(.horizontal)
        }
    }
}
