// Tactra/Views/Dashboard/Groups/ScriptGroupDrillDownView.swift — 05 Apr 2026 a4
import SwiftUI

struct ScriptGroupDrillDownView: View {
    let group: ScriptGroup
    let sortOption: DashboardSortOption
    let hInset: CGFloat
    let onBack: () -> Void
    let onSelectSubmission: (Submission) -> Void
    let onSnooze: (Submission) -> Void
    let onArchive: (Submission) -> Void
    let onDelete: (Submission) -> Void

    @State private var showingEdit = false
    @State private var showingAddSubmission = false

    private var tc: TimeColor {
        let earliest = group.submissions.compactMap { $0.followUpDate }.min()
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
        ScrollView {
            LazyVStack(spacing: 8) {
                // Header pill — tapping goes back
                Button(action: onBack) {
                    HStack(spacing: 0) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 28, weight: .semibold))
                            .foregroundColor(.white)
                        Spacer()
                        VStack(alignment: .center, spacing: 3) {
                            Text(group.script.title ?? "Untitled")
                                .font(.avenirHeadline)
                                .foregroundColor(.white)
                            Text(group.script.format ?? "Unknown")
                                .font(.avenirCaption)
                                .foregroundColor(.white.opacity(0.75))
                        }
                        Spacer()
                        VStack(spacing: 4) {
                            Button {
                                showingAddSubmission = true
                            } label: {
                                Text("Add")
                                    .font(.avenirCaption)
                                    .foregroundColor(.black)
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
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Capsule().fill(Color.white))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(16)
                    .background(
                        RoundedRectangle(cornerRadius: 24)
                            .fill(Color(white: 0.2))
                            .shadow(color: .black.opacity(0.3), radius: 4, x: 0, y: 2)
                    )
                    .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(Color.white.opacity(0.6), lineWidth: 1.5))
                    .clipShape(RoundedRectangle(cornerRadius: 24))
                    .padding(.horizontal, hInset)
                }
                .buttonStyle(.plain)
                .sheet(isPresented: $showingEdit) {
                    EditProjectView(script: group.script)
                }
                .sheet(isPresented: $showingAddSubmission) {
                    AddSubmissionView(preselectedScript: group.script)
                }

                // Submissions
                ForEach(sortedSubmissions) { submission in
                    SwipeActionRow(
                        onTap: { onSelectSubmission(submission) },
                        onSnooze: { onSnooze(submission) },
                        onArchive: { onArchive(submission) },
                        onDelete: { onDelete(submission) }
                    ) {
                        AllSubmissionsRow(
                            submission: submission,
                            onSnooze: { onSnooze(submission) },
                            hInset: hInset
                        )
                    }
                }
            }
            .padding(.vertical, 8)
        }
    }
}
