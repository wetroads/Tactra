// Tactra/Views/Dashboard/Groups/TimeGroupDrillDownView.swift — 05 Apr 2026 a15
import SwiftUI

struct TimeGroupDrillDownView: View {
    let group: TimeGroup
    let liveSubmissions: [Submission]
    let sortOption: DashboardSortOption
    let hInset: CGFloat
    let allGroups: [TimeGroup]
    let onBack: () -> Void
    let onSelectGroup: (TimeGroup) -> Void
    let onSwipeLeft: () -> Void
    let onSwipeRight: () -> Void
    let onSelectSubmission: (Submission) -> Void
    let onSnooze: (Submission) -> Void
    let onArchive: (Submission) -> Void
    let onDelete: (Submission) -> Void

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

    private var currentIndex: Int {
        allGroups.firstIndex(where: { $0.period == group.period }) ?? 0
    }
    private var previousGroup: TimeGroup? { currentIndex > 0 ? allGroups[currentIndex - 1] : nil }
    private var nextGroup: TimeGroup? { currentIndex < allGroups.count - 1 ? allGroups[currentIndex + 1] : nil }

    var sortedSubmissions: [Submission] {
        switch sortOption {
        case .followUp:  return liveSubmissions.sorted { ($0.followUpDate ?? .distantFuture) < ($1.followUpDate ?? .distantFuture) }
        case .recipient: return liveSubmissions.sorted { ($0.recipient?.name ?? "") < ($1.recipient?.name ?? "") }
        case .project:   return liveSubmissions.sorted { ($0.script?.title ?? "") < ($1.script?.title ?? "") }
        }
    }

    var body: some View {
        // Combined back + nav pill
        navPill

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
                    hInset: hInset,
                    useStatusColor: true
                )
            }
            .id("time-status-row-\(submission.stableID.uuidString)")
        }
    }

    @ViewBuilder
    private var navPill: some View {
        Button(action: onBack) {
            HStack(spacing: 0) {

                // Left — back button
                Image(systemName: "chevron.left")
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundColor(colorForPeriod(group.period))

                Spacer()

                // Centre — group name + count
                VStack(spacing: 3) {
                    Text(group.period.rawValue)
                        .font(.avenirHeadline)
                        .foregroundColor(.white)
                    Text(liveSubmissions.count == 1 ? "1 submission" : "\(liveSubmissions.count) submissions")
                        .font(.avenirCaption)
                        .foregroundColor(.white.opacity(0.75))
                }

                Spacer()

                // Right — prev/next arrows (separate buttons to avoid conflict)
                HStack(spacing: 8) {
                    if let prev = previousGroup {
                        Button { onSelectGroup(prev) } label: {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 28, weight: .semibold))
                                .foregroundColor(colorForPeriod(prev.period))
                        }
                        .buttonStyle(.plain)
                    } else {
                        Color.clear.frame(width: 20, height: 28)
                    }

                    if let next = nextGroup {
                        Button { onSelectGroup(next) } label: {
                            Image(systemName: "chevron.right")
                                .font(.system(size: 28, weight: .semibold))
                                .foregroundColor(colorForPeriod(next.period))
                        }
                        .buttonStyle(.plain)
                    } else {
                        Color.clear.frame(width: 20, height: 28)
                    }
                }
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 24)
                    .fill(Color(white: 0.2))
                    .shadow(color: .black.opacity(0.3), radius: 4, x: 0, y: 2)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 24)
                    .strokeBorder(Color.white.opacity(0.6), lineWidth: 1.5)
            )
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .contentShape(RoundedRectangle(cornerRadius: 24))
        }
        .buttonStyle(.plain)
        .padding(.horizontal, hInset)
    }
}
