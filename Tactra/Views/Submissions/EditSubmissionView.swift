// Tactra/Views/Submissions/EditSubmissionView.swift — 24 Apr 2026 a82
import SwiftUI
import MessageUI

import SwiftData

// MARK: - EditSubmissionView

struct EditSubmissionView: View {
    @Bindable var submission: Submission
    var isReadOnly: Bool = false
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @State private var showingNoteSheet = false
    @State private var showingLogResponseSheet = false
    @State private var showingDeleteAlert = false
    @State private var showingArchiveAlert = false
    @State private var showingMailComposer = false
    @State private var showingTimeline = false
    @State private var expandedNoteItem: ExpandedNoteItem? = nil
    @State private var showingMeetingCalendar = false
    @State private var showingUpgrade = false
    @State private var showingSnooze = false
    @State private var wasOverdueWhenSnoozed = false
    @State private var followUpIndex: Int = FollowUpSliderOption.defaultIndex
    @State private var showingStatusPicker = false
    @State private var showingAddCustomStatus = false
    @State private var showingEmailPrompt = false
    @State private var selectedEmailOverride: String? = nil
    @State private var showingMessagePrompt = false
    @State private var activeMessageItem: IdentifiableString? = nil
    @State private var pendingMessageURL: URL? = nil
    @State private var pendingMessageText: String? = nil
    @State private var lastSentMessageText: String? = nil
    @State private var showingEditProject = false
    @State private var showingEditRecipient = false
    @ObservedObject private var callPromptManager = CallPromptManager.shared
    @EnvironmentObject private var notificationManager: NotificationManager
    @EnvironmentObject private var subscriptionManager: SubscriptionManager

    @StateObject private var customStatusManager = CustomStatusManager.shared
    @Query private var allNotes: [SubmissionNote]

