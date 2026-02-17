import SwiftUI

/// Compact rewards display — points, streak, and recent badges.
///
/// Per SSOT §5.4: Gamification elements that reinforce progress
/// without dark patterns (no guilt, no pressure).
struct RewardsWalletView: View {
    let wallet: RewardWallet

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Points + Streak row
            HStack(spacing: 16) {
                // Points
                if let points = wallet.points {
                    HStack(spacing: 4) {
                        Image(systemName: "star.fill")
                            .foregroundStyle(.orange)
                        Text("\(points)")
                            .font(.headline)
                        Text("pts")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                // Streak
                if let streak = wallet.streaks, let current = streak.current, current > 0 {
                    HStack(spacing: 4) {
                        Image(systemName: "flame.fill")
                            .foregroundStyle(.orange)
                        Text("\(current)")
                            .font(.headline)
                        Text(streak.unit ?? "days")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()
            }

            // Badges
            if let badges = wallet.badges, !badges.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(badges) { badge in
                            BadgeChip(badge: badge)
                        }
                    }
                }
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
        .accessibilityElement(children: .contain)
    }
}

// MARK: - Badge Chip

private struct BadgeChip: View {
    let badge: Badge

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "medal.fill")
                .font(.caption2)
                .foregroundStyle(.yellow)
            Text(badge.name ?? badge.badgeId)
                .font(.caption2)
                .lineLimit(1)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(.yellow.opacity(0.1), in: Capsule())
    }
}
