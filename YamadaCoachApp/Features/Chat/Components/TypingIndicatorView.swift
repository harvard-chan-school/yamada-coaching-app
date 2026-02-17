import SwiftUI

/// 3-dot typing indicator displayed while the coach is composing a response.
///
/// Per SSOT §4.3: shown between split messages with 0.8s delay.
/// Respects Reduced Motion — falls back to static dots.
struct TypingIndicatorView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var activeDot = 0

    private let dotCount = 3
    private let timer = Timer.publish(every: 0.4, on: .main, in: .common).autoconnect()

    var body: some View {
        HStack {
            HStack(spacing: 4) {
                ForEach(0..<dotCount, id: \.self) { index in
                    Circle()
                        .fill(Color.secondary)
                        .frame(width: 8, height: 8)
                        .scaleEffect(reduceMotion ? 1.0 : (activeDot == index ? 1.3 : 0.8))
                        .opacity(reduceMotion ? 0.6 : (activeDot == index ? 1.0 : 0.4))
                        .animation(
                            reduceMotion ? nil : .easeInOut(duration: 0.3),
                            value: activeDot
                        )
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(Color(.systemGray5))
            .clipShape(RoundedRectangle(cornerRadius: 16))

            Spacer(minLength: 60)
        }
        .onReceive(timer) { _ in
            activeDot = (activeDot + 1) % dotCount
        }
        .accessibilityLabel("Coach is typing")
    }
}
