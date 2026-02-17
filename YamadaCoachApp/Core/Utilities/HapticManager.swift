import UIKit

/// Centralized haptic feedback manager supporting Celebration 3-Tier.
@MainActor
enum HapticManager {

    /// Subtle Nod — checkbox bounce, daily completions.
    static func subtleNod() {
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()
    }

    /// Warm — habit completion, short streaks.
    static func warm() {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
    }

    /// Grand — milestone achievement, 3-pulse Core Haptics pattern.
    static func grand() {
        let generator = UIImpactFeedbackGenerator(style: .heavy)
        generator.impactOccurred()

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            let medium = UIImpactFeedbackGenerator(style: .medium)
            medium.impactOccurred()
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.30) {
            let heavy = UIImpactFeedbackGenerator(style: .heavy)
            heavy.impactOccurred()
        }
    }

    /// Evidence hint tap — light feedback.
    static func evidenceTap() {
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()
    }
}
