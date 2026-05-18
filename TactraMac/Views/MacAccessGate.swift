// TactraMac/Views/MacAccessGate.swift — 17 Apr 2026 mac a6
import SwiftUI
import StoreKit

private let hasSeenPromptKey = "com.tactra.mac.hasSeenUpgradePrompt"

struct MacAccessGate<Content: View>: View {
    @EnvironmentObject private var subscriptionManager: SubscriptionManager
    @ViewBuilder let content: () -> Content

    @State private var hasSeenPrompt: Bool = UserDefaults.standard.bool(forKey: hasSeenPromptKey)
    @State private var showingUpgrade = false

    var hasAccess: Bool {
        subscriptionManager.currentTier >= .allPlatforms
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            // Content always visible — browse is always allowed
            content()

            // Subtle banner for non-subscribers (after first launch)
            if !hasAccess && hasSeenPrompt {
                macUpgradeBanner
            }
        }
        .sheet(isPresented: $showingUpgrade) {
            MacAllPlatformsUpgradeView()
                .environmentObject(subscriptionManager)
        }
        .onAppear {
            if !hasAccess && !hasSeenPrompt {
                // Show upgrade sheet on first launch
                hasSeenPrompt = true
                UserDefaults.standard.set(true, forKey: hasSeenPromptKey)
                showingUpgrade = true
            }
        }
    }

    // MARK: - Subtle Banner

    private var macUpgradeBanner: some View {
        HStack(spacing: 12) {
            Image(systemName: "desktopcomputer")
                .foregroundColor(.dashboardGold)
            VStack(alignment: .leading, spacing: 2) {
                Text("Browse-only on Mac. **All Platforms** required to edit.")
                    .font(.avenirSubheadline)
                    .foregroundColor(.primary)
                Text("Free access available on iPhone & iPad.")
                    .font(.avenirCaption)
                    .foregroundColor(.secondary)
            }
            Spacer()
            Button("Upgrade") {
                showingUpgrade = true
            }
            .font(.avenirCaption).bold()
            .foregroundColor(.black)
            .padding(.horizontal, 12).padding(.vertical, 6)
            .background(Capsule().fill(Color.dashboardGold))
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial)
    }
}

// MARK: - Mac-specific Upgrade View (All Platforms only)

struct MacAllPlatformsUpgradeView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var subscriptionManager: SubscriptionManager
    @State private var selectedBilling: BillingPeriod = .yearly

    enum BillingPeriod { case monthly, yearly }

    private var monthlyProduct: Product? {
        subscriptionManager.products(for: .allPlatforms).monthly
    }
    private var yearlyProduct: Product? {
        subscriptionManager.products(for: .allPlatforms).yearly
    }
    private var selectedProduct: Product? {
        selectedBilling == .monthly ? monthlyProduct : yearlyProduct
    }

    var body: some View {
        VStack(spacing: 28) {
            // Header
            VStack(spacing: 10) {
                Image(systemName: "desktopcomputer")
                    .font(.system(size: 52))
                    .foregroundStyle(LinearGradient(colors: [.dashboardGold, .orange], startPoint: .topLeading, endPoint: .bottomTrailing))

                Text("All Platforms")
                    .font(.avenirLargeTitle).bold()

                Text("The complete Tactra experience\nacross iPhone, iPad and Mac.")
                    .font(.avenirBody)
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
            .padding(.horizontal, 40)

            // Features
            VStack(alignment: .leading, spacing: 10) {
                featureRow("Everything in Pro")
                featureRow("Native Mac app")
                featureRow("Unlimited submissions, projects, recipients")
                featureRow("Archive, reports, custom statuses")
                featureRow("iCloud sync across all devices")
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color.dashboardGold.opacity(0.08))
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.dashboardGold.opacity(0.2), lineWidth: 1))
            )
            .padding(.horizontal, 24)

            // Subscribe button
            Button {
                if let product = selectedProduct {
                    Task { await subscriptionManager.purchase(product) }
                }
            } label: {
                HStack {
                    Text("Subscribe")
                        .font(.avenirHeadline).bold()
                    if let product = selectedProduct {
                        Text("· \(product.displayPrice)\(selectedBilling == .monthly ? "/mo" : "/yr")")
                            .font(.avenirBody)
                    }
                }
                .foregroundColor(.black)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color.dashboardGold))
            }
            .buttonStyle(.plain)
            .disabled(selectedProduct == nil)
            .padding(.horizontal, 24)

            // Restore + terms
            VStack(spacing: 6) {
                Button("Restore Purchases") {
                    Task { await subscriptionManager.restorePurchases() }
                }
                .font(.avenirCaption).foregroundStyle(.secondary)

                Text("Subscriptions renew automatically. Cancel any time.")
                    .font(.avenirCaption2).foregroundStyle(.secondary)

                HStack(spacing: 16) {
                    Link("Privacy Policy", destination: URL(string: "https://www.jbhentertainment.com/privacy")!)
                        .font(.avenirCaption2)
                        .foregroundStyle(.secondary)
                    Link("Terms of Use", destination: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!)
                        .font(.avenirCaption2)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.bottom, 8)
        }
        .frame(minWidth: 460, minHeight: 580)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Not Now") { dismiss() }.font(.avenirBody)
            }
        }
        .onChange(of: subscriptionManager.purchaseSucceeded) { _, succeeded in
            if succeeded {
                subscriptionManager.purchaseSucceeded = false
                dismiss()
            }
        }
    }

    private func billingButton(_ label: String, period: BillingPeriod) -> some View {
        Button { withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { selectedBilling = period } } label: {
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

    private func featureRow(_ text: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "checkmark.circle.fill").foregroundColor(.dashboardGold)
            Text(text).font(.avenirBody)
        }
    }
}

// MARK: - Convenience extension for views to check Mac access

extension EnvironmentValues {
    var hasMacAccess: Bool {
        // Read directly from SubscriptionManager singleton — safe on Mac
        SubscriptionManager.shared.currentTier >= .allPlatforms
    }
}
