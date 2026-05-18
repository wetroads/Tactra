// TactraMac/Views/ContentView.swift — 14 Apr 2026 mac a50
import SwiftUI
import SwiftData
import WidgetKit
import CoreData
import Combine

// MARK: - Sidebar Items

enum MacSidebarItem: Hashable {
    // Main
    case submissions
    case projects
    case recipients
    // Active Views
    case groupBy(DashboardGroupOption)
    // Utilities
    case archive
    case reports
    case customStatuses
    case backupRestore
    // Account
    case subscription
    case bugReport
    case suggestion
    case help
    // Debug
    case debugToggle
}

extension MacSidebarItem {
    var label: String {
        switch self {
        case .submissions:    return "Submissions"
        case .projects:       return "Projects"
        case .recipients:     return "Recipients"
        case .groupBy(let o): return o.rawValue
        case .archive:        return "Archive"
        case .reports:        return "Reports"
        case .customStatuses: return "Custom Statuses"
        case .backupRestore:  return "Backup & Restore"
        case .subscription:   return "Subscription"
        case .bugReport:      return "Report a Bug"
        case .suggestion:     return "Suggestion Box"
        case .help:           return "Help & FAQ"
        case .debugToggle:    return "Toggle Tier"
        }
    }

    var icon: String {
        switch self {
        case .submissions:              return "doc.text"
        case .projects:                 return "film"
        case .recipients:               return "person.2"
        case .groupBy(.all):            return "square.grid.2x2"
        case .groupBy(.projects):       return "film"
        case .groupBy(.status):         return "circle.lefthalf.filled"
        case .groupBy(.time):           return "clock"
        case .groupBy(.recipients):     return "person.2"
        case .archive:                  return "archivebox.fill"
        case .reports:                  return "chart.bar.fill"
        case .customStatuses:           return "tag.fill"
        case .backupRestore:            return "externaldrive.fill"
        case .subscription:             return "star.fill"
        case .bugReport:                return "ladybug.fill"
        case .suggestion:               return "lightbulb.fill"
        case .help:                     return "questionmark.circle.fill"
        case .debugToggle:              return "wrench.fill"
        }
    }
}

// MARK: - ContentView

