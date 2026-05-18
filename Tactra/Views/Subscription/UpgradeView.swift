// Tactra/Views/Subscription/UpgradeView.swift — 24 Mar 2026 a3
import SwiftUI
import StoreKit

struct UpgradeView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var subscriptionManager: SubscriptionManager

    @State private var selectedBilling: BillingPeriod = .yearly

    enum BillingPeriod { case monthly, yearly }

    private func tierCards() -> some View {
        VStack(spacing: 12) {
            ForEach(tiers, id: \.tier) { item in
                let products = subscriptionManager.products(for: item.tier)
                let product = selectedBilling == .monthly ? products.monthly : products.yearly
                TierCard(
                    tier: item.tier,
                    color: item.color,
                    icon: item.icon,
                    features: item.features,
                    billing: selectedBilling,
                    product: product,
                    onSubscribe: {
                        if let product {
                            Task { await subscriptionManager.purchase(product) }
                        }
                    }
                )
            }
        }
    }

    private let tiers: [(tier: SubscriptionTier, color: Color, icon: String, features: [String])] = [
        (.lite, .scriptBlue, "doc.text", [
            "2 projects, 4 recipients",
            "8 submissions",
            "Full dashboard & notifications",
            "Backup & restore"
        ]),
        (.standard, .dashboardGold, "tray.full", [
            "Unlimited projects & recipients",
            "Unlimited submissions",
            "Everything in Lite",
            "iPad editing up to 4 projects, 8 recipients, 16 submissions"
        ]),
        (.pro, .purple, "star.fill", [
            "Everything in Standard",
            "Unlimited iPad editing",
            "Archive",
            "Reports & analytics",
            "Import from Contacts",
            "Agent Access (coming soon)",
            "Widget (coming soon)"
        ]),
        (.allPlatforms, .recipientGreen, "devices.fill", [
            "Everything in Pro",
            "iPhone + iPad + Mac"
        ])
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {

                    // Header
                    VStack(spacing: 8) {
                        Image(systemName: "film.stack")
                            .font(.system(size: 48))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [.scriptBlue, .purple],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                        Text("Upgrade Tactra")
                            .font(.avenirLargeTitle).bold()
                        Text("Track every submission. Never miss a follow-up.")
                            .font(.avenirSubheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 8)

                    // Billing toggle
                    HStack(spacing: 0) {
                        billingButton("Monthly", period: .monthly)
                        billingButton("Yearly · Save 15%", period: .yearly)
                    }
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color.secondary.opacity(0.15)))
                    .padding(.horizontal, 24)

                    // Tier cards — each has its own Subscribe button
                    tierCards()
                        .padding(.horizontal, 16)

                    // Restore + terms
                    VStack(spacing: 8) {
                        Button("Restore Purchases") {
                            Task { await subscriptionManager.restorePurchases() }
                        }
                        .font(.avenirCaption)
                        .foregroundStyle(.secondary)

                        Text("Subscriptions renew automatically. Cancel any time in Settings.")
                            .font(.avenirCaption2)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 32)

                        HStack(spacing: 16) {
                            Link("Privacy Policy", destination: URL(string: "https://www.jbhentertainment.com/privacy")!)
                            Text("·")
                                .foregroundStyle(.secondary)
                            Link("Terms of Use", destination: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!)
                        }
                        .font(.avenirCaption2)
                        .foregroundStyle(.secondary)
                    }
                    .padding(.bottom, 24)
                }
            }
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Not Now") { dismiss() }
                        .font(.avenirBody)
                        .foregroundStyle(.secondary)
                }
            }
            .alert("Error", isPresented: $subscriptionManager.showError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(subscriptionManager.errorMessage ?? "")
            }
            .onChange(of: subscriptionManager.purchaseSucceeded) { _, succeeded in
                if succeeded {
                    subscriptionManager.purchaseSucceeded = false
                    dismiss()
                }
            }
            .overlay {
                if subscriptionManager.isLoading {
                    Color.black.opacity(0.3).ignoresSafeArea()
                    ProgressView()
                        .scaleEffect(1.5)
                        .tint(.white)
                }
            }
        }
    }

    // MARK: - Billing toggle button
    private func billingButton(_ label: String, period: BillingPeriod) -> some View {
        Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                selectedBilling = period
            }
        } label: {
            Text(label)
                .font(.avenirSubheadline)
                .fontWeight(selectedBilling == period ? .bold : .regular)
                .foregroundColor(selectedBilling == period ? .white : .secondary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(selectedBilling == period ? Color.scriptBlue : Color.clear)
                        .padding(3)
                )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Tier card
private struct TierCard: View {
    let tier: SubscriptionTier
    let color: Color
    let icon: String
    let features: [String]
    let billing: UpgradeView.BillingPeriod
    let product: Product?
    let onSubscribe: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Title row
            HStack {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundColor(color)
                    .frame(width: 32)
                Text(tier.displayName)
                    .font(.avenirHeadline).bold()
                Spacer()
                if let product {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(product.displayPrice)
                            .font(.avenirHeadline).bold()
                            .foregroundColor(color)
                        Text(billing == .monthly ? "/month" : "/year")
                            .font(.avenirCaption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Divider()

            // Features
            VStack(alignment: .leading, spacing: 6) {
                ForEach(features, id: \.self) { feature in
                    HStack(spacing: 8) {
                        Image(systemName: "checkmark")
                            .font(.caption).bold()
                            .foregroundColor(color)
                        Text(feature)
                            .font(.avenirSubheadline)
                            .foregroundStyle(.primary)
                    }
                }
            }

            // Subscribe button inside the card
            Button(action: onSubscribe) {
                HStack {
                    Text("Subscribe to \(tier.displayName)")
                        .font(.avenirHeadline).bold()
                    Spacer()
                    if let product {
                        Text(product.displayPrice)
                            .font(.avenirSubheadline).bold()
                        Text(billing == .monthly ? "/mo" : "/yr")
                            .font(.avenirCaption)
                    }
                    Image(systemName: "arrow.right")
                        .font(.avenirCaption).bold()
                }
                .foregroundColor(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(color.gradient)
                )
            }
            .buttonStyle(.plain)
            .disabled(product == nil)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(color.opacity(0.25), lineWidth: 1)
                )
        )
        .shadow(color: .black.opacity(0.05), radius: 4)
    }
}
