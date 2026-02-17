import SwiftUI

/// Skeleton loading placeholder — respects Reduced Motion.
struct SkeletonView: View {
    var width: CGFloat? = nil
    var height: CGFloat = 16

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isAnimating = false

    var body: some View {
        RoundedRectangle(cornerRadius: 4)
            .fill(Color(.systemGray5))
            .frame(width: width, height: height)
            .opacity(reduceMotion ? 1.0 : (isAnimating ? 0.4 : 1.0))
            .animation(
                reduceMotion ? nil : .easeInOut(duration: 1.0).repeatForever(autoreverses: true),
                value: isAnimating
            )
            .onAppear { isAnimating = true }
            .accessibilityLabel("Loading")
    }
}

/// Skeleton card placeholder for home screen loading state.
struct SkeletonCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SkeletonView(width: 120, height: 12)
            SkeletonView(height: 16)
            SkeletonView(width: 200, height: 16)
            HStack {
                SkeletonView(width: 80, height: 32)
                SkeletonView(width: 80, height: 32)
            }
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
    }
}