struct ContentView: View {
    @EnvironmentObject private var appRouter: AppRouter
    @EnvironmentObject private var subscriptionManager: SubscriptionManager
    @EnvironmentObject private var notificationManager: NotificationManager
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.modelContext) private var modelContext
    @ObservedObject private var callPromptManager = CallPromptManager.shared
    @Query(filter: #Predicate<Submission> { $0.isArchived != true }) private var allSubmissions: [Submission]
    @State private var selectedItem: MacSidebarItem? = .submissions
    @State private var showingOnboarding: Bool = false
    @State private var showingBugReport = false
    @State private var showingSuggestion = false
    @State private var showingAddSubmission = false
    @State private var showingAddProject = false
    @State private var showingAddRecipient = false
    @State private var selectedSubmission: Submission? = nil
    @State private var followUpHash: Int = 0
    @State private var cloudRefreshTask: Task<Void, Never>? = nil
    @State private var widgetRoutingTask: Task<Void, Never>? = nil

    private var isReadOnly: Bool { subscriptionManager.currentTier < .allPlatforms }

    /// Hash of all follow-up dates — changes when any date is modified
    private var currentFollowUpHash: Int {
        allSubmissions.reduce(0) { hash, s in
            hash ^ (s.followUpDate?.timeIntervalSince1970.hashValue ?? 0)
        }
    }

    private func refreshCloudSyncedState(log message: String) {
        WidgetDataProvider.writeSnapshot(from: allSubmissions)
        WidgetCenter.shared.reloadAllTimelines()
        notificationManager.updateBadgeCount(for: allSubmissions)
        callPromptManager.checkForPendingPrompts(context: modelContext)
        followUpHash = currentFollowUpHash
        #if DEBUG
        print(message)
        #endif
    }

    private func routePendingWidgetDestinationIfNeeded() {
        appRouter.hydratePendingWidgetDestination()
        guard appRouter.pendingWidgetDestination != nil else { return }
        selectedItem = .groupBy(.time)
    }

    private func scheduleWidgetRoutingRetries() {
        widgetRoutingTask?.cancel()
        widgetRoutingTask = Task { @MainActor in
            for _ in 0..<12 {
                guard !Task.isCancelled else { return }
                routePendingWidgetDestinationIfNeeded()
                if appRouter.pendingWidgetDestination == nil { return }
                try? await Task.sleep(for: .milliseconds(250))
            }
        }
    }

    var body: some View {
        navigationContent
            .sheet(isPresented: $showingAddSubmission) {
                MacAddSubmissionView()
                    .environmentObject(notificationManager)
                    .environmentObject(subscriptionManager)
            }
            .sheet(isPresented: $showingAddProject) { MacAddProjectView() }
            .sheet(isPresented: $showingAddRecipient) { MacAddRecipientView() }
            .sheet(isPresented: $showingOnboarding) {
                MacOnboardingView(isPresented: $showingOnboarding)
                    .interactiveDismissDisabled(false)
            }
            .sheet(isPresented: $showingBugReport) { MacFeedbackView(type: .bugReport) }
            .sheet(isPresented: $showingSuggestion) { MacFeedbackView(type: .suggestion) }
            .sheet(item: $selectedSubmission) { submission in
                MacEditSubmissionView(
                    submission: submission,
                    onArchive: { selectedSubmission = nil },
                    onDelete: { selectedSubmission = nil },
                    isModal: true
                )
                .frame(minWidth: 620, minHeight: 780)
                .environmentObject(notificationManager)
                .environmentObject(subscriptionManager)
            }
            .sheet(item: $callPromptManager.pendingRecord) { record in
                CallPromptView(
                    record: record,
                    onDismiss: { callPromptManager.dismiss(record: record, context: modelContext) },
                    onLogged: { callPromptManager.markPromptedOnThisDevice(record: record, context: modelContext) }
                )
                .frame(minWidth: 480, minHeight: 500)
            }
    }

    private var navigationContent: some View {
        NavigationSplitView {
            sidebar
        } detail: {
            MacAccessGate { detail }
        }
        .background(
            Text("\(allSubmissions.count)").hidden().frame(width: 0, height: 0)
        )
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                if !isReadOnly {
                    Button { showingAddSubmission = true } label: {
                        Label("New Submission", systemImage: "plus.circle.fill")
                            .labelStyle(.titleAndIcon)
                            .font(.avenirBody)
                            .foregroundColor(.white)
                            .padding(.horizontal, 12).padding(.vertical, 6)
                            .background(RoundedRectangle(cornerRadius: 8).fill(Color.purple))
                    }
                    .buttonStyle(.plain).help("New Submission")

                    Button { showingAddProject = true } label: {
                        Label("New Project", systemImage: "plus.circle.fill")
                            .labelStyle(.titleAndIcon)
                            .font(.avenirBody)
                            .foregroundColor(.white)
                            .padding(.horizontal, 12).padding(.vertical, 6)
                            .background(RoundedRectangle(cornerRadius: 8).fill(Color.scriptBlue))
                    }
                    .buttonStyle(.plain).help("New Project")

                    Button { showingAddRecipient = true } label: {
                        Label("New Recipient", systemImage: "plus.circle.fill")
                            .labelStyle(.titleAndIcon)
                            .font(.avenirBody)
                            .foregroundColor(.white)
                            .padding(.horizontal, 12).padding(.vertical, 6)
                            .background(RoundedRectangle(cornerRadius: 8).fill(Color.recipientGreen))
                    }
                    .buttonStyle(.plain).help("New Recipient")
                }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .navigateToSubmission)) { note in
            guard let stableID = note.userInfo?["stableID"] as? UUID else { return }
            if let submission = allSubmissions.first(where: { $0.stableID == stableID }) {
                selectedSubmission = submission
                notificationManager.pendingSubmissionID = nil
            }
        }
        .onAppear {
            routePendingWidgetDestinationIfNeeded()
            scheduleWidgetRoutingRetries()
        }
        .task {
            try? await Task.sleep(for: .milliseconds(500))
            notificationManager.updateBadgeCount(for: allSubmissions)
            notificationManager.reloadAllNotifications(from: allSubmissions)
            WidgetDataProvider.writeSnapshot(from: allSubmissions)
            WidgetCenter.shared.reloadAllTimelines()
            followUpHash = currentFollowUpHash
            #if DEBUG
            print("🔵 ContentView.task — \(allSubmissions.count) submissions, setting badge")
            print("🔄 App Group URL: \(WidgetDataProvider.containerURL?.path ?? "NIL")")
            #endif
            routePendingWidgetDestinationIfNeeded()
            scheduleWidgetRoutingRetries()
        }
        .onChange(of: allSubmissions.count) { _, newCount in
            WidgetDataProvider.writeSnapshot(from: allSubmissions)
            WidgetCenter.shared.reloadAllTimelines()
            notificationManager.updateBadgeCount(for: allSubmissions)
            notificationManager.reloadAllNotifications(from: allSubmissions)
            followUpHash = currentFollowUpHash
            #if DEBUG
            print("🔵 ContentView.onChange(count) — count now \(newCount)")
            #endif
        }
        .onChange(of: allSubmissions) { _, newSubmissions in
            WidgetDataProvider.writeSnapshot(from: newSubmissions)
            WidgetCenter.shared.reloadAllTimelines()
            notificationManager.updateBadgeCount(for: newSubmissions)
            // Retry pending navigation once submissions load
            if let stableID = notificationManager.pendingSubmissionID,
               let submission = newSubmissions.first(where: { $0.stableID == stableID }) {
                selectedSubmission = submission
                notificationManager.pendingSubmissionID = nil
            }
            #if DEBUG
            print("🔵 ContentView.onChange(submissions) — \(newSubmissions.count) submissions")
            #endif
        }
        .onChange(of: followUpHash) { oldHash, newHash in
            WidgetDataProvider.writeSnapshot(from: allSubmissions)
            WidgetCenter.shared.reloadAllTimelines()
            #if DEBUG
            print("🔑 ContentView.onChange(followUpHash) — \(oldHash) → \(newHash)")
            #endif
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                WidgetDataProvider.writeSnapshot(from: allSubmissions)
                WidgetCenter.shared.reloadAllTimelines()
                notificationManager.updateBadgeCount(for: allSubmissions)
                callPromptManager.checkForPendingPrompts(context: modelContext)
                followUpHash = currentFollowUpHash
                routePendingWidgetDestinationIfNeeded()
                scheduleWidgetRoutingRetries()
                if let stableID = notificationManager.pendingSubmissionID {
                    notificationManager.pendingSubmissionID = nil
                    if let submission = allSubmissions.first(where: { $0.stableID == stableID }) {
                        selectedSubmission = submission
                    }
                }
                #if DEBUG
                print("🔵 ContentView.scenePhase.active — \(allSubmissions.count) submissions")
                #endif
            }
        }
        .onReceive(
            NotificationCenter.default.publisher(
                for: NSPersistentCloudKitContainer.eventChangedNotification
            )
            .receive(on: DispatchQueue.main)
            .compactMap { notification -> NSPersistentCloudKitContainer.Event? in
                notification.userInfo?[NSPersistentCloudKitContainer.eventNotificationUserInfoKey]
                    as? NSPersistentCloudKitContainer.Event
            }
            .filter { $0.type == .import && $0.endDate != nil }
            .debounce(for: .seconds(1), scheduler: DispatchQueue.main)
        ) { _ in
            refreshCloudSyncedState(log: "☁️ [Mac ContentView] CloudKit import finished — refreshed widget snapshot and timelines")
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSPersistentStoreRemoteChange)) { _ in
            cloudRefreshTask?.cancel()
            cloudRefreshTask = Task { @MainActor in
                // Remote changes can arrive slightly before @Query reflects them.
                try? await Task.sleep(for: .milliseconds(750))
                guard !Task.isCancelled else { return }
                refreshCloudSyncedState(log: "☁️ [Mac ContentView] Remote store change observed — refreshed foreground state")
            }
        }
        .onChange(of: selectedItem) { _, newItem in
            if newItem == .bugReport {
                showingBugReport = true
                selectedItem = .submissions
            } else if newItem == .suggestion {
                showingSuggestion = true
                selectedItem = .submissions
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .widgetReloadNeeded)) { _ in
            WidgetDataProvider.writeSnapshot(from: allSubmissions)
            WidgetCenter.shared.reloadAllTimelines()
            #if DEBUG
            print("🔄 ContentView received widgetReloadNeeded — reloading timelines")
            #endif
        }
        .onChange(of: appRouter.pendingWidgetDestination) { _, _ in
            routePendingWidgetDestinationIfNeeded()
            scheduleWidgetRoutingRetries()
        }
        .onDisappear {
            widgetRoutingTask?.cancel()
        }
    }

    // MARK: - Sidebar

    private var sidebar: some View {
        List(selection: $selectedItem) {
            Section("Tactra") {
                row(.submissions)
                row(.groupBy(.projects))
                row(.groupBy(.status))
                row(.groupBy(.time))
                row(.groupBy(.recipients))
            }

            Section("Utilities") {
                row(.archive)
                row(.reports)
                row(.customStatuses)
                row(.backupRestore)
            }

            Section("Account") {
                row(.subscription)
                row(.help)
                row(.bugReport)
                row(.suggestion)
            }

            #if DEBUG
            Section("Debug") {
                row(.debugToggle)
            }
            #endif
        }
        .navigationSplitViewColumnWidth(min: 200, ideal: 220)
        .listStyle(.sidebar)
    }

    private func row(_ item: MacSidebarItem) -> some View {
        Label(item.label, systemImage: item.icon).tag(item)
    }

    // MARK: - Detail

    @ViewBuilder
    private var detail: some View {
        switch selectedItem {
        case .submissions, .none:
            SubmissionsView()
        case .projects:
            MacProjectsView()
        case .recipients:
            MacRecipientsView()
        case .groupBy(let option):
            MacGroupView(groupOption: option)
                .id(option)
        case .archive:
            MacArchiveView()
                .environmentObject(notificationManager)
                .environmentObject(subscriptionManager)
        case .reports:
            MacReportsView()
        case .customStatuses:
            NavigationStack { CustomStatusView() }
                .environmentObject(subscriptionManager)
        case .backupRestore:
            MacBackupRestoreView()
        case .subscription:
            MacSubscriptionView()
                .environmentObject(subscriptionManager)
        case .bugReport, .suggestion:
            SubmissionsView()
        case .help:
            MacHelpPanelView()
        case .debugToggle:
            #if DEBUG
            MacDebugView()
                .environmentObject(subscriptionManager)
            #else
            SubmissionsView()
            #endif
        }
    }
}
