import Foundation

/// Client-side content safety filter (T143/T144: §1.5, §13.2, §C).
///
/// Validates AI-generated text against a blocklist of dark patterns,
/// guilt-inducing language, and food moralizing phrases.
/// This is a defense-in-depth layer — the backend LLM prompt also enforces these rules.
enum ContentGuard {

    // MARK: - Dark Pattern Blocklist (§1.5)

    /// Phrases that constitute dark patterns (confirmshaming, streak guilt, food moralizing).
    private static let darkPatternPhrases: [String] = [
        "you'll lose your streak",
        "don't break your streak",
        "streak will reset",
        "you're falling behind",
        "everyone else is",
        "are you sure you want to quit",
        "you'll regret",
        "don't give up now",
        "you're letting yourself down",
    ]

    // MARK: - Guilt-Free Blocklist (§13.2)

    /// Words/phrases that induce guilt about food or behavior.
    private static let guiltPhrases: [String] = [
        "you failed",
        "you shouldn't have",
        "that was bad",
        "bad choice",
        "cheat meal",
        "cheat day",
        "guilty pleasure",
        "sinful",
        "naughty",
        "junk food",
        "you need to make up for",
        "you blew it",
        "you ruined",
        "off track",
        "fell off the wagon",
        "no excuses",
        "no pain no gain",
        "lazy",
        "lack of willpower",
        "discipline yourself",
    ]

    // MARK: - Public API

    /// Returns true if the text passes all content safety checks.
    static func isClean(_ text: String) -> Bool {
        let lowered = text.lowercased()
        let hasDarkPattern = darkPatternPhrases.contains { lowered.contains($0) }
        let hasGuilt = guiltPhrases.contains { lowered.contains($0) }
        return !hasDarkPattern && !hasGuilt
    }

    /// Sanitizes text by replacing flagged phrases with compassionate alternatives.
    /// Returns the original text if clean, or a softened version if issues found.
    static func sanitize(_ text: String) -> String {
        var result = text
        let lowered = text.lowercased()

        // Check for dark patterns
        for phrase in darkPatternPhrases {
            if lowered.contains(phrase) {
                // Replace the entire message with a safe fallback
                return "Keep going at your own pace — every step counts."
            }
        }

        // Check for guilt phrases — replace specific words
        for phrase in guiltPhrases {
            if let range = result.range(of: phrase, options: .caseInsensitive) {
                result.replaceSubrange(range, with: compassionateReplacement(for: phrase))
            }
        }

        return result
    }

    // MARK: - Private

    private static func compassionateReplacement(for phrase: String) -> String {
        switch phrase {
        case "cheat meal", "cheat day": "flexible meal"
        case "guilty pleasure": "treat"
        case "junk food": "less nutritious food"
        case "off track": "taking a pause"
        case "fell off the wagon": "taking a break"
        case "lazy": "resting"
        case "lack of willpower": "a tough moment"
        default: "a normal part of the journey"
        }
    }
}
