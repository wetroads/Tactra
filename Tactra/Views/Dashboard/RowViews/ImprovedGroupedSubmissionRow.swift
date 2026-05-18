import SwiftUI

struct ImprovedGroupedSubmissionRow: View {
    let submission: Submission
    
    private var scriptTitle: String {
        submission.script?.title ?? "Untitled"
    }
    
    private var recipientName: String {
        submission.recipient?.name ?? "Unknown"
    }
    
    private var daysUntilAction: Int {
        guard let followUpDate = submission.followUpDate else { return 999 }
        let calendar = Calendar.current
        let now = Date()
        let startOfToday = calendar.startOfDay(for: now)
        let startOfFollowUp = calendar.startOfDay(for: followUpDate)
        return calendar.dateComponents([.day], from: startOfToday, to: startOfFollowUp).day ?? 999
    }

    private var isOverdue: Bool {
        guard let followUpDate = submission.followUpDate else { return false }
        return followUpDate <= Date()
    }

    private var statusText: String {
        if isOverdue {
            return "OVERDUE"
        } else if daysUntilAction == 0 {
            return "TODAY"
        } else {
            return "\(daysUntilAction)d"
        }
    }

    private var statusColor: Color {
        if isOverdue {
            return .red
        } else if daysUntilAction <= 3 {
            return .orange
        } else if daysUntilAction <= 7 {
            return .yellow
        } else {
            return .green
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Top row: Script and Status
            HStack {
                Text(scriptTitle)
                    .font(.avenirHeadline)
                    .foregroundColor(.scriptBlue)
                    .lineLimit(1)
                
                Spacer()
                
                Text(submission.statusDisplayName)
                    .font(.avenirCaption)
                    .fontWeight(.medium)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(submission.statusColor.opacity(0.2))
                    .foregroundStyle(submission.statusColor)
                    .clipShape(Capsule())
            }
            
            // Bottom row: Recipient and Due
            HStack {
                Label(recipientName, systemImage: "person")
                    .font(.avenirSubheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                
                Spacer()

                let status = submission.status?.lowercased() ?? ""
                if status != "passed" && status != "optioned" {
                    Label(statusText, systemImage: "clock")
                        .font(.avenirCaption)
                        .fontWeight(.medium)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(statusColor.opacity(0.2))
                        .foregroundStyle(statusColor)
                        .clipShape(Capsule())
                }
            }
        }
        .padding(.vertical, 8)
    }
}
