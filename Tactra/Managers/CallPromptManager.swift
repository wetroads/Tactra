// Tactra/Managers/CallPromptManager.swift — 30 Mar 2026 a5
import SwiftUI
import SwiftData
import Combine
#if canImport(UIKit)
import UIKit
#endif

@MainActor
final class CallPromptManager: ObservableObject {
    @Published var pendingRecord: CallRecord? = nil

    static let shared = CallPromptManager()
    private init() {}

    /// Platform-stable device identifier
    static var deviceID: String {
        #if canImport(UIKit)
        return UIDevice.current.identifierForVendor?.uuidString ?? "unknown-ios"
        #else
        let key = "TactraMacDeviceID"
        if let existing = UserDefaults.standard.string(forKey: key) { return existing }
        let new = UUID().uuidString
        UserDefaults.standard.set(new, forKey: key)
        return new
        #endif
    }

    /// Only shows prompt on the device that initiated the call.
    /// Other devices never see this record.
    func recordCall(
        recipientName: String,
        recipientID: String,
        submissionID: String? = nil,
        context: ModelContext
    ) {
        let record = CallRecord(
            recipientName: recipientName,
            recipientID: recipientID,
            submissionID: submissionID,
            initiatingDeviceID: Self.deviceID
        )
        // Mark dismissed immediately so no other device gets prompted
        record.isDismissed = true
        context.insert(record)
        try? context.save()

        // Show the prompt on THIS device after a short delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            if self.pendingRecord == nil {
                self.pendingRecord = record
            }
        }
    }

    /// Not now — just clear locally, already dismissed in CloudKit
    func dismiss(record: CallRecord, context: ModelContext) {
        pendingRecord = nil
    }

    /// Logged — clear locally, already dismissed in CloudKit
    func markPromptedOnThisDevice(record: CallRecord, context: ModelContext) {
        pendingRecord = nil
    }

    /// No-op on this simplified model — kept for compatibility
    func checkForPendingPrompts(context: ModelContext) {}
}
