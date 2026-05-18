// TactraMac/Views/Settings/MacSubscriptionView.swift — 28 Mar 2026 mac a2
import SwiftUI
import StoreKit

struct MacSubscriptionView: View {
    @EnvironmentObject private var subscriptionManager: SubscriptionManager
    @State private var selectedBilling: BillingPeriod = .yearly

    enum BillingPeriod { case monthly, yearly }

    private let features: [String] = [
        "Unlimited projects, recipients & submissions",
        "Full Mac, iPhone & iPad access",
        "Archive",
        "Reports & analytics",
        "Custom Statuses",
        "Backup & restore",
        "iCloud sync across all devices"
    ]

    private var monthlyProduct: Product? {
        subscriptionManager.products(for: .allPlatforms).monthly
    }

    private var yearlyProduct: Product? {
        subscriptionManager.products(for: .allPlatforms).yearly
    }

    private var selectedProduct: Product? {
        selectedBilling == .monthly ? monthlyProduct : yearlyProduct
    }

    private var isSubscribed: Bool {
        subscriptionManager.currentTier >= .allPlatforms
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {

                // MARK: - Header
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
                    Text("Tactra All Platforms")
                        .font(.avenirLargeTitle).bold()
                    Text("The full Tactra experience on Mac, iPhone, and iPad.")
                        .font(.avenirSubheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 8)
                .padding(.horizontal, 24)

                // MARK: - Current Plan Banner
                if isSubscribed {
                    HStack {
                        Image(systemName: "checkmark.seal.fill")
                            .foregroundColor(.recipientGreen)
                        Text("You're on the All Platforms plan")
                            .font(.avenirHeadline)
                        Spacer()
                    }
                    .padding()
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color.recipientGreen.opacity(0.12)))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.recipientGreen.opacity(0.3), lineWidth: 1))
                    .padding(.horizontal, 24)
                }

                // MARK: - Billing Toggle
                if !isSubscribed {
                    HStack(spacing: 0) {
                        billingButton("Monthly", period: .monthly)
                        billingButton("Yearly · Save 15%", period: .yearly)
                    }
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color.secondary.opacity(0.15)))
                    .padding(.horizontal, 24)
                }

                // MARK: - Plan Card
                VStack(alignment: .leading, spacing: 16) {

                    // Title & price
                    HStack {
                        Image(systemName: "devices.fill")
                            .font(.title3)
                            .foregroundColor(.recipientGreen)
                            .frame(width: 32)
                        Text("All Platforms")
                            .font(.avenirHeadline).bold()
                        Spacer()
                        if let product = selectedProduct {
                            VStack(alignment: .trailing, spacing: 2) {
                                Text(product.displayPrice)
                                    .font(.avenirHeadline).bold()
                                    .foregroundColor(.recipientGreen)
                                Text(selectedBilling == .monthly ? "/month" : "/year")
                                    .font(.avenirCaption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }

                    Divider()

                    // Features
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(features, id: \.self) { feature in
                            HStack(spacing: 8) {
                                Image(systemName: "checkmark")
                                    .font(.caption).bold()
                                    .foregroundColor(.recipientGreen)
                                Text(feature)
                                    .font(.avenirSubheadline)
                                    .foregroundStyle(.primary)
                            }
                        }
                    }

                    // Subscribe button
                    if !isSubscribed {
                        Button {
                            if let product = selectedProduct {
                                Task { await subscriptionManager.purchase(product) }
                            }
                        } label: {
                            HStack {
                                Text("Subscribe to All Platforms")
                                    .font(.avenirHeadline).bold()
                                Spacer()
                                if let product = selectedProduct {
                                    Text(product.displayPrice)
                                        .font(.avenirSubheadline).bold()
                                    Text(selectedBilling == .monthly ? "/mo" : "/yr")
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
                                    .fill(Color.recipientGreen.gradient)
                            )
                        }
                        .buttonStyle(.plain)
                        .disabled(selectedProduct == nil)
                    }
                }
                .padding(16)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(.ultraThinMaterial)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(Color.recipientGreen.opacity(isSubscribed ? 0.5 : 0.2), lineWidth: isSubscribed ? 2 : 1)
                        )
                )
                .padding(.horizontal, 24)

                // MARK: - Restore & Legal
                VStack(spacing: 8) {
                    Button("Restore Purchases") {
                        Task { await subscriptionManager.restorePurchases() }
                    }
                    .font(.avenirCaption)
                    .foregroundStyle(.secondary)
                    .buttonStyle(.plain)

                    Text("Subscriptions renew automatically. Cancel any time in System Settings → Apple ID → Subscriptions.")
                        .font(.avenirCaption2)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)

                    HStack(spacing: 16) {
                        Link("Privacy Policy", destination: URL(string: "https://www.jbhentertainment.com/privacy")!)
                        Text("·").foregroundStyle(.secondary)
                        Link("Terms of Use", destination: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!)
                    }
                    .font(.avenirCaption2)
                    .foregroundStyle(.secondary)
                }
                .padding(.bottom, 24)
            }
        }
        .navigationTitle("Subscription")
        .alert("Error", isPresented: $subscriptionManager.showError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(subscriptionManager.errorMessage ?? "")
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

    // MARK: - Billing Toggle Button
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
