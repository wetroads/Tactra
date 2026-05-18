// Tactra/Views/Dashboard/Main/iPadDashboardView.swift — 20 Apr 2026 a62
import SwiftUI
import SwiftData
import WidgetKit

struct iPadDashboardView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @Query(filter: #Predicate<Submission> { submission in
        submission.isArchived != true
    }, sort: \Submission.submittedDate, order: .reverse) private var allSubmissions: [Submission]
    @Query private var allProjects: [Script]
    @Query private var allRecipients: [Recipient]

    @State private var groupOption: DashboardGroupOption = .all
    @State private var sortOption: DashboardSortOption = .followUp
    @State private var searchText: String = ""
    @State private var showingSearch: Bool = false
    @State private var selectedSubmission: Submission?
    @State private var pendingNavigationID: UUID? = nil
    @State private var expandedGroups: Set<String> = []
    @State private var selectedScriptGroup: ScriptGroup? = nil
    @State private var selectedTimeGroup: TimeGroup? = nil
    @State private var selectedStatusGroup: StatusGroup? = nil
    @State private var selectedRecipientGroup: RecipientGroup? = nil
    @State private var editScript: Script? = nil
    @State private var editRecipient: Recipient? = nil
    @State private var snoozeSubmission: Submission?
    @State private var submissionToDelete: Submission?
    @State private var showingDeleteConfirm = false
    @State private var showingUpgrade = false
    @State private var refreshID = UUID()
    @State private var hInset: CGFloat = 50
    @State private var notificationReloadTask: Task<Void, Never>? = nil

    private let tabs = DashboardGroupOption.allCases

    private var currentTabIndex: Int {
        tabs.firstIndex(of: groupOption) ?? 0
    }

    private func navigateTab(direction: Int) {
        let newIndex = currentTabIndex + direction
        guard newIndex >= 0 && newIndex < tabs.count else { return }
        withAnimation(.easeInOut(duration: 0.25)) {
            groupOption = tabs[newIndex]
            selectedScriptGroup = nil
        }
    }

    private func swipeNavGesture(onExit: @escaping () -> Void) -> some Gesture {
        DragGesture(minimumDistance: 30, coordinateSpace: .local)
            .onEnded { value in
                let startX = value.startLocation.x
                let screenW = UIScreen.main.bounds.width
                let isHorizontal = abs(value.translation.width) > abs(value.translation.height) * 1.5
                let isMidScreen = startX > screenW * 0.40 && startX < screenW * 0.60
                guard isHorizontal && isMidScreen else { return }
                if value.translation.width < -80 { onExit(); navigateTab(direction: 1) }
                else if value.translation.width > 80 { onExit(); navigateTab(direction: -1) }
            }
    }

    @EnvironmentObject private var notificationManager: NotificationManager
    @EnvironmentObject private var subscriptionManager: SubscriptionManager
    @ObservedObject private var callPromptManager = CallPromptManager.shared

    private var canEdit: Bool {
        !subscriptionManager.currentTier.iPadIsReadOnly(
            projects: allProjects.count,
            recipients: allRecipients.count,
            submissions: allSubmissions.count
        )
    }

    // MARK: - Filtering

    var filteredSubmissions: [Submission] {
        guard !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return allSubmissions
        }
        let query = searchText.lowercased()
        return allSubmissions.filter { submission in
            let projectMatch = (submission.script?.title ?? "").lowercased().contains(query)
            let recipientMatch = (submission.recipient?.name ?? "").lowercased().contains(query)
            let statusMatch = (submission.status ?? "").lowercased().contains(query)
            let methodMatch = (submission.method ?? "").lowercased().contains(query)
            let notesMatch = (submission.notes ?? []).contains {
                ($0.content ?? "").lowercased().contains(query)
            }
            return projectMatch || recipientMatch || statusMatch || methodMatch || notesMatch
        }
    }

    var sortedFilteredSubmissions: [Submission] {
        filteredSubmissions.sorted {
            switch sortOption {
            case .followUp: return ($0.followUpDate ?? .distantFuture) < ($1.followUpDate ?? .distantFuture)
            case .recipient: return ($0.recipient?.name ?? "") < ($1.recipient?.name ?? "")
            case .project: return ($0.script?.title ?? "") < ($1.script?.title ?? "")
            }
        }
    }

    // MARK: - Group Builders (same logic as DashboardView)

    private func buildScriptGroups(from submissions: [Submission]) -> [ScriptGroup] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        var dict: [PersistentIdentifier: ScriptGroup] = [:]
        if query.isEmpty {
            for script in allProjects {
                dict[script.persistentModelID] = ScriptGroup(script: script, submissions: [])
            }
        } else {
            for script in allProjects where script.matchesSearch(query) {
                dict[script.persistentModelID] = ScriptGroup(script: script, submissions: [])
            }
        }
        for s in submissions {
            guard let script = s.script else { continue }
            let id = script.persistentModelID
            if dict[id] == nil { dict[id] = ScriptGroup(script: script, submissions: []) }
            dict[id]?.submissions.append(s)
        }
        var groups = Array(dict.values)
        switch sortOption {
        case .followUp: groups.sort { ($0.submissions.compactMap { $0.followUpDate }.min() ?? .distantFuture) < ($1.submissions.compactMap { $0.followUpDate }.min() ?? .distantFuture) }
        case .recipient: groups.sort { ($0.submissions.first?.recipient?.name ?? "") < ($1.submissions.first?.recipient?.name ?? "") }
        case .project: groups.sort { ($0.script.title ?? "") < ($1.script.title ?? "") }
        }
        return groups
    }

    private func buildStatusGroups(from submissions: [Submission]) -> [StatusGroup] {
        var dict: [String: StatusGroup] = [:]
        for s in submissions {
            let status = s.status?.lowercased() ?? "unknown"
            if dict[status] == nil {
                dict[status] = StatusGroup(status: status, displayName: s.statusDisplayName, color: s.statusColor, submissions: [])
            }
            dict[status]?.submissions.append(s)
        }
        var groups = Array(dict.values)
        for i in 0..<groups.count {
            switch sortOption {
            case .followUp: groups[i].submissions.sort { ($0.followUpDate ?? .distantFuture) < ($1.followUpDate ?? .distantFuture) }
            case .recipient: groups[i].submissions.sort { ($0.recipient?.name ?? "") < ($1.recipient?.name ?? "") }
            case .project: groups[i].submissions.sort { ($0.script?.title ?? "") < ($1.script?.title ?? "") }
            }
        }
        groups.sort { ($0.submissions.compactMap { $0.followUpDate }.min() ?? .distantFuture) < ($1.submissions.compactMap { $0.followUpDate }.min() ?? .distantFuture) }
        return groups
    }

    private func buildTimeGroups(from submissions: [Submission]) -> [TimeGroup] {
        let cal = Calendar.current
        let now = Date()
        let today = cal.startOfDay(for: now)
        let tomorrow = cal.date(byAdding: .day, value: 1, to: today) ?? now
        let weekday = cal.component(.weekday, from: today)
        let daysUntilNextMonday = ((9 - weekday) % 7 == 0) ? 7 : (9 - weekday) % 7
        let startOfNextWeek = cal.date(byAdding: .day, value: daysUntilNextMonday, to: today) ?? now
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
        let order: [TimePeriod] = [.overdue, .today, .tomorrow, .thisWeek, .nextWeek, .thisMonth, .nextMonth, .future]
        return order.compactMap { period -> TimeGroup? in
            guard var subs = buckets[period], !subs.isEmpty else { return nil }
            switch sortOption {
            case .followUp: subs.sort { ($0.followUpDate ?? .distantFuture) < ($1.followUpDate ?? .distantFuture) }
            case .recipient: subs.sort { ($0.recipient?.name ?? "") < ($1.recipient?.name ?? "") }
            case .project: subs.sort { ($0.script?.title ?? "") < ($1.script?.title ?? "") }
            }
            return TimeGroup(period: period, submissions: subs)
        }
    }

    private func buildRecipientGroups(from submissions: [Submission]) -> [RecipientGroup] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        var dict: [PersistentIdentifier: RecipientGroup] = [:]

        if query.isEmpty {
            for recipient in allRecipients {
                dict[recipient.persistentModelID] = RecipientGroup(recipient: recipient, submissions: [])
            }
            for s in submissions {
                guard let r = s.recipient else { continue }
                dict[r.persistentModelID]?.submissions.append(s)
            }
        } else {
            for recipient in allRecipients {
                if recipient.matchesSearch(query) {
                    dict[recipient.persistentModelID] = RecipientGroup(recipient: recipient, submissions: [])
                }
            }
            for s in submissions {
                guard let r = s.recipient else { continue }
                let id = r.persistentModelID
                if dict[id] == nil { dict[id] = RecipientGroup(recipient: r, submissions: []) }
                dict[id]?.submissions.append(s)
            }
            dict = dict.filter { _, group in
                group.recipient.matchesSearch(query) || !group.submissions.isEmpty
            }
        }

        var groups = Array(dict.values)
        switch sortOption {
        case .followUp: groups.sort { ($0.submissions.compactMap { $0.followUpDate }.min() ?? .distantFuture) < ($1.submissions.compactMap { $0.followUpDate }.min() ?? .distantFuture) }
        case .recipient: groups.sort { ($0.recipient.name ?? "") < ($1.recipient.name ?? "") }
        case .project: groups.sort { ($0.submissions.first?.script?.title ?? "") < ($1.submissions.first?.script?.title ?? "") }
        }
        return groups
    }

    // MARK: - Actions

    private func archiveSubmission(_ submission: Submission) {
        notificationManager.removeNotification(for: submission)
        submission.isArchived = true
        submission.archivedDate = Date()
        submission.followUpDate = nil
        submission.followUpDays = nil
        try? submission.modelContext?.save()
        notificationManager.updateBadgeCount(for: allSubmissions)
    }

    private func confirmDelete(_ submission: Submission) {
        submissionToDelete = submission
        showingDeleteConfirm = true
    }

    private func performDelete(_ submission: Submission) {
        notificationManager.removeNotification(for: submission)
        submission.modelContext?.delete(submission)
    }

    func groupKey(for group: Any) -> String {
        switch group {
        case is Submission: return "submission"
        case let g as ScriptGroup: return "script_\(g.script.persistentModelID.hashValue)"
        case let g as StatusGroup: return "status_\(g.status)"
        case let g as TimeGroup: return "time_\(g.period.rawValue)"
        case let g as RecipientGroup: return "recipient_\(g.recipient.persistentModelID.hashValue)"
        default: return UUID().uuidString
        }
    }

    // MARK: - Row Views

    @ViewBuilder
    private var timeGroupRows: some View {
        let groups = buildTimeGroups(from: filteredSubmissions)
        ForEach(groups, id: \.period) { group in
            TimeGroupView(
                group: group,
                isExpanded: false,
                sortOption: sortOption,
                hInset: hInset,
                onToggle: {
                    if selectedTimeGroup?.period == group.period {
                        selectedTimeGroup = nil
                    } else if group.submissions.count == 1 {
                        selectedSubmission = group.submissions[0]
                    } else {
                        selectedTimeGroup = group
                    }
                },
                onSelectSubmission: { selectedSubmission = $0 },
                onSnooze: { snoozeSubmission = $0 },
                onArchive: { archiveAction($0) },
                onDelete: { confirmDelete($0) }
            )
        }
    }

    @ViewBuilder
    private var statusGroupRows: some View {
        let groups = buildStatusGroups(from: filteredSubmissions)
        ForEach(groups, id: \.status) { group in
            StatusGroupView(
                group: group,
                isExpanded: false,
                sortOption: sortOption,
                hInset: hInset,
                onToggle: {
                    if group.submissions.count == 1 {
                        selectedSubmission = group.submissions[0]
                    } else {
                        selectedStatusGroup = group
                    }
                },
                onSelectSubmission: { selectedSubmission = $0 },
                onSnooze: { snoozeSubmission = $0 },
                onArchive: { archiveAction($0) },
                onDelete: { confirmDelete($0) }
            )
        }
    }

    @ViewBuilder
    private var allSubmissionsRows: some View {
        ForEach(sortedFilteredSubmissions) { submission in
            SwipeActionRow(
                onTap: { selectedSubmission = submission },
                onSnooze: { snoozeSubmission = submission },
                onArchive: subscriptionManager.currentTier.canArchive ? { archiveSubmission(submission) } : { showingUpgrade = true },
                onDelete: { confirmDelete(submission) }
            ) {
                AllSubmissionsRow(submission: submission, onSnooze: { snoozeSubmission = submission }, hInset: hInset)
            }
        }
    }

    @ViewBuilder
    private var groupedRows: some View {
        let scriptGroups = buildScriptGroups(from: filteredSubmissions)
        let recipientGroups = buildRecipientGroups(from: filteredSubmissions)

        if groupOption == .projects {
            ForEach(Array(scriptGroups.enumerated()), id: \.element.id) { index, group in
                ScriptGroupView(
                    group: group,
                    isExpanded: expandedGroups.contains(groupKey(for: group)),
                    sortOption: sortOption,
                    index: index,
                    totalCount: scriptGroups.count,
                    hInset: hInset,
                    onToggle: {
                        if group.submissions.isEmpty {
                            editScript = group.script
                        } else if group.submissions.count == 1 {
                            selectedSubmission = group.submissions[0]
                        } else {
                            selectedScriptGroup = group
                        }
                    },
                    onSelectSubmission: { selectedSubmission = $0 },
                    onSnooze: { snoozeSubmission = $0 },
                    onArchive: { archiveAction($0) },
                    onDelete: { confirmDelete($0) }
                )
            }
        } else if groupOption == .recipients {
            ForEach(Array(recipientGroups.enumerated()), id: \.element.id) { index, group in
                RecipientGroupView(
                    group: group,
                    isExpanded: expandedGroups.contains(groupKey(for: group)),
                    sortOption: sortOption,
                    index: index,
                    totalCount: recipientGroups.count,
                    hInset: hInset,
                    onToggle: {
                        if group.submissions.isEmpty {
                            editRecipient = group.recipient
                        } else if group.submissions.count == 1 {
                            selectedSubmission = group.submissions[0]
                        } else {
                            selectedRecipientGroup = group
                        }
                    },
                    onSelectSubmission: { selectedSubmission = $0 },
                    onSnooze: { snoozeSubmission = $0 },
                    onArchive: { archiveAction($0) },
                    onDelete: { confirmDelete($0) }
                )
            }
        }
    }

    private func archiveAction(_ submission: Submission) {
        if subscriptionManager.currentTier.canArchive {
            archiveSubmission(submission)
        } else {
            showingUpgrade = true
        }
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                DashboardHeader(
                    groupOption: $groupOption,
                    sortOption: $sortOption,
                    searchText: $searchText,
                    showingSearch: $showingSearch,
                    activeCount: filteredSubmissions.count,
                    hasData: allSubmissions.count >= 2,
                    onReset: {
                        selectedTimeGroup = nil
                        selectedStatusGroup = nil
                        selectedScriptGroup = nil
                        selectedRecipientGroup = nil
                        if selectedSubmission == nil { refreshID = UUID() }
                    }
                )

                // Read-only banner
                if !canEdit {
                    HStack(spacing: 10) {
                        Image(systemName: "eye.fill")
                            .font(.system(size: 13))
                            .foregroundColor(.dashboardGold)
                        Text("Browse mode — you've reached your iPad editing limit. Upgrade to continue editing.")
                            .font(.custom("Avenir", size: 13))
                            .foregroundColor(.secondary)
                        Spacer()
                        Button("Upgrade") { showingUpgrade = true }
                            .font(.custom("Avenir-Heavy", size: 13))
                            .foregroundColor(.dashboardGold)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(RoundedRectangle(cornerRadius: 8).stroke(Color.dashboardGold.opacity(0.5), lineWidth: 1))
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(Color.dashboardGold.opacity(0.06))
                }

                if let group = selectedTimeGroup, groupOption == .time {
                    let allTimeGroups = buildTimeGroups(from: filteredSubmissions)
                    let liveSubmissions = allTimeGroups.first { $0.period == group.period }?.submissions ?? []
                    ScrollView {
                        LazyVStack(spacing: 8) {
                            TimeGroupDrillDownView(
                                group: group,
                                liveSubmissions: liveSubmissions,
                                sortOption: sortOption,
                                hInset: hInset,
                                allGroups: allTimeGroups,
                                onBack: { selectedTimeGroup = nil },
                                onSelectGroup: { selectedTimeGroup = $0 },
                                onSwipeLeft: { selectedTimeGroup = nil; navigateTab(direction: 1) },
                                onSwipeRight: { selectedTimeGroup = nil; navigateTab(direction: -1) },
                                onSelectSubmission: { selectedSubmission = $0 },
                                onSnooze: { snoozeSubmission = $0 },
                                onArchive: { archiveAction($0) },
                                onDelete: { confirmDelete($0) }
                            )
                        }
                        .padding(.horizontal, hInset)
                        .padding(.vertical, 8)
                    }
                    .simultaneousGesture(swipeNavGesture { selectedTimeGroup = nil })
                } else if let group = selectedStatusGroup, groupOption == .status {
                    let allStatusGroups = buildStatusGroups(from: filteredSubmissions)
                    let liveSubmissions = allStatusGroups.first { $0.status == group.status }?.submissions ?? []
                    ScrollView {
                        LazyVStack(spacing: 8) {
                            StatusGroupDrillDownView(
                                group: group,
                                liveSubmissions: liveSubmissions,
                                sortOption: sortOption,
                                hInset: hInset,
                                allGroups: allStatusGroups,
                                onBack: { selectedStatusGroup = nil },
                                onSelectGroup: { selectedStatusGroup = $0 },
                                onSelectSubmission: { selectedSubmission = $0 },
                                onSnooze: { snoozeSubmission = $0 },
                                onArchive: { archiveAction($0) },
                                onDelete: { confirmDelete($0) }
                            )
                        }
                        .padding(.horizontal, hInset)
                        .padding(.vertical, 8)
                    }
                    .simultaneousGesture(swipeNavGesture { selectedStatusGroup = nil })
                } else if let group = selectedScriptGroup, groupOption == .projects {
                    ScrollView {
                        LazyVStack(spacing: 8) {
                            ScriptGroupDrillDownView(
                                group: group,
                                sortOption: sortOption,
                                hInset: hInset,
                                onBack: { selectedScriptGroup = nil },
                                onSelectSubmission: { selectedSubmission = $0 },
                                onSnooze: { snoozeSubmission = $0 },
                                onArchive: { archiveAction($0) },
                                onDelete: { confirmDelete($0) }
                            )
                        }
                        .padding(.horizontal, hInset)
                        .padding(.vertical, 8)
                    }
                    .simultaneousGesture(swipeNavGesture { selectedScriptGroup = nil })
                } else if let group = selectedRecipientGroup, groupOption == .recipients {
                    ScrollView {
                        LazyVStack(spacing: 8) {
                            RecipientGroupDrillDownView(
                                group: group,
                                sortOption: sortOption,
                                hInset: hInset,
                                onBack: { selectedRecipientGroup = nil },
                                onSelectSubmission: { selectedSubmission = $0 },
                                onSnooze: { snoozeSubmission = $0 },
                                onArchive: { archiveAction($0) },
                                onDelete: { confirmDelete($0) }
                            )
                        }
                        .padding(.horizontal, hInset)
                        .padding(.vertical, 8)
                    }
                    .simultaneousGesture(swipeNavGesture { selectedRecipientGroup = nil })
                } else {
                    ScrollView {
                        LazyVStack(spacing: 8) {
                            switch groupOption {
                            case .time:       timeGroupRows
                            case .status:     statusGroupRows
                            case .all:        allSubmissionsRows
                            case .projects:   groupedRows
                            case .recipients: groupedRows
                            }
                            if !searchText.isEmpty && filteredSubmissions.isEmpty {
                                Text("No submissions match your search")
                                    .font(.avenirBody)
                                    .foregroundColor(.secondary)
                                    .padding()
                            }
                        }
                        .padding(.horizontal, hInset)
                        .padding(.vertical, 8)
                    }
                    .id(refreshID)
                    .simultaneousGesture(swipeNavGesture {})
                }
            }
            .background(
                GeometryReader { geo in
                    Color.clear
                        .onAppear { hInset = geo.size.width * 0.04 }
                        .onChange(of: geo.size.width) { _, w in hInset = w * 0.04 }
                }
            )
            .navigationBarHidden(true)
            .softBackground()
            .sheet(item: $selectedSubmission) { submission in
                NavigationStack {
                    EditSubmissionView(submission: submission, isReadOnly: !canEdit)
                }
            }
            .sheet(item: $editScript) { script in
                EditProjectView(script: script)
            }
            .sheet(item: $editRecipient) { recipient in
                EditRecipientView(recipient: recipient)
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
                    notificationManager.updateBadgeCount(for: allSubmissions)
                    snoozeSubmission = nil
                }
            }
            .sheet(isPresented: $showingUpgrade) { UpgradeView() }
            .sheet(isPresented: $showingDeleteConfirm) {
                ConfirmSheet(
                    title: "Delete Submission",
                    message: "Delete \(submissionToDelete?.script?.title ?? "this submission") → \(submissionToDelete?.recipient?.name ?? "")?\n\nThis cannot be undone.",
                    confirmLabel: "Delete",
                    confirmColor: .red,
                    icon: "trash"
                ) {
                    if let s = submissionToDelete { performDelete(s) }
                    submissionToDelete = nil
                }
            }
            .sheet(item: $callPromptManager.pendingRecord) { record in
                CallPromptView(
                    record: record,
                    onDismiss: { callPromptManager.dismiss(record: record, context: modelContext) },
                    onLogged: { callPromptManager.markPromptedOnThisDevice(record: record, context: modelContext) }
                )
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
            }
            .overlay {
                if allSubmissions.isEmpty {
                    ContentUnavailableView(
                        "No Submissions",
                        systemImage: "tray",
                        description: Text("Tap the New Submission tab to create your first submission").font(.avenirBody)
                    )
                }
            }
        }
        .onAppear {
            notificationManager.reloadAllNotifications(from: allSubmissions)
            notificationManager.updateBadgeCount(for: allSubmissions)
            if let stableID = notificationManager.pendingSubmissionID {
                if let submission = allSubmissions.first(where: { $0.stableID == stableID }) {
                    selectedSubmission = submission
                    notificationManager.pendingSubmissionID = nil
                } else {
                    pendingNavigationID = stableID
                }
            }
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                notificationManager.reloadAllNotifications(from: allSubmissions)
                notificationManager.updateBadgeCount(for: allSubmissions)
                if selectedSubmission == nil { refreshID = UUID() }
                WidgetDataProvider.writeSnapshot(from: allSubmissions)
                WidgetCenter.shared.reloadAllTimelines()
                callPromptManager.checkForPendingPrompts(context: modelContext)
            }
        }
        .onChange(of: allSubmissions.count) { _, _ in
            notificationManager.updateBadgeCount(for: allSubmissions)
            notificationManager.auditNotifications(against: allSubmissions)
            WidgetDataProvider.writeSnapshot(from: allSubmissions)
            WidgetCenter.shared.reloadAllTimelines()
            if let stableID = pendingNavigationID,
               let submission = allSubmissions.first(where: { $0.stableID == stableID }) {
                selectedSubmission = submission
                pendingNavigationID = nil
                notificationManager.pendingSubmissionID = nil
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .navigateToSubmission)) { note in
            guard let stableID = note.userInfo?["stableID"] as? UUID else { return }
            if let submission = allSubmissions.first(where: { $0.stableID == stableID }) {
                selectedSubmission = submission
            } else {
                pendingNavigationID = stableID
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .widgetDeepLink)) { note in
            guard let tier = note.userInfo?["tier"] as? String else { return }
            print("🎯 widgetDeepLink received: \(tier)")
            withAnimation(.easeInOut(duration: 0.25)) {
                groupOption = .time
                selectedScriptGroup = nil
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                let groups = buildTimeGroups(from: allSubmissions)
                let matchingPeriod: TimePeriod? = {
                    switch tier {
                    case "overdue":  return .overdue
                    case "today":    return .today
                    case "tomorrow": return .tomorrow
                    case "nextweek": return .nextWeek
                    default:         return nil
                    }
                }()
                guard let period = matchingPeriod,
                      let group = groups.first(where: { $0.period == period }) else { return }
                if group.submissions.count == 1 {
                    selectedSubmission = group.submissions[0]
                } else {
                    selectedTimeGroup = group
                }
            }
        }
    }
}

// MARK: - Empty Panel (kept for potential reuse)

struct iPadEmptyPanel: View {
    let message: String
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: "tray")
                .font(.system(size: 28))
                .foregroundColor(.secondary)
            Text(message)
                .font(.custom("Avenir", size: 13))
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
    }
}

// MARK: - iPad Edit Submission Sheet Wrapper
