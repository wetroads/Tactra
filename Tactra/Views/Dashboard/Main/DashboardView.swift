// Tactra/Views/Dashboard/Main/DashboardView.swift — 25 Apr 2026 a76
import SwiftUI
import SwiftData
import WidgetKit

struct DashboardView: View {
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
    @State private var snoozeSubmission: Submission?
    @State private var showingSnooze = false
    @State private var submissionToDelete: Submission?
    @State private var showingDeleteConfirm = false
    @State private var showingUpgrade = false
    @State private var refreshID = UUID()
    @State private var notificationReloadTask: Task<Void, Never>? = nil
    @State private var hInset: CGFloat = 50
    @ObservedObject private var callPromptManager = CallPromptManager.shared
    @EnvironmentObject private var notificationManager: NotificationManager
    @EnvironmentObject private var subscriptionManager: SubscriptionManager

    private var isReadOnly: Bool {
        subscriptionManager.currentTier.isReadOnly(
            projects: allProjects.count,
            recipients: allRecipients.count,
            submissions: allSubmissions.count
        )
    }

    private let edgeZone: CGFloat = 60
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

    // MARK: - Filtering & Sorting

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

    // MARK: - Group Builders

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

        // Calendar-based week boundary — start of next Monday
        let weekday = cal.component(.weekday, from: today)
        let daysUntilNextMonday = ((9 - weekday) % 7 == 0) ? 7 : (9 - weekday) % 7
        let startOfNextWeek = cal.date(byAdding: .day, value: daysUntilNextMonday, to: today) ?? now
        let startOfWeekAfterNext = cal.date(byAdding: .weekOfYear, value: 1, to: startOfNextWeek) ?? now

        // Calendar-based month boundary — start of next month and the one after
        let startOfNextMonth = cal.date(from: cal.dateComponents([.year, .month], from: cal.date(byAdding: .month, value: 1, to: today) ?? now)) ?? now
        let startOfMonthAfterNext = cal.date(byAdding: .month, value: 1, to: startOfNextMonth) ?? now

