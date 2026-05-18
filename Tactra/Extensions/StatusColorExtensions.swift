import SwiftUI

extension Submission {
    var statusColor: Color {
        switch status?.lowercased() {
        case "submitted": return .blue
        case "discussing": return .green
        case "passed": return .gray
        case "meeting set": return .orange
        case "optioned": return .purple
        case "assistant read": return .teal
        case "coverage done": return .brown
        case "exec read": return .indigo
        case "negotiating": return .pink
        case "the silent no": return .red.opacity(0.7)
        case "call": return .cyan
        case "left message": return .orange.opacity(0.7)
        default: return .secondary
        }
    }
    
    var statusDisplayName: String {
        switch status?.lowercased() {
        case "submitted": return "Submitted"
        case "discussing": return "Discussing"
        case "passed": return "Passed"
        case "meeting set": return "Meeting Set"
        case "optioned": return "Optioned"
        case "assistant read": return "Assistant Read"
        case "coverage done": return "Coverage Done"
        case "exec read": return "Exec Read"
        case "negotiating": return "Negotiating"
        case "the silent no": return "The Silent No"
        case "call": return "Call"
        case "left message": return "Left Message"
        default: return status?.capitalized ?? "Unknown"
        }
    }
}