    init(submission: Submission, isReadOnly: Bool = false) {
        self.submission = submission
        self.isReadOnly = isReadOnly
        let id = submission.persistentModelID
        _allNotes = Query(filter: #Predicate<SubmissionNote> { note in
            note.submission?.persistentModelID == id
        }, sort: \SubmissionNote.createdAt)
    }

    private var currentOption: FollowUpSliderOption { FollowUpSliderOption.option(at: followUpIndex) }
    private var isOverdue: Bool { currentOption.isOverdue }
    private var sliderColor: Color { isOverdue ? .red : .dashboardGold }
    private var followUpDate: Date { currentOption.date }

    var body: some View {
        List {
            detailsSection
            quickActionsSection
            if !isReadOnly && submission.isArchived != true { followUpSection }
            statusHistorySection
            submissionDateSection
            if !isReadOnly { dangerZoneSection }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                if let recipient = submission.recipient {
                    RecipientAvatarView(recipient: recipient, size: 34)
                }
            }
            ToolbarItem(placement: .principal) {
                Text(isReadOnly ? "View Submission" : "Edit Submission")
                    .font(.avenirHeadline)
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button(isReadOnly ? "Close" : "Done") {
                    try? modelContext.save()
                    dismiss()
                }
                .font(.avenirBody.bold())
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.capsule)
                .tint(.recipientGreen)
                .controlSize(.regular)
            }
        }
        .safeAreaInset(edge: .bottom) {
            if isReadOnly { readOnlyBanner }
        }
        .onAppear { initFollowUpDays() }
        .sheet(isPresented: $showingSnooze) {
            SnoozeView(submission: submission) { newDate, days, isArchived in
                if isArchived {
                    submission.isArchived = true
                    submission.archivedDate = Date()
                    submission.followUpDate = nil
                    submission.followUpDays = nil
                    notificationManager.removeNotification(for: submission)
                    try? modelContext.save()
                    dismiss()
                } else {
                    submission.followUpDate = newDate
                    submission.followUpDays = days > 0 ? days : nil
                    notificationManager.removeNotification(for: submission)
                    notificationManager.scheduleNotification(for: submission)
                    try? modelContext.save()
                    if wasOverdueWhenSnoozed {
                        dismiss()
                    } else {
                        initFollowUpDays()
                    }
                }
            }
        }
        .sheet(isPresented: $showingNoteSheet) { AddNoteView(submission: submission) }
        .sheet(isPresented: $showingLogResponseSheet) { LogResponseView(submission: submission) }
        .sheet(isPresented: $showingStatusPicker) {
            StatusPickerSheet(
                statuses: customStatusManager.allStatuses,
                selectedStatus: Binding(
                    get: { submission.status ?? "submitted" },
                    set: { setStatus($0) }
                ),
                onAddCustom: {
                    if !subscriptionManager.currentTier.canCustomStatus {
                        showingUpgrade = true
                    } else {
                        showingAddCustomStatus = true
                    }
                }
            )
        }
        .sheet(isPresented: $showingAddCustomStatus) {
            NavigationStack { CustomStatusView(autoShowAdd: true) }
        }
        .onChange(of: customStatusManager.allStatuses.count) { oldCount, newCount in
            if newCount > oldCount, let newest = customStatusManager.allStatuses.last {
                setStatus(newest)
            }
        }
        .sheet(isPresented: $showingMailComposer) {
            if let recipient = submission.recipient, let script = submission.script {
                MailView(recipient: recipient, script: script, overrideEmail: selectedEmailOverride) {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        showingEmailPrompt = true
                    }
                }
            }
        }
        .sheet(isPresented: $showingEmailPrompt) {
            EmailSentPromptView(submission: submission)
        }
        .sheet(item: $activeMessageItem, onDismiss: {
            if let url = pendingMessageURL {
                lastSentMessageText = pendingMessageText
                pendingMessageURL = nil
                pendingMessageText = nil
                // Show prompt first, then open the app
                // This prevents the app switch from interfering with sheet presentation
                showingMessagePrompt = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                    UIApplication.shared.open(url)
                }
            }
        }) { item in
            if let recipient = submission.recipient {
                MessageComposeSheet(
                    phone: item.value,
                    recipientName: recipient.name ?? "",
                    projectTitle: submission.script?.title ?? "my project"
                ) { url, messageText in
                    pendingMessageURL = url
                    pendingMessageText = messageText
                }
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
            }
        }
        .sheet(isPresented: $showingMessagePrompt) {
            MessageSentPromptView(submission: submission, messageText: lastSentMessageText)
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showingTimeline) { StatusTimelineView(submission: submission) }
        .sheet(item: $expandedNoteItem) { item in
            EditNoteSheet(item: item, isReadOnly: isReadOnly, modelContext: modelContext)
        }
        .sheet(isPresented: $showingMeetingCalendar) { MeetingCalendarView(submission: submission) }
        .sheet(isPresented: $showingUpgrade) { UpgradeView() }
        .sheet(isPresented: $showingEditProject) {
            if let script = submission.script {
                EditProjectView(script: script)
                    .environmentObject(notificationManager)
            }
        }
        .sheet(isPresented: $showingEditRecipient) {
            if let recipient = submission.recipient {
                EditRecipientView(recipient: recipient)
            }
        }
        .sheet(item: $callPromptManager.pendingRecord) { record in
            CallPromptView(
                record: record,
                onDismiss: {
                    callPromptManager.markPromptedOnThisDevice(record: record, context: modelContext)
                },
                onLogged: {
                    callPromptManager.markPromptedOnThisDevice(record: record, context: modelContext)
                }
            )
            .presentationDetents([.medium])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showingArchiveAlert) {
            DeleteConfirmSheet(
                title: "Archive Submission",
                message: "Move \(submission.script?.title ?? "this submission") → \(submission.recipient?.name ?? "") to the archive?",
                detail: "It will be removed from your dashboard but preserved in Utils → Archive.",
                icon: "archivebox",
                confirmLabel: "Archive",
                confirmColor: .dashboardGold,
                onDelete: {
                    submission.isArchived = true
                    submission.archivedDate = Date()
                    submission.followUpDate = nil
                    submission.followUpDays = nil
                    notificationManager.removeNotification(for: submission)
                    try? modelContext.save()
                    dismiss()
                }
            )
            .presentationDetents([.height(360)])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showingDeleteAlert) {
            ConfirmSheet(
                title: "Delete Submission",
                message: "Permanently delete \(submission.script?.title ?? "this submission") → \(submission.recipient?.name ?? "")?\n\nThis cannot be undone.",
                confirmLabel: "Delete",
                confirmColor: .red,
                icon: "trash"
            ) {
                notificationManager.removeNotification(for: submission)
                submission.script?.submissions?.removeAll { $0.stableID == submission.stableID }
                submission.recipient?.submissions?.removeAll { $0.stableID == submission.stableID }
                modelContext.delete(submission)
                dismiss()
            }
        }
    }

    // MARK: - Subviews

    @ViewBuilder
    private var detailsSection: some View {
        Section(header: Text("Submission Details").font(.avenirBody)) {
            if isReadOnly {
                SubmissionReadOnlyDetails(submission: submission)
            } else {
                Button { showingEditProject = true } label: {
                    LabeledContent("Script") {
                        Text(submission.script?.title ?? "Untitled")
                            .font(.avenirBody)
                            .foregroundColor(.secondary)
                    }
                    .font(.avenirBody)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                Button { showingEditRecipient = true } label: {
                    LabeledContent("Recipient") {
                        Text(submission.recipient?.name ?? "Unknown")
                            .font(.avenirBody)
                            .foregroundColor(.secondary)
                    }
                    .font(.avenirBody)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                statusPicker
            }
        }
    }

    @ViewBuilder
    private var statusPicker: some View {
        Button { showingStatusPicker = true } label: {
            HStack {
                Text("Status").font(.avenirBody).foregroundColor(.primary)
                Spacer()
                Text((submission.status ?? "submitted").capitalized)
                    .font(.avenirBody).foregroundColor(.secondary)
                Image(systemName: "chevron.right").font(.caption).foregroundColor(.secondary)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var quickActionsSection: some View {
        Section {
            SubmissionQuickActions(
                submission: submission,
                isReadOnly: isReadOnly,
                onNote: { showingNoteSheet = true },
                onResponse: { showingLogResponseSheet = true },
                onMail: {
                    selectedEmailOverride = nil
                    showingMailComposer = true
                },
                onMailOverride: { email in
                    selectedEmailOverride = email
                    showingMailComposer = true
                },
                onMessage: { phone in
                    activeMessageItem = IdentifiableString(phone)
                }
            )
        }
    }

    @ViewBuilder
    private var statusHistorySection: some View {
        if submission.isArchived == true {
            Section(header: Text("Submission Timeline").font(.avenirBody)) {
                let events = buildInlineTimelineEvents()
                if events.isEmpty {
                    Text("No timeline events")
                        .font(.avenirBody).foregroundColor(.secondary)
                } else {
                    ForEach(Array(events.enumerated()), id: \.offset) { index, event in
                        HStack(alignment: .top, spacing: 12) {
                            ZStack {
                                Circle().fill(event.color.opacity(0.2)).frame(width: 32, height: 32)
                                Image(systemName: event.icon).font(.system(size: 14)).foregroundColor(event.color)
                            }
                            VStack(alignment: .leading, spacing: 4) {
                                Text(event.label).font(.avenirBody)
                                Text(event.date.formatted(date: .abbreviated, time: .shortened))
                                    .font(.avenirCaption).foregroundColor(.secondary)
                                if let detail = event.detail {
                                    Text(detail).font(.avenirCaption).foregroundColor(event.color).padding(.top, 2)
                                }
                            }
                            Spacer()
                            if event.detail != nil {
                                Image(systemName: "chevron.right").font(.caption).foregroundColor(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            if let detail = event.detail {
                                expandedNoteItem = ExpandedNoteItem(text: detail, note: event.note)
                            }
                        }
                    }
                }
            }
        } else {
            Section {
                StatusHistoryRow(submission: submission)
                    .contentShape(Rectangle())
                    .onTapGesture { showingTimeline = true }
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            }
            .listSectionSpacing(4)
        }
    }

    private struct InlineTimelineEvent {
        let date: Date
        let label: String
        let icon: String
        let color: Color
        let detail: String?
        let note: SubmissionNote?
    }

    private func buildInlineTimelineEvents() -> [InlineTimelineEvent] {
        var events: [InlineTimelineEvent] = []
        if let date = submission.submittedDate {
            let note = allNotes.first { $0.noteType == "submission" }
            events.append(InlineTimelineEvent(date: date, label: "Submission created", icon: "plus.circle.fill", color: .green, detail: note?.content, note: note))
        }
        for entry in submission.statusHistory ?? [] {
            guard let date = entry.changedAt, let newStatus = entry.newStatus else { continue }
            let desc = entry.previousStatus.map { "Status: \($0.capitalized) → \(newStatus.capitalized)" } ?? "Status changed to \(newStatus.capitalized)"
            events.append(InlineTimelineEvent(date: date, label: desc, icon: "arrow.triangle.branch", color: .blue, detail: nil, note: nil))
        }
        for note in allNotes {
            guard note.noteType != "submission", let date = note.createdAt else { continue }
            if note.noteType == "response" {
                events.append(InlineTimelineEvent(date: note.responseDate ?? date, label: "Response received", icon: "bubble.left.fill", color: .recipientGreen, detail: note.content, note: note))
            } else {
                events.append(InlineTimelineEvent(date: date, label: "Note added", icon: "note.text", color: .orange, detail: note.content, note: note))
            }
        }
        if let date = submission.archivedDate {
            events.append(InlineTimelineEvent(date: date, label: "Submission archived", icon: "archivebox.fill", color: .gray, detail: nil, note: nil))
        }
        return events.sorted { $0.date > $1.date }
    }

    @ViewBuilder
    private var followUpSection: some View {
        Section(header: Text("Follow Up").font(.avenirBody).padding(.top, -8)) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    if isOverdue {
                        Button {
                            wasOverdueWhenSnoozed = isOverdue
                            showingSnooze = true
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "clock.arrow.circlepath")
                                Text("SNOOZE")
                            }
                            .font(.avenirCaption)
                            .fontWeight(.medium)
                            .foregroundColor(.black)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(Color.dashboardGold))
                        }
                        .buttonStyle(.plain)
                    } else {
                        Text(currentOption.label)
                            .font(.avenirTitle2).fontWeight(.bold)
                            .foregroundColor(.dashboardGold)
                    }
                    Spacer()
                    if isOverdue {
                        HStack(spacing: 4) {
                            Image(systemName: "exclamationmark.triangle.fill")
                            Text("OVERDUE")
                        }
                        .font(.avenirCaption)
                        .fontWeight(.medium)
                        .foregroundColor(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(Color.red))
                    } else {
                        HStack(spacing: 4) {
                            Image(systemName: "calendar").foregroundColor(.secondary)
                            Text(followUpDate.formatted(Date.FormatStyle().weekday(.abbreviated).day().month(.abbreviated).year()))
                                .font(.avenirCaption).foregroundColor(.secondary)
                        }
                    }
                }
                Slider(
                    value: Binding(
                        get: { Double(followUpIndex) },
                        set: { v in
                            let newIndex = min(FollowUpSliderOption.stepCount - 1, max(0, Int(v)))
                            followUpIndex = newIndex
                            let opt = FollowUpSliderOption.option(at: newIndex)
                            submission.followUpDate = opt.date
                            submission.followUpDays = opt.daysValue
                            notificationManager.removeNotification(for: submission)
                            notificationManager.scheduleNotification(for: submission)
                        }
                    ),
                    in: 0...Double(FollowUpSliderOption.stepCount - 1), step: 1
                )
                .tint(sliderColor)
                .simultaneousGesture(DragGesture(minimumDistance: 0))
                if isOverdue {
                    Text("This submission is overdue — slide or snooze to reschedule")
                        .font(.avenirCaption).foregroundStyle(.red)
                }
            }
            .padding(.vertical, 4)
        }
    }

    @ViewBuilder
    private var submissionDateSection: some View {
        Section(header: Text("Submission Date").font(.avenirBody)) {
            if isReadOnly {
                SubmissionReadOnlyDate(submission: submission)
            } else {
                DatePicker(
                    "Date submitted",
                    selection: Binding(
                        get: { submission.submittedDate ?? Date() },
                        set: { submission.submittedDate = $0 }
                    ),
                    in: ...Date(),
                    displayedComponents: .date
                )
                .font(.avenirBody)
            }
        }
    }

    @ViewBuilder
    private var dangerZoneSection: some View {
        if submission.isArchived == true {
            Section {
                Button {
                    submission.isArchived = false
                    submission.archivedDate = nil
                    try? submission.modelContext?.save()
                    dismiss()
                } label: {
                    Text("Unarchive Submission")
                        .font(.avenirBody)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Capsule().fill(Color.recipientGreen))
                }
                .buttonStyle(.plain)
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            }
        } else {
            Section {
                VStack(spacing: 6) {
                    Button {
                        showingArchiveAlert = true
                    } label: {
                        Text("Archive Submission")
                            .font(.avenirBody)
                            .foregroundColor(.black)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(
                                Capsule().fill(Color.dashboardGold)
                            )
                    }

                    Button {
                        showingDeleteAlert = true
                    } label: {
                        Text("Delete Submission")
                            .font(.avenirBody)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(
                                Capsule().fill(Color.red)
                            )
                    }
                }
                .buttonStyle(.plain)
                .listRowInsets(EdgeInsets())          // removes default padding
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            }}
    }

    @ViewBuilder
    private var readOnlyBanner: some View {
        let isiPad = horizontalSizeClass == .regular
        let bannerText = isiPad
            ? "Upgrade to Pro to edit submissions on iPad"
            : "Upgrade to Standard or higher to edit submissions on iPhone"
        HStack(spacing: 8) {
            Image(systemName: "lock.fill").font(.caption).foregroundStyle(.secondary)
            Text(bannerText)
                .font(.avenirCaption).foregroundStyle(.secondary)
            Spacer()
            Button("Upgrade") { showingUpgrade = true }
                .font(.avenirCaption).bold()
                .foregroundColor(.dashboardGold)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial)
    }

    // MARK: - Helpers

    private func initFollowUpDays() {
        followUpIndex = FollowUpSliderOption.index(for: submission.followUpDate)
    }

    private func setStatus(_ newValue: String) {
        let old = submission.status
        guard old != newValue else { return }
        submission.status = newValue
        let h = StatusHistory(previousStatus: old, newStatus: newValue, changedAt: Date(), changedBy: "user")
        h.submission = submission
        if submission.statusHistory == nil { submission.statusHistory = [] }
        submission.statusHistory?.append(h)
        modelContext.insert(h)
        if newValue == "meeting set" {
            if subscriptionManager.currentTier.canSetMeeting {
                showingMeetingCalendar = true
            } else {
                showingUpgrade = true
            }
        }
        let terminalStatuses: Set<String> = ["passed", "archived"]
        if terminalStatuses.contains(newValue) {
            notificationManager.removeNotification(for: submission)
        }
    }
}

