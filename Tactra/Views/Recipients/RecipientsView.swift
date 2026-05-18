// Tactra/Views/Recipients/RecipientsView.swift — 30 Mar 2026 a6
import SwiftUI
import SwiftData

struct RecipientsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @EnvironmentObject private var subscriptionManager: SubscriptionManager
    @EnvironmentObject private var notificationManager: NotificationManager
    @Query(sort: \Recipient.name) private var recipients: [Recipient]
    @Query private var scripts: [Script]
    @Query(filter: #Predicate<Submission> { $0.isArchived != true }) private var activeSubmissions: [Submission]
    @State private var showingAddRecipient = false
    @State private var showingImportContacts = false
    @State private var showingUpgrade = false
    @State private var showingAddOptions = false
    @StateObject private var contactImporter = ContactImporter()
    @State private var groupOption: RecipientsGroupOption = .name
    @State private var expandedSections: Set<String> = []
    @State private var searchText: String = ""

    // Use optional Recipient for sheet presentation
    @State private var selectedRecipientForDetail: Recipient?
    @State private var selectedRecipientForSubmission: Recipient?

    private var isiPad: Bool { horizontalSizeClass == .regular }

    private var isReadOnly: Bool {
        subscriptionManager.currentTier.isReadOnly(
            projects: scripts.count,
            recipients: recipients.count,
            submissions: activeSubmissions.count
        )
    }

    private var iPadIsReadOnly: Bool {
        subscriptionManager.currentTier.iPadIsReadOnly(
            projects: scripts.count,
            recipients: recipients.count,
            submissions: activeSubmissions.count
        )
    }

    private var addLocked: Bool { isiPad ? iPadIsReadOnly : isReadOnly }

    private var atRecipientLimit: Bool {
        recipients.count >= subscriptionManager.currentTier.maxRecipients
    }

    private var filteredRecipients: [Recipient] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return recipients }
        return recipients.filter { $0.matchesSearch(query) }
    }

    var recipientsWithSubmissions: [Recipient] {
        filteredRecipients.filter { ($0.submissions?.count ?? 0) > 0 }
    }

    var recipientsWithoutSubmissions: [Recipient] {
        filteredRecipients.filter { ($0.submissions?.count ?? 0) == 0 }
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Background gradient
                LinearGradient(
                    colors: [
                        Color.recipientGreen.opacity(0.03),
                        Color.blue.opacity(0.03),
                        Color.clear
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
                
                ScrollView {
                    LazyVStack(spacing: 16) {
                        if recipients.isEmpty {
                            // Empty state tile
                            VStack(spacing: 20) {
                                Image(systemName: "person.2")
                                    .font(.system(size: 60))
                                    .foregroundStyle(.secondary)
                                
                                Text("No Recipients")
                                    .font(.avenirTitle2)
                                    .bold()
                                
                                Text("New recipients manually or import from your contacts")
                                    .font(.avenirSubheadline)
                                    .foregroundStyle(.secondary)
                                    .multilineTextAlignment(.center)
                                    .padding(.horizontal)
                                
                                VStack(spacing: 12) {
                                    Button {
                                        showingAddRecipient = true
                                    } label: {
                                        Label("Add Manually", systemImage: "plus.circle")
                                            .font(.avenirBody)
                                            .frame(maxWidth: .infinity)
                                            .padding()
                                            .background(
                                                RoundedRectangle(cornerRadius: 16)
                                                    .fill(Color.recipientGreen.opacity(0.15))
                                                    .overlay(
                                                        RoundedRectangle(cornerRadius: 16)
                                                            .stroke(Color.recipientGreen.opacity(0.3), lineWidth: 1)
                                                    )
                                            )
                                            .foregroundColor(.recipientGreen)
                                    }
                                    
                                    Button {
                                        if !subscriptionManager.currentTier.canImportContacts {
                                            showingUpgrade = true
                                        } else {
                                            showingImportContacts = true
                                        }
                                    } label: {
                                        Label("Import from Contacts", systemImage: "person.crop.rectangle.stack")
                                            .font(.avenirBody)
                                            .frame(maxWidth: .infinity)
                                            .padding()
                                            .background(
                                                RoundedRectangle(cornerRadius: 16)
                                                    .fill(Color.recipientGreen.opacity(0.15))
                                                    .overlay(
                                                        RoundedRectangle(cornerRadius: 16)
                                                            .stroke(Color.recipientGreen.opacity(0.3), lineWidth: 1)
                                                    )
                                            )
                                            .foregroundColor(.recipientGreen)
                                    }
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
                            // Group Selector Tile
                            VStack(spacing: 0) {
                                Picker("Group", selection: $groupOption) {
                                    Text("By Name").tag(RecipientsGroupOption.name)
                                    Text("By Activity").tag(RecipientsGroupOption.submissions)
                                }
                                .pickerStyle(.segmented)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 8)
                            }
                            .background(
                                RoundedRectangle(cornerRadius: 20)
                                    .fill(.ultraThinMaterial)
                                    .shadow(color: .black.opacity(0.05), radius: 5, x: 0, y: 2)
                            )
                            .padding(.horizontal, 16)
                            .padding(.top, 8)
                            
                            if groupOption == .name {
                                // All recipients - name view
                                LazyVStack(spacing: 12) {
                                    ForEach(filteredRecipients) { recipient in
                                        DeleteSwipeRow(itemName: recipient.name ?? "Recipient", onDelete: { for s in recipient.submissions ?? [] { notificationManager.removeNotification(for: s) }; modelContext.delete(recipient) }) {
                                            RecipientTile(
                                                recipient: recipient,
                                                onSelect: { selectedRecipientForDetail = recipient },
                                                onAddSubmission: addLocked ? { showingUpgrade = true } : { selectedRecipientForSubmission = recipient }
                                            )
                                        }
                                    }
                                }
                                .padding(.horizontal, 16)
                            } else {
                                // Grouped by activity
                                GroupedRecipientsView(
                                    recipientsWithSubmissions: recipientsWithSubmissions,
                                    recipientsWithoutSubmissions: recipientsWithoutSubmissions,
                                    expandedSections: $expandedSections,
                                    onSelect: { recipient in
                                        selectedRecipientForDetail = recipient
                                    },
                                    onAddSubmission: { recipient in
                                        if addLocked { showingUpgrade = true } else { selectedRecipientForSubmission = recipient }
                                    }
                                )
                            }
                        }
                    }
                    .padding(.vertical, 16)
                }

                // Dropdown overlay from top
                if showingAddOptions {
                    VStack {
                        VStack(spacing: 0) {
                            Button {
                                showingAddOptions = false
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                                    if addLocked || atRecipientLimit { showingUpgrade = true } else { showingAddRecipient = true }
                                }
                            } label: {
                                HStack {
                                    Image(systemName: (addLocked || atRecipientLimit) ? "lock.fill" : "plus.circle.fill")
                                        .font(.title3)
                                        .foregroundColor(.recipientGreen)
                                    Text("Add Manually")
                                        .font(.avenirBody)
                                        .foregroundColor(.primary)
                                    Spacer()
                                }
                                .padding(.horizontal, 24)
                                .padding(.vertical, 18)
                            }

                            Divider()

                            Button {
                                showingAddOptions = false
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                                    if !subscriptionManager.currentTier.canImportContacts { showingUpgrade = true } else { showingImportContacts = true }
                                }
                            } label: {
                                HStack {
                                    Image(systemName: "person.crop.rectangle.stack")
                                        .font(.title3)
                                        .foregroundColor(.recipientGreen)
                                    Text("Import from Contacts")
                                        .font(.avenirBody)
                                        .foregroundColor(.primary)
                                    Spacer()
                                }
                                .padding(.horizontal, 24)
                                .padding(.vertical, 18)
                            }
                        }
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(.ultraThinMaterial)
                                .shadow(color: .black.opacity(0.15), radius: 10, x: 0, y: 5)
                        )
                        .padding(.horizontal, 16)
                        .padding(.top, 8)
                        .transition(.move(edge: .top).combined(with: .opacity))

                        Spacer()
                    }
                    .ignoresSafeArea(edges: .bottom)
                    .onTapGesture { withAnimation(.spring()) { showingAddOptions = false } }
                    .animation(.spring(response: 0.35, dampingFraction: 0.8), value: showingAddOptions)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search")
            .toolbar {
                ToolbarItem(placement: .principal) {
                    VStack(spacing: 2) {
                        Text("Recipients")
                            .font(.avenirLargeTitle)
                            .foregroundColor(.recipientGreen)
                        Rectangle()
                            .fill(LinearGradient(colors: [.clear, .recipientGreen, .clear], startPoint: .leading, endPoint: .trailing))
                            .frame(height: 1)
                            .padding(.horizontal, 8)
                    }
                }
                
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        if addLocked || atRecipientLimit {
                            showingUpgrade = true
                        } else {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                showingAddOptions.toggle()
                            }
                        }
                    } label: {
                        Image(systemName: (addLocked || atRecipientLimit) ? "lock.fill" : "plus")
                            .font(.title2)
                            .foregroundColor(.recipientGreen)
                            .frame(width: 44, height: 44)
                            .background(
                                Circle()
                                    .fill(.ultraThinMaterial)
                                    .shadow(color: .black.opacity(0.1), radius: 5, x: 0, y: 2)
                            )
                    }
                }
            }
            .sheet(item: $selectedRecipientForDetail) { recipient in
                NavigationStack {
                    RecipientDetailView(recipient: recipient) {
                        selectedRecipientForSubmission = recipient
                    }
                }
            }
            .sheet(item: $selectedRecipientForSubmission) { recipient in
                AddSubmissionView(preselectedRecipient: recipient)
            }
            .fullScreenCover(isPresented: $showingAddRecipient) {
                AddRecipientView()
            }
            .sheet(isPresented: $showingImportContacts) {
                ContactPicker(onSelectContacts: { contacts in
                    contactImporter.importContacts(contacts, context: modelContext)
                })
            }
            .sheet(isPresented: $showingUpgrade) {
                UpgradeView()
            }
            .alert("Duplicate Contacts Skipped", isPresented: $contactImporter.showDuplicateWarning) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(contactImporter.duplicateWarningMessage)
            }
        }
    }
}

