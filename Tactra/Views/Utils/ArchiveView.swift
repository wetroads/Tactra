// Tactra/Views/Utils/ArchiveView.swift — 26 Mar 2026 a1
import SwiftUI
import SwiftData

struct ArchiveView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(filter: #Predicate<Submission> { submission in
        submission.isArchived == true
    }, sort: \Submission.archivedDate, order: .reverse) private var archivedSubmissions: [Submission]

    @State private var selectedSubmission: Submission?
    @State private var submissionToDelete: Submission?
    @State private var showingDeleteConfirm = false

    var body: some View {
        NavigationStack {
            Group {
                if archivedSubmissions.isEmpty {
                    ContentUnavailableView(
                        "No Archived Submissions",
                        systemImage: "archivebox",
                        description: Text("Submissions you archive will appear here")
                    )
                } else {
                    List {
                        ForEach(archivedSubmissions) { submission in
                            Button {
                                selectedSubmission = submission
                            } label: {
                                VStack(alignment: .leading, spacing: 6) {
                                    HStack {
                                        Text(submission.script?.title ?? "Unknown Script")
                                            .font(.avenirHeadline)
                                            .foregroundColor(.secondary)
                                        Spacer()
                                        Text("Archived")
                                            .font(.avenirCaption)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(Color.gray.opacity(0.2))
                                            .foregroundColor(.gray)
                                            .clipShape(Capsule())
                                    }
                                    HStack {
                                        Text("→ \(submission.recipient?.name ?? "Unknown")")
                                            .font(.avenirSubheadline)
                                            .foregroundStyle(.secondary)
                                        Spacer()
                                        if let date = submission.archivedDate {
                                            Text(date.formatted(date: .abbreviated, time: .omitted))
                                                .font(.avenirCaption2)
                                                .foregroundStyle(.tertiary)
                                        }
                                    }
                                }
                                .padding(.vertical, 4)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    submissionToDelete = submission
                                    showingDeleteConfirm = true
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                                Button {
                                    submission.isArchived = false
                                    submission.archivedDate = nil
                                    try? submission.modelContext?.save()
                                } label: {
                                    Label("Restore", systemImage: "arrow.uturn.backward")
                                }
                                .tint(.green)
                            }
                        }
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    VStack(spacing: 2) {
                        Text("Archive")
                            .font(.avenirLargeTitle)
                            .foregroundColor(.gray)
                        Rectangle()
                            .fill(LinearGradient(colors: [.clear, .gray, .clear], startPoint: .leading, endPoint: .trailing))
                            .frame(height: 1)
                            .padding(.horizontal, 8)
                    }
                }
            }
            .sheet(item: $selectedSubmission) { submission in
                NavigationStack {
                    EditSubmissionView(submission: submission)
                }
            }
            .sheet(isPresented: $showingDeleteConfirm) {
                ConfirmSheet(
                    title: "Delete Submission",
                    message: "Permanently delete \(submissionToDelete?.script?.title ?? "this submission") → \(submissionToDelete?.recipient?.name ?? "")?\n\nThis cannot be undone.",
                    confirmLabel: "Delete",
                    confirmColor: .red,
                    icon: "trash"
                ) {
                    if let s = submissionToDelete {
                        modelContext.delete(s)
                        try? modelContext.save()
                    }
                    submissionToDelete = nil
                }
            }
        }
    }
}
