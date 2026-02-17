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
}
