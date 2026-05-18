// Tactra/Managers/CustomStatusManager.swift — 06 Mar 2026 19:54 AEDT
import Foundation
import SwiftUI
import Combine

class CustomStatusManager: ObservableObject {
    static let shared = CustomStatusManager()

    private let key = "com.jbhentertainment.Tactra.customStatuses"
    private let iCloud = NSUbiquitousKeyValueStore.default

    @Published var customStatuses: [String] = []

    // Built-in statuses — never editable or deletable
    static let builtInStatuses: [String] = [
        "query", "submitted", "left message", "discussing", "passed", "meeting set", "optioned",
        "assistant read", "coverage done", "exec read", "negotiating",
        "call", "the silent no"
    ]

    // Statuses available when *adding* a new submission
    static let builtInAddableStatuses: [String] = [
        "query", "submitted", "left message", "meeting set"
    ]

    var addableStatuses: [String] {
        CustomStatusManager.builtInAddableStatuses + customStatuses
    }

    // All statuses combined — built-in first, then custom
    var allStatuses: [String] {
        CustomStatusManager.builtInStatuses + customStatuses
    }

    private init() {
        load()
        // Sync iCloud on app foregrounding
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(iCloudDidChange),
            name: NSUbiquitousKeyValueStore.didChangeExternallyNotification,
            object: iCloud
        )
        iCloud.synchronize()
    }

    func load() {
        // Prefer iCloud, fall back to UserDefaults
        if let iCloudStatuses = iCloud.array(forKey: key) as? [String], !iCloudStatuses.isEmpty {
            customStatuses = iCloudStatuses
            // Keep UserDefaults in sync as local cache
            UserDefaults.standard.set(iCloudStatuses, forKey: key)
        } else {
            customStatuses = UserDefaults.standard.stringArray(forKey: key) ?? []
        }
    }

    func add(_ status: String) {
        let trimmed = status.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !trimmed.isEmpty,
              !allStatuses.contains(trimmed) else { return }
        customStatuses.append(trimmed)
        save()
    }

    func delete(_ status: String) {
        customStatuses.removeAll { $0 == status }
        save()
    }

    func delete(at offsets: IndexSet) {
        customStatuses.remove(atOffsets: offsets)
        save()
    }

    func isCustom(_ status: String) -> Bool {
        customStatuses.contains(status.lowercased())
    }

    private func save() {
        iCloud.set(customStatuses, forKey: key)
        iCloud.synchronize()
        UserDefaults.standard.set(customStatuses, forKey: key)
    }

    @objc private func iCloudDidChange(_ notification: Notification) {
        DispatchQueue.main.async {
            self.load()
        }
    }
}
