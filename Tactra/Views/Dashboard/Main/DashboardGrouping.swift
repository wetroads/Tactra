import SwiftUI
import SwiftData

// Group structures for dashboard
struct ScriptGroup: Identifiable {
    let id = UUID()
    let script: Script
    var submissions: [Submission]
}

struct StatusGroup: Identifiable {
    let id = UUID()
    let status: String
    let displayName: String
    let color: Color
    var submissions: [Submission]
}

struct TimeGroup: Identifiable {
    let id = UUID()
    let period: TimePeriod
    var submissions: [Submission]
}

struct RecipientGroup: Identifiable {
    let id = UUID()
    let recipient: Recipient
    var submissions: [Submission]
}
