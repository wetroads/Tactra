// Tactra/Views/Recipients/RecipientDetailView.swift — 02 Apr 2026 a9
import SwiftUI
import SwiftData

struct RecipientDetailView: View {
    @Bindable var recipient: Recipient
    var onAddSubmission: (() -> Void)? = nil
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var notificationManager: NotificationManager
    @State private var showingEditSheet = false
    @State private var showingTypePicker = false
    @State private var showingDeleteAlert = false
    @State private var selectedSubmission: Submission?
    @State private var snoozeSubmission: Submission?
    @State private var submissionToDelete: Submission?
    @State private var showingDeleteConfirm = false
    @State private var showingCallSheet = false

    private var submissions: [Submission] {
        return recipient.submissions ?? []
    }

    private var sortedSubmissions: [Submission] {
        return submissions.sorted { first, second in
            let firstDate = first.submittedDate ?? Date.distantPast
            let secondDate = second.submittedDate ?? Date.distantPast
            return firstDate > secondDate
        }
    }

    private var linkItems: [RecipientLinkItem] {
        (recipient.links ?? "")
            .split(separator: "|")
            .map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .compactMap { rawValue in
                guard let url = linkURL(from: rawValue) else { return nil }
                return RecipientLinkItem(rawValue: rawValue, displayText: displayLink(rawValue), url: url)
            }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(
                    colors: [
                        Color.recipientGreen.opacity(0.03),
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

                            // Recipient Info Tile
                            VStack(alignment: .leading, spacing: 12) {
                                HStack(spacing: 14) {
                                    RecipientAvatarView(recipient: recipient, size: 72)
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(recipient.name ?? "Unknown")
                                            .font(.avenirTitle2)
                                            .foregroundColor(.recipientGreen)
                                        Text(recipient.type?.capitalized ?? "Unknown")
                                            .font(.avenirCaption)
                                            .foregroundColor(.secondary)
                                    }
                                }

                                Text("Recipient Details")
                                    .font(.avenirTitle2)
                                    .foregroundColor(.recipientGreen)

                                Divider()

                                LabeledContent("Name", value: recipient.name ?? "Unknown")
                                    .font(.avenirBody)
                                HStack {
                                    Text("Type")
                                        .font(.avenirBody)
                                        .foregroundColor(.primary)
                                    Spacer()
                                    HStack(spacing: 4) {
                                        Text(recipient.type?.capitalized ?? "Unknown")
                                            .font(.avenirBody)
                                            .foregroundColor(.secondary)
                                        Image(systemName: "chevron.right")
                                            .font(.caption2)
                                            .foregroundColor(.secondary)
                                    }
                                }
                                .contentShape(Rectangle())
                                .onTapGesture { showingTypePicker = true }

                                if let company = recipient.company, !company.isEmpty {
                                    LabeledContent("Company", value: company)
                                        .font(.avenirBody)
                                }

                                if let phone = recipient.phone, !phone.isEmpty {
                                    HStack {
                                        Image(systemName: "phone.fill")
                                            .frame(width: 24)
                                            .foregroundStyle(.green)
                                        Text(phone)
                                            .font(.avenirBody)
                                        Spacer()
                                        Image(systemName: "arrow.up.forward")
                                            .font(.avenirCaption)
                                            .foregroundStyle(.secondary)
                                    }
                                    .contentShape(Rectangle())
                                    .onTapGesture { showingCallSheet = true }
                                    .sheet(isPresented: $showingCallSheet) {
                                        PhoneOptionsSheet(
                                            phone: phone,
                                            recipientName: recipient.name ?? "",
                                            recipientID: recipient.persistentModelID.hashValue.description
                                        )
                                        .presentationDetents([.height(360)])
                                        .presentationDragIndicator(.visible)
                                    }
                                }

                                if let email = recipient.email, !email.isEmpty {
                                    HStack {
                                        Image(systemName: "envelope.fill")
                                            .frame(width: 24)
                                            .foregroundStyle(.blue)
                                        Text(email)
                                            .font(.avenirBody)
                                        Spacer()
                                        Image(systemName: "arrow.up.forward")
                                            .font(.avenirCaption)
                                            .foregroundStyle(.secondary)
                                    }
                                    .contentShape(Rectangle())
                                    .onTapGesture {
                                        if let url = URL(string: "mailto:\(email)") {
                                            UIApplication.shared.open(url)
                                        }
                                    }
                                }

                                ForEach(linkItems) { item in
                                    RecipientLinkRow(item: item)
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

                            // Submissions section
                            if !submissions.isEmpty {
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
                                        .background(Capsule().fill(Color.dashboardGold.opacity(0.15)))
                                }
                                .padding(.horizontal, 16)

                                ForEach(sortedSubmissions) { submission in
                                    SwipeActionRow(
                                        onTap: { selectedSubmission = submission },
                                        onSnooze: { snoozeSubmission = submission },
                                        onArchive: { snoozeSubmission = submission },
                                        onDelete: { submissionToDelete = submission; showingDeleteConfirm = true }
                                    ) {
                                        RecipientSubmissionTile(submission: submission)
                                    }
                                    .padding(.horizontal, 16)
                                }
                            } else {
                                Button {
                                    dismiss()
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                                        onAddSubmission?()
                                    }
                                } label: {
                                    VStack(spacing: 12) {
                                        Image(systemName: "plus.circle.fill")
                                            .font(.system(size: 40))
                                            .foregroundColor(.recipientGreen)
                                        Text("New Submission")
                                            .font(.avenirHeadline)
                                            .foregroundColor(.recipientGreen)
                                        Text("Tap to add a submission for this recipient")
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
                                            .stroke(Color.recipientGreen.opacity(0.3), lineWidth: 1)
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
                            Text("Delete Recipient")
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
            .navigationTitle(recipient.name ?? "Recipient Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingEditSheet = true
                    } label: {
                        Text("Edit")
                            .font(.avenirBody)
                            .foregroundColor(.recipientGreen)
                    }
                }
            }
            .navigationDestination(item: $selectedSubmission) { submission in
                EditSubmissionView(submission: submission)
            }
            .navigationDestination(isPresented: $showingEditSheet) {
                EditRecipientView(recipient: recipient)
            }
            .sheet(isPresented: $showingTypePicker) {
                RecipientTypePickerSheet(
                    selectedType: Binding(
                        get: { recipient.type ?? "producer" },
                        set: { recipient.type = $0; try? modelContext.save() }
                    ),
                    types: ["producer", "director", "manager", "agent", "studio", "investor", "contest", "fellowship", "contact"]
                )
            }
            .sheet(isPresented: $showingDeleteAlert) {
                DeleteConfirmSheet(
                    title: "Delete Recipient",
                    message: "Delete \(recipient.name ?? "this recipient") and all their submissions?",
                    detail: "This cannot be undone.",
                    icon: "person.2",
                    onDelete: { deleteRecipient() }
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

    private func deleteRecipient() {
        for submission in recipient.submissions ?? [] {
            notificationManager.removeNotification(for: submission)
        }
        modelContext.delete(recipient)
        dismiss()
    }

    private func linkURL(from rawValue: String) -> URL? {
        let trimmed = rawValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        if let url = URL(string: trimmed), url.scheme != nil {
            return url
        }
        return URL(string: "https://\(trimmed)")
    }

    private func displayLink(_ rawValue: String) -> String {
        let trimmed = rawValue.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed
            .replacingOccurrences(of: "https://", with: "")
            .replacingOccurrences(of: "http://", with: "")
    }
}

private struct RecipientLinkItem: Identifiable {
    let rawValue: String
    let displayText: String
    let url: URL

    var id: String { rawValue }
}

private struct RecipientLinkRow: View {
    let item: RecipientLinkItem

    var body: some View {
        HStack {
            Image(systemName: "link")
                .frame(width: 24)
                .foregroundStyle(Color.dashboardGold)
            Text(item.displayText)
                .font(.avenirBody)
                .lineLimit(1)
                .truncationMode(.middle)
            Spacer()
            Image(systemName: "arrow.up.forward")
                .font(.avenirCaption)
                .foregroundStyle(Color.secondary)
        }
        .contentShape(Rectangle())
        .onTapGesture {
            UIApplication.shared.open(item.url)
        }
    }
}

// MARK: - RecipientSubmissionTile
struct RecipientSubmissionTile: View {
    let submission: Submission

    private var daysUntilAction: Int {
        guard let followUpDate = submission.followUpDate else { return 999 }
        let cal = Calendar.current
        return cal.dateComponents([.day], from: cal.startOfDay(for: Date()), to: cal.startOfDay(for: followUpDate)).day ?? 999
    }

    private var isOverdue: Bool {
        guard let followUpDate = submission.followUpDate else { return false }
        return followUpDate <= Date()
    }

    private var followUpText: String {
        guard let followUpDate = submission.followUpDate, submission.isArchived != true else { return "" }
        if isOverdue { return "Overdue by \(abs(daysUntilAction)) day\(abs(daysUntilAction) == 1 ? "" : "s")" }
        if daysUntilAction == 0 { return "Follow-up: Today" }
        if daysUntilAction == 1 { return "Follow-up: Tomorrow" }
        return "Follow-up: \(followUpDate.formatted(Date.FormatStyle().weekday(.abbreviated).day().month(.abbreviated).year()))"
    }

    private var followUpColor: Color {
        if isOverdue { return .red }
        if daysUntilAction <= 3 { return .orange }
        return .secondary
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(submission.script?.title ?? "Untitled")
                    .font(.avenirHeadline)
                    .foregroundColor(.scriptBlue)
                    .lineLimit(1)
                Spacer()
                Text(submission.statusDisplayName)
                    .font(.avenirCaption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(
                        Capsule()
                            .fill(submission.statusColor.opacity(0.15))
                            .overlay(Capsule().stroke(submission.statusColor.opacity(0.3), lineWidth: 1))
                    )
                    .foregroundColor(submission.statusColor)
            }

            if let draft = submission.draftNumber {
                HStack {
                    Label("v\(draft)", systemImage: "doc.badge.clock")
                        .font(.avenirSubheadline)
                        .foregroundColor(.secondary)
                    Spacer()
                }
            }

            if !followUpText.isEmpty {
                HStack(spacing: 4) {
                    Image(systemName: daysUntilAction < 0 ? "exclamationmark.triangle.fill" : "clock")
                        .font(.avenirCaption2)
                    Text(followUpText)
                        .font(.avenirCaption2)
                }
                .foregroundColor(followUpColor)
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
