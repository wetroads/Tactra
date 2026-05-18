// TactraMac/Views/Recipients/MacEditRecipientView.swift — 25 Apr 2026 mac a10
import SwiftUI
import SwiftData
import PhotosUI
import AppKit

struct MacEditRecipientView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var notificationManager: NotificationManager

    @Bindable var recipient: Recipient

    @State private var name: String
    @State private var type: String
    @State private var company: String
    @State private var emails: [String]
    @State private var phones: [String]
    @State private var links: [String]
    @State private var showingTypePicker = false
    @State private var newEmail: String = ""
    @State private var newPhone: String = ""
    @State private var newLink: String = ""
    @State private var addingEmail = false
    @State private var addingPhone = false
    @State private var addingLink = false
    @State private var showingDeleteConfirm = false
    @State private var deleteEmailIndex: Int? = nil
    @State private var deletePhoneIndex: Int? = nil
    @State private var deleteLinkIndex: Int? = nil
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var photoData: Data?
    @State private var showingCallPopover = false
    @State private var showingMessagePopover = false
    @State private var showingEmailPicker = false
    @State private var showingEmailCompose = false
    @State private var selectedPhone = ""
    @State private var selectedEmailOverride: String? = nil
    var canDelete: Bool = true

    let types = ["producer", "director", "manager", "agent", "studio", "investor", "contest", "fellowship", "contact"]

    private var emailList: [String] {
        savedValues(existing: emails, pending: newEmail)
    }

    private var phoneList: [String] {
        savedValues(existing: phones, pending: newPhone)
    }

    init(recipient: Recipient, canDelete: Bool = true) {
        self.recipient = recipient
        self.canDelete = canDelete
        _name = State(initialValue: recipient.name ?? "")
        _type = State(initialValue: recipient.type ?? "producer")
        _company = State(initialValue: recipient.company ?? "")
        _emails = State(initialValue: Self.splitSavedValues(recipient.email))
        _phones = State(initialValue: Self.splitSavedValues(recipient.phone))
        _links = State(initialValue: Self.splitSavedValues(recipient.links))
        _photoData = State(initialValue: recipient.photoData)
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button("Cancel") { dismiss() }
                    .font(.avenirBody).foregroundColor(.white)
                    .padding(.horizontal, 16).padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Color.scriptBlue))
                    .buttonStyle(.plain)
                Spacer()
                Text("Edit Recipient")
                    .font(.avenirHeadline).foregroundColor(.primary)
                Spacer()
                Button("Save") { save() }
                    .disabled(name.isEmpty)
                    .font(.avenirBody)
                    .foregroundColor(name.isEmpty ? .secondary : .dashboardGold)
                    .padding(.horizontal, 16).padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 10)
                        .fill(name.isEmpty ? Color.secondary.opacity(0.1) : Color.dashboardGold.opacity(0.15)))
                    .buttonStyle(.plain)
            }
            .padding(.horizontal, 20).padding(.vertical, 14)
            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    MacFormSection(title: "Recipient Details") {
                        HStack(spacing: 14) {
                            RecipientAvatarView(photoData: photoData, name: name, size: 72)
                            VStack(alignment: .leading, spacing: 10) {
                                PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                                    Label(photoData == nil ? "Add Photo" : "Replace Photo", systemImage: "photo")
                                        .font(.avenirBody)
                                        .foregroundColor(.scriptBlue)
                                }
                                .buttonStyle(.plain)

                                if photoData != nil {
                                    Button(role: .destructive) {
                                        photoData = nil
                                        selectedPhotoItem = nil
                                    } label: {
                                        Label("Remove Photo", systemImage: "trash")
                                            .font(.avenirCaption)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            Spacer()
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)

                        if !emailList.isEmpty || !phoneList.isEmpty {
                            Divider().padding(.leading, 16)
                            HStack(spacing: 12) {
                                if !phoneList.isEmpty {
                                    Button {
                                        selectedPhone = phoneList.first ?? ""
                                        showingCallPopover = true
                                    } label: {
                                        MacEditRecipientActionIcon(icon: "phone.fill", color: .recipientGreen)
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel("Call")
                                    .popover(isPresented: $showingCallPopover, arrowEdge: .bottom) {
                                        CallPopoverContent(
                                            phoneField: phoneList.joined(separator: "|"),
                                            selectedPhone: $selectedPhone,
                                            onDismiss: { showingCallPopover = false }
                                        )
                                    }
                                }

                                if !emailList.isEmpty {
                                    Button {
                                        if emailList.count > 1 {
                                            showingEmailPicker = true
                                        } else {
                                            selectedEmailOverride = emailList.first
                                            showingEmailCompose = true
                                        }
                                    } label: {
                                        MacEditRecipientActionIcon(icon: "envelope.fill", color: .scriptBlue)
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel("Email")
                                    .popover(isPresented: $showingEmailPicker, arrowEdge: .bottom) {
                                        VStack(spacing: 0) {
                                            Text("Choose email address")
                                                .font(.avenirCaption)
                                                .foregroundColor(.secondary)
                                                .padding(.top, 12)
                                                .padding(.horizontal, 16)
                                            Divider().padding(.top, 8)
                                            ForEach(emailList, id: \.self) { email in
                                                Button {
                                                    selectedEmailOverride = email
                                                    showingEmailPicker = false
                                                    showingEmailCompose = true
                                                } label: {
                                                    HStack {
                                                        Image(systemName: "envelope.fill")
                                                            .foregroundColor(.scriptBlue)
                                                            .frame(width: 20)
                                                        Text(email)
                                                            .font(.avenirBody)
                                                            .foregroundColor(.primary)
                                                        Spacer()
                                                    }
                                                    .padding(.horizontal, 16)
                                                    .padding(.vertical, 10)
                                                    .contentShape(Rectangle())
                                                }
                                                .buttonStyle(.plain)
                                                if email != emailList.last { Divider() }
                                            }
                                        }
                                        .frame(width: 260)
                                        .padding(.bottom, 8)
                                    }
                                }

                                if !phoneList.isEmpty {
                                    Button {
                                        selectedPhone = phoneList.first ?? ""
                                        showingMessagePopover = true
                                    } label: {
                                        MacEditRecipientActionIcon(icon: "message.fill", color: Color(red: 0.0, green: 0.65, blue: 0.8))
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel("Message")
                                    .popover(isPresented: $showingMessagePopover, arrowEdge: .bottom) {
                                        MessagePopoverContent(
                                            phoneField: phoneList.joined(separator: "|"),
                                            selectedPhone: $selectedPhone,
                                            onDismiss: { showingMessagePopover = false }
                                        )
                                    }
                                }

                                Spacer()
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                        }

                        Divider().padding(.leading, 16)
                        MacFormRow(label: "Name") {
                            TextField("e.g. Lisa Yamamoto", text: $name)
                                .font(.avenirBody).multilineTextAlignment(.trailing)
                        }
                        Divider().padding(.leading, 16)
                        MacFormRow(label: "Company") {
                            TextField("e.g. Blumhouse Productions", text: $company)
                                .font(.avenirBody).multilineTextAlignment(.trailing)
                        }
                        Divider().padding(.leading, 16)
                        // Email entries
                        HStack {
                            Text("Email").font(.avenirBody).foregroundColor(.primary)
                            Spacer()
                        }
                        .padding(.horizontal, 16).padding(.vertical, 10)
                        .onAppear {
                            if emails.isEmpty { addingEmail = true }
                        }
                        ForEach(emails.indices, id: \.self) { i in
                            Divider().padding(.leading, 16)
                            HStack {
                                TextField("email@example.com", text: $emails[i])
                                    .font(.avenirBody)
                                Spacer()
                                if i == emails.count - 1 {
                                    Button { newEmail = ""; addingEmail = true } label: {
                                        Image(systemName: "plus.circle.fill")
                                            .foregroundColor(.scriptBlue).font(.system(size: 15))
                                    }
                                    .buttonStyle(.plain)
                                }
                                Button { deleteEmailIndex = i } label: {
                                    Image(systemName: "minus.circle.fill")
                                        .foregroundColor(.red.opacity(0.7)).font(.system(size: 15))
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.horizontal, 16).padding(.vertical, 8)
                        }
                        if addingEmail || emails.isEmpty {
                            Divider().padding(.leading, 16)
                            HStack {
                                TextField("email@example.com", text: $newEmail)
                                    .font(.avenirBody)
                                    .onSubmit {
                                        let t = newEmail.trimmingCharacters(in: .whitespacesAndNewlines)
                                        if !t.isEmpty { emails.append(t) }
                                        addingEmail = false; newEmail = ""
                                    }
                                Spacer()
                                Button {
                                    let t = newEmail.trimmingCharacters(in: .whitespacesAndNewlines)
                                    if !t.isEmpty { emails.append(t) }
                                    addingEmail = false; newEmail = ""
                                } label: { Text("Add").font(.avenirCaption).foregroundColor(.dashboardGold) }
                                .buttonStyle(.plain)
                                Button { addingEmail = false; newEmail = "" } label: {
                                    Image(systemName: "xmark.circle").foregroundColor(.secondary)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.horizontal, 16).padding(.vertical, 8)
                        }
                        Divider().padding(.leading, 16)
                        // Phone entries
                        HStack {
                            Text("Phone").font(.avenirBody).foregroundColor(.primary)
                            Spacer()
                        }
                        .padding(.horizontal, 16).padding(.vertical, 10)
                        ForEach(phones.indices, id: \.self) { i in
                            Divider().padding(.leading, 16)
                            HStack {
                                TextField("+61 400 000 000", text: $phones[i])
                                    .font(.avenirBody)
                                Spacer()
                                if i == phones.count - 1 {
                                    Button { newPhone = ""; addingPhone = true } label: {
                                        Image(systemName: "plus.circle.fill")
                                            .foregroundColor(.recipientGreen).font(.system(size: 15))
                                    }
                                    .buttonStyle(.plain)
                                }
                                Button { deletePhoneIndex = i } label: {
                                    Image(systemName: "minus.circle.fill")
                                        .foregroundColor(.red.opacity(0.7)).font(.system(size: 15))
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.horizontal, 16).padding(.vertical, 8)
                        }
                        if addingPhone || phones.isEmpty {
                            Divider().padding(.leading, 16)
                            HStack {
                                TextField("+61 400 000 000", text: $newPhone)
                                    .font(.avenirBody)
                                    .onSubmit {
                                        let t = newPhone.trimmingCharacters(in: .whitespacesAndNewlines)
                                        if !t.isEmpty { phones.append(t) }
                                        addingPhone = false; newPhone = ""
                                    }
                                Spacer()
                                Button {
                                    let t = newPhone.trimmingCharacters(in: .whitespacesAndNewlines)
                                    if !t.isEmpty { phones.append(t) }
                                    addingPhone = false; newPhone = ""
                                } label: { Text("Add").font(.avenirCaption).foregroundColor(.dashboardGold) }
                                .buttonStyle(.plain)
                                Button { addingPhone = false; newPhone = "" } label: {
                                    Image(systemName: "xmark.circle").foregroundColor(.secondary)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.horizontal, 16).padding(.vertical, 8)
                        }
                        Divider().padding(.leading, 16)
                        // Links entries
                        HStack {
                            Text("Links").font(.avenirBody).foregroundColor(.primary)
                            Spacer()
                        }
                        .padding(.horizontal, 16).padding(.vertical, 10)
                        if links.isEmpty && !addingLink {
                            Divider().padding(.leading, 16)
                            Button {
                                newLink = ""
                                addingLink = true
                            } label: {
                                HStack {
                                    Text("No links saved")
                                        .font(.avenirBody)
                                        .foregroundColor(.secondary)
                                    Spacer()
                                    Image(systemName: "plus.circle.fill")
                                        .foregroundColor(.dashboardGold).font(.system(size: 15))
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .padding(.horizontal, 16).padding(.vertical, 8)
                        }
                        ForEach(links.indices, id: \.self) { i in
                            Divider().padding(.leading, 16)
                            HStack {
                                TextField("https://", text: $links[i])
                                    .font(.avenirBody)
                                Spacer()
                                if let url = linkURL(from: links[i]) {
                                    Button {
                                        NSWorkspace.shared.open(url)
                                    } label: {
                                        Image(systemName: "arrow.up.forward.square")
                                            .foregroundColor(.dashboardGold).font(.system(size: 15))
                                    }
                                    .buttonStyle(.plain)
                                }
                                if i == links.count - 1 {
                                    Button { newLink = ""; addingLink = true } label: {
                                        Image(systemName: "plus.circle.fill")
                                            .foregroundColor(.dashboardGold).font(.system(size: 15))
                                    }
                                    .buttonStyle(.plain)
                                }
                                Button { deleteLinkIndex = i } label: {
                                    Image(systemName: "minus.circle.fill")
                                        .foregroundColor(.red.opacity(0.7)).font(.system(size: 15))
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.horizontal, 16).padding(.vertical, 8)
                        }
                        if addingLink {
                            Divider().padding(.leading, 16)
                            HStack {
                                TextField("https://", text: $newLink)
                                    .font(.avenirBody)
                                    .onSubmit {
                                        let t = newLink.trimmingCharacters(in: .whitespacesAndNewlines)
                                        if !t.isEmpty { links.append(t) }
                                        addingLink = false; newLink = ""
                                    }
                                Spacer()
                                Button {
                                    let t = newLink.trimmingCharacters(in: .whitespacesAndNewlines)
                                    if !t.isEmpty { links.append(t) }
                                    addingLink = false; newLink = ""
                                } label: { Text("Add").font(.avenirCaption).foregroundColor(.dashboardGold) }
                                .buttonStyle(.plain)
                                Button { addingLink = false; newLink = "" } label: {
                                    Image(systemName: "xmark.circle").foregroundColor(.secondary)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.horizontal, 16).padding(.vertical, 8)
                        }
                        Divider().padding(.leading, 16)
                        Button { showingTypePicker.toggle() } label: {
                            MacFormRow(label: "Type") {
                                HStack(spacing: 4) {
                                    Text(type.capitalized).font(.avenirBody).foregroundColor(.secondary)
                                    Image(systemName: "chevron.right").font(.caption).foregroundColor(.secondary)
                                }
                            }
                            .frame(maxWidth: .infinity).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .popover(isPresented: $showingTypePicker, arrowEdge: .trailing) {
                            VStack(spacing: 0) {
                                ForEach(types, id: \.self) { t in
                                    Button {
                                        type = t
                                        showingTypePicker = false
                                    } label: {
                                        HStack {
                                            Text(t.capitalized).font(.avenirBody).foregroundColor(.primary)
                                            Spacer()
                                            if type == t {
                                                Image(systemName: "checkmark").foregroundColor(.dashboardGold)
                                            }
                                        }
                                        .frame(maxWidth: .infinity).contentShape(Rectangle())
                                        .padding(.horizontal, 16).padding(.vertical, 10)
                                    }
                                    .buttonStyle(.plain)
                                    if t != types.last { Divider() }
                                }
                            }
                            .frame(width: 200)
                        }
                    }

                    if canDelete {
                        Button {
                            showingDeleteConfirm = true
                        } label: {
                            HStack {
                                Image(systemName: "trash")
                                Text("Delete Recipient")
                            }
                            .font(.avenirBody)
                            .foregroundColor(.red)
                            .frame(maxWidth: .infinity)
                            .padding(12)
                            .background(RoundedRectangle(cornerRadius: 10).fill(Color.red.opacity(0.1))
                                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.red.opacity(0.3), lineWidth: 1)))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(24)
            }
        }
        .sheet(isPresented: $showingDeleteConfirm) {
            MacConfirmSheet(
                title: "Delete Recipient",
                message: "Delete \(name) and all their submissions?\n\nThis cannot be undone.",
                confirmLabel: "Delete",
                confirmColor: .red,
                icon: "trash"
            ) {
                for sub in recipient.submissions ?? [] {
                    notificationManager.removeNotification(for: sub)
                }
                modelContext.delete(recipient)
                try? modelContext.save()
                dismiss()
            }
        }
        .alert("Remove Email?", isPresented: Binding(
            get: { deleteEmailIndex != nil },
            set: { if !$0 { deleteEmailIndex = nil } }
        )) {
            Button("Remove", role: .destructive) {
                if let i = deleteEmailIndex { emails.remove(at: i) }
                deleteEmailIndex = nil
            }
            Button("Cancel", role: .cancel) { deleteEmailIndex = nil }
        } message: {
            if let i = deleteEmailIndex, i < emails.count {
                Text(emails[i])
            }
        }
        .alert("Remove Number?", isPresented: Binding(
            get: { deletePhoneIndex != nil },
            set: { if !$0 { deletePhoneIndex = nil } }
        )) {
            Button("Remove", role: .destructive) {
                if let i = deletePhoneIndex { phones.remove(at: i) }
                deletePhoneIndex = nil
            }
            Button("Cancel", role: .cancel) { deletePhoneIndex = nil }
        } message: {
            if let i = deletePhoneIndex, i < phones.count {
                Text(phones[i])
            }
        }
        .alert("Remove Link?", isPresented: Binding(
            get: { deleteLinkIndex != nil },
            set: { if !$0 { deleteLinkIndex = nil } }
        )) {
            Button("Remove", role: .destructive) {
                if let i = deleteLinkIndex { links.remove(at: i) }
                deleteLinkIndex = nil
            }
            Button("Cancel", role: .cancel) { deleteLinkIndex = nil }
        } message: {
            if let i = deleteLinkIndex, i < links.count {
                Text(links[i])
            }
        }
        .onChange(of: selectedPhotoItem) { _, newItem in
            guard let newItem else { return }
            Task {
                if let data = try? await newItem.loadTransferable(type: Data.self) {
                    photoData = compressedPhotoData(from: data)
                }
            }
        }
        .sheet(isPresented: $showingEmailCompose, onDismiss: { selectedEmailOverride = nil }) {
            MacRecipientEmailComposeView(recipient: recipient, overrideEmail: selectedEmailOverride)
                .frame(minWidth: 520, minHeight: 480)
        }
        .frame(minWidth: 400, minHeight: 420)
    }

    private func save() {
        recipient.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        recipient.type = type
        recipient.company = company.trimmingCharacters(in: .whitespacesAndNewlines)
        recipient.email = savedValues(existing: emails, pending: newEmail).joined(separator: "|")
        recipient.phone = savedValues(existing: phones, pending: newPhone).joined(separator: "|")
        recipient.links = savedValues(existing: links, pending: newLink).joined(separator: "|")
        recipient.photoData = photoData
        try? modelContext.save()
        dismiss()
    }

    private func savedValues(existing: [String], pending: String) -> [String] {
        var seen = Set<String>()
        return (existing + [pending]).compactMap { rawValue in
            let trimmed = rawValue.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { return nil }
            let key = trimmed.lowercased()
            guard !seen.contains(key) else { return nil }
            seen.insert(key)
            return trimmed
        }
    }

    private static func splitSavedValues(_ rawValue: String?) -> [String] {
        (rawValue ?? "")
            .components(separatedBy: CharacterSet(charactersIn: "|\n"))
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    private func compressedPhotoData(from data: Data) -> Data {
        guard let image = NSImage(data: data),
              let tiff = image.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiff),
              let compressed = bitmap.representation(using: .jpeg, properties: [.compressionFactor: 0.72]) else { return data }
        return compressed
    }

    private func linkURL(from rawValue: String) -> URL? {
        let trimmed = rawValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        if let url = URL(string: trimmed), url.scheme != nil {
            return url
        }
        return URL(string: "https://\(trimmed)")
    }

}

private struct MacEditRecipientActionIcon: View {
    let icon: String
    let color: Color

    var body: some View {
        Image(systemName: icon)
            .font(.system(size: 14, weight: .semibold))
            .foregroundColor(.white)
            .frame(width: 30, height: 30)
            .background(Circle().fill(color))
            .accessibilityHidden(true)
    }
}
