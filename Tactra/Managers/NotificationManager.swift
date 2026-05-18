// Tactra/Managers/NotificationManager.swift — 11 Apr 2026 a22
import SwiftUI
import SwiftData
import UserNotifications
import Combine

class NotificationManager: NSObject, ObservableObject, UNUserNotificationCenterDelegate {
    @Published var badgeCount: Int = 0

    static let shared = NotificationManager()

    private override init() {
        super.init()
        UNUserNotificationCenter.current().delegate = self
    }

    // Called when a notification fires while app is in the FOREGROUND
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        markSubmissionOverdue(from: notification.request.identifier)
        #if os(macOS)
        // On Mac, returning .banner here causes a duplicate — the system already shows
        // the notification via Notification Center. Return empty so only one appears.
        completionHandler([])
        #else
        completionHandler([.banner, .sound, .badge])
        #endif
    }

    // Called when user taps a notification (app was in background)
    // Persists the tapped stableID across cold launches so DashboardView can read it on appear
    @Published var pendingSubmissionID: UUID? = nil

    // Persists a widget deep-link tier across cold launches so ContentView can read it on appear
    @Published var pendingWidgetTier: String? = nil

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        let identifier = response.notification.request.identifier
        guard identifier.hasPrefix("submission-"),
              let uuidString = identifier.components(separatedBy: "submission-").last,
              let stableID = UUID(uuidString: uuidString) else { completionHandler(); return }
        DispatchQueue.main.async {
            self.pendingSubmissionID = stableID
            NotificationCenter.default.post(
                name: .navigateToSubmission,
                object: nil,
                userInfo: ["stableID": stableID]
            )
        }
        completionHandler()
    }

    private func markSubmissionOverdue(from identifier: String) {
        guard identifier.hasPrefix("submission-"),
              let uuidString = identifier.components(separatedBy: "submission-").last,
              let stableID = UUID(uuidString: uuidString) else { return }
        #if DEBUG
        print("🔔 Notification fired for stableID: \(stableID) — posting overdueSubmission")
        #endif
        DispatchQueue.main.async {
            NotificationCenter.default.post(
                name: .submissionBecameOverdue,
                object: nil,
                userInfo: ["stableID": stableID]
            )
        }
    }

    func requestAuthorization() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { success, error in
            #if DEBUG
            if success { print("✅ Notification permission granted") }
            if let error = error { print("❌ Notification permission error: \(error.localizedDescription)") }
            #endif
        }
    }

    // MARK: - Badge Count

    func resetBadgeIfNeeded() {
        DispatchQueue.main.async {
            #if os(macOS)
            NSApplication.shared.dockTile.badgeLabel = nil
            #else
            UNUserNotificationCenter.current().setBadgeCount(0) { _ in }
            #endif
            self.badgeCount = 0
        }
    }

    func updateBadgeCount(for submissions: [Submission]) {
        let now = Date()
        let overdue = submissions.filter { submission in
            guard submission.isArchived != true,
                  let followUpDate = submission.followUpDate,
                  let status = submission.status,
                  !terminalStatuses.contains(status) else { return false }
            return followUpDate <= now
        }
        #if DEBUG
        if !overdue.isEmpty {
            print("🔴 Badge count \(overdue.count) — counting:")
            for s in overdue {
                let project   = s.script?.title ?? "⚠️ NO PROJECT"
                let recipient = s.recipient?.name ?? "⚠️ NO RECIPIENT"
                let dateStr   = s.followUpDate.map { Self.debugDateFormatter.string(from: $0) } ?? "no date"
                print("   • \(project) → \(recipient)  [followUp: \(dateStr)]  [stableID: \(s.stableID)]")
            }
        } else {
            print("✅ Badge count 0 — nothing overdue")
        }
        #endif
        let count = overdue.count
        DispatchQueue.main.async {
            self.badgeCount = count
            #if os(macOS)
            // Use dockTile directly — UNUserNotificationCenter.setBadgeCount is unreliable
            // on Mac at cold launch even when it reports success
            NSApplication.shared.dockTile.badgeLabel = count > 0 ? "\(count)" : nil
            #if DEBUG
            print("🔵 Mac dockTile.badgeLabel = \(count > 0 ? "\(count)" : "nil")")
            #endif
            #else
            UNUserNotificationCenter.current().setBadgeCount(count) { error in
                #if DEBUG
                if let error = error {
                    print("❌ Error setting badge count: \(error.localizedDescription)")
                } else {
                    print("✅ setBadgeCount(\(count)) succeeded")
                }
                #endif
            }
            #endif
        }
    }

    // MARK: - Schedule

    // Statuses where a follow-up notification makes no sense
    private let terminalStatuses: Set<String> = ["passed", "archived"]

    func scheduleNotification(for submission: Submission, badgeValue: Int? = nil) {
        guard let followUpDate = submission.followUpDate,
              let scriptTitle = submission.script?.title,
              let recipientName = submission.recipient?.name else { return }

        // Don't notify on terminal statuses
        if let status = submission.status, terminalStatuses.contains(status) {
            removeNotification(for: submission)
            return
        }

        removeNotification(for: submission)

        let content = UNMutableNotificationContent()
        content.title = "Follow-up Due"
        content.body = "\(scriptTitle) → \(recipientName)"
        content.sound = .default
        #if os(iOS)
        content.badge = NSNumber(value: badgeValue ?? max(1, badgeCount + 1))
        #endif
        content.threadIdentifier = notificationID(for: submission)  // unique per submission — prevents iOS grouping

        let now = Date()
        let calendar = Calendar.current

        guard followUpDate > now else {
            #if DEBUG
            print("⏭️  Skipping overdue: \(scriptTitle) → \(recipientName)")
            #endif
            return
        }

        let trigger: UNNotificationTrigger
        if calendar.isDate(followUpDate, inSameDayAs: now) {
            var components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: followUpDate)
            components.timeZone = TimeZone.current
            trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        } else {
            var components = calendar.dateComponents([.year, .month, .day], from: followUpDate)
            components.hour = 9
            components.minute = 0
            components.second = 0
            components.timeZone = TimeZone.current
            trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        }

        let identifier = notificationID(for: submission)
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request) { error in
            #if DEBUG
            if let error = error {
                print("❌ Error scheduling: \(error.localizedDescription)")
            } else {
                let shortID = String(identifier.replacingOccurrences(of: "submission-", with: "").prefix(8))
                print("📅 Scheduled: \(scriptTitle) → \(recipientName)  |  fires: \(Self.debugDateFormatter.string(from: followUpDate))  |  id: \(shortID)…")
            }
            #endif
        }
    }

    // MARK: - Remove

    func removeNotification(for submission: Submission) {
        let identifier = notificationID(for: submission)
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [identifier])
        #if os(iOS)
        UNUserNotificationCenter.current().removeDeliveredNotifications(withIdentifiers: [identifier])
        #endif
    }

    // MARK: - Reschedule

    func rescheduleNotification(for submission: Submission) {
        removeNotification(for: submission)
        guard submission.followUpDate != nil, submission.isArchived != true else { return }
        scheduleNotification(for: submission)
    }

    // MARK: - Full Reload

    func reloadAllNotifications(from submissions: [Submission]) {
        let active = submissions.filter {
            $0.isArchived != true &&
            $0.followUpDate != nil &&
            !terminalStatuses.contains($0.status ?? "")
        }

        #if DEBUG
        print("🗄️  ─── DB AUDIT: \(submissions.count) submissions ───")
        for s in submissions {
            let project   = s.script?.title ?? "⚠️ NO PROJECT"
            let recipient = s.recipient?.name ?? "⚠️ NO RECIPIENT"
            let archived  = s.isArchived == true ? "archived" : (s.isArchived == nil ? "nil(!)" : "active")
            let followUp  = s.followUpDate.map { Self.debugDateFormatter.string(from: $0) } ?? "⚠️ NO DATE"
            let overdue   = (s.followUpDate ?? .distantFuture) <= Date() && s.isArchived != true ? " 🔴OVERDUE" : ""
            print("   • \(project) → \(recipient)  [\(archived)]  [\(followUp)]\(overdue)")
        }
        #endif

        // Repair duplicate stableIDs
        var seenIDs = Set<UUID>()
        for s in active {
            if seenIDs.contains(s.stableID) {
                let newID = UUID()
                #if DEBUG
                print("⚠️  Duplicate stableID — reassigning \(s.script?.title ?? "?")  new: \(newID)")
                #endif
                s.stableID = newID
                try? s.modelContext?.save()
            }
            seenIDs.insert(s.stableID)
        }

        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
        // Sort by followUpDate so badge numbers increment in chronological order
        let sorted = active.sorted { ($0.followUpDate ?? .distantFuture) < ($1.followUpDate ?? .distantFuture) }
        for (index, submission) in sorted.enumerated() {
            scheduleNotification(for: submission, badgeValue: index + 1)
        }

        #if DEBUG
        printPendingNotifications()
        #endif
    }

    // MARK: - Audit

    func auditNotifications(against submissions: [Submission]) {
        let validIDs = Set(submissions
            .filter { $0.isArchived != true && $0.followUpDate != nil }
            .map { notificationID(for: $0) })
        UNUserNotificationCenter.current().getPendingNotificationRequests { requests in
            let orphanedIDs = requests.map { $0.identifier }.filter { !validIDs.contains($0) }
            if !orphanedIDs.isEmpty {
                UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: orphanedIDs)
                #if DEBUG
                print("🧹 Audit removed \(orphanedIDs.count) orphaned notification(s)")
                #endif
            }
        }
    }

    // MARK: - Debug only

    #if DEBUG
    func printPendingNotifications() {
        UNUserNotificationCenter.current().getPendingNotificationRequests { requests in
            guard !requests.isEmpty else { print("📭 No pending notifications"); return }
            let sorted = requests.sorted {
                ($0.trigger as? UNCalendarNotificationTrigger)?.nextTriggerDate() ?? .distantFuture <
                ($1.trigger as? UNCalendarNotificationTrigger)?.nextTriggerDate() ?? .distantFuture
            }
            print("📬 Pending notifications (\(sorted.count)):")
            for req in sorted {
                let fireDate = (req.trigger as? UNCalendarNotificationTrigger)?.nextTriggerDate()
                let fireDateStr = fireDate.map { Self.debugDateFormatter.string(from: $0) } ?? "unknown"
                let shortID = String(req.identifier.replacingOccurrences(of: "submission-", with: "").prefix(8))
                print("   🔔 \(req.content.body)  |  fires: \(fireDateStr)  |  id: \(shortID)…")
            }
        }
    }

    private static let debugDateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .short
        f.timeZone = .current
        return f
    }()
    #endif

    // MARK: - Stable Identifier

    func notificationID(for submission: Submission) -> String {
        "submission-\(submission.stableID.uuidString)"
    }
}

extension Notification.Name {
    static let submissionBecameOverdue = Notification.Name("submissionBecameOverdue")
    static let navigateToSubmission    = Notification.Name("navigateToSubmission")
    static let cloudKitDidSync         = Notification.Name("cloudKitDidSync")
    static let kvStoreDidChange        = Notification.Name("kvStoreDidChange")
    static let widgetReloadNeeded      = Notification.Name("widgetReloadNeeded")
    static let widgetDeepLink          = Notification.Name("widgetDeepLink")
}
