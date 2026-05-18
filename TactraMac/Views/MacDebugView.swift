// TactraMac/Views/MacDebugView.swift — 30 Mar 2026 mac a4
import SwiftUI

#if DEBUG
struct MacDebugView: View {
    @EnvironmentObject private var subscriptionManager: SubscriptionManager

    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "wrench.and.screwdriver.fill")
                .font(.system(size: 48))
                .foregroundColor(.orange)

            Text("Debug Controls")
                .font(.avenirLargeTitle).bold()

            Text("Current Tier: \(subscriptionManager.currentTier.displayName)")
                .font(.avenirHeadline)
                .foregroundColor(.secondary)

            Button {
                subscriptionManager.currentTier = subscriptionManager.currentTier >= .allPlatforms ? .free : .allPlatforms
            } label: {
                Label(
                    subscriptionManager.currentTier >= .allPlatforms ? "Switch to Free" : "Switch to All Platforms",
                    systemImage: subscriptionManager.currentTier >= .allPlatforms ? "xmark.circle.fill" : "checkmark.seal.fill"
                )
                .font(.avenirHeadline)
                .foregroundColor(.white)
                .frame(maxWidth: 280)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(subscriptionManager.currentTier >= .allPlatforms ? Color.gray : Color.recipientGreen)
                )
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .navigationTitle("Debug")
        .onAppear {
            let avenirFonts = NSFontManager.shared.availableFonts.filter { $0.lowercased().contains("avenir") }
            print("🔤 Available Avenir fonts on macOS:")
            avenirFonts.forEach { print("   \($0)") }
        }
    }
}
#endif