// Extracted grouped view for clarity
struct GroupedRecipientsView: View {
    let recipientsWithSubmissions: [Recipient]
    let recipientsWithoutSubmissions: [Recipient]
    @Binding var expandedSections: Set<String>
    let onSelect: (Recipient) -> Void
    let onAddSubmission: (Recipient) -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if !recipientsWithSubmissions.isEmpty {
                SectionView(
                    title: "With Submissions",
                    count: recipientsWithSubmissions.count,
                    color: .recipientGreen,
                    sectionId: "with",
                    expandedSections: $expandedSections
                )
                
                if expandedSections.contains("with") {
                    LazyVStack(spacing: 12) {
                        ForEach(recipientsWithSubmissions) { recipient in
                            RecipientTile(
                                recipient: recipient,
                                onSelect: { onSelect(recipient) },
                                onAddSubmission: { onAddSubmission(recipient) }
                            )
                        }
                    }
                    .padding(.horizontal, 16)
                }
            }
            
            if !recipientsWithoutSubmissions.isEmpty {
                SectionView(
                    title: "Without Submissions",
                    count: recipientsWithoutSubmissions.count,
                    color: .secondary,
                    sectionId: "without",
                    expandedSections: $expandedSections
                )
                
                if expandedSections.contains("without") {
                    LazyVStack(spacing: 12) {
                        ForEach(recipientsWithoutSubmissions) { recipient in
                            RecipientTile(
                                recipient: recipient,
                                onSelect: { onSelect(recipient) },
                                onAddSubmission: { onAddSubmission(recipient) }
                            )
                        }
                    }
                    .padding(.horizontal, 16)
                }
            }
        }
    }
}

