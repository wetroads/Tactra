// Tactra/Views/Projects/ProjectView.swift — 28 Mar 2026 a5
import SwiftUI
import SwiftData

struct ProjectView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @EnvironmentObject private var subscriptionManager: SubscriptionManager
    @EnvironmentObject private var notificationManager: NotificationManager
    @Query(sort: \Script.createdAt, order: .reverse) private var scripts: [Script]
    @Query private var allRecipients: [Recipient]
    @Query(filter: #Predicate<Submission> { $0.isArchived != true }) private var activeSubmissions: [Submission]
    @State private var showingAddProject = false
    @State private var showingUpgrade = false
    @State private var filterActive = false
    @State private var searchText = ""

    // Use optional Script for sheet presentation
    @State private var selectedScriptForDetail: Script?
    @State private var selectedScriptForSubmission: Script?

    private var isiPad: Bool { horizontalSizeClass == .regular }

    private var filteredScripts: [Script] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let base: [Script]
        if !query.isEmpty {
            base = scripts
        } else if filterActive {
            base = scripts.filter { script in
                (script.submissions ?? []).contains { $0.isArchived != true }
            }
        } else {
            base = scripts
        }

        guard !query.isEmpty else { return base }

        return base.filter { $0.matchesSearch(query) }
    }

    // iPhone: locks below Standard when over limits
    private var isReadOnly: Bool {
        subscriptionManager.currentTier.isReadOnly(
            projects: scripts.count,
            recipients: allRecipients.count,
            submissions: activeSubmissions.count
        )
    }

    // iPad: locks when over iPad-specific limits
    private var iPadIsReadOnly: Bool {
        subscriptionManager.currentTier.iPadIsReadOnly(
            projects: scripts.count,
            recipients: allRecipients.count,
            submissions: activeSubmissions.count
        )
    }

    // Which lock to apply based on device
    private var addSubmissionLocked: Bool { isiPad ? iPadIsReadOnly : isReadOnly }

    private var atProjectLimit: Bool {
        scripts.count >= subscriptionManager.currentTier.maxProjects
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Background gradient
                LinearGradient(
                    colors: [
                        Color.scriptBlue.opacity(0.03),
                        Color.dashboardGold.opacity(0.03),
                        Color.clear
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
                
                ScrollView {
                    LazyVStack(spacing: 12) {
                        // Filter picker
                        Picker("Filter", selection: $filterActive) {
                            Text("All").tag(false)
                            Text("Active").tag(true)
                        }
                        .pickerStyle(.segmented)
                        .padding(.horizontal, 16)
                        .padding(.top, 8)

                        if filteredScripts.isEmpty {
                            // Empty state tile
                            VStack(spacing: 20) {
                                Image(systemName: "doc.text")
                                    .font(.system(size: 60))
                                    .foregroundStyle(.secondary)
                                
                                Text(filterActive ? "No Active Projects" : "No Projects")
                                    .font(.avenirTitle2)
                                    .bold()
                                
                                Text(filterActive ? "No projects with active submissions" : "Tap the + button to add your first project")
                                    .font(.avenirSubheadline)
                                    .foregroundStyle(.secondary)
                                    .multilineTextAlignment(.center)
                                    .padding(.horizontal)
                                
                                Button {
                                    showingAddProject = true
                                } label: {
                                    Label("New Project", systemImage: "plus.circle")
                                        .font(.avenirBody)
                                        .frame(maxWidth: .infinity)
                                        .padding()
                                        .background(
                                            RoundedRectangle(cornerRadius: 16)
                                                .fill(Color.scriptBlue.opacity(0.15))
                                                .overlay(
                                                    RoundedRectangle(cornerRadius: 16)
                                                        .stroke(Color.scriptBlue.opacity(0.3), lineWidth: 1)
                                                )
                                        )
                                        .foregroundColor(.scriptBlue)
                                }
                                .padding(.horizontal, 40)
                                .padding(.top, 10)
                            }
                            .padding(.vertical, 40)
                            .padding(.horizontal, 20)
                            .background(
                                RoundedRectangle(cornerRadius: 24)
                                    .fill(.ultraThinMaterial)
                                    .shadow(color: .black.opacity(0.05), radius: 10, x: 0, y: 5)
                            )
                            .padding(.horizontal, 16)
                            .padding(.top, 20)
                        } else {
                            // Project tiles
                            ForEach(filteredScripts) { script in
                                DeleteSwipeRow(itemName: script.title ?? "Project", onDelete: { for s in script.submissions ?? [] { notificationManager.removeNotification(for: s) }; modelContext.delete(script) }) {
                                    ProjectTile(
                                        script: script,
                                        onSelect: { selectedScriptForDetail = script },
                                        onAddSubmission: addSubmissionLocked ? { showingUpgrade = true } : { selectedScriptForSubmission = script }
                                    )
                                }
                            }
                        }
                    }
                    .padding(.vertical, 16)
                    .padding(.horizontal, 16)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search")
            .toolbar {
                ToolbarItem(placement: .principal) {
                    VStack(spacing: 2) {
                        Text("Projects")
                            .font(.avenirLargeTitle)
                            .foregroundColor(.scriptBlue)
                        Rectangle()
                            .fill(LinearGradient(colors: [.clear, .scriptBlue, .clear], startPoint: .leading, endPoint: .trailing))
                            .frame(height: 1)
                            .padding(.horizontal, 8)
                    }
                }
                
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        if (isiPad ? iPadIsReadOnly : isReadOnly) || atProjectLimit {
                            showingUpgrade = true
                        } else {
                            showingAddProject = true
                        }
                    } label: {
                        Image(systemName: ((isiPad ? iPadIsReadOnly : isReadOnly) || atProjectLimit) ? "lock.fill" : "plus")
                            .font(.title2)
                            .foregroundColor(.scriptBlue)
                            .frame(width: 44, height: 44)
                            .background(
                                Circle()
                                    .fill(.ultraThinMaterial)
                                    .shadow(color: .black.opacity(0.1), radius: 5, x: 0, y: 2)
                            )
                    }
                }
            }
            // Sheets using item: binding - this is the key fix!
            .sheet(item: $selectedScriptForDetail) { script in
                NavigationStack {
                    ProjectDetailView(script: script)
                }
            }
            .sheet(item: $selectedScriptForSubmission) { script in
                AddSubmissionView(preselectedScript: script)
            }
            .sheet(isPresented: $showingAddProject) {
                AddProjectView()
            }
            .sheet(isPresented: $showingUpgrade) {
                UpgradeView()
            }
        }
    }
}