// MARK: - SubmissionReadOnlyDetails

private struct SubmissionReadOnlyDetails: View {
    let submission: Submission
    var body: some View {
        let scriptTitle = submission.script?.title ?? "Unknown"
        let recipientName = submission.recipient?.name ?? "Unknown"
        let statusValue = (submission.status ?? "submitted").capitalized
        LabeledContent("Script", value: scriptTitle).font(.avenirBody)
        LabeledContent("Recipient", value: recipientName).font(.avenirBody)
        LabeledContent("Status", value: statusValue).font(.avenirBody)
    }
}

// MARK: - SubmissionReadOnlyDate

private struct SubmissionReadOnlyDate: View {
    let submission: Submission
    var body: some View {
        let dateString = submission.submittedDate.map {
            $0.formatted(date: .abbreviated, time: .omitted)
        } ?? "Unknown"
        LabeledContent("Date submitted", value: dateString).font(.avenirBody)
    }
}

// MARK: - StatusHistoryRow

private struct StatusHistoryRow: View {
    let submission: Submission
    var body: some View {
        let statusCount = submission.statusHistory?.count ?? 0
        let noteCount = submission.notes?.filter { $0.noteType != "submission" }.count ?? 0
        let total = statusCount + noteCount + (submission.submittedDate != nil ? 1 : 0)
        HStack(spacing: 6) {
            Image(systemName: "clock.arrow.circlepath")
            Text("Full Timeline — \(total) \(total == 1 ? "event" : "events")")
                .font(.avenirHeadline)
        }
        .foregroundColor(.black)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(Capsule().fill(Color(white: 0.75)))
    }
}