struct SectionView: View {
    let title: String
    let count: Int
    let color: Color
    let sectionId: String
    @Binding var expandedSections: Set<String>
    
    var body: some View {
        Button {
            if expandedSections.contains(sectionId) {
                expandedSections.remove(sectionId)
            } else {
                expandedSections.insert(sectionId)
            }
        } label: {
            HStack {
                Text(title)
                    .font(.avenirHeadline)
                    .foregroundColor(color)
                Spacer()
                Text("\(count)")
                    .font(.avenirCaption)
                    .foregroundStyle(.secondary)
                Image(systemName: expandedSections.contains(sectionId) ? "chevron.up" : "chevron.down")
                    .font(.avenirCaption)
                    .foregroundStyle(.secondary)
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(.ultraThinMaterial)
                    .shadow(color: .black.opacity(0.05), radius: 5, x: 0, y: 2)
            )
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 16)
    }
}

struct RecipientTile: View {
    let recipient: Recipient
    let onSelect: () -> Void
    let onAddSubmission: () -> Void
    
    private var submissionCount: Int {
        recipient.submissions?.count ?? 0
    }
    
    private var lastActivityDate: Date? {
        guard let submissions = recipient.submissions, !submissions.isEmpty else {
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
            // Top row: Name and type badge
            HStack {
                RecipientAvatarView(recipient: recipient, size: 42)

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(recipient.name ?? "Unknown")
                            .font(.avenirHeadline)
                            .foregroundColor(.primary)
                        
                        if recipient.type == "contact" {
                            Image(systemName: "person.crop.square")
                                .font(.avenirCaption)
                                .foregroundColor(.blue)
                        }
                    }

                    if let company = recipient.company, !company.isEmpty {
                        Text(company)
                            .font(.avenirSubheadline)
                            .foregroundColor(.secondary)
                    }
                }
                
                Spacer()
                
                Text(recipient.type?.capitalized ?? "Unknown")
                    .font(.avenirCaption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(
                        Capsule()
                            .fill(Color.recipientGreen.opacity(0.15))
                            .overlay(
                                Capsule()
                                    .stroke(Color.recipientGreen.opacity(0.3), lineWidth: 1)
                            )
                    )
                    .foregroundColor(.recipientGreen)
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


enum RecipientsGroupOption: String, CaseIterable {
    case name = "By Name"
    case submissions = "By Activity"
}

struct AddRecipientOptionsSheet: View {
    let atRecipientLimit: Bool
    let canImportContacts: Bool
    let onAddManually: () -> Void
    let onImport: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Button(action: onAddManually) {
                HStack {
                    Image(systemName: atRecipientLimit ? "lock.fill" : "plus.circle.fill")
                        .font(.title3)
                        .foregroundColor(.recipientGreen)
                    Text("Add Manually")
                        .font(.avenirBody)
                        .foregroundColor(.primary)
                    Spacer()
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 20)
            }

            Divider()

            Button(action: onImport) {
                HStack {
                    Image(systemName: "person.crop.rectangle.stack")
                        .font(.title3)
                        .foregroundColor(.recipientGreen)
                    Text("Import from Contacts")
                        .font(.avenirBody)
                        .foregroundColor(.primary)
                    Spacer()
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 20)
            }
        }
        .padding(.top, 8)
    }
}
