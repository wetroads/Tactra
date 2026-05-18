// TactraMac/Views/Recipients/MacRecipientsView.swift — 11 Apr 2026 mac a32
import SwiftUI
import SwiftData

enum RecipientSortOption: String, CaseIterable {
    case firstName = "First Name"
    case lastName = "Last Name"
    case active = "Active"
}

struct MacRecipientsView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var notificationManager: NotificationManager
    @EnvironmentObject private var subscriptionManager: SubscriptionManager

    @Query(sort: \Recipient.name) private var recipients: [Recipient]

    @State private var selectedRecipient: Recipient?
    @State private var showingAddRecipient = false
    @State private var showingUpgrade = false
    @State private var recipientToDelete: Recipient?
    @State private var recipientForSubmission: Recipient?
    @State private var showingDeleteConfirm = false
    @State private var recipientToEdit: Recipient?
    @State private var searchText = ""
    @State private var sortOption: RecipientSortOption = .lastName

    private var isReadOnly: Bool { subscriptionManager.currentTier < .allPlatforms }

    private var filteredRecipients: [Recipient] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let base: [Recipient]
        if query.isEmpty {
            base = recipients
        } else {
            base = recipients.filter { $0.matchesSearch(query) }
        }

        if !query.isEmpty {
            return base.sorted {
                ($0.name ?? "").localizedCaseInsensitiveCompare($1.name ?? "") == .orderedAscending
            }
        }

        switch sortOption {
        case .firstName:
            return base.sorted { ($0.name ?? "") < ($1.name ?? "") }
        case .lastName:
            return base.sorted {
                let aLast = ($0.name ?? "").components(separatedBy: " ").last ?? ""
                let bLast = ($1.name ?? "").components(separatedBy: " ").last ?? ""
                return aLast < bLast
            }
        case .active:
            return base.sorted {
                let a = $0.submissions?.filter { $0.isArchived != true }.count ?? 0
                let b = $1.submissions?.filter { $0.isArchived != true }.count ?? 0
                if a == b {
                    return ($0.name ?? "").localizedCaseInsensitiveCompare($1.name ?? "") == .orderedAscending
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
        .sheet(isPresented: $showingAddRecipient) { MacAddRecipientView() }
        .sheet(item: $recipientToEdit) { r in
            MacEditRecipientView(recipient: r, canDelete: !isReadOnly)
        }
        .sheet(item: $recipientForSubmission) { recipient in
            MacAddSubmissionView(preselectedRecipient: recipient)
                .environmentObject(notificationManager)
                .environmentObject(subscriptionManager)
        }
        .sheet(isPresented: $showingUpgrade) {
            MacAllPlatformsUpgradeView().environmentObject(subscriptionManager)
        }
        .confirmationDialog("Delete Recipient", isPresented: $showingDeleteConfirm, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                if let r = recipientToDelete {
                    for sub in r.submissions ?? [] { notificationManager.removeNotification(for: sub) }
                    modelContext.delete(r)
                    try? modelContext.save()
                    if selectedRecipient?.id == r.id { selectedRecipient = nil }
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("All submissions for this recipient will also be deleted. This cannot be undone.")
        }
    }

    private var listPanel: some View {
        VStack(spacing: 0) {
            VStack(spacing: 4) {
                Text("Recipients")
                    .font(.avenirLargeTitle).foregroundColor(.recipientGreen)
                Rectangle()
                    .fill(LinearGradient(colors: [.clear, .recipientGreen, .clear], startPoint: .leading, endPoint: .trailing))
                    .frame(height: 1).padding(.horizontal, 8)
                Text("\(recipients.count) recipient\(recipients.count == 1 ? "" : "s")")
                    .font(.avenirCaption).foregroundColor(.secondary)
            }
            .padding(.vertical, 12)
            Divider()

            TextField("Search", text: $searchText)
                .textFieldStyle(.roundedBorder)
                .padding(.horizontal, 12).padding(.vertical, 8)
            Divider()

            Picker("Sort", selection: $sortOption) {
                ForEach(RecipientSortOption.allCases, id: \.self) { option in
                    Text(option.rawValue).tag(option)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 12).padding(.vertical, 8)
            Divider()

            if recipients.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "person.2").font(.system(size: 48)).foregroundStyle(.secondary)
                    Text("No Recipients").font(.avenirTitle2).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 8) {
                        ForEach(filteredRecipients) { recipient in
                            Button { selectedRecipient = recipient } label: {
                                MacRecipientCard(recipient: recipient, isSelected: selectedRecipient?.id == recipient.id,
                                    onAddSubmission: isReadOnly ? nil : { recipientForSubmission = recipient },
                                    onEdit: isReadOnly ? nil : { recipientToEdit = recipient })
                            }
                            .buttonStyle(.plain)
                            .contextMenu {
                                    if !isReadOnly {
                                        Button(role: .destructive) {
                                            recipientToDelete = recipient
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
        if let recipient = selectedRecipient {
            MacRecipientDetailView(recipient: recipient)
                .environmentObject(subscriptionManager)
                .environmentObject(notificationManager)
                .id(recipient.id)
        } else {
            VStack(spacing: 12) {
                Image(systemName: "person.2").font(.system(size: 48)).foregroundStyle(.secondary)
                Text("Select a recipient").font(.avenirTitle2).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

// MARK: - Recipient Card

struct MacRecipientCard: View {
    let recipient: Recipient
    let isSelected: Bool
    var onAddSubmission: (() -> Void)? = nil
    var onEdit: (() -> Void)? = nil

    private var activeCount: Int { recipient.submissions?.filter { $0.isArchived != true }.count ?? 0 }
    private var archivedCount: Int { recipient.submissions?.filter { $0.isArchived == true }.count ?? 0 }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                RecipientAvatarView(recipient: recipient, size: 42)
                VStack(alignment: .leading, spacing: 4) {
                    Text(recipient.name ?? "Unknown")
                        .font(.avenirHeadline).foregroundColor(.primary).lineLimit(1)
                    if let company = recipient.company, !company.isEmpty {
                        Text(company).font(.avenirCaption).foregroundColor(.secondary).lineLimit(1)
                    }
                }
                Spacer()
                Text((recipient.type ?? "unknown").capitalized)
                    .font(.avenirCaption)
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(Capsule().fill(Color.recipientGreen.opacity(0.15))
                        .overlay(Capsule().stroke(Color.recipientGreen.opacity(0.3), lineWidth: 1)))
                    .foregroundColor(.recipientGreen)
            }
            HStack(spacing: 8) {
                Image(systemName: "tray.full").font(.avenirCaption).foregroundColor(.dashboardGold)
                Text("\(activeCount) active")
                    .font(.avenirCaption).foregroundColor(.secondary)
                if archivedCount > 0 {
                    Text("·").font(.avenirCaption).foregroundColor(.secondary)
                    Image(systemName: "archivebox").font(.avenirCaption).foregroundColor(.gray)
                    Text("\(archivedCount) archived").font(.avenirCaption).foregroundColor(.gray)
                }
                Spacer()
                if let onEdit = onEdit {
                    Button(action: onEdit) {
                        Text("Edit").font(.system(size: 10))
                            .foregroundColor(.white)
                            .padding(.horizontal, 8).padding(.vertical, 4)
                            .background(RoundedRectangle(cornerRadius: 6).fill(Color.secondary.opacity(0.4)))
                    }
                    .buttonStyle(.plain)
                }
                if let onAdd = onAddSubmission {
                    Button(action: onAdd) {
                        Text("New Submission").font(.system(size: 10))
                            .foregroundColor(.white)
                            .padding(.horizontal, 8).padding(.vertical, 4)
                            .background(RoundedRectangle(cornerRadius: 6).fill(Color.recipientGreen))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(isSelected ? Color.recipientGreen.opacity(0.12) : Color(nsColor: .windowBackgroundColor).opacity(0.6))
                .overlay(RoundedRectangle(cornerRadius: 14)
                    .stroke(isSelected ? Color.recipientGreen.opacity(0.5) : Color.white.opacity(0.08), lineWidth: 1))
        )
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
    }
}

// MARK: - Recipient Detail

struct MacRecipientDetailView: View {
    @EnvironmentObject private var subscriptionManager: SubscriptionManager
    @EnvironmentObject private var notificationManager: NotificationManager
    @Bindable var recipient: Recipient
    @State private var recipientForSubmission: Recipient?
    @State private var selectedSubmission: Submission?
    @State private var showingPhonePopover = false
    @State private var showingMessagePopover = false
    @State private var showingEdit = false

    private var linkValues: [String] {
        (recipient.links ?? "")
            .components(separatedBy: CharacterSet(charactersIn: "|\n"))
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack(alignment: .top) {
                    HStack(alignment: .top, spacing: 14) {
                        RecipientAvatarView(recipient: recipient, size: 74)
                        VStack(alignment: .leading, spacing: 6) {
                            Text(recipient.name ?? "Unknown")
                                .font(.avenirTitle).foregroundColor(.recipientGreen)
                            if let company = recipient.company, !company.isEmpty {
                                Text(company).font(.avenirSubheadline).foregroundColor(.secondary)
                            }
                            Text((recipient.type ?? "unknown").capitalized)
                                .font(.avenirCaption).foregroundColor(.secondary)
                        }
                    }
                    Spacer()
                    HStack(spacing: 8) {
                        if subscriptionManager.currentTier >= .allPlatforms {
                            Button { showingEdit = true } label: {
                                Text("Edit")
                                    .font(.avenirCaption)
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 12).padding(.vertical, 7)
                                    .background(RoundedRectangle(cornerRadius: 8).fill(Color.secondary.opacity(0.4)))
                            }
                            .buttonStyle(.plain)
                        }
                        if subscriptionManager.currentTier >= .allPlatforms {
                            Button { recipientForSubmission = recipient } label: {
                                Text("New Submission for \(recipient.name ?? "Recipient")")
                                    .font(.avenirCaption)
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 12).padding(.vertical, 7)
                                    .background(RoundedRectangle(cornerRadius: 8).fill(Color.recipientGreen))
                            }
                            .buttonStyle(.plain)
                        }
                    }

                }

                MacFormSection(title: "Contact") {
                    if let email = recipient.email, !email.isEmpty {
                        Button {
                            #if os(macOS)
                            if let url = URL(string: "mailto:\(email)") { NSWorkspace.shared.open(url) }
                            #endif
                        } label: {
                            MacFormRow(label: "Email") {
                                Text(email).font(.avenirBody).foregroundColor(.scriptBlue)
                            }
                            .frame(maxWidth: .infinity).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        Divider().padding(.leading, 16)
                    }
                    if let phone = recipient.phone, !phone.isEmpty {
                        Button { showingPhonePopover = true } label: {
                            MacFormRow(label: "Phone") {
                                Text(phone).font(.avenirBody).foregroundColor(.scriptBlue)
                            }
                            .frame(maxWidth: .infinity).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .popover(isPresented: $showingPhonePopover, arrowEdge: .trailing) {
                            VStack(spacing: 0) {
                                Text(phone)
                                    .font(.avenirCaption).foregroundColor(.secondary)
                                    .padding(.top, 12).padding(.horizontal, 16)
                                Divider().padding(.top, 8)
                                phoneOption(icon: "phone.fill", color: .recipientGreen, label: "FaceTime Audio") {
                                    #if os(macOS)
                                    if let url = URL(string: "facetime-audio://\(phone)") { NSWorkspace.shared.open(url) }
                                    #endif
                                    showingPhonePopover = false
                                }
                                Divider()
                                phoneOption(icon: "video.fill", color: .scriptBlue, label: "FaceTime Video") {
                                    #if os(macOS)
                                    if let url = URL(string: "facetime://\(phone)") { NSWorkspace.shared.open(url) }
                                    #endif
                                    showingPhonePopover = false
                                }
                                Divider()
                                phoneOption(icon: "message.fill", color: .recipientGreen, label: "WhatsApp") {
                                    let cleaned = phone.components(separatedBy: CharacterSet.decimalDigits.inverted).joined()
                                    #if os(macOS)
                                    if let url = URL(string: "https://wa.me/\(cleaned)") { NSWorkspace.shared.open(url) }
                                    #endif
                                    showingPhonePopover = false
                                }
                                Divider()
                                phoneOption(icon: "doc.on.doc", color: .secondary, label: "Copy Number") {
                                    #if os(macOS)
                                    NSPasteboard.general.clearContents()
                                    NSPasteboard.general.setString(phone, forType: .string)
                                    #endif
                                    showingPhonePopover = false
                                }
                            }
                            .frame(width: 220)
                        }
                        Divider().padding(.leading, 16)
                        Button { showingMessagePopover = true } label: {
                            MacFormRow(label: "Message") {
                                Text(phone).font(.avenirBody).foregroundColor(Color(red: 0.0, green: 0.65, blue: 0.8))
                            }
                            .frame(maxWidth: .infinity).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .popover(isPresented: $showingMessagePopover, arrowEdge: .trailing) {
                            VStack(spacing: 0) {
                                Text(phone)
                                    .font(.avenirCaption).foregroundColor(.secondary)
                                    .padding(.top, 12).padding(.horizontal, 16)
                                Divider().padding(.top, 8)
                                phoneOption(icon: "message.fill", color: Color(red: 0.0, green: 0.65, blue: 0.8), label: "SMS") {
                                    #if os(macOS)
                                    if let url = URL(string: "sms:\(phone)") { NSWorkspace.shared.open(url) }
                                    #endif
                                    showingMessagePopover = false
                                }
                                Divider()
                                if phone.hasPrefix("+") {
                                    phoneOption(icon: "message.fill", color: Color(red: 0.07, green: 0.73, blue: 0.27), label: "WhatsApp") {
                                        let cleaned = phone.components(separatedBy: CharacterSet.decimalDigits.inverted).joined()
                                        #if os(macOS)
                                        if let url = URL(string: "https://wa.me/\(cleaned)") { NSWorkspace.shared.open(url) }
                                        #endif
                                        showingMessagePopover = false
                                    }
                                } else {
                                    HStack(spacing: 10) {
                                        Image(systemName: "message.fill").foregroundColor(.secondary).frame(width: 20)
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text("WhatsApp").font(.avenirBody).foregroundColor(.secondary)
                                            Text("Add country code (e.g. +61)").font(.avenirCaption).foregroundColor(.secondary.opacity(0.7))
                                        }
                                        Spacer()
                                    }
                                    .padding(.horizontal, 16).padding(.vertical, 10)
                                }
                            }
                            .frame(width: 220)
                        }
                    }
                }

                if !linkValues.isEmpty {
                    MacFormSection(title: "Links") {
                        ForEach(linkValues, id: \.self) { link in
                            MacRecipientLinkRow(link: link)
                            if link != linkValues.last {
                                Divider().padding(.leading, 16)
                            }
                        }
                    }
                }

                MacFormSection(title: "Submissions") {
                    let subs = (recipient.submissions ?? []).filter { $0.isArchived != true }
                    if subs.isEmpty {
                        Text("No submissions yet")
                            .font(.avenirBody).foregroundColor(.secondary).padding(16)
                    } else {
                        ForEach(subs.sorted { ($0.submittedDate ?? .distantPast) > ($1.submittedDate ?? .distantPast) }) { sub in
                            VStack(spacing: 0) {
                                Button { selectedSubmission = sub } label: {
                                HStack {
                                    Text(sub.script?.title ?? "Untitled")
                                        .font(.avenirBody).foregroundColor(.primary)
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
            MacEditRecipientView(recipient: recipient, canDelete: subscriptionManager.currentTier >= .allPlatforms)
                .environmentObject(notificationManager)
        }
        .sheet(item: $recipientForSubmission) { r in
            MacAddSubmissionView(preselectedRecipient: r)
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

    private func phoneOption(icon: String, color: Color, label: String, action: @escaping () -> Void) -> some View {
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

}

private struct MacRecipientLinkRow: View {
    let link: String

    private var url: URL? {
        let trimmed = link.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        if let url = URL(string: trimmed), url.scheme != nil {
            return url
        }
        return URL(string: "https://\(trimmed)")
    }

    private var displayText: String {
        link.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "https://", with: "")
            .replacingOccurrences(of: "http://", with: "")
    }

    var body: some View {
        Button {
            if let url {
                NSWorkspace.shared.open(url)
            }
        } label: {
            MacFormRow(label: "Link") {
                HStack(spacing: 6) {
                    Text(displayText)
                        .font(.avenirBody)
                        .foregroundColor(url == nil ? .secondary : .scriptBlue)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    if url != nil {
                        Image(systemName: "arrow.up.forward")
                            .font(.avenirCaption)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(url == nil)
    }
}
