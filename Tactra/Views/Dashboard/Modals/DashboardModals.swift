import SwiftUI

struct DashboardModals: ViewModifier {
    @Binding var showingFilter: Bool
    @Binding var filterOptions: FilterOptions
    @Binding var selectedSubmission: Submission?
    @Binding var snoozeSubmission: Submission?
    @Binding var showingSnooze: Bool
    @Binding var showingMailComposer: Bool
    @Binding var selectedMailData: (recipient: Recipient, script: Script)?
    var onSnoozeComplete: (Submission, Date, Int, Bool) -> Void
    var allSubmissions: [Submission]
    
    func body(content: Content) -> some View {
        content
            .sheet(isPresented: $showingFilter) {
                FilterView(filterOptions: $filterOptions)
            }
            .sheet(item: $selectedSubmission) { submission in
                NavigationStack {
                    EditSubmissionView(submission: submission)
                }
            }
            .sheet(item: $snoozeSubmission) { submission in
                SnoozeView(submission: submission) { newDate, days, isArchived in
                    onSnoozeComplete(submission, newDate, days, isArchived)
                }
            }
            .sheet(isPresented: $showingMailComposer) {
                if let data = selectedMailData {
                    MailView(recipient: data.recipient, script: data.script)
                }
            }
    }
}

extension View {
    func dashboardModals(
        showingFilter: Binding<Bool>,
        filterOptions: Binding<FilterOptions>,
        selectedSubmission: Binding<Submission?>,
        snoozeSubmission: Binding<Submission?>,
        showingSnooze: Binding<Bool>,
        showingMailComposer: Binding<Bool>,
        selectedMailData: Binding<(recipient: Recipient, script: Script)?>,
        onSnoozeComplete: @escaping (Submission, Date, Int, Bool) -> Void,
        allSubmissions: [Submission]
    ) -> some View {
        self.modifier(DashboardModals(
            showingFilter: showingFilter,
            filterOptions: filterOptions,
            selectedSubmission: selectedSubmission,
            snoozeSubmission: snoozeSubmission,
            showingSnooze: showingSnooze,
            showingMailComposer: showingMailComposer,
            selectedMailData: selectedMailData,
            onSnoozeComplete: onSnoozeComplete,
            allSubmissions: allSubmissions
        ))
    }
}

// Quick action buttons for dashboard cells
struct DashboardCellActions: View {
    let submission: Submission
    let onSnooze: () -> Void
    let onEmail: (() -> Void)?
    let onDelete: () -> Void
    
    var body: some View {
        HStack {
            Button(action: onSnooze) {
                Image(systemName: "clock")
                    .foregroundColor(.orange)
            }
            
            if let onEmail = onEmail {
                Button(action: onEmail) {
                    Image(systemName: "envelope")
                        .foregroundColor(.blue)
                }
            }
            
            Button(action: onDelete) {
                Image(systemName: "trash")
                    .foregroundColor(.red)
            }
        }
        .buttonStyle(.plain)
        .font(.title3)
    }
}
