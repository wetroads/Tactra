// TactraMac/Views/Submissions/MacEditSubmissionView.swift — 17 Apr 2026 mac a75
import SwiftUI
import SwiftData
import WidgetKit

struct MacEditSubmissionView: View {
    @Bindable var submission: Submission
    var onArchive: () -> Void
    var onDelete: () -> Void
    var isModal: Bool = false
    var expandTimeline: Bool = false

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var notificationManager: NotificationManager
    @EnvironmentObject private var subscriptionManager: SubscriptionManager

    @Query private var allNotes: [SubmissionNote]

    init(submission: Submission, onArchive: @escaping () -> Void, onDelete: @escaping () -> Void, isModal: Bool = false, expandTimeline: Bool = false) {
        self.submission = submission
        self.onArchive = onArchive
        self.onDelete = onDelete
        self.isModal = isModal
        self.expandTimeline = expandTimeline
        let id = submission.persistentModelID
        _allNotes = Query(filter: #Predicate<SubmissionNote> { note in
            note.submission?.persistentModelID == id
        }, sort: \SubmissionNote.createdAt)
    }

    @State private var followUpIndex: Int = FollowUpSliderOption.defaultIndex
    @State private var showingSnooze = false
    @State private var wasOverdueWhenSnoozed = false
    @State private var showingStatusPicker = false
    @State private var showingNoteSheet = false
    @State private var showingLogResponseSheet = false
    @State private var showingUpgrade = false
    @State private var showingMeetingCalendar = false
    @State private var showingArchiveConfirm = false
    @State private var showingDeleteConfirm = false
    @State private var showingEmailPrompt = false
    @State private var showingEmailCompose = false
    @State private var showingEditProject = false
    @State private var showingEditRecipient = false
    @State private var sentMessageText: String? = nil

    @StateObject private var customStatusManager = CustomStatusManager.shared

    private var isReadOnly: Bool { subscriptionManager.currentTier < .allPlatforms }
    private var currentOption: FollowUpSliderOption { FollowUpSliderOption.option(at: followUpIndex) }
    private var isOverdue: Bool { currentOption.isOverdue }
    private var sliderColor: Color { isOverdue ? .red : .dashboardGold }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                headerSection
                detailsSection
                if !isReadOnly && !expandTimeline { followUpSection }
                quickActionsSection
                timelineSection
                if !isReadOnly { submissionDateSection }
                if !isReadOnly { dangerZoneSection }
            }
            .padding(24)
        }
        .navigationTitle("")
        .onAppear { initFollowUpDays() }
        .sheet(isPresented: $showingSnooze) {
            MacSnoozeView(submission: submission) { newDate, days, isArchived in
                if isArchived {
                    submission.isArchived = true
                    submission.archivedDate = Date()
                    submission.followUpDate = nil
                    submission.followUpDays = nil
                    notificationManager.removeNotification(for: submission)
                } else {
                    submission.followUpDate = newDate
                    submission.followUpDays = days > 0 ? days : nil
                    followUpIndex = FollowUpSliderOption.index(for: newDate)
                    notificationManager.removeNotification(for: submission)
                    notificationManager.scheduleNotification(for: submission)
                }
                try? modelContext.save()
                print("SNOOZE CALLBACK FIRED")
                let snapshots = (try? modelContext.fetch(FetchDescriptor<Submission>(predicate: #Predicate { $0.isArchived != true }))) ?? []
                WidgetDataProvider.writeSnapshot(from: snapshots)
                NotificationCenter.default.post(name: .widgetReloadNeeded, object: nil)
                #if DEBUG
                print("🔄 widgetReloadNeeded posted from snooze")
                #endif
            }
        }
        .sheet(isPresented: $showingStatusPicker) {
            MacStatusPickerSheet(selectedStatus: Binding(
                get: { submission.status ?? "query" },
                set: { setStatus($0) }
            )) {}
        }
        .sheet(item: $expandedNoteItem) { item in
            MacEditNoteSheet(item: item, modelContext: modelContext)
        }
        .sheet(isPresented: $showingNoteSheet) {
            MacAddNoteSheet(submission: submission)
        }
        .sheet(isPresented: $showingLogResponseSheet) {
            LogResponseView(submission: submission)
        }
        .sheet(isPresented: $showingUpgrade) {
            MacAllPlatformsUpgradeView().environmentObject(subscriptionManager)
        }
        .sheet(isPresented: $showingEditProject) {
            if let script = submission.script {
                MacEditProjectView(script: script)
                    .environmentObject(notificationManager)
                    .frame(minWidth: 400, minHeight: 260)
            }
        }
        .sheet(isPresented: $showingEditRecipient) {
            if let recipient = submission.recipient {
                MacEditRecipientView(recipient: recipient)
                    .environmentObject(notificationManager)
                    .frame(minWidth: 400, minHeight: 420)
            }
        }
        .sheet(isPresented: $showingEmailCompose) {
            MacEmailComposeView(
                submission: submission,
                overrideEmail: selectedEmail.isEmpty ? (submission.recipient?.email ?? "").split(separator: "|").first.map(String.init) : selectedEmail,
                onOpenInMail: { showingEmailPrompt = true }
            )
            .frame(minWidth: 520, minHeight: 480)
        }
        .sheet(isPresented: $showingEmailPrompt) {
            EmailSentPromptView(submission: submission)
                .frame(minWidth: 480, minHeight: 500)
        }
        .sheet(isPresented: $showingMessageCompose) {
            if let recipient = submission.recipient {
                MacMessageComposeView(
                    phone: selectedPhone,
                    recipientName: recipient.name ?? "",
                    projectTitle: submission.script?.title ?? "my project"
                ) { messageText in
                    sentMessageText = messageText
                    showingMessageSentPrompt = true
                }
            }
        }
        .sheet(isPresented: $showingMessageSentPrompt) {
            MacMessageSentPromptView(submission: submission, messageText: sentMessageText)
                .frame(minWidth: 340, minHeight: 280)
        }
        .sheet(isPresented: $showingMeetingCalendar) {
            MacMeetingCalendarView(submission: submission)
        }
        .sheet(isPresented: $showingArchiveConfirm) {
            MacConfirmSheet(
                title: "Archive Submission",
                message: "Archive \(submission.script?.title ?? "this submission") → \(submission.recipient?.name ?? "")?\n\nYou can restore it from the Archive.",
                confirmLabel: "Archive",
                confirmColor: .yellow,
                icon: "archivebox"
            ) {
                submission.isArchived = true
                submission.archivedDate = Date()
                submission.followUpDate = nil
                submission.followUpDays = nil
                notificationManager.removeNotification(for: submission)
                try? modelContext.save()
                onArchive()
            }
        }
        .sheet(isPresented: $showingDeleteConfirm) {
            MacConfirmSheet(
                title: "Delete Submission",
                message: "Delete \(submission.script?.title ?? "this submission") → \(submission.recipient?.name ?? "")?\n\nThis cannot be undone.",
                confirmLabel: "Delete",
                confirmColor: .red,
                icon: "trash"
            ) {
                notificationManager.removeNotification(for: submission)
                modelContext.delete(submission)
                try? modelContext.save()
                onDelete()
            }
        }
        .onChange(of: customStatusManager.allStatuses.count) { oldCount, newCount in
            if newCount > oldCount, let newest = customStatusManager.allStatuses.last {
                if !isReadOnly { setStatus(newest) }
            }
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Text(submission.script?.title ?? "Untitled")
                        .font(.avenirTitle)
                        .foregroundColor(.scriptBlue)
                    if let recipient = submission.recipient {
                        RecipientAvatarView(recipient: recipient, size: 34)
                    }
                    Button { showingEditProject = true } label: {
                        Image(systemName: "square.and.pencil")
                            .font(.system(size: 13))
                            .foregroundColor(.scriptBlue.opacity(0.6))
                    }
                    .buttonStyle(.plain)
                }
                HStack(spacing: 6) {
                    Text(submission.recipient?.name ?? "Unknown Recipient")
                        .font(.avenirTitle3)
                        .foregroundColor(.secondary)
                    Button { showingEditRecipient = true } label: {
                        Image(systemName: "square.and.pencil")
                            .font(.system(size: 12))
                            .foregroundColor(.secondary.opacity(0.6))
                    }
                    .buttonStyle(.plain)
                }
                if let company = submission.recipient?.company, !company.isEmpty {
                    Text(company)
                        .font(.avenirSubheadline)
                        .foregroundColor(.secondary)
                }
            }
            Spacer()
            if isModal {
                Button("Close") { dismiss() }
                    .font(.avenirBody).foregroundColor(.white)
                    .padding(.horizontal, 16).padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Color.scriptBlue))
                    .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Details

    private var detailsSection: some View {
        MacFormSection(title: "Submission Details") {
            // Status — read-only shows label only, editable shows popover
            if isReadOnly {
                MacFormRow(label: "Status") {
                    Text(submission.statusDisplayName)
                        .font(.avenirBody)
                        .foregroundColor(submission.statusColor)
                }
            } else {
                Button { showingStatusPicker = true } label: {
                    MacFormRow(label: "Status") {
                        HStack(spacing: 4) {
                            Text(submission.statusDisplayName)
                                .font(.avenirBody).foregroundColor(submission.statusColor)
                            Image(systemName: "chevron.right").font(.caption).foregroundColor(.secondary)
                        }
                    }
                    .frame(maxWidth: .infinity).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Follow Up

    private var followUpSection: some View {
        MacFormSection(title: "Follow Up") {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    if isOverdue {
                        Button {
                            wasOverdueWhenSnoozed = true
                            showingSnooze = true
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "clock.arrow.circlepath")
                                Text("SNOOZE")
                            }
                            .font(.avenirCaption).fontWeight(.medium)
                            .foregroundColor(.black)
                            .padding(.horizontal, 8).padding(.vertical, 4)
                            .background(Capsule().fill(Color.dashboardGold))
                        }
                        .buttonStyle(.plain)
                    } else {
                        Text(currentOption.label)
                            .font(.avenirTitle2)
                            .fontWeight(.bold)
                            .foregroundColor(.dashboardGold)
                    }
                    Spacer()
                    if isOverdue {
                        HStack(spacing: 4) {
                            Image(systemName: "exclamationmark.triangle.fill")
                            Text("OVERDUE")
                        }
                        .font(.avenirCaption).fontWeight(.medium)
                        .foregroundColor(.white)
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .background(Capsule().fill(Color.red))
                    } else {
                        HStack(spacing: 4) {
                            Image(systemName: "calendar")
                                .foregroundColor(.secondary)
                            Text(currentOption.date.formatted(
                                Date.FormatStyle().weekday(.abbreviated).day().month(.abbreviated).year()
                            ))
                            .font(.avenirCaption)
                            .foregroundColor(.secondary)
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
                            try? modelContext.save()
                            let snapshots = (try? modelContext.fetch(FetchDescriptor<Submission>(predicate: #Predicate { $0.isArchived != true }))) ?? []
                            WidgetDataProvider.writeSnapshot(from: snapshots)
                            DispatchQueue.main.async {
                                WidgetCenter.shared.reloadAllTimelines()
                                #if DEBUG
                                print("🔄 WidgetCenter.reloadAllTimelines() called from slider")
                                #endif
                            }
#if DEBUG
print("🎚️ Slider saved — followUpDate: \(opt.date)")
#endif
                        }
                    ),
                    in: 0...Double(FollowUpSliderOption.stepCount - 1),
                    step: 1
                )
                .tint(sliderColor)

                if isOverdue {
                    Text("This submission is overdue — drag the slider to reschedule")
                        .font(.avenirCaption)
                        .foregroundStyle(.red)
                }
            }
            .padding(16)
        }
    }

    // MARK: - Quick Actions

    @State private var showingContactPopover = false
    @State private var showingMessagePopover = false
    @State private var showingMessageCompose = false
    @State private var showingMessageSentPrompt = false
    @State private var showingEmailPicker = false
    @State private var selectedPhone: String = ""
    @State private var selectedEmail: String = ""
    @State private var expandedNoteItem: MacExpandedNoteItem? = nil

    private var quickActionsSection: some View {
        MacFormSection(title: "Actions") {
            HStack(spacing: 12) {

                if !isReadOnly {
                    MacActionButton(icon: "note.text.badge.plus", color: .dashboardGold, title: "Add Note") {
                        showingNoteSheet = true
                    }
                    MacActionButton(icon: "plus.bubble.fill", color: .recipientGreen, title: "Log Response") {
                        showingLogResponseSheet = true
                    }
                }

                // Email — All Platforms only
                if let emailField = submission.recipient?.email, !emailField.isEmpty {
                    let emailList = emailField.split(separator: "|").map(String.init).filter { !$0.isEmpty }
                    if isReadOnly {
                        MacActionButton(icon: "envelope.fill", color: .secondary, title: "Email") {
                            showingUpgrade = true
                        }
                    } else if emailList.count > 1 {
                        MacActionButton(icon: "envelope.fill", color: .scriptBlue, title: "Email") {
                            if selectedEmail.isEmpty { selectedEmail = emailList.first ?? "" }
                            showingEmailPicker = true
                        }
                        .popover(isPresented: $showingEmailPicker, arrowEdge: .top) {
                            VStack(spacing: 0) {
                                Text("Choose email")
                                    .font(.custom("Avenir-Light", size: 12)).foregroundColor(.secondary)
                                    .padding(.top, 12).padding(.horizontal, 16)
                                Divider().padding(.top, 8)
                                ForEach(emailList, id: \.self) { addr in
                                    Button {
                                        selectedEmail = addr
                                        showingEmailPicker = false
                                        showingEmailCompose = true
                                    } label: {
                                        HStack {
                                            Image(systemName: "envelope").foregroundColor(.scriptBlue).frame(width: 20)
                                            Text(addr).font(.custom("Avenir-Light", size: 14)).foregroundColor(.primary)
                                            Spacer()
                                            if selectedEmail == addr {
                                                Image(systemName: "checkmark").foregroundColor(.dashboardGold).font(.caption)
                                            }
                                        }
                                        .padding(.horizontal, 16).padding(.vertical, 10)
                                        .contentShape(Rectangle())
                                    }
                                    .buttonStyle(.plain)
                                    if addr != emailList.last { Divider() }
                                }
                            }
                            .frame(width: 260).padding(.bottom, 8)
                        }
                    } else {
                        MacActionButton(icon: "envelope.fill", color: .scriptBlue, title: "Email") {
                            selectedEmail = emailList.first ?? ""
                            showingEmailCompose = true
                        }
                    }
                }

                // Phone — popover with options, locked for free users
                if let phoneField = submission.recipient?.phone, !phoneField.isEmpty {
                    if isReadOnly {
                        MacActionButton(icon: "phone.fill", color: .secondary, title: "Call") {
                            showingUpgrade = true
                        }
                    } else {
                        let phoneList = phoneField.split(separator: "|").map(String.init).filter { !$0.isEmpty }
                        MacActionButton(icon: "phone.fill", color: .recipientGreen, title: "Call") {
                            if selectedPhone.isEmpty { selectedPhone = phoneList.first ?? "" }
                            showingContactPopover = true
                        }
                        .popover(isPresented: $showingContactPopover, arrowEdge: .top) {
                            CallPopoverContent(
                                phoneField: phoneField,
                                selectedPhone: $selectedPhone,
                                onDismiss: {
                                    showingContactPopover = false
                                    recordMacCall()
                                }
                            )
                        }

                        MacActionButton(icon: "message.fill", color: Color(red: 0.0, green: 0.65, blue: 0.8), title: "Message") {
                            selectedPhone = selectedPhone.isEmpty ? (phoneList.first ?? "") : selectedPhone
                            if phoneList.count > 1 {
                                showingMessagePopover = true
                            } else {
                                selectedPhone = phoneList.first ?? ""
                                showingMessageCompose = true
                            }
                        }
                        .popover(isPresented: $showingMessagePopover, arrowEdge: .top) {
                            MacNumberPickerContent(
                                phoneField: phoneField,
                                selectedPhone: $selectedPhone,
                                onDismiss: {
                                    showingMessagePopover = false
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                                        showingMessageCompose = true
                                    }
                                }
                            )
                        }
                    }
                }

            }
            .padding(16)

            if isReadOnly {
                Divider()
                HStack(spacing: 8) {
                    Image(systemName: "lock.fill").font(.caption).foregroundColor(.secondary)
                    Text("Upgrade to All Platforms to edit")
                        .font(.avenirCaption).foregroundColor(.secondary)
                    Spacer()
                    Button("Upgrade") { showingUpgrade = true }
                        .font(.avenirCaption).bold()
                        .foregroundColor(.black)
                        .padding(.horizontal, 10).padding(.vertical, 5)
                        .background(Capsule().fill(Color.dashboardGold))
                        .buttonStyle(.plain)
                }
                .padding(.horizontal, 16).padding(.bottom, 12)
            }
        }
    }

    private func contactOption(icon: String, color: Color, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: icon).foregroundColor(color).frame(width: 20)
                Text(label).font(.avenirBody).foregroundColor(.primary)
                Spacer()
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
            .padding(.horizontal, 16).padding(.vertical, 10)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Timeline

    private var mostRecentNoteOrResponse: (date: Date, label: String, color: Color, preview: String?)? {
        let items: [(date: Date, label: String, color: Color, preview: String?)] = (submission.notes ?? [])
            .filter { $0.noteType != "submission" }
            .compactMap { note in
                guard let date = note.createdAt else { return nil }
                let label = note.noteType == "response" ? "Response logged" : "Note added"
                let preview = note.content.flatMap { $0.isEmpty ? nil : $0 }
                let color: Color = note.noteType == "response" ? .recipientGreen : .dashboardGold
                return (date: date, label: label, color: color, preview: preview)
            }
        return items.sorted { $0.date > $1.date }.first
    }

    private var timelineSection: some View {
        let events = buildFullTimelineEvents()
        return MacFormSection(title: "History") {
            if events.isEmpty {
                Text("No timeline events")
                    .font(.avenirBody).foregroundColor(.secondary).padding(16)
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        ForEach(Array(events.enumerated()), id: \.offset) { idx, event in
                            VStack(alignment: .leading, spacing: 3) {
                                HStack(alignment: .top, spacing: 10) {
                                    ZStack {
                                        Circle().fill(event.color.opacity(0.2)).frame(width: 28, height: 28)
                                        Image(systemName: event.icon).font(.system(size: 12)).foregroundColor(event.color)
                                    }
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(event.label).font(.avenirBody).foregroundColor(.primary)
                                        Text(event.date.formatted(date: .abbreviated, time: .shortened))
                                            .font(.avenirCaption).foregroundColor(.secondary)
                                        if let detail = event.detail {
                                            Text(detail).font(.avenirBody).foregroundColor(event.color)
                                                .padding(.top, 2)
                                        }
                                    }
                                    Spacer()
                                    if event.detail != nil {
                                        Image(systemName: "chevron.right").font(.caption).foregroundColor(.secondary)
                                    }
                                }
                            }
                            .padding(.horizontal, 16).padding(.vertical, 10)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                if let detail = event.detail {
                                    expandedNoteItem = MacExpandedNoteItem(text: detail, note: event.note)
                                }
                            }
                            if idx < events.count - 1 {
                                Divider().padding(.leading, 54)
                            }
                        }
                    }
                }
                .frame(maxHeight: min(CGFloat(events.count) * 72, 420))
            }
        }
    }

    private struct FullTimelineEvent {
        let date: Date
        let label: String
        let icon: String
        let color: Color
        let detail: String?
        let note: SubmissionNote?
    }

    private func buildFullTimelineEvents() -> [FullTimelineEvent] {
        var events: [FullTimelineEvent] = []

        if let date = submission.submittedDate {
            let note = allNotes.first { $0.noteType == "submission" }
            events.append(FullTimelineEvent(date: date, label: "Submission created", icon: "plus.circle.fill", color: .green, detail: note?.content, note: note))
        }

        for entry in submission.statusHistory ?? [] {
            guard let date = entry.changedAt, let newStatus = entry.newStatus else { continue }
            let desc = entry.previousStatus.map { "Status changed from \($0.capitalized) to \(newStatus.capitalized)" } ?? "Status changed to \(newStatus.capitalized)"
            events.append(FullTimelineEvent(date: date, label: desc, icon: "arrow.triangle.branch", color: .blue, detail: nil, note: nil))
        }

        for note in allNotes {
            guard note.noteType != "submission", let date = note.createdAt else { continue }
            if note.noteType == "response" {
                events.append(FullTimelineEvent(date: note.responseDate ?? date, label: "Response received", icon: "bubble.left.fill", color: .recipientGreen, detail: note.content, note: note))
            } else {
                events.append(FullTimelineEvent(date: date, label: "Note added", icon: "note.text", color: .orange, detail: note.content, note: note))
            }
        }

        if let date = submission.archivedDate, submission.isArchived == true {
            events.append(FullTimelineEvent(date: date, label: "Submission archived", icon: "archivebox.fill", color: .gray, detail: nil, note: nil))
        }

        return events.sorted { $0.date > $1.date }
    }

    private func statusColorFor(_ status: String) -> Color {
        switch status.lowercased() {
        case "query":         return .scriptBlue
        case "submitted":     return .blue
        case "discussing":    return .purple
        case "meeting set":   return .orange
        case "passed":        return .red
        case "optioned":      return .green
        case "sold":          return .dashboardGold
        case "left message":  return .yellow
        case "no response":   return .gray
        default:              return .secondary
        }
    }

    // MARK: - Submission Date

    @State private var showingDatePopover = false

    private var submissionDateSection: some View {
        MacFormSection(title: "Submission Date") {
            Button { showingDatePopover.toggle() } label: {
                MacFormRow(label: "Date Submitted") {
                    Text((submission.submittedDate ?? Date()).formatted(
                        .dateTime.weekday(.abbreviated).day().month(.abbreviated).year()
                    ))
                    .font(.avenirBody)
                    .foregroundColor(.dashboardGold)
                }
                .frame(maxWidth: .infinity)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .popover(isPresented: $showingDatePopover, arrowEdge: .trailing) {
                DatePicker(
                    "",
                    selection: Binding(
                        get: { submission.submittedDate ?? Date() },
                        set: { submission.submittedDate = $0; try? modelContext.save() }
                    ),
                    in: ...Date(),
                    displayedComponents: .date
                )
                .datePickerStyle(.graphical)
                .labelsHidden()
                .tint(.dashboardGold)
                .padding(12)
                .frame(width: 320)
            }
        }
    }



    // MARK: - Danger Zone

    private var dangerZoneSection: some View {
        VStack(spacing: 8) {
            if expandTimeline {
                Button {
                    submission.isArchived = false
                    submission.archivedDate = nil
                    try? modelContext.save()
                    onArchive()
                } label: {
                    Text("Unarchive Submission")
                        .font(.avenirBody)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Capsule().fill(Color.recipientGreen))
                }
                .buttonStyle(.plain)
            } else {
                Button {
                    showingArchiveConfirm = true
                } label: {
                    Text("Archive Submission")
                        .font(.avenirBody)
                        .foregroundColor(.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Capsule().fill(Color.dashboardGold))
                }
                .buttonStyle(.plain)
            }

            Button {
                showingDeleteConfirm = true
            } label: {
                Text("Delete Submission")
                    .font(.avenirBody)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Capsule().fill(Color.red))
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Helpers

    private func initFollowUpDays() {
        followUpIndex = FollowUpSliderOption.index(for: submission.followUpDate)
    }

    private func recordMacCall() {
        CallPromptManager.shared.recordCall(
            recipientName: submission.recipient?.name ?? "",
            recipientID: submission.recipient?.persistentModelID.hashValue.description ?? "",
            submissionID: submission.stableID.uuidString,
            context: modelContext
        )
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
        let terminalStatuses: Set<String> = ["passed", "archived"]
        if terminalStatuses.contains(newValue) {
            notificationManager.removeNotification(for: submission)
        }
        if newValue == "meeting set" && subscriptionManager.currentTier >= .allPlatforms {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                showingMeetingCalendar = true
            }
        }
        try? modelContext.save()
    }
}

