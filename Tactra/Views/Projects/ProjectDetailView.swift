// Tactra/Views/Projects/ProjectDetailView.swift — 24 Apr 2026 a13
import SwiftUI
import SwiftData

struct ProjectDetailView: View {
    @Bindable var script: Script
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var notificationManager: NotificationManager
    @State private var showingEditSheet = false
    @State private var showingDeleteAlert = false
    @State private var scriptForSubmission: Script? = nil
    @State private var selectedSubmission: Submission?
    @State private var snoozeSubmission: Submission?
    @State private var submissionToDelete: Submission?
    @State private var showingDeleteConfirm = false

    private var submissions: [Submission] {
        return script.submissions ?? []
    }

    private var sortedSubmissions: [Submission] {
        return submissions.sorted { first, second in
            let firstDate = first.submittedDate ?? Date.distantPast
            let secondDate = second.submittedDate ?? Date.distantPast
            return firstDate > secondDate
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(
                    colors: [
                        Color.scriptBlue.opacity(0.03),
                        Color.dashboardGold.opacity(0.03),
                        Color.clear
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                VStack(spacing: 0) {
                    ScrollView {
                        LazyVStack(spacing: 16) {
                            // Project Info Tile
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Project Details")
                                    .font(.avenirTitle2)
                                    .foregroundColor(.scriptBlue)

                                Divider()

                                LabeledContent("Title", value: script.title ?? "Untitled")
                                    .font(.avenirBody)

                                LabeledContent("Format", value: script.format ?? "Unknown")
                                    .font(.avenirBody)

                                if let date = script.createdAt {
                                    LabeledContent("Created", value: date.formatted(date: .abbreviated, time: .shortened))
                                        .font(.avenirBody)
                                }
                            }
                            .padding()
                            .background(
                                RoundedRectangle(cornerRadius: 20)
                                    .fill(.ultraThinMaterial)
                                    .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 4)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 20)
                                    .stroke(Color.white.opacity(0.3), lineWidth: 1)
                            )
                            .padding(.horizontal, 16)

                            if !submissions.isEmpty {
                                // New Submission row — only shown when submissions exist
                                Button {
                                    scriptForSubmission = script
                                } label: {
                                    HStack {
                                        Image(systemName: "plus.circle.fill")
                                            .font(.title2)
                                            .foregroundColor(.dashboardGold)
                                        Text("New Submission")
                                            .font(.avenirHeadline)
                                            .foregroundColor(.dashboardGold)
                                        Spacer()
                                        Image(systemName: "chevron.right")
                                            .font(.avenirCaption)
                                            .foregroundColor(.secondary)
                                    }
                                    .padding()
                                    .background(
                                        RoundedRectangle(cornerRadius: 20)
                                            .fill(.ultraThinMaterial)
                                            .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 4)
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 20)
                                            .stroke(Color.dashboardGold.opacity(0.3), lineWidth: 1)
                                    )
                                }
                                .buttonStyle(.plain)
                                .padding(.horizontal, 16)

                                HStack {
                                    Text("Submissions")
                                        .font(.avenirHeadline)
                                        .foregroundColor(.dashboardGold)
                                    Spacer()
                                    Text("\(submissions.count) total")
                                        .font(.avenirCaption)
                                        .foregroundColor(.secondary)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(
                                            Capsule()
                                                .fill(Color.dashboardGold.opacity(0.15))
                                        )
                                }
                                .padding(.horizontal, 16)

                                ForEach(sortedSubmissions) { submission in
                                    SwipeActionRow(
                                        onTap: { selectedSubmission = submission },
                                        onSnooze: { snoozeSubmission = submission },
                                        onArchive: { snoozeSubmission = submission },
                                        onDelete: { submissionToDelete = submission; showingDeleteConfirm = true }
                                    ) {
                                        SubmissionTile(submission: submission)
                                    }
                                    .padding(.horizontal, 16)
                                }
                            } else {
                                Button {
                                    scriptForSubmission = script
                                } label: {
                                    VStack(spacing: 12) {
                                        Image(systemName: "plus.circle.fill")
                                            .font(.system(size: 40))
                                            .foregroundColor(.dashboardGold)
                                        Text("New Submission")
                                            .font(.avenirHeadline)
                                            .foregroundColor(.dashboardGold)
                                        Text("Tap to add a submission for this project")
                                            .font(.avenirCaption)
                                            .foregroundColor(.secondary)
                                            .multilineTextAlignment(.center)
                                    }
                                    .padding(.vertical, 40)
                                    .padding(.horizontal, 20)
                                    .frame(maxWidth: .infinity)
                                    .background(
                                        RoundedRectangle(cornerRadius: 20)
                                            .fill(.ultraThinMaterial)
                                            .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 4)
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 20)
                                            .stroke(Color.dashboardGold.opacity(0.3), lineWidth: 1)
                                    )
                                }
                                .buttonStyle(.plain)
                                .padding(.horizontal, 16)
                            }
                        }
                        .padding(.vertical, 16)
                    }

                    // Delete pill pinned to bottom
                    Button {
                        showingDeleteAlert = true
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "trash")
                            Text("Delete Project")
                                .font(.avenirBody)
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Capsule().fill(Color.red))
                        .padding(.horizontal, 24)
                        .padding(.bottom, 12)
                    }
                    .buttonStyle(.plain)
                }
            }
            .navigationDestination(item: $selectedSubmission) { submission in
                EditSubmissionView(submission: submission)
            }
            .navigationTitle(script.title ?? "Project Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingEditSheet = true
                    } label: {
                        Text("Edit")
                            .font(.avenirBody)
                            .foregroundColor(.scriptBlue)
                    }
                }
            }
            .sheet(isPresented: $showingEditSheet) {
                EditProjectView(script: script)
            }
            .sheet(item: $scriptForSubmission) { s in
                AddSubmissionView(preselectedScript: s)
            }
            .sheet(isPresented: $showingDeleteAlert) {
                DeleteConfirmSheet(
                    title: "Delete Project",
                    message: "Delete \(script.title ?? "this project") and all its submissions?",
                    detail: "This cannot be undone.",
                    icon: "film",
                    onDelete: { deleteProject() }
                )
                .presentationDetents([.height(320)])
                .presentationDragIndicator(.visible)
            }
            .sheet(item: $snoozeSubmission) { submission in
                SnoozeView(submission: submission) { newDate, days, isArchived in
                    notificationManager.removeNotification(for: submission)
                    if isArchived {
                        submission.isArchived = true
                        submission.archivedDate = Date()
                        submission.followUpDate = nil
                        submission.followUpDays = nil
                    } else {
                        submission.followUpDate = newDate
                        submission.followUpDays = days
                        submission.isArchived = false
                        submission.archivedDate = nil
                        notificationManager.scheduleNotification(for: submission)
                    }
                    try? submission.modelContext?.save()
                    snoozeSubmission = nil
                }
            }
            .alert("Confirm Delete", isPresented: $showingDeleteConfirm) {
                Button("Cancel", role: .cancel) { submissionToDelete = nil }
                Button("Delete", role: .destructive) {
                    if let s = submissionToDelete {
                        notificationManager.removeNotification(for: s)
                        s.modelContext?.delete(s)
                    }
                    submissionToDelete = nil
                }
            }
        }
    }

    private func deleteProject() {
        for submission in script.submissions ?? [] {
            notificationManager.removeNotification(for: submission)
        }
        modelContext.delete(script)
        dismiss()
    }
}

