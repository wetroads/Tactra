import SwiftUI

/// Small inline banner shown when a feature is locked behind a higher tier.
/// Usage: UpgradePromptView(requiredTier: .pro, message: "Archive is a Pro feature")
struct UpgradePromptView: View {
    let requiredTier: SubscriptionTier
    let message: String
    @State private var showingUpgrade = false

    private var tierColor: Color {
        switch requiredTier {
        case .lite:         return .scriptBlue
        case .standard:     return .dashboardGold
        case .pro:          return .purple
        case .allPlatforms: return .recipientGreen
        default:            return .gray
        }
    }

    var body: some View {
        Button { showingUpgrade = true } label: {
            HStack(spacing: 12) {
                Image(systemName: "lock.fill")
                    .font(.title3)
                    .foregroundColor(tierColor)
                VStack(alignment: .leading, spacing: 2) {
                    Text(message)
                        .font(.avenirSubheadline)
                        .foregroundColor(.primary)
                    Text("Upgrade to \(requiredTier.displayName) to unlock")
                        .font(.avenirCaption)
                        .foregroundColor(tierColor)
                }
                Spacer()
                Text("Upgrade")
                    .font(.avenirCaption).bold()
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(tierColor.opacity(0.15)))
                    .foregroundColor(tierColor)
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(tierColor.opacity(0.3), lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $showingUpgrade) {
            UpgradeView()
        }
    }
}

/// Modifier that wraps a view in a locked state with an upgrade prompt overlay.
struct LockedFeatureModifier: ViewModifier {
    let isLocked: Bool
    let requiredTier: SubscriptionTier
    let message: String

    func body(content: Content) -> some View {
        if isLocked {
            ZStack {
                content
                    .blur(radius: 3)
                    .allowsHitTesting(false)
                VStack {
                    UpgradePromptView(requiredTier: requiredTier, message: message)
                        .padding(16)
                }
                .background(.ultraThinMaterial)
            }
            .clipShape(RoundedRectangle(cornerRadius: 16))
        } else {
            content
        }
    }
}

extension View {
    func lockedBehind(tier: SubscriptionTier, isLocked: Bool, message: String) -> some View {
        modifier(LockedFeatureModifier(isLocked: isLocked, requiredTier: tier, message: message))
    }
}