// MARK: - Confirm Sheet

struct MacConfirmSheet: View {
    let title: String
    let message: String
    let confirmLabel: String
    let confirmColor: Color
    let icon: String
    let onConfirm: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 24) {
            VStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 40))
                    .foregroundColor(confirmColor)
                Text(title)
                    .font(.avenirTitle2).bold()
                    .foregroundColor(.primary)
                Text(message)
                    .font(.avenirBody)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 8)
            }

            HStack(spacing: 12) {
                Button {
                    dismiss()
                } label: {
                    Text("Cancel")
                        .font(.avenirBody)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Color.scriptBlue))
                        .contentShape(RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)

                Button {
                    onConfirm()
                    dismiss()
                } label: {
                    Text(confirmLabel)
                        .font(.avenirBody)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(RoundedRectangle(cornerRadius: 10).fill(confirmColor))
                        .contentShape(RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(28)
        .frame(width: 360)
    }
}

struct MacFormSection<Content: View>: View {
    let title: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                Rectangle()
                    .fill(Color.scriptBlue.opacity(0.6))
                    .frame(width: 3, height: 12)
                    .cornerRadius(1.5)
                Text(title.uppercased())
                    .font(.system(size: 10, weight: .semibold, design: .default))
                    .tracking(0.8)
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 8)

            VStack(spacing: 0) {
                content()
            }
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(red: 0.13, green: 0.13, blue: 0.13).opacity(0.5))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.white.opacity(0.08), lineWidth: 1))
            )
        }
    }
}

