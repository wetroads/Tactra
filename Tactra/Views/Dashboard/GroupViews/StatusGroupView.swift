// Tactra/Views/Dashboard/Groups/StatusGroupView.swift — 05 Apr 2026 a3
import SwiftUI
import SwiftData

struct StatusGroupView: View {
    let group: StatusGroup
    let isExpanded: Bool
    let sortOption: DashboardSortOption
    let hInset: CGFloat
    let onToggle: () -> Void
    let onSelectSubmission: (Submission) -> Void
    let onSnooze: (Submission) -> Void
    let onArchive: (Submission) -> Void
    let onDelete: (Submission) -> Void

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

    private var tc: TimeColor {
        let earliestDate = group.submissions.compactMap { $0.followUpDate }.min()
        return TimeColor.forDate(earliestDate)
    }

    var body: some View {
        Section {
            Button(action: onToggle) {
                HStack(spacing: 16) {
                    ZStack {
                        Circle()
                            .fill(tc.text.opacity(0.2))
                            .frame(width: 48, height: 48)
                        Circle()
                            .fill(tc.text)
                            .frame(width: 14, height: 14)
                    }
                    VStack(alignment: .leading, spacing: 3) {
                        Text(group.displayName)
                            .font(.avenirHeadline)
                            .foregroundColor(tc.text)
                        Text(group.submissions.count == 1 ? "1 submission" : "\(group.submissions.count) submissions")
                            .font(.avenirCaption)
                            .foregroundColor(tc.text.opacity(0.75))
                    }
                    Spacer()
                    Text("\(group.submissions.count)")
                        .font(.avenirTitle2)
                        .foregroundColor(tc.text)
                        .frame(minWidth: 36, minHeight: 36)
                        .background(RoundedRectangle(cornerRadius: 10).fill(tc.text.opacity(0.2)))
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundColor(tc.text.opacity(0.7))
                }
                .padding(16)
                .background(
                    RoundedRectangle(cornerRadius: 24)
                        .fill(tc.background)
                        .shadow(color: tc.background.opacity(0.3), radius: 4, x: 0, y: 2)
                )
                .clipShape(RoundedRectangle(cornerRadius: 24))
            }
            .buttonStyle(.plain)
            .padding(.horizontal, hInset)

            if isExpanded {
                ForEach(sortedSubmissions) { submission in
                    SwipeActionRow(
                        onTap: { onSelectSubmission(submission) },
                        onSnooze: { onSnooze(submission) },
                        onArchive: { onArchive(submission) },
                        onDelete: { onDelete(submission) }
                    ) {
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
                                Spacer()

                                if let followUpDate = submission.followUpDate {
                                    let cal = Calendar.current
                                    let now = Date()
                                    let isOverdue = followUpDate <= now
                                    let days = cal.dateComponents([.day], from: cal.startOfDay(for: now), to: cal.startOfDay(for: followUpDate)).day ?? 0
                                    let label = isOverdue ? "Overdue" : days == 0 ? "Today" : "\(days) days"
                                    let color: Color = isOverdue ? .red : days <= 3 ? .orange : .green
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
            }
        }
    }
}
