import SwiftUI
import SwiftData

@Model
final class SubmissionNote {
    var content: String?
    var createdAt: Date?
    var noteType: String?      // "general" | "submission" | "response"
    var responseDate: Date?    // populated when noteType == "response"
    var submission: Submission?

    init(content: String = "", createdAt: Date = Date(), noteType: String = "general", responseDate: Date? = nil) {
        self.content = content
        self.createdAt = createdAt
        self.noteType = noteType
        self.responseDate = responseDate
    }
}

extension SubmissionNote {
    var isSubmissionNote: Bool { noteType == "submission" }
    var isResponseNote: Bool   { noteType == "response" }
    var isGeneralNote: Bool    { noteType == "general" || noteType == nil }

    var typeIcon: String {
        switch noteType {
        case "submission": return "paperplane.fill"
        case "response":   return "bubble.left.fill"
        default:           return "note.text"
        }
    }

    var typeColor: Color {
        switch noteType {
        case "submission": return .scriptBlue
        case "response":   return .recipientGreen
        default:           return .dashboardGold
        }
    }

    var typeLabel: String {
        switch noteType {
        case "submission": return "Submitted"
        case "response":   return "Response"
        default:           return "Note"
        }
    }
}
