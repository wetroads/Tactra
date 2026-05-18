// Tactra/Views/Dashboard/Groups/StatusGroupDrillDownView.swift — 05 Apr 2026 a5
import SwiftUI

struct StatusGroupDrillDownView: View {
    let group: StatusGroup
    let liveSubmissions: [Submission]
    let sortOption: DashboardSortOption
    let hInset: CGFloat
    let allGroups: [StatusGroup]
    let onBack: () -> Void
    let onSelectGroup: (StatusGroup) -> Void
    let onSelectSubmission: (Submission) -> Void
    let onSnooze: (Submission) -> Void
    let onArchive: (Submission) -> Void
    let onDelete: (Submission) -> Void

    private var textColor: Color {
        switch group.status.lowercased() {
        case "left message", "sold", "query": return .black
        default: return .white
        }
    }

    private var currentIndex: Int {
        allGroups.firstIndex(where: { $0.status == group.status }) ?? 0
    }
    private var previousGroup: StatusGroup? { currentIndex > 0 ? allGroups[currentIndex - 1] : nil }
    private var nextGroup: StatusGroup? { currentIndex < allGroups.count - 1 ? allGroups[currentIndex + 1] : nil }

    var sortedSubmissions: [Submission] {
        switch sortOption {
        case .followUp:  return liveSubmissions.sorted { ($0.followUpDate ?? .distantFuture) < ($1.followUpDate ?? .distantFuture) }
        case .recipient: return liveSubmissions.sorted { ($0.recipient?.name ?? "") < ($1.recipient?.name ?? "") }
        case .project:   return liveSubmissions.sorted { ($0.script?.title ?? "") < ($1.script?.title ?? "") }
        }
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 8) {
                Button(action: onBack) {
                    HStack(spacing: 0) {
                        // Left — back
                        Image(systemName: "chevron.left")
                            .font(.system(size: 28, weight: .semibold))
                            .foregroundColor(.white)

                        Spacer()

                        VStack(alignment: .center, spacing: 3) {
                            Text(group.displayName)
                                .font(.avenirHeadline)
                                .foregroundColor(.white)
                            Text(liveSubmissions.count == 1 ? "1 submission" : "\(liveSubmissions.count) submissions")
                                .font(.avenirCaption)
                                .foregroundColor(.white.opacity(0.75))
                        }

                        Spacer()

                        // Right — prev/next
                        HStack(spacing: 8) {
                            if let prev = previousGroup {
                                Button { onSelectGroup(prev) } label: {
                                    Image(systemName: "chevron.left")
                                        .font(.system(size: 28, weight: .semibold))
                                        .foregroundColor(prev.color)
                                }
                                .buttonStyle(.plain)
                            } else {
                                Color.clear.frame(width: 20, height: 28)
                            }
                            if let next = nextGroup {
                                Button { onSelectGroup(next) } label: {
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 28, weight: .semibold))
                                        .foregroundColor(next.color)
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
                    .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(Color.white.opacity(0.6), lineWidth: 1.5))
                    .clipShape(RoundedRectangle(cornerRadius: 24))
                    .padding(.horizontal, hInset)
                }
                .buttonStyle(.plain)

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
