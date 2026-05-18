// TactraMac/Views/Submissions/MacAddSubmissionView.swift — 25 Apr 2026 mac a24
import SwiftUI
import SwiftData

struct MacAddSubmissionView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var notificationManager: NotificationManager
    @EnvironmentObject private var subscriptionManager: SubscriptionManager

    @Query(sort: \Script.title) private var scripts: [Script]
    @Query(sort: \Recipient.name) private var recipients: [Recipient]
    @Query private var allSubmissions: [Submission]

    var preselectedScript: Script? = nil
    var preselectedRecipient: Recipient? = nil

    @State private var selectedScript: Script? = nil
    @State private var selectedRecipient: Recipient? = nil
    @State private var method = "email"
    @State private var status = "query"
    @State private var submittedDate = Date()
    @State private var followUpIndex = FollowUpSliderOption.defaultIndex
    @State private var draftNumber = ""
    @State private var useDraftDate = false
    @State private var draftDate = Date()

    @State private var showingScriptPicker = false
    @State private var showingRecipientPicker = false
    @State private var showingStatusPicker = false
    @State private var showingMethodPicker = false
    @State private var showingSubmittedDatePicker = false
    @State private var showingDraftDatePicker = false
    @State private var showingAddProject = false
    @State private var showingAddRecipient = false
    @State private var showingUpgrade = false

    @StateObject private var customStatusManager = CustomStatusManager.shared

    private var currentOption: FollowUpSliderOption { FollowUpSliderOption.option(at: followUpIndex) }
    private var isOverdue: Bool { currentOption.isOverdue }
    private var sliderColor: Color { isOverdue ? .red : .dashboardGold }

    private var atSubmissionLimit: Bool {
        allSubmissions.count >= subscriptionManager.currentTier.maxSubmissions
    }

    private var canSave: Bool {
        selectedScript != nil && selectedRecipient != nil
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    submissionSection
                    detailsSection
                    followUpSection
                    draftSection
                }
                .padding(24)
            }
            .safeAreaInset(edge: .top, spacing: 0) {
                VStack(spacing: 0) {
                    HStack {
                        Button("Cancel") { dismiss() }
                            .font(.avenirBody)
                            .foregroundColor(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(RoundedRectangle(cornerRadius: 10).fill(Color.scriptBlue))
                            .buttonStyle(.plain)
                        Spacer()
                        Text("New Submission")
                            .font(.avenirHeadline)
                            .foregroundColor(.primary)
                        Spacer()
                        Button("Save") {
                            if atSubmissionLimit { showingUpgrade = true }
                            else { saveSubmission() }
                        }
                        .disabled(!canSave)
                        .font(.avenirBody)
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(RoundedRectangle(cornerRadius: 10).fill(canSave ? Color.green : Color.secondary.opacity(0.4)))
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 14)
                    Divider()
                }
                .background(.ultraThinMaterial)
            }
            .onAppear {
                selectedScript = preselectedScript
                selectedRecipient = preselectedRecipient
            }
            .sheet(isPresented: $showingScriptPicker) {
                MacProjectPickerSheet(selectedScript: $selectedScript) {
                    showingAddProject = true
                }
            }
            .sheet(isPresented: $showingRecipientPicker) {
                MacRecipientPickerSheet(selectedRecipient: $selectedRecipient) {
                    showingAddRecipient = true
                }
            }
            .sheet(isPresented: $showingStatusPicker) {
                MacStatusPickerSheet(selectedStatus: $status) {}
            }
            .sheet(isPresented: $showingMethodPicker) {
                MacMethodPickerSheet(selectedMethod: $method)
            }
            .sheet(isPresented: $showingAddProject) {
                MacAddProjectView { newScript in
                    selectedScript = newScript
                }
            }
            .sheet(isPresented: $showingAddRecipient) {
                MacAddRecipientView { newRecipient in
                    selectedRecipient = newRecipient
                }
            }
            .sheet(isPresented: $showingUpgrade) {
                UpgradeView().environmentObject(subscriptionManager)
            }
        }
    }

    @ViewBuilder
    private var submissionSection: some View {
        MacFormSection(title: "Submission") {
            Button { showingScriptPicker = true } label: {
                MacFormRow(label: "Project") {
                    HStack(spacing: 4) {
                        Text(selectedScript?.title ?? "Select")
                            .font(.avenirBody)
                            .foregroundColor(selectedScript == nil ? .secondary : .primary)
                        Image(systemName: "chevron.right").font(.caption).foregroundColor(.secondary)
                    }
                }
                .frame(maxWidth: .infinity).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            Divider().padding(.leading, 16)
            Button { showingRecipientPicker = true } label: {
                MacFormRow(label: "Recipient") {
                    HStack(spacing: 4) {
                        Text(selectedRecipient?.name ?? "Select")
                            .font(.avenirBody)
                            .foregroundColor(selectedRecipient == nil ? .secondary : .primary)
                        Image(systemName: "chevron.right").font(.caption).foregroundColor(.secondary)
                    }
                }
                .frame(maxWidth: .infinity).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }

    @ViewBuilder
    private var detailsSection: some View {
        MacFormSection(title: "Submission Details") {
            Button { showingStatusPicker = true } label: {
                MacFormRow(label: "Status") {
                    HStack(spacing: 4) {
                        Text(status.capitalized).font(.avenirBody).foregroundColor(.secondary)
                        Image(systemName: "chevron.right").font(.caption).foregroundColor(.secondary)
                    }
                }
                .frame(maxWidth: .infinity).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            Divider().padding(.leading, 16)
            Divider().padding(.leading, 16)
            Button { showingMethodPicker = true } label: {
                MacFormRow(label: "Method") {
                    HStack(spacing: 4) {
                        Text(method.capitalized).font(.avenirBody).foregroundColor(.secondary)
                        Image(systemName: "chevron.right").font(.caption).foregroundColor(.secondary)
                    }
                }
                .frame(maxWidth: .infinity).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            Divider().padding(.leading, 16)
            Button { showingSubmittedDatePicker.toggle() } label: {
                MacFormRow(label: "Submission Date") {
                    Text(submittedDate.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).year()))
                        .font(.avenirBody)
                        .foregroundColor(.dashboardGold)
                }
            }
            .buttonStyle(.plain)
            .popover(isPresented: $showingSubmittedDatePicker, arrowEdge: .trailing) {
                DatePicker("", selection: $submittedDate, in: ...Date(), displayedComponents: .date)
                    .datePickerStyle(.graphical)
                    .labelsHidden()
                    .tint(.dashboardGold)
                    .padding(12)
                    .frame(width: 320)
            }
        }
    }

    @ViewBuilder
    private var followUpSection: some View {
        MacFormSection(title: "Follow Up") {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(currentOption.label)
                        .font(.avenirTitle2).fontWeight(.bold)
                        .foregroundColor(.dashboardGold)
                    Spacer()
                    HStack(spacing: 4) {
                        Image(systemName: "calendar").foregroundColor(.secondary)
                        Text(currentOption.date.formatted(
                            Date.FormatStyle().weekday(.abbreviated).day().month(.abbreviated).year()
                        ))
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
                .tint(sliderColor)
            }
            .padding(16)
        }
    }

    @ViewBuilder
    private var draftSection: some View {
        MacFormSection(title: "Draft / Version (optional)") {
            MacFormRow(label: "Draft Number") {
                TextField("e.g. 1, 2, v23", text: $draftNumber)
                    .font(.avenirBody)
                    .multilineTextAlignment(.trailing)
                    .frame(width: 100)
            }
            Divider().padding(.leading, 16)
            MacFormRow(label: "Include Draft Date") {
                Toggle("", isOn: $useDraftDate).labelsHidden()
            }
            if useDraftDate {
                Divider().padding(.leading, 16)
                Button { showingDraftDatePicker.toggle() } label: {
                    MacFormRow(label: "Draft Date") {
                        Text(draftDate.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).year()))
                            .font(.avenirBody)
                            .foregroundColor(.dashboardGold)
                    }
                }
                .buttonStyle(.plain)
                .popover(isPresented: $showingDraftDatePicker, arrowEdge: .trailing) {
                    VStack(spacing: 0) {
                        DatePicker("", selection: $draftDate, displayedComponents: .date)
                            .datePickerStyle(.graphical)
                            .labelsHidden()
                            .tint(.dashboardGold)
                            .padding(12)
                            .frame(width: 320)
                        Button("Done") { showingDraftDatePicker = false }
                            .font(.avenirBody).foregroundColor(.white)
                            .padding(.horizontal, 20).padding(.vertical, 8)
                            .background(RoundedRectangle(cornerRadius: 8).fill(Color.scriptBlue))
                            .buttonStyle(.plain)
                            .padding(.bottom, 12)
                    }
                }
            }
        }
    }

    private func saveSubmission() {
        guard let script = selectedScript, let recipient = selectedRecipient else { return }
        let draftNum = draftNumber.trimmingCharacters(in: .whitespaces).isEmpty ? nil : draftNumber.trimmingCharacters(in: .whitespaces)
        let draftDateValue = useDraftDate ? draftDate : nil
        let opt = currentOption

        let submission = Submission(
            script: script,
            recipient: recipient,
            method: method,
            status: status,
            followUpDays: opt.daysValue ?? 0,
            draftNumber: nil,
            draftDate: draftDateValue,
            submittedDate: submittedDate
        )
        submission.followUpDate = opt.date

        if script.submissions == nil { script.submissions = [] }
        script.submissions?.append(submission)
        if recipient.submissions == nil { recipient.submissions = [] }
        recipient.submissions?.append(submission)
        modelContext.insert(submission)

        var noteparts: [String] = []
        noteparts.append("Submitted via \(method.capitalized) on \(submittedDate.formatted(date: .long, time: .omitted)).")
        if let dn = draftNum { noteparts.append("Draft \(dn).") }
        if let dd = draftDateValue { noteparts.append("Draft date: \(dd.formatted(date: .long, time: .omitted)).") }
        let note = SubmissionNote(
            content: noteparts.joined(separator: " "),
            createdAt: submittedDate,
            noteType: "submission"
        )
        modelContext.insert(note)
        note.submission = submission
        if submission.notes == nil { submission.notes = [] }
        submission.notes?.append(note)

        notificationManager.scheduleNotification(for: submission)
        try? modelContext.save()
        dismiss()
    }
}
