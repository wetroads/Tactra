// TactraMac/Views/Submissions/MacGroupView.swift — 20 Apr 2026 mac a39
import SwiftUI
import SwiftData

struct MacGroupView: View {
    let groupOption: DashboardGroupOption

    @EnvironmentObject private var appRouter: AppRouter
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var notificationManager: NotificationManager
    @EnvironmentObject private var subscriptionManager: SubscriptionManager

    @Query(
        filter: #Predicate<Submission> { $0.isArchived != true },
        sort: \Submission.followUpDate, order: .forward
    ) private var submissions: [Submission]

    @Query(sort: \Script.title) private var allScripts: [Script]
    @Query(sort: \Recipient.name) private var allRecipients: [Recipient]

    @State private var selectedSubmission: Submission?
    @State private var submissionToSnooze: Submission?
    @State private var selectedScript: Script?
    @State private var selectedRecipient: Recipient?
    @State private var selectedGroupSubmissions: [Submission]? = nil
    @State private var selectedGroupTitle: String = ""
    @State private var selectedGroupUseStatusColor: Bool = false
    @State private var searchText = ""
    @State private var submissionToDelete: Submission?
    @State private var showingDeleteConfirm = false

    @State private var addSubmissionForScript: Script? = nil
    @State private var addSubmissionForRecipient: Recipient? = nil
    @State private var editScript: Script? = nil
    @State private var editRecipient: Recipient? = nil

    // Accordion
    @State private var expandedScriptID: PersistentIdentifier? = nil
    @State private var expandedRecipientID: PersistentIdentifier? = nil
    @State private var showingEmailComposeForRecipient: Recipient? = nil
    @State private var showingContactPopover: Recipient? = nil
    @State private var showingPhonePopoverForRecipient: PersistentIdentifier? = nil
    @State private var showingMessagePopoverForRecipient: PersistentIdentifier? = nil
    @State private var showingEmailPickerForRecipient: PersistentIdentifier? = nil
    @State private var selectedPhoneForRecipient: [PersistentIdentifier: String] = [:]
    @State private var selectedEmailForRecipient: String? = nil
    @State private var scriptToDelete: Script? = nil
    @State private var recipientToDelete: Recipient? = nil
    @State private var showingDeleteScriptConfirm = false
    @State private var showingDeleteRecipientConfirm = false

    private var stateKey: String { "macGroup_\(groupOption.rawValue)" }

    private func saveColumnTwoState() {
        switch groupOption {
        case .time, .status:
            UserDefaults.standard.set(selectedGroupTitle, forKey: stateKey + "_groupTitle")
        case .projects:
            let title = allScripts.first(where: { $0.persistentModelID == expandedScriptID })?.title ?? ""
            UserDefaults.standard.set(title, forKey: stateKey + "_scriptTitle")
        case .recipients:
            let name = allRecipients.first(where: { $0.persistentModelID == expandedRecipientID })?.name ?? ""
            UserDefaults.standard.set(name, forKey: stateKey + "_recipientName")
        case .all:
            break
        }
    }

    private func restoreColumnTwoState() {
        switch groupOption {
        case .time:
            guard let title = UserDefaults.standard.string(forKey: stateKey + "_groupTitle"), !title.isEmpty else { return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                if let group = self.timeGroups.first(where: { $0.period.rawValue == title }) {
                    let sorted = self.sortedSubs(group.submissions)
                    switch sorted.count {
                    case 0:
                        break
                    case 1:
                        self.selectedSubmission = sorted[0]
                        self.selectedGroupSubmissions = nil
                        self.selectedGroupTitle = ""
                    default:
                        self.selectedGroupSubmissions = sorted
                        self.selectedGroupTitle = title
                        self.selectedGroupUseStatusColor = true
                    }
                }
            }
        case .status:
            guard let title = UserDefaults.standard.string(forKey: stateKey + "_groupTitle"), !title.isEmpty else { return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                if let group = self.statusGroups.first(where: { $0.displayName == title }) {
                    let sorted = self.sortedSubs(group.submissions)
                    switch sorted.count {
                    case 0:
                        break
                    case 1:
                        self.selectedSubmission = sorted[0]
                        self.selectedGroupSubmissions = nil
                        self.selectedGroupTitle = ""
                    default:
                        self.selectedGroupSubmissions = sorted
                        self.selectedGroupTitle = title
                        self.selectedGroupUseStatusColor = false
                    }
                }
            }
        case .projects:
            guard let title = UserDefaults.standard.string(forKey: stateKey + "_scriptTitle"), !title.isEmpty else { return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                if let script = self.allScripts.first(where: { $0.title == title }) {
                    let subs = self.sortedSubs((script.submissions ?? []).filter { $0.isArchived != true })
                    self.expandedScriptID = script.persistentModelID
                    switch subs.count {
                    case 0:
                        self.selectedScript = nil
                        self.selectedSubmission = nil
                    case 1:
                        self.selectedScript = nil
                        self.selectedSubmission = subs[0]
                    default:
                        self.selectedScript = script
                        self.selectedSubmission = nil
                    }
                }
            }
        case .recipients:
            guard let name = UserDefaults.standard.string(forKey: stateKey + "_recipientName"), !name.isEmpty else { return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                if let recipient = self.allRecipients.first(where: { $0.name == name }) {
                    let subs = self.sortedSubs((recipient.submissions ?? []).filter { $0.isArchived != true })
                    self.expandedRecipientID = recipient.persistentModelID
                    switch subs.count {
                    case 0:
                        self.selectedRecipient = nil
                        self.selectedSubmission = nil
                    case 1:
                        self.selectedRecipient = nil
                        self.selectedSubmission = subs[0]
                    default:
                        self.selectedRecipient = recipient
                        self.selectedSubmission = nil
                    }
                }
            }
        case .all:
            break
        }
    }