struct MacFormRow<Trailing: View>: View {
    let label: String
    @ViewBuilder let trailing: () -> Trailing

    var body: some View {
        HStack {
            Text(label)
                .font(.avenirBody)
                .foregroundColor(.primary)
            Spacer()
            trailing()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
}

struct MacActionButton: View {
    let icon: String
    let color: Color
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                ZStack {
                    Circle()
                        .fill(color.opacity(0.15))
                        .frame(width: 40, height: 40)
                    Image(systemName: icon)
                        .foregroundColor(color)
                        .font(.system(size: 16))
                }
                Text(title)
                    .font(.avenirCaption)
                    .foregroundColor(.primary)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - LogResponseView (Mac)

// MARK: - Mac Add Note Sheet

struct MacAddNoteSheet: View {
    @Bindable var submission: Submission
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var noteText = ""
    @FocusState private var focused: Bool

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Image(systemName: "note.text.badge.plus")
                    .foregroundColor(.dashboardGold)
                Text("Add Note")
                    .font(.avenirHeadline)
                    .foregroundColor(.primary)
                Spacer()
            }
            .padding(20)
            Divider()

            // Text editor
            TextEditor(text: $noteText)
                .font(.avenirBody)
                .padding(16)
                .frame(minHeight: 140)
                .focused($focused)

            Divider()

            Text("Created: \(Date().formatted(date: .abbreviated, time: .shortened))")
                .font(.avenirCaption)
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16).padding(.vertical, 8)

            Divider()

            // Buttons
            HStack(spacing: 12) {
                Button {
                    dismiss()
                } label: {
                    Text("Cancel")
                        .font(.avenirBody)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(RoundedRectangle(cornerRadius: 8).fill(Color.secondary.opacity(0.5)))
                        .contentShape(RoundedRectangle(cornerRadius: 8))
                }
                .buttonStyle(.plain)

                Button {
                    saveNote()
                } label: {
                    Text("Save")
                        .font(.avenirBody)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(RoundedRectangle(cornerRadius: 8).fill(noteText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? Color.secondary.opacity(0.3) : Color.dashboardGold))
                        .contentShape(RoundedRectangle(cornerRadius: 8))
                }
                .buttonStyle(.plain)
                .keyboardShortcut(.defaultAction)
                .disabled(noteText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding(16)
        }
        .frame(width: 440)
        .onAppear { focused = true }
    }

    private func saveNote() {
        let note = SubmissionNote(content: noteText)
        note.submission = submission
        if submission.notes == nil { submission.notes = [] }
        submission.notes?.append(note)
        modelContext.insert(note)
        submission.updateActivity()
        dismiss()
    }
}

// MARK: - Log Response View

struct LogResponseView: View {
    let submission: Submission
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var responseText = ""
    @State private var responseDate = Date()
    @State private var showingResponseDatePicker = false
    @FocusState private var textFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Image(systemName: "plus.bubble.fill")
                    .foregroundColor(.recipientGreen)
                Text("Log Response")
                    .font(.avenirHeadline)
                    .foregroundColor(.primary)
                Spacer()
            }
            .padding(20)
            Divider()

