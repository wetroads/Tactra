// Tactra/Managers/SubscriptionManager.swift — 08 Apr 2026 a11
import StoreKit
import SwiftUI
import Combine

// MARK: - Tier definition
enum SubscriptionTier: Int, Comparable {
    case free       = 0
    case lite       = 1
    case standard   = 2
    case pro        = 3
    case allPlatforms = 4

    static func < (lhs: SubscriptionTier, rhs: SubscriptionTier) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    var displayName: String {
        switch self {
        case .free:         return "Free"
        case .lite:         return "Lite"
        case .standard:     return "Standard"
        case .pro:          return "Pro"
        case .allPlatforms: return "All Platforms"
        }
    }

    // Feature gates
    var maxProjects: Int    { switch self { case .free: return 1; case .lite: return 2; default: return .max } }
    var maxRecipients: Int  { switch self { case .free: return 1; case .lite: return 4; default: return .max } }
    var maxSubmissions: Int { switch self { case .free: return 1; case .lite: return 8; default: return .max } }
    var canDelete: Bool     { self >= .standard }
    var canRename: Bool     { self >= .standard }
    var canBackup: Bool     { self >= .lite }
    var canArchive: Bool    { self >= .pro }
    var canViewReports: Bool { self >= .pro }
    var canImportContacts: Bool { self >= .pro }
    var canCustomStatus: Bool { self >= .pro }
    var canSetMeeting: Bool { self >= .pro }

    // iPad editing — all tiers can edit up to their iPad limits; Pro is unlimited
    var canEditOniPad: Bool { true }

    // iPad-specific limits (separate from iPhone limits)
    // Pro = unlimited; standard = double lite; free/lite = base limits
    var iPadMaxProjects: Int    { switch self { case .pro, .allPlatforms: return .max; case .standard: return 4; case .lite: return 2; default: return 1 } }
    var iPadMaxRecipients: Int  { switch self { case .pro, .allPlatforms: return .max; case .standard: return 8; case .lite: return 4; default: return 1 } }
    var iPadMaxSubmissions: Int { switch self { case .pro, .allPlatforms: return .max; case .standard: return 16; case .lite: return 8; default: return 1 } }

    // Returns true when user has exceeded their iPhone editing limits (Standard+ is unlimited)
    func isReadOnly(projects: Int, recipients: Int, submissions: Int) -> Bool {
        guard self < .standard else { return false }
        return projects > maxProjects ||
               recipients > maxRecipients ||
               submissions > maxSubmissions
    }

    // Returns true when user has exceeded their iPad editing limits
    func iPadIsReadOnly(projects: Int, recipients: Int, submissions: Int) -> Bool {
        guard self < .pro else { return false }
        return projects > iPadMaxProjects ||
               recipients > iPadMaxRecipients ||
               submissions > iPadMaxSubmissions
    }
}

// MARK: - Product IDs
enum ProductID {
    static let liteMonthly         = "com.jbhentertainment.Tactra.lite.monthly.v2"
    static let liteYearly          = "com.jbhentertainment.Tactra.lite.yearly.v2"
    static let standardMonthly     = "com.jbhentertainment.Tactra.standard.monthly.v2"
    static let standardYearly      = "com.jbhentertainment.Tactra.standard.yearly.v2"
    static let proMonthly          = "com.jbhentertainment.Tactra.pro.monthly.v2"
    static let proYearly           = "com.jbhentertainment.Tactra.pro.yearly.v2"
    static let allPlatformsMonthly = "com.jbhentertainment.Tactra.allplatforms.monthly.v2"
    static let allPlatformsYearly  = "com.jbhentertainment.Tactra.allplatforms.yearly.v2"

    static let all: [String] = [
        liteMonthly, liteYearly,
        standardMonthly, standardYearly,
        proMonthly, proYearly,
        allPlatformsMonthly, allPlatformsYearly
    ]

    static func tier(for productID: String) -> SubscriptionTier {
        switch productID {
        // Current v2 IDs
        case liteMonthly, liteYearly:                 return .lite
        case standardMonthly, standardYearly:          return .standard
        case proMonthly, proYearly:                    return .pro
        case allPlatformsMonthly, allPlatformsYearly:  return .allPlatforms
        // Legacy IDs (pre-v2) — keeps old sandbox/TestFlight transactions valid
        case "com.jbhentertainment.Tactra.lite.monthly",
             "com.jbhentertainment.Tactra.lite.yearly":          return .lite
        case "com.jbhentertainment.Tactra.standard.monthly",
             "com.jbhentertainment.Tactra.standard.yearly":      return .standard
        case "com.jbhentertainment.Tactra.pro.monthly",
             "com.jbhentertainment.Tactra.pro.yearly":           return .pro
        case "com.jbhentertainment.Tactra.allplatforms.monthly",
             "com.jbhentertainment.Tactra.allplatforms.yearly":  return .allPlatforms
        default:                                                        return .free
        }
    }
}

// MARK: - Manager
@MainActor
class SubscriptionManager: ObservableObject {
    static let shared = SubscriptionManager()

    private let tierKey = "com.tactra.cachedTier"

