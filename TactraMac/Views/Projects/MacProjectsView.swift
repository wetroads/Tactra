// TactraMac/Views/Projects/MacProjectsView.swift — 10 Apr 2026 mac a25
import SwiftUI
import SwiftData

enum ProjectSortOption: String, CaseIterable {
    case name = "Name"
    case active = "Active"
}

struct MacProjectsView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var notificationManager: NotificationManager
    @EnvironmentObject private var subscriptionManager: SubscriptionManager

    @Query(sort: \Script.createdAt, order: .reverse) private var scripts: [Script]
    @Query(filter: #Predicate<Submission> { $0.isArchived != true }) private var activeSubmissions: [Submission]

    @State private var selectedScript: Script?
    @State private var showingAddProject = false
    @State private var showingUpgrade = false
    @State private var scriptToDelete: Script?
    @State private var scriptForSubmission: Script?
    @State private var showingDeleteConfirm = false
    @State private var searchText = ""
    @State private var sortOption: ProjectSortOption = .active

    private let articlePrefixes = ["the ", "a ", "an "]

    private func sortKey(_ title: String) -> String {
        let lower = title.lowercased()
        for prefix in articlePrefixes {
            if lower.hasPrefix(prefix) {
                return String(title.dropFirst(prefix.count))
            }
        }
        return title
    }

    private var isReadOnly: Bool { subscriptionManager.currentTier < .allPlatforms }

    private var filteredScripts: [Script] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let base: [Script]
        if query.isEmpty {
            base = scripts
        } else {
            base = scripts.filter { $0.matchesSearch(query) }
        }

        if !query.isEmpty {
            return base.sorted {
                sortKey($0.title ?? "Untitled").localizedCaseInsensitiveCompare(sortKey($1.title ?? "Untitled")) == .orderedAscending
            }
        }

        switch sortOption {
        case .name:
            return base.sorted { sortKey($0.title ?? "") < sortKey($1.title ?? "") }
        case .active:
            return base.sorted {
                let a = $0.submissions?.filter { $0.isArchived != true }.count ?? 0
                let b = $1.submissions?.filter { $0.isArchived != true }.count ?? 0
                if a == b {
                    return sortKey($0.title ?? "").localizedCaseInsensitiveCompare(sortKey($1.title ?? "")) == .orderedAscending
                }
                return a > b
            }
        }
    }

    var body: some View {
        HSplitView {
            listPanel
                .frame(minWidth: 460, idealWidth: 460, maxWidth: 520)
            detailPanel
                .frame(minWidth: 400, maxWidth: .infinity)
        }
        .sheet(isPresented: $showingAddProject) { MacAddProjectView() }
        .sheet(item: $scriptForSubmission) { script in
            MacAddSubmissionView(preselectedScript: script)
                .environmentObject(notificationManager)
                .environmentObject(subscriptionManager)
        }
        .sheet(isPresented: $showingUpgrade) {
            MacAllPlatformsUpgradeView().environmentObject(subscriptionManager)
        }
        .confirmationDialog("Delete Project", isPresented: $showingDeleteConfirm, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                if let s = scriptToDelete {
                    for sub in s.submissions ?? [] { notificationManager.removeNotification(for: sub) }
                    modelContext.delete(s)
                    try? modelContext.save()
                    if selectedScript?.id == s.id { selectedScript = nil }
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("All submissions for this project will also be deleted. This cannot be undone.")
        }
    }

    private var listPanel: some View {
        VStack(spacing: 0) {
            VStack(spacing: 4) {
                Text("Projects")
                    .font(.avenirLargeTitle).foregroundColor(.scriptBlue)
                Rectangle()
                    .fill(LinearGradient(colors: [.clear, .scriptBlue, .clear], startPoint: .leading, endPoint: .trailing))
                    .frame(height: 1).padding(.horizontal, 8)
                Text("\(scripts.count) project\(scripts.count == 1 ? "" : "s")")
                    .font(.avenirCaption).foregroundColor(.secondary)
            }
            .padding(.vertical, 12)
            Divider()

            TextField("Search", text: $searchText)
                .textFieldStyle(.roundedBorder)
                .padding(.horizontal, 12).padding(.vertical, 8)
            Divider()

            Picker("Sort", selection: $sortOption) {
                ForEach(ProjectSortOption.allCases, id: \.self) { option in
                    Text(option.rawValue).tag(option)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 12).padding(.vertical, 8)
            Divider()

            if scripts.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "film").font(.system(size: 48)).foregroundStyle(.secondary)
                    Text("No Projects").font(.avenirTitle2).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 8) {
                        ForEach(filteredScripts) { script in
                            Button { selectedScript = script } label: {
                                MacProjectCard(script: script, isSelected: selectedScript?.id == script.id,
                                    onAddSubmission: isReadOnly ? nil : { scriptForSubmission = script })
                            }
                            .buttonStyle(.plain)
                            .contextMenu {
                                    if !isReadOnly {
                                        Button(role: .destructive) {
                                            scriptToDelete = script
                                            showingDeleteConfirm = true
                                        } label: { Label("Delete", systemImage: "trash") }
                                    }
                                }
                        }
                    }
                    .padding(12)
                }
            }
        }
    }

    @ViewBuilder
    private var detailPanel: some View {
        if let script = selectedScript {
            MacProjectDetailView(script: script)
                .environmentObject(subscriptionManager)
                .environmentObject(notificationManager)
                .id(script.id)
        } else {
            VStack(spacing: 12) {
                Image(systemName: "film").font(.system(size: 48)).foregroundStyle(.secondary)
                Text("Select a project").font(.avenirTitle2).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

// MARK: - Project Card

struct MacProjectCard: View {
    let script: Script
    let isSelected: Bool
    var onAddSubmission: (() -> Void)? = nil

    private var activeCount: Int { script.submissions?.filter { $0.isArchived != true }.count ?? 0 }
    private var archivedCount: Int { script.submissions?.filter { $0.isArchived == true }.count ?? 0 }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(script.title ?? "Untitled")
                    .font(.avenirHeadline).foregroundColor(.primary).lineLimit(1)
                Spacer()
                Text(script.format ?? "Unknown")
                    .font(.avenirCaption)
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(Capsule().fill(Color.scriptBlue.opacity(0.15))
                        .overlay(Capsule().stroke(Color.scriptBlue.opacity(0.3), lineWidth: 1)))
                    .foregroundColor(.scriptBlue)
            }
            HStack(spacing: 4) {
                Image(systemName: "tray.full").font(.avenirCaption).foregroundColor(.dashboardGold)
                Text("\(activeCount) active")
                    .font(.avenirCaption).foregroundColor(.secondary)
                if archivedCount > 0 {
                    Text("·").font(.avenirCaption).foregroundColor(.secondary)
                    Image(systemName: "archivebox").font(.avenirCaption).foregroundColor(.gray)
                    Text("\(archivedCount) archived")
                        .font(.avenirCaption).foregroundColor(.gray)
                }
                Spacer()
                if let onAdd = onAddSubmission {
                    Button(action: onAdd) {
                        HStack(spacing: 3) {
                            Text("New Submission").font(.system(size: 10))
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .background(RoundedRectangle(cornerRadius: 6).fill(Color.scriptBlue))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(isSelected ? Color.scriptBlue.opacity(0.12) : Color(.windowBackgroundColor).opacity(0.6))
                .overlay(RoundedRectangle(cornerRadius: 14)
                    .stroke(isSelected ? Color.scriptBlue.opacity(0.5) : Color.white.opacity(0.08), lineWidth: 1))
        )
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
    }
}

// MARK: - Project Detail

struct MacProjectDetailView: View {
    let script: Script
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var subscriptionManager: SubscriptionManager
    @EnvironmentObject private var notificationManager: NotificationManager
    @State private var scriptForSubmission: Script?
    @State private var selectedSubmission: Submission?
    @State private var showingEdit = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(script.title ?? "Untitled")
                            .font(.avenirTitle).foregroundColor(.scriptBlue)
                        Text(script.format ?? "Unknown format")
                            .font(.avenirSubheadline).foregroundColor(.secondary)
                    }
                    Spacer()
                    HStack(spacing: 8) {
                        if subscriptionManager.currentTier >= .allPlatforms {
                            Button { showingEdit = true } label: {
                                Text("Delete Project")
                                    .font(.avenirCaption)
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 12).padding(.vertical, 7)
                                    .background(RoundedRectangle(cornerRadius: 8).fill(Color.red.opacity(0.7)))
                            }
                            .buttonStyle(.plain)
                        }
                        if subscriptionManager.currentTier >= .allPlatforms {
                            Button { scriptForSubmission = script } label: {
                                Text("New Submission for \(script.title ?? "Project")")
                                    .font(.avenirCaption)
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 12).padding(.vertical, 7)
                                    .background(RoundedRectangle(cornerRadius: 8).fill(Color.scriptBlue))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                MacFormSection(title: "Submissions") {
                    let subs = (script.submissions ?? []).filter { $0.isArchived != true }
                    if subs.isEmpty {
                        Text("No submissions yet")
                            .font(.avenirBody).foregroundColor(.secondary)
                            .padding(16)
                    } else {
                        ForEach(subs.sorted { ($0.submittedDate ?? .distantPast) > ($1.submittedDate ?? .distantPast) }) { sub in
                            VStack(spacing: 0) {
                                Button { selectedSubmission = sub } label: {
                                HStack {
                                    HStack(spacing: 8) {
                                        RecipientAvatarView(
                                            photoData: sub.recipient?.photoData,
                                            name: sub.recipient?.name ?? "Unknown",
                                            size: 24
                                        )
                                        Text(sub.recipient?.name ?? "Unknown")
                                            .font(.avenirBody).foregroundColor(.primary)
                                    }
                                    Spacer()
                                    if let followUp = sub.followUpDate {
                                        let now = Date()
                                        let isOverdue = followUp <= now
                                        let days = Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: now), to: Calendar.current.startOfDay(for: followUp)).day ?? 0
                                        let label = isOverdue ? "Overdue" : days == 0 ? "Today" : days == 1 ? "1 day" : "\(days) days"
                                        let color: Color = isOverdue ? .red : days <= 3 ? .orange : .green
                                        HStack(spacing: 4) {
                                            Image(systemName: isOverdue ? "exclamationmark.triangle.fill" : "clock")
                                                .font(.avenirCaption).foregroundColor(color)
                                            Text(label).font(.avenirCaption).foregroundColor(color)
                                            Text("·").font(.avenirCaption).foregroundColor(.secondary)
                                            Text(followUp.formatted(date: .abbreviated, time: .omitted))
                                                .font(.avenirCaption).foregroundColor(.secondary)
                                        }
                                        .padding(.horizontal, 8).padding(.vertical, 3)
                                        .background(Capsule().fill(color.opacity(0.12)))
                                    }
                                    Text(sub.statusDisplayName)
                                        .font(.avenirCaption)
                                        .padding(.horizontal, 8).padding(.vertical, 4)
                                        .background(Capsule().fill(sub.statusColor.opacity(0.15)))
                                        .foregroundColor(sub.statusColor)
                                }
                                .padding(.horizontal, 16).padding(.vertical, 10)
                                .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                Divider().padding(.leading, 16)
                            }
                        }
                    }
                }
            }
            .padding(24)
        }
        .sheet(isPresented: $showingEdit) {
            MacConfirmSheet(
                title: "Delete Project",
                message: "Delete \"\(script.title ?? "this project")\"?\n\nAll submissions will also be deleted. This cannot be undone.",
                confirmLabel: "Delete",
                confirmColor: .red,
                icon: "trash"
            ) {
                modelContext.delete(script)
                try? modelContext.save()
            }
        }
        .sheet(item: $scriptForSubmission) { s in
            MacAddSubmissionView(preselectedScript: s)
                .environmentObject(notificationManager)
                .environmentObject(subscriptionManager)
        }
        .sheet(item: $selectedSubmission) { sub in
            MacEditSubmissionView(
                submission: sub,
                onArchive: { selectedSubmission = nil },
                onDelete: { selectedSubmission = nil },
                isModal: true
            )
            .environmentObject(notificationManager)
            .environmentObject(subscriptionManager)
        }
    }
}
