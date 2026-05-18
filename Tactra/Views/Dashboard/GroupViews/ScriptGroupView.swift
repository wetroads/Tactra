// Tactra/Views/Dashboard/Groups/ScriptGroupView.swift — 05 Apr 2026 a17
import SwiftUI
import SwiftData

struct ScriptGroupView: View {
    let group: ScriptGroup
    let isExpanded: Bool
    let sortOption: DashboardSortOption
    let index: Int
    let totalCount: Int
    let hInset: CGFloat
    let onToggle: () -> Void
    let onSelectSubmission: (Submission) -> Void
    let onSnooze: (Submission) -> Void
    let onArchive: (Submission) -> Void
    let onDelete: (Submission) -> Void
    @State private var showingEdit = false
    @State private var showingAddSubmission = false
    @State private var showingDeleteProject = false
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var notificationManager: NotificationManager

    // Colour based on the earliest upcoming follow-up across all submissions in this group
    private var tc: TimeColor {
        let earliest = group.submissions
            .compactMap { $0.followUpDate }
            .min()
        return TimeColor.forDate(earliest)
    }

    var sortedSubmissions: [Submission] {
        switch sortOption {
        case .followUp:  return group.submissions.sorted { ($0.followUpDate ?? .distantFuture) < ($1.followUpDate ?? .distantFuture) }
        case .recipient: return group.submissions.sorted { ($0.recipient?.name ?? "") < ($1.recipient?.name ?? "") }
        case .project:   return group.submissions.sorted { ($0.script?.title ?? "") < ($1.script?.title ?? "") }
        }
    }

    var body: some View {
        Section {
            SwipeActionRow(
                onTap: {
                    if group.submissions.isEmpty {
                        showingEdit = true
                    } else {
                        onToggle()
                    }
                },
                onSnooze: nil,
                onArchive: nil,
                onDelete: { showingDeleteProject = true }
            ) {
                HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(group.script.title ?? "Untitled")
                                .font(.avenirHeadline)
                                .foregroundColor(tc.text)
                            Text(group.script.format ?? "Unknown")
                                .font(.avenirCaption)
                                .foregroundColor(tc.text.opacity(0.75))
                        }

                        Spacer()

                        Text("\(group.submissions.count)")
                            .font(.avenirHeadline)
                            .foregroundColor(tc.text)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(tc.text.opacity(0.2)))

                        VStack(spacing: 4) {
                            Button {
                                showingAddSubmission = true
                            } label: {
                                Text("Add")
                                    .font(.avenirCaption)
                                    .foregroundColor(.black)
                                    .frame(minWidth: 44)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Capsule().fill(Color.white))
                            }
                            .buttonStyle(.plain)

                            Button {
                                showingEdit = true
                            } label: {
                                Text("Edit")
                                    .font(.avenirCaption)
                                    .foregroundColor(.black)
                                    .frame(minWidth: 44)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Capsule().fill(Color.white))
                            }
                            .buttonStyle(.plain)
                        }

                        Image(systemName: "chevron.right")
                            .font(.avenirCaption)
                            .foregroundColor(tc.text.opacity(0.7))
                            .padding(.leading, 4)
                    }
                    .padding()
                    .background(
                        RoundedRectangle(cornerRadius: 24)
                            .fill(tc.background)
                            .shadow(color: tc.background.opacity(0.3), radius: 4, x: 0, y: 2)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 24))
                    .padding(.horizontal, hInset)
            }
            .sheet(isPresented: $showingEdit) {
                EditProjectView(script: group.script)
            }
            .sheet(isPresented: $showingAddSubmission) {
                AddSubmissionView(preselectedScript: group.script)
            }
            .sheet(isPresented: $showingDeleteProject) {
                DeleteConfirmSheet(
                    title: "Delete Project",
                    message: "Delete \(group.script.title ?? "this project") and all its submissions?",
                    detail: "This cannot be undone.",
                    icon: "film",
                    onDelete: {
                        for submission in group.script.submissions ?? [] {
                            notificationManager.removeNotification(for: submission)
                            modelContext.delete(submission)
                        }
                        modelContext.delete(group.script)
                        try? modelContext.save()
                    }
                )
                .presentationDetents([.height(320)])
                .presentationDragIndicator(.visible)
            }
        }
    }
}