    @Published var currentTier: SubscriptionTier = .free {
        didSet {
            UserDefaults.standard.set(currentTier.rawValue, forKey: tierKey)
            #if DEBUG
            print("🔄 [SubscriptionManager] Tier changed: \(oldValue) → \(currentTier) at \(Date())")
            print("   Thread: \(Thread.isMainThread ? "main" : "background")")
            #endif
        }
    }
    @Published var products: [Product] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var showError = false
    @Published var purchaseSucceeded = false

    init() {
        // Restore last known tier immediately so UI doesn't flash Free on launch
        if let cached = UserDefaults.standard.object(forKey: tierKey) as? Int,
           let tier = SubscriptionTier(rawValue: cached) {
            print("📦 Restored cached tier: \(tier)")
            currentTier = tier
        }
        Task {
            await loadProducts()
            await refreshTier()
        }
    }

    // Called from App entry point via .task{} to guarantee it starts before any purchase
    func listenForTransactions() async {
        for await result in Transaction.updates {
            if case .verified(let transaction) = result {
                await transaction.finish()
                await refreshTier()
            }
        }
    }

    // MARK: - Load products from StoreKit
    func loadProducts() async {
        do {
            products = try await Product.products(for: ProductID.all)
                .sorted { $0.price < $1.price }
        } catch {
            errorMessage = "Failed to load products: \(error.localizedDescription)"
            showError = true
        }
    }

    // MARK: - Purchase
    func purchase(_ product: Product) async {
        isLoading = true
        defer { isLoading = false }
        do {
            print("🛒 Calling product.purchase() for \(product.id)")
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                print("✅ Purchase success: \(product.id)")
                let transaction = try checkVerified(verification)
                await transaction.finish()
                // Set tier immediately from purchase result — works in simulator
                // and as an instant fallback on real devices
                let tier = ProductID.tier(for: transaction.productID)
                if tier > currentTier { currentTier = tier }
                // Also refresh from entitlements — confirms on real device/sandbox
                try? await Task.sleep(for: .milliseconds(500))
                await refreshTier()
                purchaseSucceeded = true
            case .userCancelled:
                print("🚫 User cancelled")
            case .pending:
                print("⏳ Purchase pending")
            @unknown default:
                print("❓ Unknown result")
            }
        } catch {
            print("💥 Purchase error: \(error)")
            errorMessage = error.localizedDescription
            showError = true
        }
    }

    // MARK: - Restore
    func restorePurchases() async {
        isLoading = true
        defer { isLoading = false }
        do {
            try await AppStore.sync()
            await refreshTier()
        } catch {
            errorMessage = "Restore failed: \(error.localizedDescription)"
            showError = true
        }
    }

    // MARK: - Refresh current tier
    func refreshTier() async {
        var highestTier: SubscriptionTier = .free
        #if DEBUG
        print("🔍 [refreshTier] Starting scan at \(Date())")
        #endif
        print("🔍 Scanning entitlements...")
        for await result in Transaction.currentEntitlements {
            print("📋 Found entitlement: \(result)")
            if let transaction = try? checkVerified(result) {
                let tier = ProductID.tier(for: transaction.productID)
                print("✅ Valid transaction: \(transaction.productID) → \(tier)")
                if tier > highestTier { highestTier = tier }
            }
        }
        print("🔍 Scan done. Highest tier found: \(highestTier). Setting currentTier.")
        #if DEBUG
        print("🔍 [refreshTier] Finished scan. highestTier=\(highestTier), currentTier=\(currentTier)")
        #endif
        // Only apply the scan result if it found a paid tier, or if the result is an upgrade.
        // Never silently downgrade based on an empty scan — StoreKit may not have finished
        // delivering transactions at cold launch (especially on Mac).
        if highestTier > currentTier {
            currentTier = highestTier
        } else if highestTier == .free && currentTier > .free {
            #if DEBUG
            print("⚠️  [refreshTier] Scan found no entitlements — skipping downgrade of \(currentTier) → free")
            #endif
            // Do not change currentTier — trust the cache until StoreKit confirms
        } else {
            currentTier = highestTier
        }
    }

    private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .unverified(_, let error): throw error
        case .verified(let value):      return value
        }
    }

    // MARK: - Convenience helpers
    func products(for tier: SubscriptionTier) -> (monthly: Product?, yearly: Product?) {
        let monthly: Product?
        let yearly: Product?
        switch tier {
        case .lite:
            monthly = products.first { $0.id == ProductID.liteMonthly }
            yearly  = products.first { $0.id == ProductID.liteYearly }
        case .standard:
            monthly = products.first { $0.id == ProductID.standardMonthly }
            yearly  = products.first { $0.id == ProductID.standardYearly }
        case .pro:
            monthly = products.first { $0.id == ProductID.proMonthly }
            yearly  = products.first { $0.id == ProductID.proYearly }
        case .allPlatforms:
            monthly = products.first { $0.id == ProductID.allPlatformsMonthly }
            yearly  = products.first { $0.id == ProductID.allPlatformsYearly }
        default:
            monthly = nil
            yearly  = nil
        }
        return (monthly, yearly)
    }
}
