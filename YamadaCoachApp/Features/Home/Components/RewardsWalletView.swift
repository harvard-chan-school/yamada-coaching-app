import SwiftUI

/// Compact rewards display — coins, XP, and recent badges.
///
/// Per SSOT §5.4: Gamification elements that reinforce progress
/// without dark patterns (no guilt, no pressure).
struct RewardsWalletView: View {
    let wallet: RewardWallet

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Coins + XP row
            HStack(spacing: 16) {
                // Coins
                if let coins = wallet.coinsBalance, coins > 0 {
                    HStack(spacing: 4) {
                        Image(systemName: "star.fill")
                            .foregroundStyle(.orange)
                        Text("\(coins)")
                            .font(.headline)
                        Text("coins")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                // XP
                if let xp = wallet.xpBalance, xp > 0 {
                    HStack(spacing: 4) {
                        Image(systemName: "flame.fill")
                            .foregroundStyle(.orange)
                        Text("\(xp)")
                            .font(.headline)
                        Text("XP")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()
            }

            // Badges
            if let badges = wallet.badgesUnlocked, !badges.isEmpty {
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
        .accessibilityLabel("Badge: \(badge.name ?? badge.badgeId)")
    }
}
