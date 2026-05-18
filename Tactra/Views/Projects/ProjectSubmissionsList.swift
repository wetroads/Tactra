import SwiftUI

struct ProjectSubmissionsList: View {
    let submissions: [Submission]
    
    private var sortedSubmissions: [Submission] {
        return submissions.sorted { first, second in
            let firstDate = first.submittedDate ?? Date.distantPast
            let secondDate = second.submittedDate ?? Date.distantPast
            return firstDate > secondDate
        }
    }
    
    var body: some View {
        ForEach(sortedSubmissions) { submission in
            NavigationLink {
                EditSubmissionView(submission: submission)
            } label: {
                VStack(alignment: .leading) {
                    if let recipient = submission.recipient {
                        Text(recipient.name ?? "Unknown")
                            .font(.avenirHeadline)
                    }
                    HStack {
                        if let date = submission.submittedDate {
                            Text(date, format: .dateTime.month().day().year())
                                .font(.avenirCaption)
                        }
                        Spacer()
                        
                        Text(submission.statusDisplayName)
                            .font(.avenirCaption)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(submission.statusColor.opacity(0.2))
                            .foregroundStyle(submission.statusColor)
                            .cornerRadius(4)
                        
                        if submission.draftNumber != nil || submission.draftDate != nil {
                            HStack(spacing: 2) {
                                Image(systemName: "doc.badge.clock")
                                    .font(.avenirCaption2)
                                if let draft = submission.draftNumber {
                                    Text("v\(draft)")
                                        .font(.avenirCaption2)
                                }
                            }
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.blue.opacity(0.2))
                            .foregroundStyle(.blue)
                            .cornerRadius(4)
                        }
                    }
                    .font(.avenirCaption)
                }
            }
        }
    }
}