            // Date picker
            VStack(alignment: .leading, spacing: 8) {
                Text("Response Date")
                    .font(.avenirCaption)
                    .foregroundColor(.secondary)
                Button {
                    showingResponseDatePicker.toggle()
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "calendar")
                            .foregroundColor(.recipientGreen)
                        Text(responseDate.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).year()))
                            .font(.avenirBody)
                            .foregroundColor(.primary)
                        Spacer()
                        Image(systemName: "chevron.down")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color.black.opacity(0.18))
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(Color.secondary.opacity(0.18), lineWidth: 1)
                            )
                    )
                    .contentShape(RoundedRectangle(cornerRadius: 8))
                }
                .buttonStyle(.plain)
                .popover(isPresented: $showingResponseDatePicker, arrowEdge: .trailing) {
                    VStack(spacing: 0) {
                        DatePicker("", selection: $responseDate, displayedComponents: .date)
                            .datePickerStyle(.graphical)
                            .labelsHidden()
                            .tint(.recipientGreen)
                            .padding(12)
                            .frame(width: 320)
                        Button("Done") { showingResponseDatePicker = false }
                            .font(.avenirBody)
                            .foregroundColor(.white)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 8)
                            .background(RoundedRectangle(cornerRadius: 8).fill(Color.recipientGreen))
                            .buttonStyle(.plain)
                            .padding(.bottom, 12)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)

            Divider()

            // Text editor
            VStack(alignment: .leading, spacing: 6) {
                Text("What did they say?")
                    .font(.avenirCaption)
                    .foregroundColor(.secondary)
                TextEditor(text: $responseText)
                    .font(.avenirBody)
                    .frame(minHeight: 120)
                    .focused($textFocused)
            }
            .padding(16)

            Divider()

            // Buttons
            HStack(spacing: 12) {
                Button {
                    dismiss()
                } label: {
                    Text("Cancel")
                        .font(.avenirBody)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(RoundedRectangle(cornerRadius: 8).fill(Color.secondary.opacity(0.5)))
                        .contentShape(RoundedRectangle(cornerRadius: 8))
                }
                .buttonStyle(.plain)

                Button {
                    saveResponse()
                } label: {
                    Text("Save")
                        .font(.avenirBody)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(RoundedRectangle(cornerRadius: 8).fill(responseText.trimmingCharacters(in: .whitespaces).isEmpty ? Color.secondary.opacity(0.3) : Color.recipientGreen))
                        .contentShape(RoundedRectangle(cornerRadius: 8))
                }
                .buttonStyle(.plain)
                .keyboardShortcut(.defaultAction)
                .disabled(responseText.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .padding(16)
        }
        .frame(width: 440)
        .onAppear { textFocused = true }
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

// MARK: - Mac Email Compose View

struct MacEmailComposeView: View {
    let submission: Submission
    var overrideEmail: String? = nil
    var onOpenInMail: (() -> Void)? = nil
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var bodyText: String = ""

    private var recipientEmail: String {
        if let override = overrideEmail, !override.isEmpty { return override }
        return (submission.recipient?.email ?? "").split(separator: "|").first.map(String.init) ?? ""
    }
    private var subject: String {
        let title = submission.script?.title ?? "my project"
        return "Following up on \(title)"
    }

    private var generatedBody: String {
        let firstName = submission.recipient?.name?.components(separatedBy: " ").first ?? "there"
        let title = submission.script?.title ?? "my script"
        return "Hi \(firstName),\n\nHope all is well.\n\nI'm just following up to see if you've had a chance to look at '\(title)'?"
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Image(systemName: "envelope.fill")
                    .foregroundColor(.scriptBlue)
                Text("Send Email")
                    .font(.avenirHeadline)
                Spacer()
                Button("Cancel") { dismiss() }
                    .font(.avenirBody)
                    .foregroundColor(.white)
                    .padding(.horizontal, 16).padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Color.scriptBlue))
                    .buttonStyle(.plain)
            }
            .padding(20)

            Divider()

            // To / Subject fields
            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    Text("To")
                        .font(.avenirCaption)
                        .foregroundColor(.secondary)
                        .frame(width: 52, alignment: .trailing)
                    Text(recipientEmail)
                        .font(.avenirBody)
                        .foregroundColor(.primary)
                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)

                Divider().padding(.leading, 76)

                HStack(spacing: 8) {
                    Text("Subject")
                        .font(.avenirCaption)
                        .foregroundColor(.secondary)
                        .frame(width: 52, alignment: .trailing)
                    Text(subject)
                        .font(.avenirBody)
                        .foregroundColor(.primary)
                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
            }

            Divider()

            // Body editor
            TextEditor(text: $bodyText)
                .font(.avenirBody)
                .padding(16)
                .frame(minHeight: 200)

            Divider()

            // Actions
            VStack(spacing: 8) {
                Button {
                    openInMail()
                    saveNoteAndDismiss()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "envelope.badge.fill")
                        Text("Send via Email & Log to History")
                    }
                    .font(.avenirHeadline)
                    .foregroundColor(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Color.dashboardGold))
                    .contentShape(RoundedRectangle(cornerRadius: 8))
                }
                .buttonStyle(.plain)

                Button {
                    openInMail()
                    dismiss()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                        onOpenInMail?()
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "arrow.up.forward.app")
                        Text("Open in Mail")
                    }
                    .font(.avenirBody)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Color.purple))
                    .contentShape(RoundedRectangle(cornerRadius: 8))
                }
                .buttonStyle(.plain)

                Button {
                    dismiss()
                } label: {
                    Text("Cancel")
                        .font(.avenirBody)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Color.scriptBlue))
                }
                .buttonStyle(.plain)
            }
            .padding(16)
        }
        .onAppear { bodyText = generatedBody }
    }

    private func saveNoteAndDismiss() {
        let text = bodyText.trimmingCharacters(in: .whitespacesAndNewlines)
        if !text.isEmpty {
            let note = SubmissionNote(
                content: text,
                createdAt: Date(),
                noteType: "general"
            )
            note.submission = submission
            modelContext.insert(note)
            try? modelContext.save()
        }
        dismiss()
    }

    private func openInMail() {
        let allowedChars = CharacterSet.urlQueryAllowed.subtracting(CharacterSet(charactersIn: "+&="))
        let encSubject = subject.addingPercentEncoding(withAllowedCharacters: allowedChars) ?? ""
        let encBody = bodyText.addingPercentEncoding(withAllowedCharacters: allowedChars) ?? ""
        let urlString = "mailto:\(recipientEmail)?subject=\(encSubject)&body=\(encBody)"
        #if os(macOS)
        if let url = URL(string: urlString) {
            NSWorkspace.shared.open(url)
        }
        #endif
    }
}


