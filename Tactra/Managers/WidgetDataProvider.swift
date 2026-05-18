// Tactra/Managers/WidgetDataProvider.swift — 09 Apr 2026 a4
import Foundation
import SwiftData

// MARK: - Shared container helpers
// WidgetSubmissionEntry and UrgencyTier are defined in TactraWidget.swift (widget target)
// and duplicated there. Do NOT redefine them here — this file is main app target only.

struct WidgetDataProvider {

    static let appGroupID = "group.com.jbhentertainment.Tactra"
    static let snapshotFileName = "widget_snapshot.json"

    static var containerURL: URL? {
        FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: appGroupID)
    }

    static var snapshotURL: URL? {
        containerURL?.appendingPathComponent(snapshotFileName)
    }

    /// Call this from the dashboard views whenever the app becomes active.
    /// Writes ALL non-archived submissions with a followUpDate — no status filtering.
    /// Custom statuses are supported because we don't filter by status at all.
    static func writeSnapshot(from submissions: [Submission]) {
        let entries: [[String: Any]] = submissions.compactMap { submission in
            guard
                let followUpDate = submission.followUpDate,
                let status = submission.status,
                submission.isArchived != true
            else { return nil }

            return [
                "id": submission.stableID.uuidString,
                "scriptTitle": submission.script?.title ?? "Untitled",
                "recipientName": submission.recipient?.name ?? "Unknown",
                "followUpDate": followUpDate.timeIntervalSince1970,
                "status": status
            ]
        }
        .sorted {
            let a = ($0["followUpDate"] as? Double) ?? 0
            let b = ($1["followUpDate"] as? Double) ?? 0
            return a < b
        }

        guard let url = snapshotURL else {
            #if DEBUG
            print("WidgetDataProvider: App Group container URL not found")
            #endif
            return
        }

        do {
            let data = try JSONSerialization.data(withJSONObject: entries, options: [])
            try data.write(to: url, options: .atomic)
            #if DEBUG
            print("WidgetDataProvider: Wrote \(entries.count) entries to snapshot")
            #endif
        } catch {
            #if DEBUG
            print("WidgetDataProvider: Failed to write snapshot — \(error)")
            #endif
        }
    }
}