    var body: some View {
        HSplitView {
            listPanel
                .frame(minWidth: 460, idealWidth: 460, maxWidth: 520)
            detailPanel
                .frame(minWidth: 400, maxWidth: .infinity)
        }
        .sheet(item: $submissionToSnooze) { sub in
            MacSnoozeView(submission: sub) { newDate, days, isArchived in
                if isArchived {
                    sub.isArchived = true; sub.archivedDate = Date()
                    sub.followUpDate = nil; sub.followUpDays = nil
                    notificationManager.removeNotification(for: sub)
                } else {
                    sub.followUpDate = newDate
                    sub.followUpDays = days > 0 ? days : nil
                    notificationManager.removeNotification(for: sub)
                    notificationManager.scheduleNotification(for: sub)
                }
                try? modelContext.save()
                submissionToSnooze = nil
            }
        }
        .sheet(isPresented: $showingDeleteConfirm) {
            MacConfirmSheet(
                title: "Delete Submission",
                message: "Delete \(submissionToDelete?.script?.title ?? "this submission") → \(submissionToDelete?.recipient?.name ?? "")?\n\nThis cannot be undone.",
                confirmLabel: "Delete",
                confirmColor: Color.red,
                icon: "trash"
            ) {
                if let s = submissionToDelete {
                    notificationManager.removeNotification(for: s)
                    modelContext.delete(s)
                    try? modelContext.save()
                    if selectedSubmission?.stableID == s.stableID { selectedSubmission = nil }
                }
                submissionToDelete = nil
            }
        }
        .sheet(item: $addSubmissionForScript) { script in
            MacAddSubmissionView(preselectedScript: script)
                .environmentObject(notificationManager)
                .environmentObject(subscriptionManager)
        }
        .sheet(item: $addSubmissionForRecipient) { recipient in
            MacAddSubmissionView(preselectedRecipient: recipient)
                .environmentObject(notificationManager)
                .environmentObject(subscriptionManager)
        }
        .sheet(item: $editScript) { script in
            MacEditProjectView(script: script)
                .environmentObject(notificationManager)
                .frame(minWidth: 400, minHeight: 260)
        }
        .sheet(item: $editRecipient) { recipient in
            MacEditRecipientView(recipient: recipient)
                .environmentObject(notificationManager)
                .frame(minWidth: 400, minHeight: 420)
        }
        .sheet(item: $showingEmailComposeForRecipient, onDismiss: { selectedEmailForRecipient = nil }) { recipient in
            MacRecipientEmailComposeView(recipient: recipient, overrideEmail: selectedEmailForRecipient)
                .frame(minWidth: 520, minHeight: 480)
        }
        .onChange(of: groupOption) { _, _ in clearDetail() }
        .onAppear {
            if let destination = appRouter.pendingWidgetDestination {
                handleWidgetDestination(destination)
            } else {
                restoreColumnTwoState()
            }
        }
        .onChange(of: submissions.count) { _, _ in
            guard let destination = appRouter.pendingWidgetDestination else { return }
            handleWidgetDestination(destination)
        }
        .onChange(of: appRouter.pendingWidgetDestination) { _, destination in
            guard let destination else { return }
            handleWidgetDestination(destination)
        }
        .sheet(isPresented: $showingDeleteScriptConfirm) {
            MacConfirmSheet(
                title: "Delete Project",
                message: "Delete \(scriptToDelete?.title ?? "this project") and all its submissions?\n\nThis cannot be undone.",
                confirmLabel: "Delete",
                confirmColor: Color.red,
                icon: "trash"
            ) {
                if let s = scriptToDelete {
                    for sub in s.submissions ?? [] { notificationManager.removeNotification(for: sub) }
                    modelContext.delete(s)
                    try? modelContext.save()
                    expandedScriptID = nil
                    if selectedScript?.persistentModelID == s.persistentModelID { selectedScript = nil }
                }
                scriptToDelete = nil
            }
        }
        .sheet(isPresented: $showingDeleteRecipientConfirm) {
            MacConfirmSheet(
                title: "Delete Recipient",
                message: "Delete \(recipientToDelete?.name ?? "this recipient") and all their submissions?\n\nThis cannot be undone.",
                confirmLabel: "Delete",
                confirmColor: Color.red,
                icon: "trash"
            ) {
                if let r = recipientToDelete {
                    for sub in r.submissions ?? [] { notificationManager.removeNotification(for: sub) }
                    modelContext.delete(r)
                    try? modelContext.save()
                    expandedRecipientID = nil
                    if selectedRecipient?.persistentModelID == r.persistentModelID { selectedRecipient = nil }
                }
                recipientToDelete = nil
            }
        }
    }

    private func handleWidgetDestination(_ destination: WidgetDestination) {
        guard groupOption == .time else { return }
        let matchingPeriod: TimePeriod? = {
            switch destination {
            case .overdue:  return .overdue
            case .today:    return .today
            case .tomorrow: return .tomorrow
            case .thisWeek: return .thisWeek
            }
        }()
        guard let period = matchingPeriod,
              let group = timeGroups.first(where: { $0.period == period }) else { return }
        let sorted = sortedSubs(group.submissions)
        selectedSubmission = nil
        selectedGroupUseStatusColor = true
        switch sorted.count {
        case 0: break
        case 1:
            selectedSubmission = sorted[0]
            selectedGroupSubmissions = nil
            selectedGroupTitle = ""
        default:
            selectedGroupSubmissions = sorted
            selectedGroupTitle = period.rawValue
        }
        appRouter.markWidgetDestinationHandled()
    }

    private func clearDetail() {
        selectedSubmission = nil
        selectedScript = nil
        selectedRecipient = nil
        selectedGroupSubmissions = nil
        selectedGroupTitle = ""
        selectedGroupUseStatusColor = false
        showingPhonePopoverForRecipient = nil
        showingMessagePopoverForRecipient = nil
    }

    // MARK: - List Panel

    private var listPanel: some View {
        VStack(spacing: 0) {
            VStack(spacing: 4) {
                Text(groupOption.rawValue)
                    .font(.avenirLargeTitle).foregroundColor(.dashboardGold)
                Rectangle()
                    .fill(LinearGradient(colors: [.clear, .dashboardGold, .clear], startPoint: .leading, endPoint: .trailing))
                    .frame(height: 1).padding(.horizontal, 8)
                Text("\(submissions.count) active")
                    .font(.avenirCaption).foregroundColor(.secondary)
            }
            .padding(.vertical, 12)
            Divider()

            MacSearchBar(text: $searchText, placeholder: "Search")

            Divider()

            ScrollView {
                LazyVStack(spacing: 8) {
                    if !searchText.isEmpty {
                        switch groupOption {
                        case .projects:
                            let results = searchedScripts
                            if results.isEmpty {
                                noResultsView
                            } else {
                                ForEach(results, id: \.persistentModelID) { script in
                                    projectRow(script: script)
                                    if expandedScriptID == script.persistentModelID {
                                        projectAccordion(script: script)
                                    }
                                }
                            }
                        case .recipients:
                            let results = searchedRecipients
                            if results.isEmpty {
                                noResultsView
                            } else {
                                ForEach(results, id: \.persistentModelID) { recipient in
                                    recipientRow(recipient: recipient)
                                    if expandedRecipientID == recipient.persistentModelID {
                                        recipientAccordion(recipient: recipient)
                                    }
                                }
                            }
                        default:
                            let results = filtered(sortedSubs(submissions))
                            if results.isEmpty {
                                noResultsView
                            } else {
                                ForEach(results) { submissionCard($0) }
                            }
                        }
                    } else {
                        switch groupOption {
                        case .all:
                            ForEach(filtered(sortedSubs(submissions))) { submission in
                                submissionCard(submission)
                            }
                        case .projects:
                            ForEach(allScriptsSorted, id: \.persistentModelID) { script in
                                projectRow(script: script)
                                if expandedScriptID == script.persistentModelID {
                                    projectAccordion(script: script)
                                }
                            }
                        case .status:
                            ForEach(statusGroups, id: \.status) { group in
                                groupHeader(
                                    title: group.displayName,
                                    count: group.submissions.count,
                                    key: "s-\(group.status)",
                                    submissions: group.submissions,
                                    useStatusColor: false
                                )
                            }
                        case .time:
                            ForEach(timeGroups, id: \.period) { group in
                                groupHeader(
                                    title: group.period.rawValue,
                                    count: group.submissions.count,
                                    key: "t-\(group.period.rawValue)",
                                    submissions: group.submissions,
                                    useStatusColor: true
                                )
                            }
                        case .recipients:
                            ForEach(allRecipientsSorted, id: \.persistentModelID) { recipient in
                                recipientRow(recipient: recipient)
                                if expandedRecipientID == recipient.persistentModelID {
                                    recipientAccordion(recipient: recipient)
                                }
                            }
                        }
                    }
                }
                .padding(12)
            }
        }

    }