// MARK: - SubmissionQuickActions

private struct SubmissionQuickActions: View {
    let submission: Submission
    let isReadOnly: Bool
    let onNote: () -> Void
    let onResponse: () -> Void
    let onMail: () -> Void
    let onMailOverride: (String) -> Void
    let onMessage: (String) -> Void

    @Environment(\.modelContext) private var modelContext
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var activePhone: IdentifiableString? = nil
    @State private var showingPhonePicker = false
    @State private var showingEmailPicker = false

    var body: some View {
        HStack(spacing: 0) {
            if let phoneField = submission.recipient?.phone, !phoneField.isEmpty {
                let phoneList = phoneField.split(separator: "|").map(String.init).filter { !$0.isEmpty }
                Button {
                    if phoneList.count > 1 { showingPhonePicker = true }
                    else { activePhone = IdentifiableString(phoneList.first ?? "") }
                } label: {
                    quickActionLabel(icon: "phone.fill", color: .green, title: "Call")
                }
                .buttonStyle(.plain).frame(maxWidth: .infinity)
                .sheet(isPresented: $showingPhonePicker) {
                    PhonePickerSheet(
                        phones: phoneList,
                        onCallSelected: { num in
                            showingPhonePicker = false
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { activePhone = IdentifiableString(num) }
                        },
                        onMessageSelected: { num in
                            showingPhonePicker = false
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { onMessage(num) }
                        }
                    )
                    .presentationDetents([.medium])
                    .presentationDragIndicator(.visible)
                }
                .sheet(item: $activePhone) { phone in
                    PhoneOptionsSheet(
                        phone: phone.value,
                        recipientName: submission.recipient?.name ?? "",
                        recipientID: submission.recipient?.persistentModelID.hashValue.description ?? "",
                        submissionID: submission.stableID.uuidString
                    )
                    .presentationDetents([.height(360)])
                    .presentationDragIndicator(.visible)
                }
                Divider().frame(height: 34)
                Button {
                    if phoneList.count > 1 { showingPhonePicker = true }
                    else { onMessage(phoneList.first ?? "") }
                } label: {
                    quickActionLabel(icon: "message.fill", color: Color(red: 0.0, green: 0.65, blue: 0.8), title: "Msg")
                }
                .buttonStyle(.plain).frame(maxWidth: .infinity)
                Divider().frame(height: 34)
            }
            if let emailField = submission.recipient?.email, !emailField.isEmpty {
                let emailList = emailField.split(separator: "|").map(String.init).filter { !$0.isEmpty }
                Button {
                    if emailList.count > 1 { showingEmailPicker = true }
                    else { onMail() }
                } label: {
                    quickActionLabel(icon: "envelope.fill", color: .blue, title: "Email")
                }
                .buttonStyle(.plain).frame(maxWidth: .infinity)
                .sheet(isPresented: $showingEmailPicker) {
                    EmailPickerSheet(emails: emailList) { addr in
                        showingEmailPicker = false
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { onMailOverride(addr) }
                    }
                    .presentationDetents([.medium])
                    .presentationDragIndicator(.visible)
                }
                Divider().frame(height: 34)
            }
            if !isReadOnly {
                Button { onNote() } label: {
                    quickActionLabel(icon: "note.text.badge.plus", color: .dashboardGold, title: "Note")
                }
                .buttonStyle(.plain).frame(maxWidth: .infinity)
                Divider().frame(height: 34)
                Button { onResponse() } label: {
                    quickActionLabel(icon: "plus.bubble.fill", color: .recipientGreen, title: "Log")
                }
                .buttonStyle(.plain).frame(maxWidth: .infinity)
            }
        }
        .padding(.vertical, 2)
    }

