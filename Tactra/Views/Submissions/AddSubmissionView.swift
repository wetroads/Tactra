// Tactra/Views/Submissions/AddSubmissionView.swift — 25 Apr 2026 a19
import SwiftUI
import SwiftData
import Contacts

struct AddSubmissionView: View {
    var onDismiss: (() -> Void)? = nil   // iPad injects this; iPhone leaves nil
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var subscriptionManager: SubscriptionManager
    @EnvironmentObject private var notificationManager: NotificationManager

    @Query(sort: \Script.title) private var scripts: [Script]
    @Query(sort: \Recipient.name) private var recipients: [Recipient]
    @Query private var allSubmissions: [Submission]

    // Optional — only used when presented from the tab bar
    var selectedTab: Binding<Int>?
    var resetTrigger: Binding<Int>?

    // Optional pre-selection — used when launched from a project or recipient tile
    var preselectedScript: Script? = nil
    var preselectedRecipient: Recipient? = nil

    @State private var selectedScript: Script? = nil
    @State private var selectedRecipient: Recipient? = nil
    @State private var method = "email"
    @State private var status = "query"
    @State private var submittedDate = Date()
    @State private var followUpIndex = FollowUpSliderOption.defaultIndex
    @State private var draftNumber = ""
    @State private var draftDate = Date()
    @State private var useDraftDate = false

    enum Field { case draft }
    @FocusState private var focusedField: Field?

    @State private var showingScriptPicker = false
    @State private var showingRecipientPicker = false
    @State private var showingStatusPicker = false
    @State private var showingAddProject = false
    @State private var showingAddRecipient = false
    @State private var showingAddCustomStatus = false
    @State private var showingUpgrade = false
    @State private var showingContactPicker = false
    @State private var showingMeetingAlert = false
    @State private var savedSubmissionForMeeting: Submission? = nil
    @State private var showingMeetingCalendar = false

    @State private var previousScriptCount = 0
    @State private var previousRecipientCount = 0
    @State private var knownScriptIDs: Set<PersistentIdentifier> = []
    @State private var knownRecipientIDs: Set<PersistentIdentifier> = []
    @State private var hasSeededState = false

    let methods = ["email", "hard copy", "online form", "competition entry", "digital submission"]
    @StateObject private var customStatusManager = CustomStatusManager.shared
    @StateObject private var contactImporter = ContactImporter()

    private var scriptIsLocked: Bool { preselectedScript != nil }
    private var recipientIsLocked: Bool { preselectedRecipient != nil }

    private func resetForm() {
        selectedScript = preselectedScript
        selectedRecipient = preselectedRecipient
        method = "email"
        status = "query"
        submittedDate = Date()
        followUpIndex = FollowUpSliderOption.defaultIndex
        draftNumber = ""
        draftDate = Date()
        useDraftDate = false
        showingScriptPicker = false
        showingRecipientPicker = false
        showingStatusPicker = false
        showingAddProject = false
        showingAddRecipient = false
        showingAddCustomStatus = false
        showingUpgrade = false
        hasSeededState = false
    }

    private var currentOption: FollowUpSliderOption { FollowUpSliderOption.option(at: followUpIndex) }
    private var followUpDate: Date { currentOption.date }

