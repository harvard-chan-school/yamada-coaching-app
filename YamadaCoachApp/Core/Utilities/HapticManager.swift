import CoreHaptics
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

    /// Grand — milestone achievement, 3-pulse crescendo via Core Haptics (§6.3).
    ///
    /// Pattern: light → medium → heavy with increasing intensity.
    /// Falls back to UIImpactFeedbackGenerator if CHHapticEngine is unavailable.
    static func grand() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else {
            grandFallback()
            return
        }

        do {
            let engine = try CHHapticEngine()
            try engine.start()

            let events: [CHHapticEvent] = [
                // Pulse 1: light
                CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.4),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.3),
                    ],
                    relativeTime: 0
                ),
                // Pulse 2: medium
                CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.7),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.5),
                    ],
                    relativeTime: 0.15
                ),
                // Pulse 3: heavy (crescendo peak)
                CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.8),
                    ],
                    relativeTime: 0.30
                ),
            ]

            let pattern = try CHHapticPattern(events: events, parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)

            // Auto-stop engine after pattern completes
            engine.notifyWhenPlayersFinished { _ in .stopEngine }
        } catch {
            grandFallback()
        }
    }

    /// Fallback for devices without Core Haptics support.
    private static func grandFallback() {
        Task { @MainActor in
            let light = UIImpactFeedbackGenerator(style: .light)
            light.impactOccurred()

            try? await Task.sleep(for: .milliseconds(150))
            let medium = UIImpactFeedbackGenerator(style: .medium)
            medium.impactOccurred()

            try? await Task.sleep(for: .milliseconds(150))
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