    // MARK: - Detail Panel

    @ViewBuilder
    private var detailPanel: some View {
        if let submission = selectedSubmission {
            MacEditSubmissionView(
                submission: submission,
                onArchive: {
                    submission.isArchived = true
                    submission.archivedDate = Date()
                    submission.followUpDate = nil
                    submission.followUpDays = nil
                    notificationManager.removeNotification(for: submission)
                    try? modelContext.save()
                    selectedSubmission = nil
                },
                onDelete: {
                    submissionToDelete = submission
                    showingDeleteConfirm = true
                }
            )
            .environmentObject(notificationManager)
            .environmentObject(subscriptionManager)
            .id(submission.stableID)
        } else if let script = selectedScript {
            scriptDetailPanel(script: script)
        } else if let recipient = selectedRecipient {
            recipientDetailPanel(recipient: recipient)
        } else if let groupSubs = selectedGroupSubmissions {
            groupDetailPanel(title: selectedGroupTitle, submissions: groupSubs, useStatusColor: selectedGroupUseStatusColor)
        } else {
            VStack(spacing: 12) {
                Image(systemName: "doc.text").font(.system(size: 48)).foregroundStyle(.secondary)
                Text("Select a submission").font(.avenirTitle2).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    @ViewBuilder
    private func scriptDetailPanel(script: Script) -> some View {
        let subs = sortedSubs((script.submissions ?? []).filter { $0.isArchived != true })
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(script.title ?? "Untitled")
                        .font(.avenirTitle).foregroundColor(.scriptBlue)
                    if let format = script.format {
                        Text(format).font(.avenirCaption).foregroundColor(.secondary)
                    }
                }
                Spacer()
                Button { addSubmissionForScript = script } label: {
                    Label("New Submission", systemImage: "plus.circle.fill")
                        .labelStyle(.titleAndIcon)
                        .font(.avenirBody)
                        .foregroundColor(.white)
                        .padding(.horizontal, 12).padding(.vertical, 6)
                        .background(RoundedRectangle(cornerRadius: 8).fill(Color.purple))
                }
                .buttonStyle(.plain)
                Button { editScript = script } label: {
                    Label("Edit Project", systemImage: "pencil")
                        .labelStyle(.titleAndIcon)
                        .font(.avenirBody)
                        .foregroundColor(.white)
                        .padding(.horizontal, 12).padding(.vertical, 6)
                        .background(RoundedRectangle(cornerRadius: 8).fill(Color.scriptBlue))
                }
                .buttonStyle(.plain)
            }
            .padding(20)
            Divider()
            if subs.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "tray").font(.system(size: 40)).foregroundStyle(.secondary)
                    Text("No active submissions").font(.avenirTitle2).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 8) {
                        ForEach(subs) { submission in
                            SubmissionCard(
                                submission: submission,
                                isSelected: selectedSubmission?.stableID == submission.stableID,
                                onSnooze: { submissionToSnooze = submission }
                            )
                            .onTapGesture { selectedSubmission = submission }
                            .contextMenu {
                                Button { selectedSubmission = submission } label: { Label("View", systemImage: "eye") }
                                if subscriptionManager.currentTier >= .allPlatforms {
                                    Button { archiveSubmission(submission) } label: { Label("Archive", systemImage: "archivebox") }
                                    Button(role: .destructive) {
                                        submissionToDelete = submission
                                        showingDeleteConfirm = true
                                    } label: { Label("Delete", systemImage: "trash") }
                                }
                            }
                        }
                    }
                    .padding(16)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    @ViewBuilder
    private func recipientDetailPanel(recipient: Recipient) -> some View {
        let subs = sortedSubs((recipient.submissions ?? []).filter { $0.isArchived != true })
        let links = splitContactValues(recipient.links)
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(recipient.name ?? "Unknown")
                        .font(.avenirTitle).foregroundColor(.recipientGreen)
                    if let company = recipient.company, !company.isEmpty {
                        Text(company).font(.avenirCaption).foregroundColor(.secondary)
                    }
                }
                Spacer()
                Button { addSubmissionForRecipient = recipient } label: {
                    Label("New Submission", systemImage: "plus.circle.fill")
                        .labelStyle(.titleAndIcon)
                        .font(.avenirBody)
                        .foregroundColor(.white)
                        .padding(.horizontal, 12).padding(.vertical, 6)
                        .background(RoundedRectangle(cornerRadius: 8).fill(Color.purple))
                }
                .buttonStyle(.plain)
                Button { editRecipient = recipient } label: {
                    Label("Edit Recipient", systemImage: "pencil")
                        .labelStyle(.titleAndIcon)
                        .font(.avenirBody)
                        .foregroundColor(.white)
                        .padding(.horizontal, 12).padding(.vertical, 6)
                        .background(RoundedRectangle(cornerRadius: 8).fill(Color.recipientGreen))
                }
                .buttonStyle(.plain)
            }
            .padding(20)
            if !links.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(links, id: \.self) { link in
                        Button {
                            if let url = linkURL(from: link) {
                                NSWorkspace.shared.open(url)
                            }
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "link")
                                    .foregroundColor(.dashboardGold)
                                Text(displayLink(link))
                                    .font(.avenirBody)
                                    .foregroundColor(linkURL(from: link) == nil ? .secondary : .scriptBlue)
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                                if linkURL(from: link) != nil {
                                    Image(systemName: "arrow.up.forward")
                                        .font(.avenirCaption)
                                        .foregroundColor(.secondary)
                                }
                                Spacer()
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .disabled(linkURL(from: link) == nil)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 12)
            }
            Divider()
            if subs.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "tray").font(.system(size: 40)).foregroundStyle(.secondary)
                    Text("No active submissions").font(.avenirTitle2).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 8) {
                        ForEach(subs) { submission in
                            SubmissionCard(
                                submission: submission,
                                isSelected: selectedSubmission?.stableID == submission.stableID,
                                onSnooze: { submissionToSnooze = submission }
                            )
                            .onTapGesture { selectedSubmission = submission }
                            .contextMenu {
                                Button { selectedSubmission = submission } label: { Label("View", systemImage: "eye") }
                                if subscriptionManager.currentTier >= .allPlatforms {
                                    Button { archiveSubmission(submission) } label: { Label("Archive", systemImage: "archivebox") }
                                    Button(role: .destructive) {
                                        submissionToDelete = submission
                                        showingDeleteConfirm = true
                                    } label: { Label("Delete", systemImage: "trash") }
                                }
                            }
                        }
                    }
                    .padding(16)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    @ViewBuilder
    private func groupDetailPanel(title: String, submissions: [Submission], useStatusColor: Bool) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(title)
                    .font(.avenirTitle).foregroundColor(.dashboardGold)
                Spacer()
                Text("\(submissions.count) submissions")
                    .font(.avenirCaption).foregroundColor(.secondary)
            }
            .padding(20)
            Divider()
            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(submissions) { submission in
                        SubmissionCard(
                            submission: submission,
                            isSelected: selectedSubmission?.stableID == submission.stableID,
                            onSnooze: { submissionToSnooze = submission },
                            useStatusColor: useStatusColor
                        )
                        .onTapGesture { selectedSubmission = submission }
                        .contextMenu {
                            Button { selectedSubmission = submission } label: { Label("View", systemImage: "eye") }
                            if subscriptionManager.currentTier >= .allPlatforms {
                                Button { archiveSubmission(submission) } label: { Label("Archive", systemImage: "archivebox") }
                                Button(role: .destructive) {
                                    submissionToDelete = submission
                                    showingDeleteConfirm = true
                                } label: { Label("Delete", systemImage: "trash") }
                            }
                        }
                    }
                }
                .padding(16)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    // MARK: - Project & Recipient Rows

    @ViewBuilder
    private func projectRow(script: Script) -> some View {
        let subs = (script.submissions ?? []).filter { $0.isArchived != true }
        let earliestDate = subs.compactMap { $0.followUpDate }.min()
        let tc = TimeColor.forDate(earliestDate)
        let isSelected = selectedScript?.persistentModelID == script.persistentModelID
        HStack(spacing: 0) {
            Button {
                selectedGroupSubmissions = nil
                selectedGroupTitle = ""
                selectedRecipient = nil
                expandedRecipientID = nil
                let sorted = sortedSubs(subs)
                expandedScriptID = expandedScriptID == script.persistentModelID ? nil : script.persistentModelID
                switch sorted.count {
                case 0:
                    selectedScript = nil
                    selectedSubmission = nil
                case 1:
                    selectedScript = nil
                    selectedSubmission = sorted[0]
                default:
                    selectedScript = script
                    selectedSubmission = nil
                }
                saveColumnTwoState()
            } label: {
                HStack {
                    Text(script.title ?? "Untitled").font(.avenirHeadline).foregroundColor(tc.text)
                    Spacer()
                    Text("\(subs.count)").font(.avenirCaption).foregroundColor(tc.text)
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .background(Capsule().fill(tc.text.opacity(0.2)))
                }
                .padding(12)
                .frame(maxWidth: .infinity).contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            HStack(spacing: 4) {
                Button { addSubmissionForScript = script } label: {
                    Image(systemName: "plus").font(.system(size: 11, weight: .semibold))
                        .foregroundColor(tc.text)
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(tc.text.opacity(0.2)))
                }
                .buttonStyle(.plain)
                .help("Add submission for \(script.title ?? "project")")

                Button { editScript = script } label: {
                    Image(systemName: "pencil").font(.system(size: 11, weight: .semibold))
                        .foregroundColor(tc.text)
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(tc.text.opacity(0.2)))
                }
                .buttonStyle(.plain)
                .help("Edit \(script.title ?? "project")")
            }
            .padding(.trailing, 12)
        }
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(subs.isEmpty ? Color(white: 0.25) : tc.background)
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(isSelected ? Color.white.opacity(0.6) : Color.clear, lineWidth: 2)
                )
        )
    }

    @ViewBuilder
    private func recipientRow(recipient: Recipient) -> some View {
        let subs = (recipient.submissions ?? []).filter { $0.isArchived != true }
        let earliestDate = subs.compactMap { $0.followUpDate }.min()
        let tc = TimeColor.forDate(earliestDate)
        let isSelected = selectedRecipient?.persistentModelID == recipient.persistentModelID
        HStack(spacing: 0) {
            Button {
                selectedGroupSubmissions = nil
                selectedGroupTitle = ""
                selectedScript = nil
                expandedScriptID = nil
                let sorted = sortedSubs(subs)
                expandedRecipientID = expandedRecipientID == recipient.persistentModelID ? nil : recipient.persistentModelID
                switch sorted.count {
                case 0:
                    selectedRecipient = nil
                    selectedSubmission = nil
                case 1:
                    selectedRecipient = nil
                    selectedSubmission = sorted[0]
                default:
                    selectedRecipient = recipient
                    selectedSubmission = nil
                }
                saveColumnTwoState()
            } label: {
                HStack {
                    Text(recipient.name ?? "Unknown").font(.avenirHeadline).foregroundColor(tc.text)
                    Spacer()
                    Text("\(subs.count)").font(.avenirCaption).foregroundColor(tc.text)
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .background(Capsule().fill(tc.text.opacity(0.2)))
                }
                .padding(12)
                .frame(maxWidth: .infinity).contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            HStack(spacing: 4) {
                Button { addSubmissionForRecipient = recipient } label: {
                    Image(systemName: "plus").font(.system(size: 11, weight: .semibold))
                        .foregroundColor(tc.text)
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(tc.text.opacity(0.2)))
                }
                .buttonStyle(.plain)
                .help("Add submission for \(recipient.name ?? "recipient")")

                Button { editRecipient = recipient } label: {
                    Image(systemName: "pencil").font(.system(size: 11, weight: .semibold))
                        .foregroundColor(tc.text)
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(tc.text.opacity(0.2)))
                }
                .buttonStyle(.plain)
                .help("Edit \(recipient.name ?? "recipient")")
            }
            .padding(.trailing, 12)
        }
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(subs.isEmpty ? Color(white: 0.25) : tc.background)
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(isSelected ? Color.white.opacity(0.6) : Color.clear, lineWidth: 2)
                )
        )
    }

    // MARK: - Subviews

    private func submissionCard(_ submission: Submission, useStatusColor: Bool = false) -> some View {
        SubmissionCard(submission: submission, isSelected: selectedSubmission?.stableID == submission.stableID, onSnooze: { submissionToSnooze = submission }, useStatusColor: useStatusColor)
            .onTapGesture { selectedSubmission = submission }
            .contextMenu {
                Button { selectedSubmission = submission } label: { Label("View", systemImage: "eye") }
                if subscriptionManager.currentTier >= .allPlatforms {
                    Button { archiveSubmission(submission) } label: { Label("Archive", systemImage: "archivebox") }
                    Button(role: .destructive) {
                        submissionToDelete = submission
                        showingDeleteConfirm = true
                    } label: { Label("Delete", systemImage: "trash") }
                }
            }
    }

    @ViewBuilder
    private func groupHeader(title: String, count: Int, key: String, submissions: [Submission], useStatusColor: Bool) -> some View {
        let sorted = sortedSubs(submissions)
        let earliestDate = submissions.compactMap { $0.followUpDate }.min()
        let tc = TimeColor.forDate(earliestDate)
        let isSelected = selectedGroupTitle == title && selectedGroupSubmissions != nil
        Button {
            selectedSubmission = nil
            selectedScript = nil
            selectedRecipient = nil
            // Save directly from the parameter — covers all count cases including single-submission groups
            UserDefaults.standard.set(title, forKey: stateKey + "_groupTitle")
            switch sorted.count {
            case 0:
                selectedGroupSubmissions = nil
                selectedGroupTitle = ""
            case 1:
                selectedSubmission = sorted[0]
                selectedGroupSubmissions = nil
                selectedGroupTitle = ""
            default:
                selectedGroupSubmissions = sorted
                selectedGroupTitle = title
                selectedGroupUseStatusColor = useStatusColor
            }
        } label: {
            HStack {
                Text(title).font(.avenirHeadline).foregroundColor(tc.text)
                Spacer()
                Text("\(count)").font(.avenirCaption).foregroundColor(tc.text)
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(Capsule().fill(tc.text.opacity(0.2)))
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(tc.background)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(isSelected ? Color.white.opacity(0.6) : Color.clear, lineWidth: 2)
                    )
            )
            .frame(maxWidth: .infinity).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Helpers

    private func sortedSubs(_ subs: [Submission]) -> [Submission] {
        subs.sorted { ($0.followUpDate ?? .distantFuture) < ($1.followUpDate ?? .distantFuture) }
    }

    private func filtered(_ subs: [Submission]) -> [Submission] {
        guard !searchText.isEmpty else { return subs }
        return subs.filter { $0.matchesSearch(searchText) }
    }

    @ViewBuilder
    private var noResultsView: some View {
        VStack(spacing: 8) {
            Image(systemName: "magnifyingglass").font(.system(size: 32)).foregroundColor(.secondary)
            Text("No results for \"\(searchText)\"").font(.avenirBody).foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity).padding(.top, 40)
    }

    private func archiveSubmission(_ submission: Submission) {
        submission.isArchived = true; submission.archivedDate = Date()
        submission.followUpDate = nil; submission.followUpDays = nil
        notificationManager.removeNotification(for: submission)
        try? modelContext.save()
        if selectedSubmission?.stableID == submission.stableID { selectedSubmission = nil }
    }

    // MARK: - Group Builders

    private var allScriptsSorted: [Script] {
        return allScripts.sorted { a, b in
            let aDate = (a.submissions ?? []).filter { $0.isArchived != true }.compactMap { $0.followUpDate }.min()
            let bDate = (b.submissions ?? []).filter { $0.isArchived != true }.compactMap { $0.followUpDate }.min()
            switch (aDate, bDate) {
            case (nil, nil): return (a.title ?? "") < (b.title ?? "")
            case (nil, _): return false
            case (_, nil): return true
            default: return aDate! < bDate!
            }
        }
    }

    private var searchedScripts: [Script] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return allScriptsSorted }

        return allScriptsSorted.filter { $0.matchesSearch(query) }
    }

    private var allRecipientsSorted: [Recipient] {
        return allRecipients.sorted { a, b in
            let aDate = (a.submissions ?? []).filter { $0.isArchived != true }.compactMap { $0.followUpDate }.min()
            let bDate = (b.submissions ?? []).filter { $0.isArchived != true }.compactMap { $0.followUpDate }.min()
            switch (aDate, bDate) {
            case (nil, nil): return (a.name ?? "") < (b.name ?? "")
            case (nil, _): return false
            case (_, nil): return true
            default: return aDate! < bDate!
            }
        }
    }

    private var searchedRecipients: [Recipient] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return allRecipientsSorted }

        return allRecipientsSorted.filter { $0.matchesSearch(query) }
    }

    private var scriptGroups: [ScriptGroup] {
        var dict: [PersistentIdentifier: ScriptGroup] = [:]
        for s in submissions { guard let script = s.script else { continue }; let id = script.persistentModelID; if dict[id] == nil { dict[id] = ScriptGroup(script: script, submissions: []) }; dict[id]?.submissions.append(s) }
        return Array(dict.values).sorted { ($0.submissions.compactMap { $0.followUpDate }.min() ?? .distantFuture) < ($1.submissions.compactMap { $0.followUpDate }.min() ?? .distantFuture) }
    }

    private var statusGroups: [StatusGroup] {
        var dict: [String: StatusGroup] = [:]
        for s in submissions { let status = s.status?.lowercased() ?? "unknown"; if dict[status] == nil { dict[status] = StatusGroup(status: status, displayName: s.statusDisplayName, color: s.statusColor, submissions: []) }; dict[status]?.submissions.append(s) }
        return Array(dict.values).sorted { ($0.submissions.compactMap { $0.followUpDate }.min() ?? .distantFuture) < ($1.submissions.compactMap { $0.followUpDate }.min() ?? .distantFuture) }
    }

    private var timeGroups: [TimeGroup] {
        let cal = Calendar.current; let now = Date(); let today = cal.startOfDay(for: now)
        let tomorrow = cal.date(byAdding: .day, value: 1, to: today) ?? now
        let weekday = cal.component(.weekday, from: today)
        let daysUntilMonday = ((9 - weekday) % 7 == 0) ? 7 : (9 - weekday) % 7
        let startOfNextWeek = cal.date(byAdding: .day, value: daysUntilMonday, to: today) ?? now
        let startOfWeekAfterNext = cal.date(byAdding: .weekOfYear, value: 1, to: startOfNextWeek) ?? now
        let startOfNextMonth = cal.date(from: cal.dateComponents([.year, .month], from: cal.date(byAdding: .month, value: 1, to: today) ?? now)) ?? now
        let startOfMonthAfterNext = cal.date(byAdding: .month, value: 1, to: startOfNextMonth) ?? now
        var buckets: [TimePeriod: [Submission]] = [:]
        for s in submissions {
            guard let d = s.followUpDate else { buckets[.future, default: []].append(s); continue }
            let start = cal.startOfDay(for: d)
            if d <= now { buckets[.overdue, default: []].append(s) }
            else if cal.isDate(start, inSameDayAs: today) { buckets[.today, default: []].append(s) }
            else if cal.isDate(start, inSameDayAs: tomorrow) { buckets[.tomorrow, default: []].append(s) }
            else if start < startOfNextWeek { buckets[.thisWeek, default: []].append(s) }
            else if start < startOfWeekAfterNext { buckets[.nextWeek, default: []].append(s) }
            else if start < startOfNextMonth { buckets[.thisMonth, default: []].append(s) }
            else if start < startOfMonthAfterNext { buckets[.nextMonth, default: []].append(s) }
            else { buckets[.future, default: []].append(s) }
        }
        return ([TimePeriod]([.overdue,.today,.tomorrow,.thisWeek,.nextWeek,.thisMonth,.nextMonth,.future])).compactMap { period in
            guard let subs = buckets[period], !subs.isEmpty else { return nil }
            return TimeGroup(period: period, submissions: subs)
        }
    }

    private var recipientGroups: [RecipientGroup] {
        var dict: [PersistentIdentifier: RecipientGroup] = [:]
        for s in submissions { guard let r = s.recipient else { continue }; let id = r.persistentModelID; if dict[id] == nil { dict[id] = RecipientGroup(recipient: r, submissions: []) }; dict[id]?.submissions.append(s) }
        return Array(dict.values).sorted { ($0.submissions.compactMap { $0.followUpDate }.min() ?? .distantFuture) < ($1.submissions.compactMap { $0.followUpDate }.min() ?? .distantFuture) }
    }

    // MARK: - Accordion Panels

    @ViewBuilder
    private func projectAccordion(script: Script) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            if let format = script.format, !format.isEmpty {
                HStack {
                    Text("Format").font(.avenirCaption).foregroundColor(.secondary)
                    Spacer()
                    Text(format).font(.avenirCaption).foregroundColor(.primary)
                }
            }
            HStack(spacing: 8) {
                Button { addSubmissionForScript = script } label: {
                    Label("New Submission", systemImage: "plus.circle.fill")
                        .font(.avenirCaption).fontWeight(.medium)
                        .foregroundColor(.white)
                        .padding(.horizontal, 10).padding(.vertical, 6)
                        .background(RoundedRectangle(cornerRadius: 8).fill(Color.purple))
                }
                .buttonStyle(.plain)
                Button { editScript = script } label: {
                    Label("Edit", systemImage: "pencil")
                        .font(.avenirCaption).fontWeight(.medium)
                        .foregroundColor(.white)
                        .padding(.horizontal, 10).padding(.vertical, 6)
                        .background(RoundedRectangle(cornerRadius: 8).fill(Color.scriptBlue))
                }
                .buttonStyle(.plain)
                Button {
                    scriptToDelete = script
                    showingDeleteScriptConfirm = true
                } label: {
                    Label("Delete", systemImage: "trash")
                        .font(.avenirCaption).fontWeight(.medium)
                        .foregroundColor(.white)
                        .padding(.horizontal, 10).padding(.vertical, 6)
                        .background(RoundedRectangle(cornerRadius: 8).fill(Color.red))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(Color.white.opacity(0.05))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.white.opacity(0.1), lineWidth: 1))
        )
        .padding(.top, -6)
    }

    @ViewBuilder
    private func recipientAccordion(recipient: Recipient) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            if let company = recipient.company, !company.isEmpty {
                HStack {
                    Text("Company").font(.avenirCaption).foregroundColor(.secondary)
                    Spacer()
                    Text(company).font(.avenirCaption).foregroundColor(.primary)
                }
            }
            if let type = recipient.type, !type.isEmpty {
                HStack {
                    Text("Type").font(.avenirCaption).foregroundColor(.secondary)
                    Spacer()
                    Text(type.capitalized).font(.avenirCaption).foregroundColor(.primary)
                }
            }
            HStack(spacing: 8) {
                if let emailField = recipient.email, !emailField.isEmpty {
                    let emailList = emailField.split(separator: "|").map(String.init).filter { !$0.isEmpty }
                    if emailList.count == 1 {
                        Button {
                            showingEmailComposeForRecipient = recipient
                        } label: {
                            Label("Email", systemImage: "envelope.fill")
                                .font(.avenirCaption).fontWeight(.medium)
                                .foregroundColor(.white)
                                .padding(.horizontal, 10).padding(.vertical, 6)
                                .background(RoundedRectangle(cornerRadius: 8).fill(Color.scriptBlue))
                        }
                        .buttonStyle(.plain)
                    } else {
                        Button { showingEmailPickerForRecipient = recipient.persistentModelID } label: {
                            Label("Email", systemImage: "envelope.fill")
                                .font(.avenirCaption).fontWeight(.medium)
                                .foregroundColor(.white)
                                .padding(.horizontal, 10).padding(.vertical, 6)
                                .background(RoundedRectangle(cornerRadius: 8).fill(Color.scriptBlue))
                        }
                        .buttonStyle(.plain)
                        .popover(isPresented: Binding(
                            get: { showingEmailPickerForRecipient == recipient.persistentModelID },
                            set: { if !$0 { showingEmailPickerForRecipient = nil } }
                        ), arrowEdge: .bottom) {
                            VStack(spacing: 0) {
                                Text("Choose email address")
                                    .font(.avenirCaption).foregroundColor(.secondary)
                                    .padding(.top, 12).padding(.horizontal, 16)
                                Divider().padding(.top, 8)
                                ForEach(emailList, id: \.self) { addr in
                                    Button {
                                        selectedEmailForRecipient = addr
                                        showingEmailComposeForRecipient = recipient
                                        showingEmailPickerForRecipient = nil
                                    } label: {
                                        HStack {
                                            Image(systemName: "envelope").foregroundColor(.scriptBlue).frame(width: 20)
                                            Text(addr).font(.avenirBody).foregroundColor(.primary)
                                            Spacer()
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
                    }
                }
                if let phoneField = recipient.phone, !phoneField.isEmpty {
                    let phoneList = phoneField.split(separator: "|").map(String.init).filter { !$0.isEmpty }
                    Button { showingPhonePopoverForRecipient = recipient.persistentModelID } label: {
                        Label("Call", systemImage: "phone.fill")
                            .font(.avenirCaption).fontWeight(.medium)
                            .foregroundColor(.white)
                            .padding(.horizontal, 10).padding(.vertical, 6)
                            .background(RoundedRectangle(cornerRadius: 8).fill(Color.recipientGreen))
                    }
                    .buttonStyle(.plain)
                    .popover(isPresented: Binding(
                        get: { showingPhonePopoverForRecipient == recipient.persistentModelID },
                        set: { if !$0 { showingPhonePopoverForRecipient = nil } }
                    ), arrowEdge: .bottom) {
                        CallPopoverContent(
                            phoneField: phoneField,
                            selectedPhone: Binding(
                                get: { selectedPhoneForRecipient[recipient.persistentModelID] ?? phoneList.first ?? "" },
                                set: { selectedPhoneForRecipient[recipient.persistentModelID] = $0 }
                            ),
                            onDismiss: { showingPhonePopoverForRecipient = nil }
                        )
                    }
                }
                if let phoneField2 = recipient.phone, !phoneField2.isEmpty {
                    let phoneList2 = phoneField2.split(separator: "|").map(String.init).filter { !$0.isEmpty }
                    Button { showingMessagePopoverForRecipient = recipient.persistentModelID } label: {
                        Label("Message", systemImage: "message.fill")
                            .font(.avenirCaption).fontWeight(.medium)
                            .foregroundColor(.white)
                            .padding(.horizontal, 10).padding(.vertical, 6)
                            .background(RoundedRectangle(cornerRadius: 8).fill(Color(red: 0.0, green: 0.65, blue: 0.8)))
                    }
                    .buttonStyle(.plain)
                    .popover(isPresented: Binding(
                        get: { showingMessagePopoverForRecipient == recipient.persistentModelID },
                        set: { if !$0 { showingMessagePopoverForRecipient = nil } }
                    ), arrowEdge: .bottom) {
                        MessagePopoverContent(
                            phoneField: phoneField2,
                            selectedPhone: Binding(
                                get: { selectedPhoneForRecipient[recipient.persistentModelID] ?? phoneList2.first ?? "" },
                                set: { selectedPhoneForRecipient[recipient.persistentModelID] = $0 }
                            ),
                            onDismiss: { showingMessagePopoverForRecipient = nil }
                        )
                        .frame(width: 220).padding(.bottom, 8)
                    }
                }
                Button { editRecipient = recipient } label: {
                    Label("Edit", systemImage: "pencil")
                        .font(.avenirCaption).fontWeight(.medium)
                        .foregroundColor(.white)
                        .padding(.horizontal, 10).padding(.vertical, 6)
                        .background(RoundedRectangle(cornerRadius: 8).fill(Color.secondary.opacity(0.4)))
                }
                .buttonStyle(.plain)
                Button {
                    recipientToDelete = recipient
                    showingDeleteRecipientConfirm = true
                } label: {
                    Label("Delete", systemImage: "trash")
                        .font(.avenirCaption).fontWeight(.medium)
                        .foregroundColor(.white)
                        .padding(.horizontal, 10).padding(.vertical, 6)
                        .background(RoundedRectangle(cornerRadius: 8).fill(Color.red))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(Color.white.opacity(0.05))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.white.opacity(0.1), lineWidth: 1))
        )
        .padding(.top, -6)
    }

    func accordionContactOption(icon: String, color: Color, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: icon).foregroundColor(color).frame(width: 20)
                Text(label).font(.avenirBody).foregroundColor(.primary)
                Spacer()
            }
            .frame(maxWidth: .infinity).contentShape(Rectangle())
            .padding(.horizontal, 16).padding(.vertical, 10)
        }
        .buttonStyle(.plain)
    }

    private func splitContactValues(_ rawValue: String?) -> [String] {
        (rawValue ?? "")
            .components(separatedBy: CharacterSet(charactersIn: "|\n"))
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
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

// MARK: - Recipient Email Compose

struct MacRecipientEmailComposeView: View {
    let recipient: Recipient
    var overrideEmail: String? = nil
    @Environment(\.dismiss) private var dismiss
    @State private var bodyText: String = ""

    private var recipientEmail: String {
        if let override = overrideEmail, !override.isEmpty { return override }
        return (recipient.email ?? "").split(separator: "|").first.map(String.init) ?? ""
    }
    private var subject: String { "Following up" }
    private var generatedBody: String {
        let firstName = recipient.name?.components(separatedBy: " ").first ?? "there"
        return "Hi \(firstName),\n\nHope all is well.\n\nI wanted to reach out regarding our recent discussions."
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Image(systemName: "envelope.fill").foregroundColor(.scriptBlue)
                Text("Send Email").font(.avenirHeadline)
                Spacer()
                Button("Cancel") { dismiss() }
                    .font(.avenirBody).foregroundColor(.white)
                    .padding(.horizontal, 16).padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Color.scriptBlue))
                    .buttonStyle(.plain)
            }
            .padding(20)
            Divider()
            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    Text("To").font(.avenirCaption).foregroundColor(.secondary).frame(width: 52, alignment: .trailing)
                    Text(recipientEmail).font(.avenirBody).foregroundColor(.primary)
                    Spacer()
                }
                .padding(.horizontal, 16).padding(.vertical, 10)
                Divider().padding(.leading, 76)
                HStack(spacing: 8) {
                    Text("Subject").font(.avenirCaption).foregroundColor(.secondary).frame(width: 52, alignment: .trailing)
                    Text(subject).font(.avenirBody).foregroundColor(.primary)
                    Spacer()
                }
                .padding(.horizontal, 16).padding(.vertical, 10)
            }
            Divider()
            TextEditor(text: $bodyText)
                .font(.avenirBody).padding(16).frame(minHeight: 200)
            Divider()
            VStack(spacing: 8) {
                Button {
                    openInMail()
                    dismiss()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "envelope.badge.fill")
                        Text("Open in Mail")
                    }
                    .font(.avenirHeadline).foregroundColor(.black)
                    .frame(maxWidth: .infinity).padding(.vertical, 10)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Color.dashboardGold))
                    .contentShape(RoundedRectangle(cornerRadius: 8))
                }
                .buttonStyle(.plain)
                Button { dismiss() } label: {
                    Text("Cancel").font(.avenirBody).foregroundColor(.white)
                        .frame(maxWidth: .infinity).padding(.vertical, 10)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Color.scriptBlue))
                }
                .buttonStyle(.plain)
            }
            .padding(16)
        }
        .onAppear { bodyText = generatedBody }
    }

    private func openInMail() {
        let allowedChars = CharacterSet.urlQueryAllowed.subtracting(CharacterSet(charactersIn: "+&="))
        let encSubject = subject.addingPercentEncoding(withAllowedCharacters: allowedChars) ?? ""
        let encBody = bodyText.addingPercentEncoding(withAllowedCharacters: allowedChars) ?? ""
        let urlString = "mailto:\(recipientEmail)?subject=\(encSubject)&body=\(encBody)"
        #if os(macOS)
        if let url = URL(string: urlString) { NSWorkspace.shared.open(url) }
        #endif
    }
}

