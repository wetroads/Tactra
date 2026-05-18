// Tactra/Models/SubmissionModel.swift — 29 Mar 2026 a2
import SwiftUI
import SwiftData

@Model
final class Submission {
    // Stable UUID used for notification identifiers — survives app restarts.
    // persistentModelID.hashValue is NOT stable across launches; always use stableID instead.
    var stableID: UUID = UUID()

    var script: Script?
    var recipient: Recipient?
    var submittedDate: Date?
    var method: String?
    var status: String?
    var followUpDays: Int?
    var followUpDate: Date?
    var draftNumber: Int?
    var draftDate: Date?
    var isArchived: Bool?
    var archivedDate: Date?
    var lastActivityDate: Date?
    @Relationship(deleteRule: .cascade) var notes: [SubmissionNote]?
    @Relationship(deleteRule: .cascade) var statusHistory: [StatusHistory]?

    init(script: Script? = nil, recipient: Recipient? = nil, method: String = "email", status: String = "submitted", followUpDays: Int = 30, draftNumber: Int? = nil, draftDate: Date? = nil, isArchived: Bool = false, submittedDate: Date? = nil) {
        self.stableID = UUID()
        self.script = script
        self.recipient = recipient
        self.submittedDate = submittedDate ?? Date()
        self.method = method
        self.status = status
        self.followUpDays = followUpDays
        self.lastActivityDate = self.submittedDate

        // Follow-up date is anchored to TODAY, not submittedDate.
        // A submission from 3 months ago should still be followed up from now,
        // not calculated from the past submission date which would instantly be overdue.
        self.followUpDate = Calendar.current.date(byAdding: .day, value: followUpDays, to: Date()) ?? Date()

        self.draftNumber = draftNumber
        self.draftDate = draftDate
        self.isArchived = isArchived
        self.archivedDate = isArchived ? Date() : nil
        self.notes = []
        self.statusHistory = []
    }

    func updateActivity() {
        self.lastActivityDate = Date()
    }

    var searchableText: String {
        let directFields = [
            script?.title,
            script?.format,
            recipient?.name,
            recipient?.company,
            recipient?.type,
            recipient?.email,
            recipient?.phone,
            recipient?.links,
            method,
            status
        ]
        .compactMap { $0 }

        let historyFields = (statusHistory ?? []).flatMap { history in
            [
                history.previousStatus,
                history.newStatus,
                history.changedBy,
                history.note
            ]
            .compactMap { $0 }
        }

        let noteFields = (notes ?? []).compactMap(\.content)
        return (directFields + historyFields + noteFields).joined(separator: "\n")
    }

    var timelineSearchableText: String {
        let timelineFields = [
            method,
            status
        ]
        .compactMap { $0 }

        let historyFields = (statusHistory ?? []).flatMap { history in
            [
                history.previousStatus,
                history.newStatus,
                history.changedBy,
                history.note
            ]
            .compactMap { $0 }
        }

        let noteFields = (notes ?? []).compactMap(\.content)
        return (timelineFields + historyFields + noteFields).joined(separator: "\n")
    }

    func matchesSearch(_ query: String) -> Bool {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return true }
        return searchableText.normalizedForSearch.contains(trimmed.normalizedForSearch)
    }
}

extension String {
    var normalizedForSearch: String {
        folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
