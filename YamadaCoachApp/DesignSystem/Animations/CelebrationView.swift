import SwiftUI

/// Celebration overlay — 3-tier per v3.0 SSOT.
///
/// Tier 1: Subtle Nod — checkbox bounce (no overlay needed, handled by HabitRow)
/// Tier 2: Warm — card with animation + success haptic
/// Tier 3: Grand — full-screen confetti + 3-pulse haptic (respects Reduced Motion)
struct CelebrationView: View {
    let tier: CelebrationTier
    let message: String
    let onDismiss: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isVisible = true
    @State private var confettiActive = false

    var body: some View {
        if isVisible {
            ZStack {
                // Background
                YamadaTheme.Colors.overlayDim.opacity(tier == .grand ? 1.0 : 0.0)
                    .ignoresSafeArea()
                    .onTapGesture { dismiss() }

                // Confetti layer (Grand only) — gradient fade for Reduced Motion (§10A)
                if tier == .grand {
                    if reduceMotion {
                        GradientFadeLayer(active: confettiActive)
                            .ignoresSafeArea()
                            .allowsHitTesting(false)
                    } else {
                        ConfettiLayer(active: confettiActive)
                            .ignoresSafeArea()
                            .allowsHitTesting(false)
                    }
                }

                // Message card
                VStack(spacing: 16) {
                    if tier == .grand {
                        Image(systemName: "party.popper.fill")
                            .font(.largeTitle)
                            .imageScale(.large)
                            .foregroundStyle(.orange)
                            .scaleEffect(confettiActive ? 1.0 : 0.3)
                            .animation(YamadaTheme.Animation.celebration, value: confettiActive)
                    }

                    Text(message)
                        .font(tier == .grand ? .title.bold() : .headline)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)

                    Button("Continue") { dismiss() }
                        .buttonStyle(.bordered)
                        .tint(tier == .grand ? .orange : .accentColor)
                }
                .padding(YamadaTheme.Spacing.lg)
                .background(
                    tier == .grand
                        ? AnyShapeStyle(.ultraThinMaterial)
                        : AnyShapeStyle(.regularMaterial)
                )
                .clipShape(RoundedRectangle(cornerRadius: YamadaTheme.CornerRadius.large))
                .padding()
                .scaleEffect(confettiActive ? 1.0 : 0.8)
                .opacity(confettiActive ? 1.0 : 0.0)
                .animation(YamadaTheme.Animation.standard, value: confettiActive)
            }
            .task {
                if tier == .grand {
                    HapticManager.grand()
                } else {
                    HapticManager.warm()
                }
                confettiActive = true

                // Auto-dismiss: warm after 4s, grand after 3s (§4.4 SSOT)
                switch tier {
                case .grand:
                    try? await Task.sleep(for: .seconds(3))
                    dismiss()
                case .warm:
                    try? await Task.sleep(for: .seconds(4))
                    dismiss()
                case .subtleNod:
                    break // Handled inline, no overlay
                }
            }
            .accessibilityLabel("Celebration: \(message)")
            .accessibilityAddTraits(.isModal)
        }
    }

    private func dismiss() {
        withAnimation(YamadaTheme.Animation.standard) {
            isVisible = false
        }
        onDismiss()
    }
}

// MARK: - Gradient Fade (Reduced Motion, §10A)

/// Non-motion alternative for celebrations when Reduced Motion is enabled.
/// Shows a soft gradient pulse instead of confetti particles.
private struct GradientFadeLayer: View {
    let active: Bool
    @State private var opacity: Double = 0

    var body: some View {
        LinearGradient(
            colors: [.orange.opacity(0.3), .yellow.opacity(0.2), .clear],
            startPoint: .top,
            endPoint: .bottom
        )
        .opacity(opacity)
        .onChange(of: active) {
            guard active else { return }
            withAnimation(.easeInOut(duration: 1.0)) {
                opacity = 1.0
            }
            withAnimation(.easeInOut(duration: 1.0).delay(1.5)) {
                opacity = 0
            }
        }
    }
}

// MARK: - Confetti Particle Layer

private struct ConfettiLayer: View {
    let active: Bool

    static let particleCount = 40
    static let colors: [Color] = [.orange, .yellow, .green, .blue, .pink, .purple, .mint]
    static let symbols = ["circle.fill", "star.fill", "heart.fill", "diamond.fill"]

    var body: some View {
        GeometryReader { geo in
            ZStack {
                ForEach(0..<Self.particleCount, id: \.self) { index in
                    ConfettiParticle(
                        index: index,
                        screenWidth: geo.size.width,
                        screenHeight: geo.size.height,
                        active: active
                    )
                }
            }
        }
    }
}

private struct ConfettiParticle: View {
    let index: Int
    let screenWidth: CGFloat
    let screenHeight: CGFloat
    let active: Bool

    @State private var xPosition: CGFloat = 0
    @State private var yPosition: CGFloat = -20
    @State private var rotation: Double = 0
    @State private var opacity: Double = 1.0

    private var color: Color {
        ConfettiLayer.colors[index % ConfettiLayer.colors.count]
    }

    private var symbol: String {
        ConfettiLayer.symbols[index % ConfettiLayer.symbols.count]
    }

    private var size: CGFloat {
        CGFloat.random(in: 6...12)
    }

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size))
            .foregroundStyle(color)
            .position(x: xPosition, y: yPosition)
            .rotationEffect(.degrees(rotation))
            .opacity(opacity)
            .onChange(of: active) {
                guard active else { return }
                startAnimation()
            }
    }

    private func startAnimation() {
        let startX = CGFloat.random(in: 0...screenWidth)
        let endX = startX + CGFloat.random(in: -80...80)
        let duration = Double.random(in: 1.5...3.0)
        let delay = Double.random(in: 0...0.8)

        xPosition = startX
        yPosition = -20

        withAnimation(.easeIn(duration: duration).delay(delay)) {
            xPosition = endX
            yPosition = screenHeight + 20
            rotation = Double.random(in: 360...1080)
        }

        withAnimation(.easeIn(duration: 0.5).delay(delay + duration - 0.5)) {
            opacity = 0
        }
    }
}

// MARK: - Celebration Tier

enum CelebrationTier: String, Sendable {
    case subtleNod
    case warm
    case grand
}