// MARK: - Shared helper

@ViewBuilder
func accordionContactOption(icon: String, color: Color, label: String, action: @escaping () -> Void) -> some View {
    Button(action: action) {
        HStack(spacing: 10) {
            Image(systemName: icon).foregroundColor(color).frame(width: 20)
            Text(label).font(.custom("Avenir-Light", size: 14)).foregroundColor(.primary)
            Spacer()
        }
        .padding(.horizontal, 16).padding(.vertical, 10)
        .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
}

// MARK: - Call Popover Content

struct CallPopoverContent: View {
    let phoneField: String
    @Binding var selectedPhone: String
    let onDismiss: () -> Void

    private var phoneList: [String] {
        phoneField.split(separator: "|").map(String.init).filter { !$0.isEmpty }
    }

    var body: some View {
        VStack(spacing: 0) {
            if phoneList.count > 1 {
                Text("Choose number")
                    .font(.custom("Avenir-Light", size: 12)).foregroundColor(.secondary)
                    .padding(.top, 12).padding(.horizontal, 16)
                Divider().padding(.top, 8)
                ForEach(phoneList, id: \.self) { num in
                    Button { selectedPhone = num } label: {
                        HStack {
                            Image(systemName: "phone").foregroundColor(.recipientGreen).frame(width: 20)
                            Text(num).font(.custom("Avenir-Light", size: 14)).foregroundColor(.primary)
                            Spacer()
                            if selectedPhone == num {
                                Image(systemName: "checkmark").foregroundColor(.dashboardGold).font(.caption)
                            }
                        }
                        .padding(.horizontal, 16).padding(.vertical, 10)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    if num != phoneList.last { Divider() }
                }
                Divider()
                Text("Using: \(selectedPhone)")
                    .font(.custom("Avenir-Light", size: 11)).foregroundColor(.secondary)
                    .padding(.horizontal, 16).padding(.vertical, 8)
                Divider()
            } else {
                Text(selectedPhone)
                    .font(.custom("Avenir-Light", size: 12)).foregroundColor(.secondary)
                    .padding(.top, 12).padding(.horizontal, 16)
                Divider().padding(.top, 8)
            }
            accordionContactOption(icon: "phone.fill", color: .recipientGreen, label: "FaceTime Audio") {
                #if os(macOS)
                if let url = URL(string: "facetime-audio://\(selectedPhone)") { NSWorkspace.shared.open(url) }
                #endif
                onDismiss()
            }
            Divider()
            accordionContactOption(icon: "video.fill", color: .scriptBlue, label: "FaceTime Video") {
                #if os(macOS)
                if let url = URL(string: "facetime://\(selectedPhone)") { NSWorkspace.shared.open(url) }
                #endif
                onDismiss()
            }
            Divider()
            accordionContactOption(icon: "message.fill", color: .recipientGreen, label: "WhatsApp") {
                let cleaned = selectedPhone.components(separatedBy: CharacterSet.decimalDigits.inverted).joined()
                #if os(macOS)
                if let url = URL(string: "https://wa.me/\(cleaned)") { NSWorkspace.shared.open(url) }
                #endif
                onDismiss()
            }
            Divider()
            accordionContactOption(icon: "doc.on.doc", color: .secondary, label: "Copy Number") {
                #if os(macOS)
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(selectedPhone, forType: .string)
                #endif
                onDismiss()
            }
        }
        .frame(width: 220).padding(.bottom, 8)
    }
}

// MARK: - Message Popover Content

struct MessagePopoverContent: View {
    let phoneField: String
    @Binding var selectedPhone: String
    let onDismiss: () -> Void

    private var phoneList: [String] {
        phoneField.split(separator: "|").map(String.init).filter { !$0.isEmpty }
    }

    var body: some View {
        VStack(spacing: 0) {
            if phoneList.count > 1 {
                Text("Choose number")
                    .font(.custom("Avenir-Light", size: 12)).foregroundColor(.secondary)
                    .padding(.top, 12).padding(.horizontal, 16)
                Divider().padding(.top, 8)
                ForEach(phoneList, id: \.self) { num in
                    Button { selectedPhone = num } label: {
                        HStack {
                            Image(systemName: "phone").foregroundColor(.recipientGreen).frame(width: 20)
                            Text(num).font(.custom("Avenir-Light", size: 14)).foregroundColor(.primary)
                            Spacer()
                            if selectedPhone == num {
                                Image(systemName: "checkmark").foregroundColor(.dashboardGold).font(.caption)
                            }
                        }
                        .padding(.horizontal, 16).padding(.vertical, 10)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    if num != phoneList.last { Divider() }
                }
                Divider()
                Text("Using: \(selectedPhone)")
                    .font(.custom("Avenir-Light", size: 11)).foregroundColor(.secondary)
                    .padding(.horizontal, 16).padding(.vertical, 8)
                Divider()
            } else {
                Text(selectedPhone)
                    .font(.custom("Avenir-Light", size: 12)).foregroundColor(.secondary)
                    .padding(.top, 12).padding(.horizontal, 16)
                Divider().padding(.top, 8)
            }
            accordionContactOption(icon: "message.fill", color: Color(red: 0.0, green: 0.65, blue: 0.8), label: "SMS") {
                #if os(macOS)
                if let url = URL(string: "sms:\(selectedPhone)") { NSWorkspace.shared.open(url) }
                #endif
                onDismiss()
            }
            Divider()
            if selectedPhone.hasPrefix("+") {
                accordionContactOption(icon: "message.fill", color: Color(red: 0.07, green: 0.73, blue: 0.27), label: "WhatsApp") {
                    let cleaned = selectedPhone.components(separatedBy: CharacterSet.decimalDigits.inverted).joined()
                    #if os(macOS)
                    let waURL = URL(string: "whatsapp://send?phone=\(cleaned)")!
                    if NSWorkspace.shared.urlForApplication(toOpen: waURL) != nil {
                        NSWorkspace.shared.open(waURL)
                    } else {
                        NSWorkspace.shared.open(URL(string: "https://wa.me/\(cleaned)")!)
                    }
                    #endif
                    onDismiss()
                }
            } else {
                HStack(spacing: 10) {
                    Image(systemName: "message.fill").foregroundColor(.secondary).frame(width: 20)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("WhatsApp").font(.custom("Avenir-Light", size: 14)).foregroundColor(.secondary)
                        Text("Add country code (e.g. +61)").font(.custom("Avenir-Light", size: 12)).foregroundColor(.secondary.opacity(0.7))
                    }
                    Spacer()
                }
                .padding(.horizontal, 16).padding(.vertical, 10)
            }
        }
        .frame(width: 220).padding(.bottom, 8)
    }
}

// MARK: - Number Picker for Submission Message (no SMS/WhatsApp — goes to MacMessageComposeView)
struct MacNumberPickerContent: View {
    let phoneField: String
    @Binding var selectedPhone: String
    let onDismiss: () -> Void

    private var phoneList: [String] {
        phoneField.split(separator: "|").map(String.init).filter { !$0.isEmpty }
    }

    var body: some View {
        VStack(spacing: 0) {
            Text("Choose number")
                .font(.custom("Avenir-Light", size: 12)).foregroundColor(.secondary)
                .padding(.top, 12).padding(.horizontal, 16)
            Divider().padding(.top, 8)
            ForEach(phoneList, id: \.self) { num in
                Button {
                    selectedPhone = num
                    onDismiss()
                } label: {
                    HStack {
                        Image(systemName: "phone").foregroundColor(.recipientGreen).frame(width: 20)
                        Text(num).font(.custom("Avenir-Light", size: 14)).foregroundColor(.primary)
                        Spacer()
                        if selectedPhone == num {
                            Image(systemName: "checkmark").foregroundColor(.dashboardGold).font(.caption)
                        }
                    }
                    .padding(.horizontal, 16).padding(.vertical, 10)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                if num != phoneList.last { Divider() }
            }
            Divider()
            Button {
                onDismiss()
            } label: {
                Text("Use this number")
                    .font(.custom("Avenir-Light", size: 13)).foregroundColor(.white)
                    .frame(maxWidth: .infinity).padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Color(red: 0.0, green: 0.65, blue: 0.8)))
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 12).padding(.vertical, 8)
        }
        .frame(width: 220).padding(.bottom, 4)
    }
}
