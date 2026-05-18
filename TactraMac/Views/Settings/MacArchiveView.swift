// TactraMac/Views/Settings/MacArchiveView.swift — 08 Apr 2026 mac a7
import SwiftUI
import SwiftData

struct MacArchiveView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var notificationManager: NotificationManager
    @EnvironmentObject private var subscriptionManager: SubscriptionManager

    @Query(
        filter: #Predicate<Submission> { $0.isArchived == true },
        sort: \Submission.archivedDate,
        order: .reverse
    ) private var archivedSubmissions: [Submission]

    @State private var selectedSubmission: Submission?
    @State private var submissionToDelete: Submission?
    @State private var showingDeleteConfirm = false
    @State private var searchText = ""

    private var filteredSubmissions: [Submission] {
        guard !searchText.isEmpty else { return archivedSubmissions }
        return archivedSubmissions.filter { $0.matchesSearch(searchText) }
    }

    var body: some View {
        HSplitView {
            listPanel
                .frame(minWidth: 260, idealWidth: 320, maxWidth: 420)
            detailPanel
                .frame(minWidth: 400, maxWidth: .infinity)
        }
        .confirmationDialog("Delete Submission", isPresented: $showingDeleteConfirm, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                if let s = submissionToDelete {
                    modelContext.delete(s)
                    try? modelContext.save()
                    if selectedSubmission?.stableID == s.stableID { selectedSubmission = nil }
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            if let s = submissionToDelete {
                Text("Permanently delete \(s.script?.title ?? "this submission") → \(s.recipient?.name ?? "")? This cannot be undone.")
            }
        }
    }

    // MARK: - List

    private var listPanel: some View {
        VStack(spacing: 0) {
            VStack(spacing: 4) {
                Text("Archive")
                    .font(.avenirLargeTitle)
                    .foregroundColor(.gray)
                Rectangle()
                    .fill(LinearGradient(colors: [.clear, .gray, .clear], startPoint: .leading, endPoint: .trailing))
                    .frame(height: 1).padding(.horizontal, 8)
                Text("\(archivedSubmissions.count) archived")
                    .font(.avenirCaption).foregroundColor(.secondary)
            }
            .padding(.vertical, 12)

            Divider()

            TextField("Search", text: $searchText)
                .textFieldStyle(.roundedBorder)
                .padding(.horizontal, 12).padding(.vertical, 8)

            Divider()

            if archivedSubmissions.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "archivebox")
                        .font(.system(size: 48)).foregroundStyle(.secondary)
                    Text("No Archived Submissions")
                        .font(.avenirTitle2).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 8) {
                        ForEach(filteredSubmissions) { submission in
                            archivedCard(submission)
                                .onTapGesture { selectedSubmission = submission }
                                .contextMenu {
                                    Button {
                                        submission.isArchived = false
                                        submission.archivedDate = nil
                                        try? modelContext.save()
                                        if selectedSubmission?.stableID == submission.stableID {
                                            selectedSubmission = nil
                                        }
                                    } label: {
                                        Label("Restore", systemImage: "arrow.uturn.backward")
                                    }
                                    Button(role: .destructive) {
                                        submissionToDelete = submission
                                        showingDeleteConfirm = true
                                    } label: {
                                        Label("Delete", systemImage: "trash")
                                    }
                                }
                        }
                    }
                    .padding(12)
                }
            }
        }
    }

    // MARK: - Detail

    @ViewBuilder
    private var detailPanel: some View {
        if let submission = selectedSubmission {
            MacEditSubmissionView(
                submission: submission,
                onArchive: { selectedSubmission = nil },
                onDelete: { selectedSubmission = nil },
                expandTimeline: true
            )
            .environmentObject(notificationManager)
            .environmentObject(subscriptionManager)
            .id(submission.stableID)
        } else {
            VStack(spacing: 12) {
                Image(systemName: "archivebox")
                    .font(.system(size: 48)).foregroundStyle(.secondary)
                Text("Select a submission")
                    .font(.avenirTitle2).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    // MARK: - Card

    private func archivedCard(_ submission: Submission) -> some View {
        let isSelected = selectedSubmission?.stableID == submission.stableID
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(submission.script?.title ?? "Untitled")
                    .font(.avenirHeadline)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                Spacer()
                Text("Archived")
                    .font(.avenirCaption)
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(Capsule().fill(Color.gray.opacity(0.2)))
                    .foregroundColor(.gray)
            }
            HStack {
                Text("→ \(submission.recipient?.name ?? "Unknown")")
                    .font(.avenirSubheadline).foregroundStyle(.secondary)
                Spacer()
                if let date = submission.archivedDate {
                    Text(date.formatted(date: .abbreviated, time: .omitted))
                        .font(.avenirCaption).foregroundStyle(.secondary)
                }
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(isSelected ? Color.gray.opacity(0.15) : Color(.windowBackgroundColor).opacity(0.6))
                .overlay(RoundedRectangle(cornerRadius: 14)
                    .stroke(isSelected ? Color.gray.opacity(0.5) : Color.white.opacity(0.08), lineWidth: 1))
        )
        .contentShape(Rectangle())
    }
}