// MARK: - Reusable styled delete confirmation sheet
struct DeleteConfirmSheet: View {
    let title: String
    let message: String
    let detail: String
    let icon: String
    var confirmLabel: String = "Delete"
    var confirmColor: Color = .red
    let onDelete: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Image(systemName: icon)
                    .font(.system(size: 40))
                    .foregroundColor(confirmColor)
                    .padding(.top, 32)
                Text(title)
                    .font(.avenirTitle2)
                    .foregroundColor(.primary)
                    .multilineTextAlignment(.center)
                VStack(spacing: 6) {
                    Text(message)
                        .font(.avenirBody)
                        .foregroundColor(.primary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(detail)
                        .font(.avenirBody)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 8)
                HStack(spacing: 12) {
                    Button {
                        dismiss()
                    } label: {
                        Text("Cancel")
                            .font(.avenirBody)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Capsule().fill(Color.scriptBlue))
                    }
                    .buttonStyle(.plain)
                    Button {
                        dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                            onDelete()
                        }
                    } label: {
                        Text(confirmLabel)
                            .font(.avenirBody)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Capsule().fill(confirmColor))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 24)
                .padding(.top, 8)
                .padding(.bottom, 40)
            }
            .padding(.horizontal, 24)
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationBackground(.regularMaterial)
    }
}

// MARK: - SubmissionTile
struct SubmissionTile: View {
    let submission: Submission

    private var recipientName: String {
        submission.recipient?.name ?? "Unknown"
    }

    private var statusColor: Color {
        switch submission.status?.lowercased() {
        case "submitted": return .blue
        case "discussing": return .green
        case "passed": return .gray
        case "meeting set": return .orange
        case "optioned": return .purple
        case "assistant read": return .teal
        case "coverage done": return .brown
        case "exec read": return .indigo
        case "negotiating": return .pink
        default: return .secondary
        }
    }

    private var daysUntilText: String {
        guard let date = submission.followUpDate else { return "No follow-up" }
        let cal = Calendar.current
        let days = cal.dateComponents([.day], from: cal.startOfDay(for: Date()), to: cal.startOfDay(for: date)).day ?? 0
        if days < 0 { return "Overdue by \(abs(days))" }
        if days == 0 { return "Today" }
        if days == 1 { return "Tomorrow" }
        return "\(days) days"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(recipientName)
                    .font(.avenirHeadline)
                    .foregroundColor(.primary)
                    .lineLimit(1)
                Spacer()
                Text(submission.statusDisplayName)
                    .font(.avenirCaption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(
                        Capsule()
                            .fill(statusColor.opacity(0.15))
                            .overlay(
                                Capsule()
                                    .stroke(statusColor.opacity(0.3), lineWidth: 1)
                            )
                    )
                    .foregroundColor(statusColor)
            }

            if let draft = submission.draftNumber {
                HStack {
                    Label("v\(draft)", systemImage: "doc.badge.clock")
                        .font(.avenirSubheadline)
                        .foregroundColor(.secondary)
                    Spacer()
                }
            }

            HStack {
                Spacer()
                Label(daysUntilText, systemImage: "clock")
                    .font(.avenirCaption2)
                    .foregroundColor(daysUntilText.contains("Overdue") ? .red : .orange)
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.ultraThinMaterial)
                .shadow(color: .black.opacity(0.05), radius: 5, x: 0, y: 2)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.white.opacity(0.3), lineWidth: 1)
        )
    }
}