struct ProjectTile: View {
    let script: Script
    let onSelect: () -> Void
    let onAddSubmission: () -> Void
    
    private var submissionCount: Int {
        script.submissions?.count ?? 0
    }
    
    private var lastActivityDate: Date? {
        guard let submissions = script.submissions, !submissions.isEmpty else {
            return nil
        }
        
        var latestDate: Date? = nil
        
        for submission in submissions {
            if let date = submission.submittedDate {
                if latestDate == nil || date > latestDate! {
                    latestDate = date
                }
            }
            if let date = submission.followUpDate {
                if latestDate == nil || date > latestDate! {
                    latestDate = date
                }
            }
            if let notes = submission.notes {
                for note in notes {
                    if let date = note.createdAt {
                        if latestDate == nil || date > latestDate! {
                            latestDate = date
                        }
                    }
                }
            }
            if let history = submission.statusHistory {
                for entry in history {
                    if let date = entry.changedAt {
                        if latestDate == nil || date > latestDate! {
                            latestDate = date
                        }
                    }
                }
            }
        }
        
        return latestDate
    }
    
    private var lastActivityText: String {
        guard let lastDate = lastActivityDate else {
            return "No activity"
        }
        
        let calendar = Calendar.current
        let now = Date()
        let components = calendar.dateComponents([.day], from: lastDate, to: now)
        
        guard let days = components.day else {
            return "Unknown"
        }
        
        if days < 0 {
            return "Just now"
        } else if days == 0 {
            return "Today"
        } else if days == 1 {
            return "Yesterday"
        } else if days < 7 {
            return "\(days) days ago"
        } else if days < 30 {
            let weeks = days / 7
            return "\(weeks) week\(weeks == 1 ? "" : "s") ago"
        } else {
            let months = days / 30
            return "\(months) month\(months == 1 ? "" : "s") ago"
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Top row: Title and Format
            HStack {
                Text(script.title ?? "Untitled")
                    .font(.avenirHeadline)
                    .foregroundColor(.primary)
                    .lineLimit(1)
                
                Spacer()
                
                Text(script.format ?? "Unknown")
                    .font(.avenirCaption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(
                        Capsule()
                            .fill(Color.scriptBlue.opacity(0.15))
                            .overlay(
                                Capsule()
                                    .stroke(Color.scriptBlue.opacity(0.3), lineWidth: 1)
                            )
                    )
                    .foregroundColor(.scriptBlue)
            }
            
            // Stats row
            HStack {
                // Submission count
                HStack(spacing: 4) {
                    Image(systemName: "tray.full")
                        .font(.avenirCaption)
                        .foregroundColor(.dashboardGold)
                    Text("\(submissionCount)")
                        .font(.avenirSubheadline)
                        .foregroundColor(.secondary)
                }
                
                Divider()
                    .frame(height: 12)
                
                // Last activity
                HStack(spacing: 4) {
                    Image(systemName: "clock")
                        .font(.avenirCaption)
                        .foregroundColor(.orange)
                    Text(lastActivityText)
                        .font(.avenirSubheadline)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                // Add button
                Button(action: onAddSubmission) {
                    Label("Add", systemImage: "plus.circle")
                        .font(.avenirCaption)
                        .foregroundColor(.dashboardGold)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(
                            Capsule()
                                .fill(Color.dashboardGold.opacity(0.15))
                                .overlay(
                                    Capsule()
                                        .stroke(Color.dashboardGold.opacity(0.3), lineWidth: 1)
                                )
                        )
                }
                .buttonStyle(.plain)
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
        .contentShape(Rectangle())
        .onTapGesture(perform: onSelect)
    }
}
