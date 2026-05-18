// Tactra/Views/Dashboard/GroupViews/DashboardTimeCardView.swift — 04 Apr 2026 a33
import SwiftUI
import SwiftData

struct DashboardTimeCardView: View {
    let groups: [TimeGroup]
    let sortOption: DashboardSortOption
    let hInset: CGFloat
    let onSelectSubmission: (Submission) -> Void
    let onSnooze: (Submission) -> Void
    let onArchive: (Submission) -> Void
    let onDelete: (Submission) -> Void
    let onSwipeLeft: () -> Void
    let onSwipeRight: () -> Void

    @State private var selectedGroup: TimeGroup? = nil

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 8) {
                ForEach(groups, id: \.period) { group in
                    TimeCardRow(group: group, hInset: hInset) {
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
            TimeGroupSheetView(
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

// MARK: - Individual card row

struct TimeCardRow: View {
    let group: TimeGroup
    let hInset: CGFloat
    let onTap: () -> Void

    private func colorForPeriod(_ period: TimePeriod) -> Color {
        switch period {
        case .overdue:   return .red
        case .today:     return .orange
        case .tomorrow:  return .yellow
        case .thisWeek:  return .scriptBlue
        case .nextWeek:  return .recipientGreen
        case .thisMonth: return .purple
        case .nextMonth: return .teal
        case .future:    return Color(white: 0.25)
        }
    }

    private func iconForPeriod(_ period: TimePeriod) -> String {
        switch period {
        case .overdue:   return "exclamationmark.triangle.fill"
        case .today:     return "clock.fill"
        case .tomorrow:  return "sunrise.fill"
        case .thisWeek:  return "calendar"
        case .nextWeek:  return "calendar.badge.plus"
        case .thisMonth: return "calendar.circle"
        case .nextMonth: return "calendar.circle.fill"
        case .future:    return "arrow.forward.circle"
        }
    }

    private func textColorForPeriod(_ period: TimePeriod) -> Color {
        switch period {
        case .tomorrow: return .black
        default: return .white
        }
    }

    var body: some View {
        let color = colorForPeriod(group.period)
        let textColor = textColorForPeriod(group.period)
        Button(action: onTap) {
            HStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(textColor.opacity(0.2))
                        .frame(width: 48, height: 48)
                    Image(systemName: iconForPeriod(group.period))
                        .font(.system(size: 20))
                        .foregroundColor(textColor)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(group.period.rawValue)
                        .font(.avenirHeadline)
                        .foregroundColor(textColor)
                    Text(group.submissions.count == 1 ? "1 submission" : "\(group.submissions.count) submissions")
                        .font(.avenirCaption)
                        .foregroundColor(textColor.opacity(0.75))
                }

                Spacer()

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
                    .fill(color)
                    .shadow(color: color.opacity(0.3), radius: 4, x: 0, y: 2)
            )
            .clipShape(RoundedRectangle(cornerRadius: 24))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Sheet showing submissions for a time group

struct TimeGroupSheetView: View {
    let group: TimeGroup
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

    private func colorForPeriod(_ period: TimePeriod) -> Color {
        switch period {
        case .overdue:   return .red
        case .today:     return .orange
        case .tomorrow:  return .yellow
        case .thisWeek:  return .scriptBlue
        case .nextWeek:  return .recipientGreen
        case .thisMonth: return .purple
        case .nextMonth: return .teal
        case .future:    return Color(white: 0.25)
        }
    }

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
                            StatusColoredRow(
                                submission: submission,
                                onSnooze: { snoozeSubmission = submission }
                            )
                        }
                    }
                }
                .padding(.vertical, 8)
            }
            .navigationTitle(group.period.rawValue)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .font(.avenirBody)
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(Capsule().fill(colorForPeriod(group.period)))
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

// MARK: - Status-coloured row for time sheet (colours by status, not time)

private struct StatusColoredRow: View {
    let submission: Submission
    var onSnooze: (() -> Void)? = nil

    private var scriptTitle: String { submission.script?.title ?? "Untitled" }
    private var recipientName: String { submission.recipient?.name ?? "Unknown" }
    private var bgColor: Color { submission.statusColor }

    private var textColor: Color {
        let s = submission.status?.lowercased() ?? ""
        switch s {
        case "left message", "sold", "query": return .black
        default: return .white
        }
    }

    private var isOverdue: Bool {
        guard let d = submission.followUpDate else { return false }
        return d <= Date()
    }

    private var daysUntilAction: Int {
        guard let d = submission.followUpDate else { return 999 }
        let cal = Calendar.current
        return cal.dateComponents([.day],
            from: cal.startOfDay(for: Date()),
            to: cal.startOfDay(for: d)).day ?? 999
    }

    private var pillLabel: String {
        if isOverdue            { return "OVERDUE" }
        if daysUntilAction == 0 { return "TODAY" }
        return "\(daysUntilAction) days"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center) {
                Text(scriptTitle)
                    .font(.avenirHeadline)
                    .foregroundColor(textColor)
                Spacer()
                Text(submission.statusDisplayName)
                    .font(.avenirCaption)
                    .fontWeight(.medium)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(textColor.opacity(0.2)))
                    .foregroundStyle(textColor)
            }
            HStack {
                HStack(spacing: 8) {
                    RecipientAvatarView(
                        photoData: submission.recipient?.photoData,
                        name: recipientName,
                        size: 24
                    )
                    Text(recipientName)
                        .font(.avenirSubheadline)
                        .foregroundStyle(textColor.opacity(0.85))
                        .lineLimit(1)
                }
                Spacer()
                if isOverdue, let snooze = onSnooze {
                    Button(action: snooze) {
                        HStack(spacing: 4) {
                            Image(systemName: "clock.arrow.circlepath").font(.system(size: 11))
                            Text("SNOOZE").font(.system(size: 11, weight: .bold))
                        }
                        .foregroundColor(.black)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(Color.dashboardGold))
                    }
                    .buttonStyle(.plain)
                }
                if submission.followUpDate != nil {
                    Label(pillLabel, systemImage: isOverdue ? "exclamationmark.triangle.fill" : "clock.fill")
                        .font(.avenirCaption)
                        .fontWeight(.medium)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(textColor.opacity(0.2)))
                        .foregroundStyle(textColor)
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 24)
                .fill(bgColor)
                .shadow(color: bgColor.opacity(0.3), radius: 4, x: 0, y: 2)
        )
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .padding(.horizontal, 12)
    }
}

// TimeGroup is already Identifiable via DashboardGrouping.swift
