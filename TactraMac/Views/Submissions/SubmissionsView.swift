// TactraMac/Views/Submissions/SubmissionsView.swift — 10 Apr 2026 mac a38
import SwiftUI
import SwiftData

struct SubmissionsView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var notificationManager: NotificationManager
    @EnvironmentObject private var subscriptionManager: SubscriptionManager

    @Query(
        filter: #Predicate<Submission> { $0.isArchived != true },
        sort: \Submission.followUpDate,
        order: .forward
    ) private var submissions: [Submission]

    @State private var selectedSubmission: Submission?
    @State private var sortOption: DashboardSortOption = .followUp
    @State private var searchText = ""
    @State private var submissionToDelete: Submission?
    @State private var showingDeleteConfirm = false
    @State private var showingAddSubmission = false
    @State private var submissionToSnooze: Submission?

    private var sorted: [Submission] {
        switch sortOption {
        case .followUp:
            return submissions.sorted { ($0.followUpDate ?? .distantFuture) < ($1.followUpDate ?? .distantFuture) }
        case .recipient:
            return submissions.sorted { ($0.recipient?.name ?? "") < ($1.recipient?.name ?? "") }
        case .project:
            return submissions.sorted { ($0.script?.title ?? "") < ($1.script?.title ?? "") }
        }
    }

    private var filtered: [Submission] {
        guard !searchText.isEmpty else { return sorted }
        return sorted.filter { $0.matchesSearch(searchText) }
    }

    var body: some View {
        HSplitView {
            listPanel
                .frame(minWidth: 460, idealWidth: 460, maxWidth: 520)
            detailPanel
                .frame(minWidth: 400, maxWidth: .infinity)
        }
        .sheet(item: $submissionToSnooze) { sub in
            MacSnoozeView(submission: sub) { newDate, days, isArchived in
                if isArchived {
                    sub.isArchived = true; sub.archivedDate = Date()
                    sub.followUpDate = nil; sub.followUpDays = nil
                    notificationManager.removeNotification(for: sub)
                } else {
                    sub.followUpDate = newDate
                    sub.followUpDays = days > 0 ? days : nil
                    notificationManager.removeNotification(for: sub)
                    notificationManager.scheduleNotification(for: sub)
                }
                try? modelContext.save()
                submissionToSnooze = nil
            }
        }
        .sheet(isPresented: $showingAddSubmission) {
            MacAddSubmissionView()
                .environmentObject(notificationManager)
                .environmentObject(subscriptionManager)
        }
        .confirmationDialog(
            "Delete Submission",
            isPresented: $showingDeleteConfirm,
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                if let s = submissionToDelete {
                    notificationManager.removeNotification(for: s)
                    modelContext.delete(s)
                    try? modelContext.save()
                    if selectedSubmission?.stableID == s.stableID {
                        selectedSubmission = nil
                    }
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            if let s = submissionToDelete {
                Text("Delete \(s.script?.title ?? "this submission") → \(s.recipient?.name ?? "")? This cannot be undone.")
            }
        }
    }

    // MARK: - List Panel

    private var listPanel: some View {
        VStack(spacing: 0) {
            // Header
            VStack(spacing: 4) {
                Text("Submissions")
                    .font(.avenirLargeTitle)
                    .foregroundColor(.dashboardGold)
                Rectangle()
                    .fill(LinearGradient(colors: [.clear, .dashboardGold, .clear], startPoint: .leading, endPoint: .trailing))
                    .frame(height: 1)
                    .padding(.horizontal, 8)
                Text("\(submissions.count) active")
                    .font(.avenirCaption)
                    .foregroundColor(.secondary)
            }
            .padding(.vertical, 12)

            Divider()

            // Search
            MacSearchBar(text: $searchText, placeholder: "Search")

            Divider()

            // Sort picker
            MacSortPicker(selection: $sortOption)

            Divider()

            // List
            if submissions.isEmpty {
                emptyState
            } else {
                ScrollView {
                    LazyVStack(spacing: 8) {
                        ForEach(filtered) { submission in
                            SubmissionCard(
                                submission: submission,
                                isSelected: selectedSubmission?.stableID == submission.stableID,
                                onSnooze: { submissionToSnooze = submission }
                            )
                            .onTapGesture { selectedSubmission = submission }
                            .contextMenu {
                                Button {
                                    selectedSubmission = submission
                                } label: {
                                    Label("View", systemImage: "eye")
                                }
                                if subscriptionManager.currentTier >= .allPlatforms {
                                    Divider()
                                    Button {
                                        archiveSubmission(submission)
                                    } label: {
                                        Label("Archive", systemImage: "archivebox")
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
                    }
                    .padding(12)
                }
            }
        }
    }

    // MARK: - Detail Panel

    @ViewBuilder
    private var detailPanel: some View {
        if let submission = selectedSubmission {
            MacEditSubmissionView(
                submission: submission,
                onArchive: { selectedSubmission = nil },
                onDelete: {
                    notificationManager.removeNotification(for: submission)
                    modelContext.delete(submission)
                    try? modelContext.save()
                    selectedSubmission = nil
                }
            )
            .environmentObject(notificationManager)
            .environmentObject(subscriptionManager)
            .id(submission.stableID)
        } else {
            VStack(spacing: 12) {
                Image(systemName: "doc.text")
                    .font(.system(size: 48))
                    .foregroundStyle(.secondary)
                Text("Select a submission")
                    .font(.avenirTitle2)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "tray")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)
            Text("No Submissions")
                .font(.avenirTitle2)
                .foregroundStyle(.secondary)
            Text("Click + to add your first submission")
                .font(.avenirSubheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }

    // MARK: - Actions

    private func archiveSubmission(_ submission: Submission) {
        submission.isArchived = true
        submission.archivedDate = Date()
        submission.followUpDate = nil
        submission.followUpDays = nil
        notificationManager.removeNotification(for: submission)
        try? modelContext.save()
        if selectedSubmission?.stableID == submission.stableID {
            selectedSubmission = nil
        }
    }
}

// MARK: - Submission Card

struct SubmissionCard: View {
    let submission: Submission
    let isSelected: Bool
    var onSnooze: (() -> Void)? = nil
    var useStatusColor: Bool = false

    private var followUpInfo: (label: String, color: Color)? {
        guard let date = submission.followUpDate else { return nil }
        let cal = Calendar.current
        let now = Date()
        let isOverdue = date <= now
        let days = cal.dateComponents([.day], from: cal.startOfDay(for: now), to: cal.startOfDay(for: date)).day ?? 0
        let label = isOverdue ? "Overdue" : days == 0 ? "Today" : days == 1 ? "1 day" : "\(days) days"
        let color: Color = isOverdue ? .red : days <= 3 ? .orange : .green
        return (label, color)
    }

    @ViewBuilder
    private var statusBadge: some View {
        Text(submission.statusDisplayName)
            .font(.avenirCaption)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(
                Capsule()
                    .fill(submission.statusColor.opacity(0.85))
            )
            .foregroundColor(.white)
    }

    @ViewBuilder
    private var followUpView: some View {
        if let info = followUpInfo {
            HStack(spacing: 6) {
                if info.color == .red, let snooze = onSnooze {
                    Button(action: snooze) {
                        HStack(spacing: 3) {
                            Image(systemName: "clock.arrow.circlepath")
                                .font(.system(size: 9))
                            Text("SNOOZE").font(.system(size: 9, weight: .bold))
                        }
                        .foregroundColor(.black)
                        .padding(.horizontal, 7).padding(.vertical, 4)
                        .background(Capsule().fill(Color.dashboardGold))
                    }
                    .buttonStyle(.plain)
                }
                HStack(spacing: 4) {
                    Image(systemName: info.color == .red ? "exclamationmark.triangle.fill" : "clock")
                        .font(.avenirCaption)
                        .foregroundColor(fgColor)
                    Text(info.label)
                        .font(.avenirCaption)
                        .foregroundColor(fgColor)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(
                    Capsule()
                        .fill(fgColor.opacity(0.2))
                )
            }
        }
    }

    private var tc: TimeColor { TimeColor.forDate(submission.followUpDate) }
    private var bgColor: Color { useStatusColor ? submission.statusColor : tc.background }
    private var fgColor: Color {
        if useStatusColor {
            let s = submission.status?.lowercased() ?? ""
            switch s {
            case "left message", "sold", "query": return .black
            default: return .white
            }
        }
        return tc.text
    }

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 14)
            .fill(bgColor)
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(isSelected ? Color.white.opacity(0.6) : Color.clear, lineWidth: 2)
            )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(submission.script?.title ?? "Untitled")
                    .font(.avenirHeadline)
                    .foregroundColor(fgColor)
                    .lineLimit(1)
                Spacer()
                statusBadge
            }
            HStack(spacing: 6) {
                RecipientAvatarView(
                    photoData: submission.recipient?.photoData,
                    name: submission.recipient?.name ?? "Unknown",
                    size: 24
                )
                Text(submission.recipient?.name ?? "Unknown")
                    .font(.avenirSubheadline)
                    .foregroundColor(fgColor.opacity(0.85))
                    .lineLimit(1)
                Spacer()
                followUpView
            }
        }
        .padding(12)
        .background(cardBackground)
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
    }
}

// MARK: - Shared Mac UI Components

struct MacSearchBar: View {
    @Binding var text: String
    var placeholder: String = "Search..."

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundColor(text.isEmpty ? .secondary : .dashboardGold)
                .font(.system(size: 13))
            TextField(placeholder, text: $text)
                .font(.avenirBody)
                .foregroundColor(.primary)
            if !text.isEmpty {
                Button { text = "" } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.secondary)
                        .font(.system(size: 13))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(Color.white.opacity(0.06))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.white.opacity(0.1), lineWidth: 1))
        )
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }
}

struct MacSortPicker: View {
    @Binding var selection: DashboardSortOption

    var body: some View {
        HStack(spacing: 0) {
            Text("Sort")
                .font(.avenirCaption)
                .foregroundColor(.secondary)
                .padding(.leading, 12)
                .padding(.trailing, 8)
            HStack(spacing: 4) {
                ForEach(DashboardSortOption.allCases, id: \.self) { option in
                    Button {
                        selection = option
                    } label: {
                        Text(option.rawValue)
                            .font(.avenirCaption)
                            .fontWeight(selection == option ? .semibold : .regular)
                            .foregroundColor(selection == option ? .black : .secondary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(selection == option ? Color.dashboardGold : Color.clear)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(3)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color.white.opacity(0.06))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.white.opacity(0.1), lineWidth: 1))
            )
            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
    }
}
