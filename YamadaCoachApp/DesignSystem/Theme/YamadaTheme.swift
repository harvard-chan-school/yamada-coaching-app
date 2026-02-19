import SwiftUI

/// Design system constants — colors, typography, spacing.
///
/// All values follow iOS Dynamic Colors and support Dark Mode.
/// Touch targets: minimum 44x44pt (WCAG 2.2 + Apple HIG).
enum YamadaTheme {

    // MARK: - Spacing

    enum Spacing {
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 16
        static let lg: CGFloat = 24
        static let xl: CGFloat = 32
        static let cardPadding: CGFloat = 16
        static let screenPadding: CGFloat = 20
    }

    // MARK: - Corner Radius

    enum CornerRadius {
        static let small: CGFloat = 8
        static let medium: CGFloat = 12
        static let large: CGFloat = 16
        static let card: CGFloat = 16
    }

    // MARK: - Colors (Semantic — Dark Mode compatible)

    enum Colors {
        // Text
        static let textPrimary = Color(.label)
        static let textSecondary = Color(.secondaryLabel)
        static let textTertiary = Color(.tertiaryLabel)

        // Backgrounds
        static let backgroundPrimary = Color(.systemBackground)
        static let backgroundSecondary = Color(.secondarySystemBackground)
        static let backgroundGrouped = Color(.systemGroupedBackground)
        static let backgroundCard = Color(.secondarySystemGroupedBackground)

        // Interactive
        static let userBubble = Color.accentColor
        static let coachBubble = Color(.systemGray5)
        static let userBubbleText = Color.white
        static let coachBubbleText = Color(.label)

        // Overlay
        static let overlayDim = Color(.label).opacity(0.3)

        /// Coach bubble with increased contrast support.
        /// In Dark Mode + Increased Contrast, systemGray5 (#2C2C2E) shifts to systemGray4 (#3A3A3C)
        /// for better visual separation from the background.
        static func coachBubbleAdaptive(contrast: ColorSchemeContrast, colorScheme: ColorScheme) -> Color {
            if contrast == .increased && colorScheme == .dark {
                return Color(.systemGray4)
            }
            return coachBubble
        }
    }

    // MARK: - Minimum Touch Target

    static let minTouchTarget: CGFloat = 44

    // MARK: - Animation

    enum Animation {
        static let quick: SwiftUI.Animation = .easeInOut(duration: 0.2)
        static let standard: SwiftUI.Animation = .easeInOut(duration: 0.3)
        static let celebration: SwiftUI.Animation = .spring(response: 0.5, dampingFraction: 0.6)
    }

    // MARK: - Message Constraints

    enum Message {
        static let maxCharacters = 150
        static let typingDelayMs = 800
    }

    // MARK: - Dynamic Type Scaling (T146: §10A.3)

    /// Returns true when the user's preferred content size is xxxLarge or larger.
    static func isExtraLargeType(_ sizeCategory: ContentSizeCategory) -> Bool {
        switch sizeCategory {
        case .extraExtraExtraLarge,
             .accessibilityMedium,
             .accessibilityLarge,
             .accessibilityExtraLarge,
             .accessibilityExtraExtraLarge,
             .accessibilityExtraExtraExtraLarge:
            return true
        default:
            return false
        }
    }
}

// MARK: - High Contrast Text (T158/T159: §10A.5)

/// View modifier that upgrades `.tertiary` foreground to `.secondary` when Increased Contrast is on.
/// Per §10A.5: ensure all text meets 7:1 contrast ratio in high contrast mode.
struct HighContrastText: ViewModifier {
    @Environment(\.colorSchemeContrast) private var contrast

    func body(content: Content) -> some View {
        content
            .foregroundStyle(contrast == .increased ? .secondary : .tertiary)
    }
}

extension View {
    /// Apply tertiary foreground that upgrades to secondary when Increased Contrast is enabled.
    func accessibleTertiaryForeground() -> some View {
        modifier(HighContrastText())
    }
}

// MARK: - Dynamic Type Text Reduction (T146)

/// View modifier that truncates text for xxxLarge+ Dynamic Type sizes.
/// Per §10A.3: reduce text by ~50% at largest sizes to prevent overflow.
struct DynamicTypeAdaptive: ViewModifier {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let fullText: String
    let reducedText: String

    func body(content: Content) -> some View {
        if dynamicTypeSize >= .xxxLarge {
            Text(reducedText)
        } else {
            content
        }
    }
}
