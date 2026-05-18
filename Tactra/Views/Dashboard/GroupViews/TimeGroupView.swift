// Tactra/Views/Dashboard/GroupViews/TimeGroupView.swift — 04 Apr 2026 a12
import SwiftUI
import SwiftData

// MARK: - Follow-up badge subview
struct TimeFollowUpBadge: View {
    let followUpDate: Date

    // Time-precise: overdue the moment the clock passes followUpDate
    private var isOverdue: Bool { followUpDate <= Date() }

    private var days: Int {
        let cal = Calendar.current
        let todayStart = cal.startOfDay(for: Date())
        let followUpStart = cal.startOfDay(for: followUpDate)
        return cal.dateComponents([.day], from: todayStart, to: followUpStart).day ?? 0
    }

    private var label: String {
        if isOverdue { return "Overdue" }
        if days == 0 { return "Today" }
        if days == 1 { return "1 day" }
        return "\(days) days"
    }

    private var color: Color {
        isOverdue ? .red : days <= 3 ? .orange : .green
    }

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: isOverdue ? "exclamationmark.triangle.fill" : "clock")
                .font(.avenirCaption)
                .foregroundColor(color)
            Text(label)
                .font(.avenirSubheadline)
                .foregroundColor(color)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            Capsule()
                .fill(color.opacity(0.15))
                .overlay(
                    Capsule()
                        .stroke(color.opacity(0.3), lineWidth: 1)
                )
        )
    }
}

// MARK: - Submission row card subview
struct TimeSubmissionCard: View {
    let submission: Submission
    var onSnooze: (() -> Void)? = nil

    private var isOverdue: Bool {
        guard let d = submission.followUpDate else { return false }
        return d <= Date()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(submission.script?.title ?? "Untitled")
                        .font(.avenirHeadline)
                        .foregroundColor(.scriptBlue)
                        .lineLimit(1)
                    HStack(spacing: 8) {
                        RecipientAvatarView(
                            photoData: submission.recipient?.photoData,
                            name: submission.recipient?.name ?? "Unknown",
                            size: 24
                        )
                        Text(submission.recipient?.name ?? "Unknown")
                            .font(.avenirSubheadline)
                            .foregroundColor(.secondary)
                    }
                }
                Spacer()
                Text(submission.statusDisplayName)
                    .font(.avenirCaption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(
                        Capsule()
                            .fill(submission.statusColor.opacity(0.15))
                            .overlay(
                                Capsule()
                                    .stroke(submission.statusColor.opacity(0.3), lineWidth: 1)
                            )
                    )
                    .foregroundColor(submission.statusColor)
            }

            HStack {
                if isOverdue, let snooze = onSnooze {
                    Button(action: snooze) {
                        HStack(spacing: 4) {
                            Image(systemName: "clock.arrow.circlepath")
                                .font(.system(size: 11))
                            Text("SNOOZE")
                                .font(.system(size: 11, weight: .bold))
                        }
                        .foregroundColor(.black)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(Color.dashboardGold))
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
                if let followUpDate = submission.followUpDate {
                    TimeFollowUpBadge(followUpDate: followUpDate)
                }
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

// MARK: - Main view
struct TimeGroupView: View {
    let group: TimeGroup
    let isExpanded: Bool
    let sortOption: DashboardSortOption
    let hInset: CGFloat
    let onToggle: () -> Void
    let onSelectSubmission: ((Submission) -> Void)?
    let onSnooze: ((Submission) -> Void)?
    let onArchive: ((Submission) -> Void)?
    let onDelete: ((Submission) -> Void)?

    var sortedSubmissions: [Submission] {
        switch sortOption {
        case .followUp:
            return group.submissions.sorted {
                ($0.followUpDate ?? .distantFuture) < ($1.followUpDate ?? .distantFuture)
            }
        case .recipient:
            return group.submissions.sorted {
                ($0.recipient?.name ?? "") < ($1.recipient?.name ?? "")
            }
        case .project:
            return group.submissions.sorted {
                ($0.script?.title ?? "") < ($1.script?.title ?? "")
            }
        }
    }

    private func colorForPeriod(_ period: TimePeriod) -> Color {
        switch period {
        case .overdue:   return .red
        case .today:     return .orange
        case .tomorrow:  return .yellow
        case .thisWeek:  return .scriptBlue
        case .nextWeek:  return .recipientGreen
        case .thisMonth: return .purple
        case .nextMonth: return .teal
        case .future:    return .secondary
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

    var body: some View {
        Section {
            groupHeader
            if isExpanded {
                ForEach(sortedSubmissions) { submission in
                    let tapAction: (() -> Void)? = onSelectSubmission.map { cb in { cb(submission) } }
                    let snoozeAction: (() -> Void)? = onSnooze.map { cb in { cb(submission) } }
                    let archiveAction: (() -> Void)? = onArchive.map { cb in { cb(submission) } }
                    let deleteAction: (() -> Void)? = onDelete.map { cb in { cb(submission) } }
                    SwipeActionRow(
                        onTap:     tapAction,
                        onSnooze:  snoozeAction,
                        onArchive: archiveAction,
                        onDelete:  deleteAction
                    ) {
                        TimeSubmissionCard(submission: submission, onSnooze: snoozeAction)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var groupHeader: some View {
        let color = colorForPeriod(group.period)
        let textColor: Color = group.period == .tomorrow ? .black : .white
        Button(action: onToggle) {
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
                    .background(RoundedRectangle(cornerRadius: 10).fill(textColor.opacity(0.2)))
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
        .padding(.horizontal, hInset)
    }
}
