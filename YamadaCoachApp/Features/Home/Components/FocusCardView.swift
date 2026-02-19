import SwiftUI

/// Dynamic single-card for Today's Focus — card_type determines content.
///
/// Types: coach_feedback, habit, celebration, recovery, disclosure,
/// outcome_setup, narrative, suggestion
struct FocusCardView: View {
    let card: FocusCard
    var onAction: ((CardAction) -> Void)?

    @State private var showWhyThis = false

    /// Whether this card has evidence/rationale to explain.
    private var hasEvidence: Bool {
        card.content?["evidence_institution"]?.stringValue != nil
            || card.content?["evidence_claim"]?.stringValue != nil
            || card.content?["rationale"]?.stringValue != nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Card type indicator
            HStack {
                Image(systemName: iconName)
                    .foregroundStyle(iconColor)
                Text(cardTitle)
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)

                Spacer()

                // "Why this?" button — Evidence Layer 2 entry point (T122)
                if hasEvidence {
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            showWhyThis.toggle()
                        }
                    } label: {
                        HStack(spacing: 3) {
                            Image(systemName: "questionmark.circle")
                                .font(.caption2)
                            Text("Why this?")
                                .font(.caption2)
                        }
                        .foregroundStyle(.secondary)
                    }
                    .frame(minHeight: YamadaTheme.minTouchTarget)
                }
            }

            // Content (from dynamic content dict)
            if let text = card.content?["text"]?.stringValue {
                Text(text)
                    .font(.body)
            } else if let title = card.content?["title"]?.stringValue {
                // Onboarding/other cards use title + description
                Text(title)
                    .font(.body)
                if let desc = card.content?["description"]?.stringValue {
                    Text(desc)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            // "Why this?" expanded evidence (T122: Evidence Layer 2)
            if showWhyThis {
                WhyThisExplanationView(content: card.content)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }

            // Recovery card: compassionate reinforcement (§4.4 + §7.4)
            if card.cardType == "recovery" {
                RecoveryReinforcementView(
                    consistencyRate: card.content?["consistency_rate"]?.stringValue,
                    graceDeadline: card.content?["grace_deadline"]?.stringValue
                )
            }

            // Outcome Setup card: guide user to set their outcome (§4.4 P0)
            if card.cardType == "outcome_setup" {
                OutcomeSetupContent(card: card)
            }

            // AI Disclosure card: transparency about AI usage (§3.2 Step4)
            if card.cardType == "disclosure" {
                AIDisclosureContent(card: card)
            }

            // Actions
            if let actions = card.actions {
                HStack(spacing: 12) {
                    ForEach(actions) { action in
                        Button(action.label) {
                            onAction?(action)
                        }
                        .buttonStyle(.bordered)
                        .tint(action.style == "primary" ? .accentColor : .secondary)
                    }
                }
            }

            // Recovery fallback CTA: lowered barrier action (§7.4)
            if card.cardType == "recovery" && (card.actions?.isEmpty ?? true) {
                Button {
                    let fallbackAction = CardAction(
                        label: "Log one thing",
                        eventType: "recovery_micro_task",
                        style: "primary"
                    )
                    onAction?(fallbackAction)
                } label: {
                    Label("Just log one thing — that's enough", systemImage: "plus.circle")
                        .font(.subheadline)
                }
                .buttonStyle(.bordered)
                .tint(.pink)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        .accessibilityElement(children: .combine)
    }

    private var cardTitle: String {
        switch card.cardType {
        case "coach_feedback": "Coach Feedback"
        case "habit": "Today's Habit"
        case "celebration": "Celebration"
        case "recovery": "Welcome Back"
        case "suggestion": "Suggestion"
        case "narrative": "Your Story"
        case "outcome_setup": "Set Your Goal"
        case "disclosure": "About Your AI Coach"
        case "onboarding": "Getting Started"
        default: "Focus"
        }
    }

    private var iconName: String {
        switch card.cardType {
        case "coach_feedback": "bubble.left.fill"
        case "habit": "checklist"
        case "celebration": "party.popper.fill"
        case "recovery": "heart.fill"
        case "suggestion": "lightbulb.fill"
        case "narrative": "book.fill"
        case "outcome_setup": "target"
        case "disclosure": "info.circle.fill"
        case "onboarding": "figure.walk"
        default: "star.fill"
        }
    }

    private var iconColor: Color {
        switch card.cardType {
        case "celebration": .orange
        case "recovery": .pink
        case "suggestion": .yellow
        case "outcome_setup": .green
        case "disclosure": .blue
        case "onboarding": .teal
        default: .accentColor
        }
    }
}

// MARK: - Outcome Setup Content (§4.4 P0)

/// Guides the user to set their health outcome/goal when planState.outcome is not configured.
private struct OutcomeSetupContent: View {
    let card: FocusCard

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let subtitle = card.content?["subtitle"]?.stringValue {
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                Text("Setting a clear goal helps your coach personalize advice for you.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            // Example outcomes
            if let examples = card.content?["examples"]?.stringValue {
                Text(examples)
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
        }
    }
}

// MARK: - AI Disclosure Content (§3.2 Step4)

/// Transparently explains AI usage per EU AI Act and SSOT §3.2.
private struct AIDisclosureContent: View {
    let card: FocusCard

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let detail = card.content?["detail"]?.stringValue {
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                Text("Your coach uses AI to analyze meals and provide personalized guidance. Your data stays private and you're always in control.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 4) {
                Image(systemName: "lock.shield.fill")
                    .font(.caption2)
                    .foregroundStyle(.green)
                Text("Your data is never sold or shared with advertisers")
                    .font(.caption)
                    .accessibleTertiaryForeground()
            }
        }
    }
}

// MARK: - Recovery Reinforcement (§7.4)

/// Compassionate reinforcement for setback recovery.
///
/// Per SSOT §7.4: No guilt, no judgment. Emphasize past consistency
/// and provide narrative identity framing ("A new chapter starts whenever you're ready").
///
/// 3 Recovery Card templates per spec:
/// 1. "Missing a day doesn't erase your progress. Your body remembers every good meal."
/// 2. "You've been consistent X% of the time. That's impressive."
/// 3. "A new chapter starts whenever you're ready."
private struct RecoveryReinforcementView: View {
    let consistencyRate: String?
    let graceDeadline: String?

    private static let templates = [
        "Missing a day doesn't erase your progress. Your body remembers every good meal.",
        "A new chapter starts whenever you're ready.",
        "Every return is a sign of strength, not failure.",
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Grace Period countdown (§7.4)
            if let deadline = graceDeadline, let remaining = graceTimeRemaining(deadline) {
                HStack(spacing: 6) {
                    Image(systemName: "shield.fill")
                        .font(.caption)
                        .foregroundStyle(.blue)
                    Text("Grace period active — \(remaining) remaining")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.blue)
                }
                .padding(8)
                .background(Color.blue.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }

            // Consistency rate
            if let rate = consistencyRate {
                Text("You've been consistent \(rate) of the time. That's impressive.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            // Rotating template message
            Text(Self.templates[templateIndex])
                .font(.caption)
                .accessibleTertiaryForeground()
                .italic()
        }
    }

    /// Rotate through templates based on the day of year.
    private var templateIndex: Int {
        Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 0
    }

    /// Parse grace deadline and compute remaining time string.
    private func graceTimeRemaining(_ deadline: String) -> String? {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        guard let deadlineDate = formatter.date(from: deadline) ?? ISO8601DateFormatter().date(from: deadline) else {
            return nil
        }
        let remaining = deadlineDate.timeIntervalSince(Date())
        guard remaining > 0 else { return nil }

        let hours = Int(remaining) / 3600
        let minutes = (Int(remaining) % 3600) / 60
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        }
        return "\(minutes)m"
    }
}

// MARK: - "Why this?" Explanation View (T122)

/// Inline evidence explanation that expands from the "Why this?" button.
///
/// Per SSOT §10D: Evidence Layer 2 — institution, claim, evidence strength.
/// Reads from focus card content fields: evidence_institution, evidence_claim,
/// evidence_level, rationale.
private struct WhyThisExplanationView: View {
    let content: [String: AnyCodable]?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Divider()

            // Rationale (plain language)
            if let rationale = content?["rationale"]?.stringValue {
                HStack(alignment: .top, spacing: 6) {
                    Image(systemName: "lightbulb.fill")
                        .font(.caption)
                        .foregroundStyle(.yellow)
                    Text(rationale)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            // Institution + claim
            if let institution = content?["evidence_institution"]?.stringValue {
                HStack(spacing: 6) {
                    Image(systemName: "building.columns.fill")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Text(institution)
                        .font(.caption.weight(.medium))
                }
            }

            if let claim = content?["evidence_claim"]?.stringValue {
                Text(claim)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            // Evidence strength dots
            if let level = content?["evidence_level"]?.stringValue {
                EvidenceStrengthIndicator(level: level)
            }
        }
        .padding(.top, 4)
    }
}