fileprivate struct MacExpandedNoteItem: Identifiable {
    var id: String { text }
    let text: String
    let note: SubmissionNote?
}

// MARK: - Mac Edit Note Sheet

fileprivate struct MacEditNoteSheet: View {
    let item: MacExpandedNoteItem
    let modelContext: ModelContext

    @Environment(\.dismiss) private var dismiss
    @State private var editedText: String = ""

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(item.note != nil ? "Edit Note" : "Note")
                    .font(.avenirHeadline)
                Spacer()
                Button("Done") {
                    saveIfNeeded()
                    dismiss()
                }
                .font(.avenirBody).foregroundColor(.white)
                .padding(.horizontal, 16).padding(.vertical, 8)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color.scriptBlue))
                .buttonStyle(.plain)
            }
            .padding(20)

            Divider()

            if item.note != nil {
                TextEditor(text: $editedText)
                    .font(.avenirBody)
                    .padding(16)
                    .frame(minHeight: 160)
            } else {
                ScrollView {
                    Text(editedText)
                        .font(.avenirBody)
                        .foregroundColor(.primary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(16)
                }
                .frame(minHeight: 160)
            }
        }
        .frame(minWidth: 360)
        .onAppear { editedText = item.text }
    }

    private func saveIfNeeded() {
        guard let note = item.note else { return }
        let trimmed = editedText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed != item.text else { return }
        note.content = trimmed
        try? modelContext.save()
    }
}
