import SwiftUI
import SwiftData

@Model
final class Script {
    var title: String?
    var format: String?
    var createdAt: Date?
    @Relationship(deleteRule: .cascade) var submissions: [Submission]?
    
    init(title: String = "", format: String = "") {
        self.title = title
        self.format = format
        self.createdAt = Date()
        self.submissions = []
    }
}

extension Script {
    var searchableText: String {
        let ownFields = [
            title,
            format
        ]
        .compactMap { $0 }

        let submissionFields = (submissions ?? [])
            .filter { $0.isArchived != true }
            .map(\.searchableText)

        return (ownFields + submissionFields).joined(separator: "\n")
    }

    func matchesSearch(_ query: String) -> Bool {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return true }
        return searchableText.normalizedForSearch.contains(trimmed.normalizedForSearch)
    }
}