    private func quickActionLabel(icon: String, color: Color, title: String) -> some View {
        VStack(spacing: 3) {
            ZStack {
                Circle().fill(color.opacity(0.15)).frame(width: 30, height: 30)
                Image(systemName: icon).foregroundColor(color).font(.system(size: 13))
            }
            Text(title).font(.avenirCaption).foregroundColor(.primary)
        }
    }
}

// MARK: - PhoneOptionsSheet

struct PhoneOptionsSheet: View {
    let phone: String
    var recipientName: String = ""
    var recipientID: String = ""
    var submissionID: String? = nil

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    /// WhatsApp requires a number that starts with + followed by a country code digit.
    private var hasCountryCode: Bool { phone.hasPrefix("+") }

    var body: some View {
        VStack(spacing: 0) {
            Text(phone)
                .font(.avenirCaption)
                .foregroundColor(.secondary)
                .padding(.top, 20)
                .padding(.bottom, 16)

            Divider()

            phoneOptionRow(icon: "phone.fill", color: .green, label: "Call") {
                if let url = URL(string: "tel://\(phone)") { UIApplication.shared.open(url) }
                recordCall()
            }
            Divider().padding(.leading, 56)

            phoneOptionRow(icon: "waveform", color: .blue, label: "FaceTime Audio") {
                if let url = URL(string: "facetime-audio://\(phone)") { UIApplication.shared.open(url) }
                recordCall()
            }
            Divider().padding(.leading, 56)

            phoneOptionRow(icon: "video.fill", color: .purple, label: "FaceTime Video") {
                if let url = URL(string: "facetime://\(phone)") { UIApplication.shared.open(url) }
                recordCall()
            }
            Divider().padding(.leading, 56)

            // WhatsApp — disabled with hint if no country code
            if hasCountryCode {
                phoneOptionRow(icon: "message.fill", color: Color(red: 0.07, green: 0.73, blue: 0.27), label: "WhatsApp") {
                    let cleaned = phone.components(separatedBy: CharacterSet.decimalDigits.inverted).joined()
                    if let url = URL(string: "whatsapp://send?phone=\(cleaned)") { UIApplication.shared.open(url) }
                    recordCall()
                }
            } else {
                HStack(spacing: 16) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color.secondary.opacity(0.3))
                            .frame(width: 32, height: 32)
                        Image(systemName: "message.fill")
                            .foregroundColor(.secondary)
                            .font(.system(size: 15))
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text("WhatsApp")
                            .font(.avenirBody)
                            .foregroundColor(.secondary)
                        Text("Add country code to phone number (e.g. +61)")
                            .font(.avenirCaption)
                            .foregroundColor(.secondary.opacity(0.7))
                    }
                    Spacer()
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 14)
            }
            Divider().padding(.leading, 56)

            phoneOptionRow(icon: "doc.on.doc", color: .orange, label: "Copy Number") {
                UIPasteboard.general.string = phone
            }

            Divider()

            Button {
                dismiss()
            } label: {
                Text("Cancel")
                    .font(.avenirBody)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
            }
            .buttonStyle(.plain)
        }
    }

    private func recordCall() {
        guard !recipientID.isEmpty else { return }
        CallPromptManager.shared.recordCall(
            recipientName: recipientName,
            recipientID: recipientID,
            submissionID: submissionID,
            context: modelContext
        )
    }

    private func phoneOptionRow(icon: String, color: Color, label: String, action: @escaping () -> Void) -> some View {
        Button {
            action()
            dismiss()
        } label: {
            HStack(spacing: 16) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(color)
                        .frame(width: 32, height: 32)
                    Image(systemName: icon)
                        .foregroundColor(.white)
                        .font(.system(size: 15))
                }
                Text(label)
                    .font(.avenirBody)
                    .foregroundColor(.primary)
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - LogResponseView

struct LogResponseView: View {
    let submission: Submission
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var responseText = ""
    @State private var responseDate = Date()
    @FocusState private var textFocused: Bool

    var body: some View {
        NavigationStack {
            Form {
                Section(header: Text("Response Date").font(.avenirBody)) {
                    DatePicker("Date received", selection: $responseDate, displayedComponents: .date)
                }
                Section(header: Text("What did they say?").font(.avenirBody)) {
                    TextEditor(text: $responseText)
                        .font(.avenirBody)
                        .frame(minHeight: 120)
                        .focused($textFocused)
                }
            }
            .navigationTitle("Log Response")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                        .font(.avenirBody)
                        .buttonStyle(.borderedProminent)
                        .buttonBorderShape(.capsule)
                        .tint(.scriptBlue)
                        .controlSize(.regular)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") { saveResponse() }
                        .disabled(responseText.trimmingCharacters(in: .whitespaces).isEmpty)
                        .font(.avenirBody.bold())
                        .buttonStyle(.borderedProminent)
                        .buttonBorderShape(.capsule)
                        .tint(.recipientGreen)
                        .controlSize(.regular)
                }
            }
            .onAppear { textFocused = true }
        }
    }

    private func saveResponse() {
        let note = SubmissionNote(
            content: responseText.trimmingCharacters(in: .whitespaces),
            createdAt: Date(),
            noteType: "response",
            responseDate: responseDate
        )
        note.submission = submission
        if submission.notes == nil { submission.notes = [] }
        submission.notes?.append(note)
        modelContext.insert(note)
        try? modelContext.save()
        dismiss()
    }
}