    @ViewBuilder
    private var projectRow: some View {
        if scriptIsLocked {
            HStack {
                Text("Project").font(.avenirBody).foregroundColor(.primary)
                Spacer()
                Text(selectedScript?.title ?? "")
                    .font(.avenirBody).foregroundColor(.secondary).lineLimit(1)
            }
        } else {
            Button { showingScriptPicker = true } label: {
                HStack {
                    Text("Project").font(.avenirBody).foregroundColor(.primary)
                    Spacer()
                    Text(selectedScript?.title ?? "Select")
                        .font(.avenirBody)
                        .foregroundColor(selectedScript == nil ? Color.secondary : Color.primary)
                        .lineLimit(1)
                    Image(systemName: "chevron.right").font(.caption).foregroundColor(.secondary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }

    @ViewBuilder
    private var recipientRow: some View {
        if recipientIsLocked {
            HStack {
                Text("Recipient").font(.avenirBody).foregroundColor(.primary)
                Spacer()
                Text(selectedRecipient?.name ?? "")
                    .font(.avenirBody).foregroundColor(.secondary).lineLimit(1)
            }
        } else {
            Button { showingRecipientPicker = true } label: {
                HStack {
                    Text("Recipient").font(.avenirBody).foregroundColor(.primary)
                    Spacer()
                    Text(selectedRecipient?.name ?? "Select")
                        .font(.avenirBody)
                        .foregroundColor(selectedRecipient == nil ? Color.secondary : Color.primary)
                        .lineLimit(1)
                    Image(systemName: "chevron.right").font(.caption).foregroundColor(.secondary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }

    @ViewBuilder
    private var submissionDetailsSection: some View {
        Section(header: Text("Submission Details").font(.avenirBody)) {
            Button { showingStatusPicker = true } label: {
                HStack {
                    Text("Status").font(.avenirBody).foregroundColor(.primary)
                    Spacer()
                    Text(status.capitalized).font(.avenirBody).foregroundColor(.secondary).lineLimit(1)
                    Image(systemName: "chevron.right").font(.caption).foregroundColor(.secondary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            Picker(selection: $method, label: Text("Method").font(.avenirBody)) {
                ForEach(methods, id: \.self) { m in
                    Text(m.capitalized).font(.avenirBody).tag(m)
                }
            }
            .pickerStyle(.navigationLink)
            DatePicker("Submission Date", selection: $submittedDate, in: ...Date(), displayedComponents: .date)
                .font(.avenirBody)
        }
    }

    @ViewBuilder
    private var followUpSection: some View {
        Section(header: Text("Follow-up").font(.avenirBody)) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(currentOption.label)
                        .font(.avenirTitle2).fontWeight(.bold).foregroundColor(currentOption.isOverdue ? .red : .dashboardGold)
                    Spacer()
                    HStack(spacing: 4) {
                        Image(systemName: "calendar").foregroundColor(.secondary)
                        Text(followUpDate.formatted(Date.FormatStyle().weekday(.abbreviated).day().month(.abbreviated).year()))
                            .font(.avenirCaption).foregroundColor(.secondary)
                    }
                }
                Slider(
                    value: Binding(
                        get: { Double(followUpIndex) },
                        set: { followUpIndex = min(FollowUpSliderOption.stepCount - 1, max(0, Int($0))) }
                    ),
                    in: 0...Double(FollowUpSliderOption.stepCount - 1), step: 1
                )
                .tint(currentOption.isOverdue ? .red : .dashboardGold)
                .simultaneousGesture(DragGesture(minimumDistance: 0))
            }
            .padding(.vertical, 8)
        }
    }

    @ViewBuilder
    private var draftSection: some View {
        Section(header: Text("Draft / Version (optional)").font(.avenirBody)) {
            TextField("e.g. 1, 2, v23", text: $draftNumber)
                .font(.avenirBody)
                .focused($focusedField, equals: .draft)
            Toggle(isOn: $useDraftDate) { Text("Include draft date").font(.avenirBody) }
                .tint(.scriptBlue)
            if useDraftDate {
                DatePicker(selection: $draftDate, displayedComponents: .date,
                           label: { Text("Draft date").font(.avenirBody) })
            }
        }
    }

    private func formView() -> some View {
        ScrollViewReader { proxy in
            Form {
                Section {
                    projectRow
                        .id("top")
                    recipientRow
                }
                submissionDetailsSection
                followUpSection
                draftSection
            }
            .task {
                proxy.scrollTo("top", anchor: .top)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("New Submission").font(.avenirHeadline).foregroundColor(.primary)
            }
            ToolbarItem(placement: .topBarLeading) {
                Button("Cancel") {
                    if selectedTab != nil { selectedTab?.wrappedValue = 0 }
                    onDismiss?() ?? dismiss()
                }
                .font(.avenirBody)
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.capsule)
                .tint(.scriptBlue)
                .controlSize(.regular)
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("Save") {
                    if allSubmissions.count >= subscriptionManager.currentTier.maxSubmissions {
                        showingUpgrade = true
                    } else {
                        let saved = saveSubmission()
                        if status == "meeting set" && subscriptionManager.currentTier.canSetMeeting {
                            savedSubmissionForMeeting = saved
                            showingMeetingAlert = true
                        } else {
                            if selectedTab != nil { selectedTab?.wrappedValue = 0 }
                            onDismiss?() ?? dismiss()
                        }
                    }
                }
                .disabled(selectedScript == nil || selectedRecipient == nil)
                .font(.avenirBody.bold())
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.capsule)
                .tint(.recipientGreen)
                .controlSize(.regular)
            }
        }
    }

    private func upgradeSheet() -> some View {
        Color.clear.sheet(isPresented: $showingUpgrade) { UpgradeView() }
            .alert("Add to Calendar?", isPresented: $showingMeetingAlert) {
                Button("Add to Calendar") {
                    showingMeetingCalendar = true
                }
                Button("Skip") {
                    if selectedTab != nil { selectedTab?.wrappedValue = 0 }
                    onDismiss?() ?? dismiss()
                }
            } message: {
                Text("Would you like to add this meeting to your calendar?")
            }
            .sheet(isPresented: $showingMeetingCalendar, onDismiss: {
                if selectedTab != nil { selectedTab?.wrappedValue = 0 }
                onDismiss?() ?? dismiss()
            }) {
                if let submission = savedSubmissionForMeeting {
                    MeetingCalendarView(submission: submission)
                }
            }
    }

    private func statusSheet() -> some View {
        Color.clear.sheet(isPresented: $showingStatusPicker) {
            StatusPickerSheet(
                statuses: customStatusManager.addableStatuses + customStatusManager.allStatuses.filter { !customStatusManager.addableStatuses.contains($0) },
                selectedStatus: $status,
                onAddCustom: {
                    if !subscriptionManager.currentTier.canCustomStatus {
                        showingUpgrade = true
                    } else {
                        showingAddCustomStatus = true
                    }
                }
            )
        }
        .sheet(isPresented: $showingAddCustomStatus) { NavigationStack { CustomStatusView(autoShowAdd: true) } }
        .onChange(of: customStatusManager.allStatuses.count) { oldCount, newCount in
            if newCount > oldCount, let newest = customStatusManager.allStatuses.last {
                status = newest
            }
        }
    }

    private func projectSheet() -> some View {
        Color.clear.sheet(isPresented: $showingScriptPicker) {
            ProjectPickerSheet(
                items: scripts,
                selectedItem: $selectedScript,
                onAddNew: {
                    if scripts.count >= subscriptionManager.currentTier.maxProjects {
                        showingUpgrade = true
                    } else {
                        showingAddProject = true
                    }
                }
            )
        }
        .sheet(isPresented: $showingAddProject) { AddProjectView() }
    }

    private func recipientSheet() -> some View {
        Color.clear.sheet(isPresented: $showingRecipientPicker) {
            RecipientPickerSheet(
                items: recipients,
                selectedItem: $selectedRecipient,
                onAddNew: {
                    if recipients.count >= subscriptionManager.currentTier.maxRecipients {
                        showingUpgrade = true
                    } else {
                        showingAddRecipient = true
                    }
                },
                onImportContact: {
                    if !subscriptionManager.currentTier.canImportContacts {
                        showingUpgrade = true
                    } else {
                        let status = CNContactStore.authorizationStatus(for: .contacts)
                        if status == .denied || status == .restricted {
                            contactImporter.errorMessage = "Contacts access is denied. Please enable it in Settings → Privacy → Contacts."
                            contactImporter.showSettingsAlert = true
                        } else {
                            showingContactPicker = true
                        }
                    }
                }
            )
        }
        .sheet(isPresented: $showingAddRecipient) {
            AddRecipientView()
                .presentationDetents([.large])
        }
    }

    private func contactPickerSheet() -> some View {
        Color.clear.sheet(isPresented: $showingContactPicker) {
            ContactPicker(
                onSelectContacts: { contacts in
                    contactImporter.importContacts(contacts, context: modelContext)
                }
            )
        }
    }

    private func contactsAlert() -> some View {
        Color.clear.alert("Contacts Access Required", isPresented: $contactImporter.showSettingsAlert) {
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(contactImporter.errorMessage)
        }
    }

    private func duplicateContactAlert() -> some View {
        Color.clear.alert("Duplicate Contacts Skipped", isPresented: $contactImporter.showDuplicateWarning) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(contactImporter.duplicateWarningMessage)
        }
    }

    private func appearHandler() -> some View {
        Color.clear.onAppear {
            guard !hasSeededState else {
                focusedField = nil
                return
            }
            hasSeededState = true
            if selectedScript == nil { selectedScript = preselectedScript }
            if selectedRecipient == nil { selectedRecipient = preselectedRecipient }
            previousScriptCount = scripts.count
            previousRecipientCount = recipients.count
            knownScriptIDs = Set(scripts.map { $0.persistentModelID })
            knownRecipientIDs = Set(recipients.map { $0.persistentModelID })
            focusedField = nil
        }
        .task {
            focusedField = nil
        }
    }

    private func resetHandler() -> some View {
        Color.clear.onChange(of: resetTrigger?.wrappedValue) { _, _ in resetForm() }
    }

    private func scriptCountHandler() -> some View {
        Color.clear.onChange(of: scripts.count) { _, newCount in
            if newCount > previousScriptCount {
                if let newest = scripts.first(where: { !knownScriptIDs.contains($0.persistentModelID) }) {
                    selectedScript = newest
                    showingScriptPicker = false
                }
            }
            previousScriptCount = newCount
            knownScriptIDs = Set(scripts.map { $0.persistentModelID })
        }
    }

    private func recipientCountHandler() -> some View {
        Color.clear.onChange(of: recipients.count) { _, newCount in
            if newCount > previousRecipientCount {
                if let newest = recipients.first(where: { !knownRecipientIDs.contains($0.persistentModelID) }) {
                    selectedRecipient = newest
                    if !contactImporter.isShowingPicker { showingRecipientPicker = false }
                }
            }
            previousRecipientCount = newCount
            knownRecipientIDs = Set(recipients.map { $0.persistentModelID })
        }
    }

    private func contactImportHandler() -> some View {
        Color.clear.onChange(of: contactImporter.importStatus) { (_: String?, newStatus: String?) in
            guard newStatus != nil else { return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                if let newest = recipients.first(where: { !knownRecipientIDs.contains($0.persistentModelID) }) {
                    selectedRecipient = newest
                    if !contactImporter.isShowingPicker { showingRecipientPicker = false }
                }
                knownRecipientIDs = Set(recipients.map { $0.persistentModelID })
            }
        }
    }

    var body: some View {
        NavigationStack {
            formView()
                .background {
                    ZStack {
                        upgradeSheet()
                        statusSheet()
                        projectSheet()
                        recipientSheet()
                        contactPickerSheet()
                        contactsAlert()
                        duplicateContactAlert()
                    }
                }
                .background {
                    ZStack {
                        appearHandler()
                        resetHandler()
                        scriptCountHandler()
                        recipientCountHandler()
                        contactImportHandler()
                    }
                }
        }
    }

    @discardableResult
    private func saveSubmission() -> Submission {
        let script = selectedScript!
        let recipient = selectedRecipient!
        let draftNum = draftNumber.trimmingCharacters(in: .whitespaces).isEmpty ? nil : draftNumber.trimmingCharacters(in: .whitespaces)
        let draftDateValue = useDraftDate ? draftDate : nil

        let submission = Submission(
            script: script, recipient: recipient,
            method: method, status: status,
            followUpDays: currentOption.daysValue ?? 0,
            draftNumber: nil, draftDate: draftDateValue,
            submittedDate: submittedDate
        )
        submission.followUpDate = currentOption.date

        notificationManager.scheduleNotification(for: submission)

        if script.submissions == nil { script.submissions = [] }
        script.submissions?.append(submission)
        if recipient.submissions == nil { recipient.submissions = [] }
        recipient.submissions?.append(submission)

        modelContext.insert(submission)

        let note = SubmissionNote(
            content: buildNoteContent(method: method, date: submittedDate, draftNum: draftNum, draftDate: draftDateValue),
            createdAt: submittedDate, noteType: "submission"
        )
        modelContext.insert(note)
        note.submission = submission
        if submission.notes == nil { submission.notes = [] }
        submission.notes?.append(note)

        try? modelContext.save()
        return submission
    }

    private func buildNoteContent(method: String, date: Date, draftNum: String?, draftDate: Date?) -> String {
        var parts = ["Submitted via \(method) on \(date.formatted(date: .long, time: .omitted))."]
        if let d = draftNum {
            var s = "Draft \(d)"
            if let dd = draftDate { s += " (dated \(dd.formatted(date: .abbreviated, time: .omitted)))" }
            parts.append(s + ".")
        } else if let dd = draftDate {
            parts.append("Draft date: \(dd.formatted(date: .abbreviated, time: .omitted)).")
        }
        return parts.joined(separator: " ")
    }
}
