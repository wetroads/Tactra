// Tactra/Models/CallRecord.swift — 30 Mar 2026 a1
import Foundation
import SwiftData

@Model
final class CallRecord: Identifiable {
    var id: String = UUID().uuidString
    var recipientName: String = ""
    var recipientID: String = ""          // Recipient.stableID for cross-device lookup
    var submissionID: String? = nil       // optional — set when called from a submission
    var calledAt: Date = Date()
    var initiatingDeviceID: String = ""   // UIDevice identifierForVendor string
    /// Comma-separated device IDs that have already been prompted (or dismissed)
    var promptedDeviceIDs: String = ""
    var isDismissed: Bool = false

    init(
        recipientName: String,
        recipientID: String,
        submissionID: String? = nil,
        initiatingDeviceID: String
    ) {
        self.id = UUID().uuidString
        self.recipientName = recipientName
        self.recipientID = recipientID
        self.submissionID = submissionID
        self.calledAt = Date()
        self.initiatingDeviceID = initiatingDeviceID
        self.promptedDeviceIDs = initiatingDeviceID   // originating device doesn't need re-prompting unless it comes back to foreground
        self.isDismissed = false
    }

    /// Mark this device as having been prompted so it won't show again
    func markPrompted(deviceID: String) {
        let existing = promptedDeviceIDs.split(separator: ",").map(String.init)
        if !existing.contains(deviceID) {
            promptedDeviceIDs = (existing + [deviceID]).joined(separator: ",")
        }
    }

    /// Whether this device still needs to see the prompt
    func needsPrompt(for deviceID: String) -> Bool {
        guard !isDismissed else { return false }
        let prompted = promptedDeviceIDs.split(separator: ",").map(String.init)
        return !prompted.contains(deviceID)
    }
}
