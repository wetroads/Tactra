// Tactra/Views/Dashboard/GroupViews/DashboardStatusCardView.swift — 04 Apr 2026 a30
import SwiftUI
import SwiftData

struct DashboardStatusCardView: View {
    let groups: [StatusGroup]
    let sortOption: DashboardSortOption
    let hInset: CGFloat
    let onSelectSubmission: (Submission) -> Void
    let onSnooze: (Submission) -> Void
    let onArchive: (Submission) -> Void
    let onDelete: (Submission) -> Void
    let onSwipeLeft: () -> Void
    let onSwipeRight: () -> Void

    @State private var selectedGroup: StatusGroup? = nil

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 8) {
                ForEach(groups, id: \.status) { group in
                    StatusCardRow(group: group, hInset: hInset) {
                        if group.submissions.count == 1 {
                            onSelectSubmission(group.submissions[0])
                        } else {
                            selectedGroup = group
                        }
                    }
                }
            }
            .padding(.vertical, 8)
        }
        .simultaneousGesture(
            DragGesture(minimumDistance: 30, coordinateSpace: .local)
                .onEnded { value in
                    let isHorizontal = abs(value.translation.width) > abs(value.translation.height) * 1.5
                    let startX = value.startLocation.x
                    let screenWidth = UIScreen.main.bounds.width
                    let edgeZone: CGFloat = screenWidth * 0.15
                    let isMidScreen = startX > edgeZone && startX < (screenWidth - edgeZone)
                    guard isHorizontal && isMidScreen else { return }
                    if value.translation.width < -80 { onSwipeLeft() }
                    else if value.translation.width > 80 { onSwipeRight() }
                }
        )
        .sheet(item: $selectedGroup) { group in
            StatusGroupSheetView(
                group: group,
                sortOption: sortOption,
                onSelectSubmission: { submission in
                    selectedGroup = nil
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                        onSelectSubmission(submission)
                    }
                },
                onSnooze: { _ in },
                onArchive: { onArchive($0); selectedGroup = nil },
                onDelete: { onDelete($0); selectedGroup = nil }
            )
        }
    }
}

// MARK: - Individual status card row

struct StatusCardRow: View {
    let group: StatusGroup
    let hInset: CGFloat
    let onTap: () -> Void

    // Light backgrounds need dark text
    private var textColor: Color {
        switch group.status.lowercased() {
        case "left message", "sold", "query": return .black
        default: return .white
        }
    }

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 16) {
                // Left circle indicator
                ZStack {
                    Circle()
                        .fill(textColor.opacity(0.2))
                        .frame(width: 48, height: 48)
                    Circle()
                        .fill(textColor)
                        .frame(width: 14, height: 14)
                }

                // Title + subtitle
                VStack(alignment: .leading, spacing: 3) {
                    Text(group.displayName)
                        .font(.avenirHeadline)
                        .foregroundColor(textColor)
                    Text(group.submissions.count == 1 ? "1 submission" : "\(group.submissions.count) submissions")
                        .font(.avenirCaption)
                        .foregroundColor(textColor.opacity(0.75))
                }

                Spacer()

                // Count badge
                Text("\(group.submissions.count)")
                    .font(.avenirTitle2)
                    .foregroundColor(textColor)
                    .frame(minWidth: 36, minHeight: 36)
                    .background(
                        RoundedRectangle(cornerRadius: 10)
                            .fill(textColor.opacity(0.2))
                    )

                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(textColor.opacity(0.7))
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 24)
                    .fill(group.color)
                    .shadow(color: group.color.opacity(0.3), radius: 4, x: 0, y: 2)
            )
            .clipShape(RoundedRectangle(cornerRadius: 24))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Sheet showing submissions for a status group

struct StatusGroupSheetView: View {
    let group: StatusGroup
    let sortOption: DashboardSortOption
    let onSelectSubmission: (Submission) -> Void
    let onSnooze: (Submission) -> Void
    let onArchive: (Submission) -> Void
    let onDelete: (Submission) -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var notificationManager: NotificationManager
    @State private var snoozeSubmission: Submission? = nil
    @State private var snoozedIDs: Set<PersistentIdentifier> = []

    var sortedSubmissions: [Submission] {
        let filtered = group.submissions.filter { !snoozedIDs.contains($0.persistentModelID) }
        switch sortOption {
        case .followUp:  return filtered.sorted { ($0.followUpDate ?? .distantFuture) < ($1.followUpDate ?? .distantFuture) }
        case .recipient: return filtered.sorted { ($0.recipient?.name ?? "") < ($1.recipient?.name ?? "") }
        case .project:   return filtered.sorted { ($0.script?.title ?? "") < ($1.script?.title ?? "") }
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(sortedSubmissions) { submission in
                        SwipeActionRow(
                            onTap: { onSelectSubmission(submission) },
                            onSnooze: { snoozeSubmission = submission },
                            onArchive: { onArchive(submission) },
                            onDelete: { onDelete(submission) }
                        ) {
                            AllSubmissionsRow(submission: submission)
                        }
                    }
                }
                .padding(.vertical, 8)
            }
            .navigationTitle(group.displayName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .font(.avenirBody)
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(Capsule().fill(group.color))
                }
            }
            .softBackground()
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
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
                try? modelContext.save()
                notificationManager.updateBadgeCount(for: [])
                snoozedIDs.insert(submission.persistentModelID)
                snoozeSubmission = nil
                if sortedSubmissions.isEmpty { dismiss() }
            }
        }
    }
}

// StatusGroup is already Identifiable via DashboardGrouping.swift