fileprivate struct ExpandedNoteItem: Identifiable {
    var id: String { text }
    let text: String
    let note: SubmissionNote?
}

// MARK: - Edit Note Sheet (iOS)

fileprivate struct EditNoteSheet: View {
    let item: ExpandedNoteItem
    let isReadOnly: Bool
    let modelContext: ModelContext

    @Environment(\.dismiss) private var dismiss
    @State private var editedText: String = ""
    @FocusState private var focused: Bool

    private var canEdit: Bool { item.note != nil && !isReadOnly }

    var body: some View {
        NavigationStack {
            Group {
                if canEdit {
                    TextEditor(text: $editedText)
                        .font(.avenirBody)
                        .padding()
                        .focused($focused)
                } else {
                    ScrollView {
                        Text(editedText)
                            .font(.avenirBody)
                            .foregroundColor(.primary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding()
                    }
                }
            }
            .navigationTitle(canEdit ? "Edit Note" : "Note")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .font(.avenirBody)
                        .buttonStyle(.borderedProminent)
                        .buttonBorderShape(.capsule)
                        .tint(.scriptBlue)
                        .controlSize(.regular)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveIfNeeded()
                        dismiss()
                    }
                    .font(.avenirBody.bold())
                    .buttonStyle(.borderedProminent)
                    .buttonBorderShape(.capsule)
                    .tint(.recipientGreen)
                    .disabled(!canEdit || editedText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onAppear {
                editedText = item.text
                if canEdit { focused = true }
            }
        }
    }

    private func saveIfNeeded() {
        guard let note = item.note else { return }
        let trimmed = editedText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed != item.text else { return }
        note.content = trimmed
        try? modelContext.save()
    }
}
