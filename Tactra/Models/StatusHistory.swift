import SwiftUI
import SwiftData

@Model
final class StatusHistory {
    var submission: Submission?
    var previousStatus: String?
    var newStatus: String?
    var changedAt: Date?
    var changedBy: String?
    var note: String?
    
    init(previousStatus: String? = nil, newStatus: String? = nil, changedAt: Date = Date(), changedBy: String = "user", note: String? = nil) {
        self.previousStatus = previousStatus
        self.newStatus = newStatus
        self.changedAt = changedAt
        self.changedBy = changedBy
        self.note = note
    }
}
