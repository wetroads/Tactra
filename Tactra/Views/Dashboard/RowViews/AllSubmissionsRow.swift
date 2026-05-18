// Tactra/Views/Dashboard/RowViews/AllSubmissionsRow.swift — 08 Apr 2026 a14
import SwiftUI

struct AllSubmissionsRow: View {
    let submission: Submission
    var onSnooze: (() -> Void)? = nil
    var hInset: CGFloat = 12
    var useStatusColor: Bool = false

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
    private var scriptTitle: String { submission.script?.title ?? "Untitled" }
    private var recipientName: String { submission.recipient?.name ?? "Unknown" }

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

    private var pillIcon: String {
        isOverdue ? "exclamationmark.triangle.fill" : "clock.fill"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center) {
                Text(scriptTitle)
                    .font(.avenirHeadline)
                    .foregroundColor(fgColor)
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
                } else {
                    Text(submission.statusDisplayName)
                        .font(.avenirCaption)
                        .fontWeight(.medium)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(useStatusColor ? fgColor.opacity(0.2) : submission.statusColor))
                        .foregroundStyle(useStatusColor ? fgColor : Color.white)
                }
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
                        .foregroundStyle(fgColor.opacity(0.85))
                        .lineLimit(1)
                }
                Spacer()

                let status = submission.status?.lowercased() ?? ""
                if status != "passed", submission.followUpDate != nil {
                    Text(pillLabel)
                        .font(.avenirCaption)
                        .fontWeight(.medium)
                        .lineLimit(1)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(fgColor.opacity(0.2)))
                        .foregroundStyle(fgColor)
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
        .padding(.horizontal, hInset)
    }
}
