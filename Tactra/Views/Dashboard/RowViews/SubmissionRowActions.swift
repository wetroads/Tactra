import SwiftUI

struct SubmissionRowActions: View {
    let submission: Submission
    let onSnooze: () -> Void
    let onEmail: (() -> Void)?
    let onDelete: () -> Void
    
    var body: some View {
        Group {
            swipeActionsLeading
            swipeActionsTrailing
        }
    }
    
    @ViewBuilder
    var swipeActionsLeading: some View {
        Button {
            onSnooze()
        } label: {
            Label("Snooze", systemImage: "clock")
        }
        .tint(.orange)
        
        if let onEmail = onEmail {
            Button {
                onEmail()
            } label: {
                Label("Email", systemImage: "envelope")
            }
            .tint(.blue)
        }
    }
    
    @ViewBuilder
    var swipeActionsTrailing: some View {
        Button(role: .destructive) {
            onDelete()
        } label: {
            Label("Delete", systemImage: "trash")
        }
    }
}

// Helper view for consistent empty states
struct DashboardEmptyState: View {
    let title: String
    let systemImage: String
    let description: String
    
    var body: some View {
        ContentUnavailableView(
            title,
            systemImage: systemImage,
            description: Text(description).font(.avenirCaption)
        )
    }
}

// Follow-up status indicator
struct FollowUpStatusIndicator: View {
    let daysUntilAction: Int
    
    private var statusText: String {
        if daysUntilAction < 0 {
            return "OVERDUE"
        } else if daysUntilAction == 0 {
            return "TODAY"
        } else {
            return "\(daysUntilAction) days"
        }
    }
    
    private var statusColor: Color {
        if daysUntilAction < 0 {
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
        Text(statusText)
            .font(.avenirCaption)
            .fontWeight(.medium)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(statusColor.opacity(0.2))
            .foregroundStyle(statusColor)
            .clipShape(Capsule())
    }
}
