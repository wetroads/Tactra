// TactraMacWidget/OpenTimePeriodIntent.swift — 12 Apr 2026 mac a5
import AppIntents
import Foundation

struct OpenTimePeriodIntent: AppIntent {
    static var title: LocalizedStringResource = "Open Time Period"
    static var openAppWhenRun: Bool = true

    @Parameter(title: "Destination")
    var tier: String

    init() { self.tier = "overdue" }
    init(tier: String) { self.tier = tier }

    func perform() async throws -> some IntentResult {
        print("🟢 OpenTimePeriodIntent.perform() fired — tier: \(tier)")

        let appGroupID = "group.com.jbhentertainment.Tactra"

        guard let containerURL = FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: appGroupID) else {
            print("🔴 OpenTimePeriodIntent — App Group container URL is NIL")
            return .result()
        }

        print("📦 OpenTimePeriodIntent — App Group URL: \(containerURL.path)")

        let url = containerURL.appendingPathComponent("pendingWidgetDestination")
        do {
            try tier.write(to: url, atomically: true, encoding: .utf8)
            print("✅ OpenTimePeriodIntent — wrote tier '\(tier)' to \(url.path)")
        } catch {
            print("🔴 OpenTimePeriodIntent — failed to write tier: \(error)")
        }

        return .result()
    }
}