        var buckets: [TimePeriod: [Submission]] = [:]
        for s in submissions {
            guard let d = s.followUpDate else { buckets[.future, default: []].append(s); continue }
            let start = cal.startOfDay(for: d)
            if d <= now {
                buckets[.overdue, default: []].append(s)
            } else if cal.isDate(start, inSameDayAs: today) {
                buckets[.today, default: []].append(s)
            } else if cal.isDate(start, inSameDayAs: tomorrow) {
                buckets[.tomorrow, default: []].append(s)
            } else if start < startOfNextWeek {
                buckets[.thisWeek, default: []].append(s)
            } else if start < startOfWeekAfterNext {
                buckets[.nextWeek, default: []].append(s)
            } else if start < startOfNextMonth {
                buckets[.thisMonth, default: []].append(s)
            } else if start < startOfMonthAfterNext {
                buckets[.nextMonth, default: []].append(s)
            } else {
                buckets[.future, default: []].append(s)
            }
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
            // No search — show all recipients with their submissions
            for recipient in allRecipients {
                dict[recipient.persistentModelID] = RecipientGroup(recipient: recipient, submissions: [])
            }
            for s in submissions {
                guard let r = s.recipient else { continue }
                dict[r.persistentModelID]?.submissions.append(s)
            }
        } else {
            // Search active — first pass: add recipients matching by contact fields.
            for recipient in allRecipients {
                if recipient.matchesSearch(query) {
                    dict[recipient.persistentModelID] = RecipientGroup(recipient: recipient, submissions: [])
                }
            }
            // Second pass: add recipients who have matching submissions (even if name didn't match)
            for s in submissions {
                guard let r = s.recipient else { continue }
                let id = r.persistentModelID
                if dict[id] == nil {
                    dict[id] = RecipientGroup(recipient: r, submissions: [])
                }
                dict[id]?.submissions.append(s)
            }
            // Remove any recipient that has no matching submissions and no contact-field match.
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

    private var groupedSubmissions: [Any] {
        switch groupOption {
        case .all: return sortedFilteredSubmissions
        case .projects: return buildScriptGroups(from: filteredSubmissions)
        case .status: return buildStatusGroups(from: filteredSubmissions)
        case .time: return buildTimeGroups(from: filteredSubmissions)
        case .recipients: return buildRecipientGroups(from: filteredSubmissions)
        }
    }

    // MARK: - Helpers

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

    // MARK: - Row Views

    @ViewBuilder
    private var timeGroupRows: some View {
        let groups = buildTimeGroups(from: filteredSubmissions)
        if groups.isEmpty {
            emptyView
        } else {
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
                    onSnooze: { snoozeSubmission = $0; showingSnooze = true },
                    onArchive: { archiveAction($0) },
                    onDelete: { confirmDelete($0) }
                )
            }
        }
    }

    @ViewBuilder
    private var statusGroupRows: some View {
        let groups = buildStatusGroups(from: filteredSubmissions)
        if groups.isEmpty {
            emptyView
        } else {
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
                    onSnooze: { snoozeSubmission = $0; showingSnooze = true },
                    onArchive: { archiveAction($0) },
                    onDelete: { confirmDelete($0) }
                )
            }
        }
    }

    @ViewBuilder
    private var emptyView: some View {
        VStack(spacing: 12) {
            Image(systemName: "tray")
                .font(.system(size: 40))
                .foregroundColor(.secondary.opacity(0.5))
            Text("No Submissions")
                .font(.avenirHeadline)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 60)
    }

    @ViewBuilder
    private var allSubmissionsRows: some View {
        ForEach(sortedFilteredSubmissions) { submission in
            SwipeActionRow(
                onTap: { selectedSubmission = submission },
                onSnooze: { snoozeSubmission = submission; showingSnooze = true },
                onArchive: subscriptionManager.currentTier.canArchive ? { archiveSubmission(submission) } : { showingUpgrade = true },
                onDelete: { confirmDelete(submission) }
            ) {
                AllSubmissionsRow(submission: submission,
                                  onSnooze: { snoozeSubmission = submission; showingSnooze = true },
                                  hInset: hInset)
            }
            .id("all-row-\(submission.stableID.uuidString)")
        }
    }

    @ViewBuilder
    private func groupRow(for group: Any, index: Int, total: Int) -> some View {
        let key = groupKey(for: group)
        let isExpanded = expandedGroups.contains(key)
        let onToggle = { if isExpanded { expandedGroups.remove(key) } else { expandedGroups.insert(key) } }
        let onSelect = { (s: Submission) in selectedSubmission = s }
        let onSnooze = { (s: Submission) in snoozeSubmission = s; showingSnooze = true }
        let onArchive = { (s: Submission) in
            if subscriptionManager.currentTier.canArchive {
                archiveSubmission(s)
            } else {
                showingUpgrade = true
            }
        }
        let onDelete = { (s: Submission) in confirmDelete(s) }

        if let g = group as? ScriptGroup {
            ScriptGroupView(group: g, isExpanded: isExpanded, sortOption: sortOption,
                            index: index, totalCount: total, hInset: hInset,
                            onToggle: {
                                if g.submissions.count == 1 {
                                    selectedSubmission = g.submissions[0]
                                } else {
                                    selectedScriptGroup = g
                                }
                            },
                            onSelectSubmission: onSelect,
                            onSnooze: onSnooze, onArchive: onArchive, onDelete: onDelete)
        } else if let g = group as? StatusGroup {
            StatusGroupView(group: g, isExpanded: isExpanded, sortOption: sortOption,
                            hInset: hInset,
                            onToggle: onToggle, onSelectSubmission: onSelect,
                            onSnooze: onSnooze, onArchive: onArchive, onDelete: onDelete)
        } else if let g = group as? TimeGroup {
            TimeGroupView(group: g, isExpanded: isExpanded, sortOption: sortOption,
                          hInset: hInset,
                          onToggle: onToggle, onSelectSubmission: onSelect,
                          onSnooze: onSnooze, onArchive: onArchive, onDelete: onDelete)
        } else if let g = group as? RecipientGroup {
            RecipientGroupView(group: g, isExpanded: isExpanded, sortOption: sortOption,
                               index: index, totalCount: total, hInset: hInset,
                               onToggle: {
                                   if g.submissions.count == 1 {
                                       selectedSubmission = g.submissions[0]
                                   } else {
                                       selectedRecipientGroup = g
                                   }
                               },
                               onSelectSubmission: onSelect,
                               onSnooze: onSnooze, onArchive: onArchive, onDelete: onDelete)
        }
    }

    @ViewBuilder
    private var groupedRows: some View {
        let total = groupedSubmissions.count
        ForEach(Array(groupedSubmissions.enumerated()), id: \.offset) { index, group in
            groupRow(for: group, index: index, total: total)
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
                        refreshID = UUID()
                    }
                )

                // All content shares this ScrollView — same hInset, same padding context
                ScrollView {
                    LazyVStack(spacing: 8) {
                        // Time drill-down
                        if let group = selectedTimeGroup, groupOption == .time {
                            let allTimeGroups = buildTimeGroups(from: filteredSubmissions)
                            let liveSubmissions = allTimeGroups.first { $0.period == group.period }?.submissions ?? []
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
                                onSnooze: { snoozeSubmission = $0; showingSnooze = true },
                                onArchive: { archiveAction($0) },
                                onDelete: { confirmDelete($0) }
                            )
                        } else if let group = selectedStatusGroup, groupOption == .status {
                            let allStatusGroups = buildStatusGroups(from: filteredSubmissions)
                            let liveSubmissions = allStatusGroups.first { $0.status == group.status }?.submissions ?? []
                            StatusGroupDrillDownView(
                                group: group,
                                liveSubmissions: liveSubmissions,
                                sortOption: sortOption,
                                hInset: hInset,
                                allGroups: allStatusGroups,
                                onBack: { selectedStatusGroup = nil },
                                onSelectGroup: { selectedStatusGroup = $0 },
                                onSelectSubmission: { selectedSubmission = $0 },
                                onSnooze: { snoozeSubmission = $0; showingSnooze = true },
                                onArchive: { archiveAction($0) },
                                onDelete: { confirmDelete($0) }
                            )
                        } else if let group = selectedScriptGroup, groupOption == .projects {
                            ScriptGroupDrillDownView(
                                group: group,
                                sortOption: sortOption,
                                hInset: hInset,
                                onBack: { selectedScriptGroup = nil },
                                onSelectSubmission: { selectedSubmission = $0 },
                                onSnooze: { snoozeSubmission = $0; showingSnooze = true },
                                onArchive: { archiveAction($0) },
                                onDelete: { confirmDelete($0) }
                            )
                        } else if let group = selectedRecipientGroup, groupOption == .recipients {
                            RecipientGroupDrillDownView(
                                group: group,
                                sortOption: sortOption,
                                hInset: hInset,
                                onBack: { selectedRecipientGroup = nil },
                                onSelectSubmission: { selectedSubmission = $0 },
                                onSnooze: { snoozeSubmission = $0; showingSnooze = true },
                                onArchive: { archiveAction($0) },
                                onDelete: { confirmDelete($0) }
                            )
                        } else {
                            switch groupOption {
                            case .time:       timeGroupRows
                            case .status:     statusGroupRows
                            case .all:        allSubmissionsRows
                            case .projects:
                                if allProjects.isEmpty {
                                    VStack(spacing: 12) {
                                        Image(systemName: "doc.text")
                                            .font(.system(size: 40))
                                            .foregroundColor(.secondary.opacity(0.5))
                                        Text("No Projects")
                                            .font(.avenirHeadline)
                                            .foregroundColor(.secondary)
                                        Text("Tap New Project to add your first project.")
                                            .font(.avenirBody)
                                            .foregroundColor(.secondary.opacity(0.7))
                                            .multilineTextAlignment(.center)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.top, 60)
                                } else {
                                    groupedRows
                                }
                            case .recipients:
                                if allRecipients.isEmpty {
                                    VStack(spacing: 12) {
                                        Image(systemName: "person.2")
                                            .font(.system(size: 40))
                                            .foregroundColor(.secondary.opacity(0.5))
                                        Text("No Recipients")
                                            .font(.avenirHeadline)
                                            .foregroundColor(.secondary)
                                        Text("Tap New Recipient to add your first recipient.")
                                            .font(.avenirBody)
                                            .foregroundColor(.secondary.opacity(0.7))
                                            .multilineTextAlignment(.center)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.top, 60)
                                } else {
                                    groupedRows
                                }
                            }
                            if !searchText.isEmpty && filteredSubmissions.isEmpty {
                                Text("No submissions match your search")
                                    .font(.avenirBody)
                                    .foregroundColor(.secondary)
                                    .padding()
                            }
                        }
                    }
                    .padding(.horizontal, hInset)
                    .padding(.vertical, 8)
                }
                .id(refreshID)
                .simultaneousGesture(
                    DragGesture(minimumDistance: 30, coordinateSpace: .local)
                        .onEnded { value in
                            let startX = value.startLocation.x
                            let isHorizontal = abs(value.translation.width) > abs(value.translation.height) * 1.5
                            let isMidScreen = startX > edgeZone && startX < (UIScreen.main.bounds.width - edgeZone)
                            guard isHorizontal && isMidScreen else { return }
                            if value.translation.width < -80 {
                                navigateTab(direction: 1)
                            } else if value.translation.width > 80 {
                                navigateTab(direction: -1)
                            }
                        }
                )
            }
            .background(
                GeometryReader { geo in
                    Color.clear
                        .onAppear { hInset = geo.size.width * 0.04 }
                        .onChange(of: geo.size.width) { _, w in hInset = w * 0.04 }
                }
            )
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarHidden(true)
            .softBackground()
            .sheet(item: $selectedSubmission) { submission in
                NavigationStack {
                    EditSubmissionView(submission: submission, isReadOnly: isReadOnly)
                }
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
                    DispatchQueue.main.async {
                        showingSnooze = false
                        snoozeSubmission = nil
                    }
                }
            }
            .sheet(isPresented: $showingUpgrade) {
                UpgradeView()
            }
            .sheet(isPresented: $showingDeleteConfirm) {
                ConfirmSheet(
                    title: "Delete Submission",
                    message: "Delete \(submissionToDelete?.script?.title ?? "this submission") → \(submissionToDelete?.recipient?.name ?? "")?\n\nThis cannot be undone.",
                    confirmLabel: "Delete",
                    confirmColor: .red,
                    icon: "trash"
                ) {
                    if let submission = submissionToDelete {
                        performDelete(submission)
                    }
                    submissionToDelete = nil
                }
            }
            .overlay {
                if allSubmissions.isEmpty && groupOption == .all {
                    ContentUnavailableView(
                        "No Submissions",
                        systemImage: "tray",
                        description: Text("Tap the New Submission tab to create your first submission").font(.avenirBody)
                    )
                }
            }
        }
        .onAppear {
            notificationManager.updateBadgeCount(for: allSubmissions)
            // Don't reload on cold launch from notification — it interferes with navigation
            if notificationManager.pendingSubmissionID == nil {
                notificationManager.reloadAllNotifications(from: allSubmissions)
            }
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                notificationManager.updateBadgeCount(for: allSubmissions)
                WidgetDataProvider.writeSnapshot(from: allSubmissions)
                WidgetCenter.shared.reloadAllTimelines()
                #if DEBUG
                print("📦 Widget snapshot (active) — submission count: \(allSubmissions.count)")
                #endif
                if let stableID = notificationManager.pendingSubmissionID {
                    notificationManager.pendingSubmissionID = nil
                    if let submission = allSubmissions.first(where: { $0.stableID == stableID }) {
                        selectedSubmission = submission
                    } else {
                        pendingNavigationID = stableID
                    }
                } else {
                    notificationManager.reloadAllNotifications(from: allSubmissions)
                    refreshID = UUID()
                }
            }
        }
        .onChange(of: allSubmissions) { _, newSubmissions in
            notificationManager.updateBadgeCount(for: newSubmissions)
            if selectedSubmission == nil {
                notificationManager.auditNotifications(against: newSubmissions)
            }
            WidgetDataProvider.writeSnapshot(from: newSubmissions)
            WidgetCenter.shared.reloadAllTimelines()
            // Retry pending notification navigation whenever submissions change
            if let stableID = pendingNavigationID,
               let submission = newSubmissions.first(where: { $0.stableID == stableID }) {
                selectedSubmission = submission
                pendingNavigationID = nil
            }
            // Debounced reload — waits 2s after last change to handle multi-pass CloudKit syncs
            notificationReloadTask?.cancel()
            notificationReloadTask = Task {
                try? await Task.sleep(for: .seconds(2))
                guard !Task.isCancelled else { return }
                await MainActor.run {
                    notificationManager.reloadAllNotifications(from: newSubmissions)
                }
            }
            #if DEBUG
            if newSubmissions.count != allSubmissions.count {
                print("📊 [DashboardView] Submissions count changed: \(newSubmissions.count)")
            }
            notificationManager.printPendingNotifications()
            #endif
        }
        .onReceive(NotificationCenter.default.publisher(for: .navigateToSubmission)) { note in
            guard let stableID = note.userInfo?["stableID"] as? UUID else { return }
            if let submission = allSubmissions.first(where: { $0.stableID == stableID }) {
                selectedSubmission = submission
                notificationManager.pendingSubmissionID = nil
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
        .sheet(item: $callPromptManager.pendingRecord) { record in
            CallPromptView(
                record: record,
                onDismiss: { callPromptManager.markPromptedOnThisDevice(record: record, context: modelContext) },
                onLogged: { callPromptManager.markPromptedOnThisDevice(record: record, context: modelContext) }
            )
            .presentationDetents([.medium])
            .presentationDragIndicator(.visible)
        }
    }
}
