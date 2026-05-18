// TactraMac/Views/Recipients/MacAddRecipientView.swift — 25 Apr 2026 mac a11
#if os(macOS)
import SwiftUI
import SwiftData
import PhotosUI
import AppKit

struct MacAddRecipientView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var existingRecipients: [Recipient]

    @State private var name = ""
    @State private var type = "producer"
    @State private var company = ""
    @State private var emails: [String] = []
    @State private var phones: [String] = []
    @State private var links: [String] = []
    @State private var newEmail = ""
    @State private var newPhone = ""
    @State private var newLink = ""
    @State private var addingEmail = false
    @State private var addingPhone = false
    @State private var addingLink = false
    @State private var editingEmailIndex: Int? = nil
    @State private var editingEmailText: String = ""
    @State private var editingPhoneIndex: Int? = nil
    @State private var editingPhoneText: String = ""
    @State private var showingTypePicker = false
    @State private var showingDuplicateAlert = false
    @State private var duplicateRecipient: Recipient?
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var photoData: Data?
    @FocusState private var nameFocused: Bool

    var onCreated: ((Recipient) -> Void)? = nil

    let types = ["producer", "director", "manager", "agent", "studio", "investor", "contest", "fellowship"]

    var body: some View {
        VStack(spacing: 0) {
            // Custom header
            HStack {
                Button("Cancel") { dismiss() }
                    .font(.avenirBody).foregroundColor(.white)
                    .padding(.horizontal, 16).padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Color.scriptBlue))
                    .buttonStyle(.plain)
                Spacer()
                Text("New Recipient")
                    .font(.avenirHeadline).foregroundColor(.primary)
                Spacer()
                Button("Save") { checkAndSave() }
                    .disabled(name.isEmpty)
                    .font(.avenirBody).bold()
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
                    // iOS tip
                    HStack(spacing: 10) {
                        Image(systemName: "iphone").foregroundColor(.scriptBlue)
                        Text("Tip: Import from Contacts is available on iPhone & iPad for faster entry.")
                            .font(.avenirCaption).foregroundColor(.secondary)
                        Spacer()
                        Button("Open Contacts") {
                            NSWorkspace.shared.open(URL(string: "addressbook://")!)
                        }
                        .font(.avenirCaption).bold()
                        .foregroundColor(.white)
                        .padding(.horizontal, 10).padding(.vertical, 6)
                        .background(RoundedRectangle(cornerRadius: 8).fill(Color.scriptBlue))
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 24).padding(.top, 16)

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

                        Divider().padding(.leading, 16)
                        MacFormRow(label: "Name") {
                            TextField("e.g. Lisa Yamamoto", text: $name)
                                .font(.avenirBody).multilineTextAlignment(.trailing)
                                .focused($nameFocused)
                                .onSubmit { if !name.isEmpty { checkAndSave() } }
                        }
                        Divider().padding(.leading, 16)
                        MacFormRow(label: "Company") {
                            TextField("e.g. Blumhouse Productions", text: $company)
                                .font(.avenirBody).multilineTextAlignment(.trailing)
                                .onSubmit { if !name.isEmpty { checkAndSave() } }
                        }
                        Divider().padding(.leading, 16)
                        // Email entries
                        HStack {
                            Text("Email").font(.avenirBody).foregroundColor(.primary)
                            Spacer()
                        }
                        .padding(.horizontal, 16).padding(.vertical, 10)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            if emails.isEmpty { newEmail = ""; addingEmail = true }
                        }
                        ForEach(emails.indices, id: \.self) { i in
                            Divider().padding(.leading, 16)
                            if editingEmailIndex == i {
                                HStack {
                                    TextField("email@example.com", text: $editingEmailText)
                                        .font(.avenirBody)
                                        .onSubmit {
                                            let t = editingEmailText.trimmingCharacters(in: .whitespacesAndNewlines)
                                            if !t.isEmpty { emails[i] = t }
                                            editingEmailIndex = nil
                                        }
                                    Spacer()
                                    Button {
                                        let t = editingEmailText.trimmingCharacters(in: .whitespacesAndNewlines)
                                        if !t.isEmpty { emails[i] = t }
                                        editingEmailIndex = nil
                                    } label: { Text("Done").font(.avenirCaption).foregroundColor(.dashboardGold) }
                                    .buttonStyle(.plain)
                                }
                                .padding(.horizontal, 16).padding(.vertical, 8)
                            } else {
                                HStack {
                                    Text(emails[i]).font(.avenirBody).foregroundColor(.secondary)
                                    Spacer()
                                    if i == emails.count - 1 {
                                        Button { newEmail = ""; addingEmail = true } label: {
                                            Image(systemName: "plus.circle.fill")
                                                .foregroundColor(.scriptBlue).font(.system(size: 15))
                                        }
                                        .buttonStyle(.plain)
                                    }
                                    Button { emails.remove(at: i) } label: {
                                        Image(systemName: "minus.circle.fill")
                                            .foregroundColor(.red.opacity(0.7)).font(.system(size: 15))
                                    }
                                    .buttonStyle(.plain)
                                }
                                .padding(.horizontal, 16).padding(.vertical, 8)
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    editingEmailText = emails[i]
                                    editingEmailIndex = i
                                }
                            }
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
                        .contentShape(Rectangle())
                        .onTapGesture {
                            if phones.isEmpty { newPhone = ""; addingPhone = true }
                        }
                        ForEach(phones.indices, id: \.self) { i in
                            Divider().padding(.leading, 16)
                            if editingPhoneIndex == i {
                                HStack {
                                    TextField("+61 400 000 000", text: $editingPhoneText)
                                        .font(.avenirBody)
                                        .onSubmit {
                                            let t = editingPhoneText.trimmingCharacters(in: .whitespacesAndNewlines)
                                            if !t.isEmpty { phones[i] = t }
                                            editingPhoneIndex = nil
                                        }
                                    Spacer()
                                    Button {
                                        let t = editingPhoneText.trimmingCharacters(in: .whitespacesAndNewlines)
                                        if !t.isEmpty { phones[i] = t }
                                        editingPhoneIndex = nil
                                    } label: { Text("Done").font(.avenirCaption).foregroundColor(.dashboardGold) }
                                    .buttonStyle(.plain)
                                }
                                .padding(.horizontal, 16).padding(.vertical, 8)
                            } else {
                                HStack {
                                    Text(phones[i]).font(.avenirBody).foregroundColor(.secondary)
                                    Spacer()
                                    if i == phones.count - 1 {
                                        Button { newPhone = ""; addingPhone = true } label: {
                                            Image(systemName: "plus.circle.fill")
                                                .foregroundColor(.recipientGreen).font(.system(size: 15))
                                        }
                                        .buttonStyle(.plain)
                                    }
                                    Button { phones.remove(at: i) } label: {
                                        Image(systemName: "minus.circle.fill")
                                            .foregroundColor(.red.opacity(0.7)).font(.system(size: 15))
                                    }
                                    .buttonStyle(.plain)
                                }
                                .padding(.horizontal, 16).padding(.vertical, 8)
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    editingPhoneText = phones[i]
                                    editingPhoneIndex = i
                                }
                            }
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
                        .contentShape(Rectangle())
                        .onTapGesture {
                            if links.isEmpty { newLink = ""; addingLink = true }
                        }
                        ForEach(links.indices, id: \.self) { i in
                            Divider().padding(.leading, 16)
                            HStack {
                                Text(links[i]).font(.avenirBody).foregroundColor(.secondary)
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
                                Button { links.remove(at: i) } label: {
                                    Image(systemName: "minus.circle.fill")
                                        .foregroundColor(.red.opacity(0.7)).font(.system(size: 15))
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.horizontal, 16).padding(.vertical, 8)
                        }
                        if addingLink || links.isEmpty {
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
                }
                .padding(.horizontal, 24).padding(.bottom, 24)
            }
        }
        .onAppear { nameFocused = true }
        .sheet(isPresented: $showingDuplicateAlert) {
            MacConfirmSheet(
                title: "Recipient Already Exists",
                message: duplicateRecipient.map { "\"\($0.name ?? name)\" already exists as a \(($0.type ?? "").capitalized). Add anyway?" } ?? "A recipient with this name already exists. Add anyway?",
                confirmLabel: "Add Anyway",
                confirmColor: .scriptBlue,
                icon: "person.2"
            ) { saveRecipient() }
        }
        .onChange(of: selectedPhotoItem) { _, newItem in
            guard let newItem else { return }
            Task {
                if let data = try? await newItem.loadTransferable(type: Data.self) {
                    photoData = compressedPhotoData(from: data)
                }
            }
        }
        .frame(minWidth: 400, minHeight: 380)
    }

    private func checkAndSave() {
        let trimmed = name.components(separatedBy: .whitespaces).filter { !$0.isEmpty }.joined(separator: " ").lowercased()
        if let existing = existingRecipients.first(where: {
            ($0.name ?? "").components(separatedBy: .whitespaces).filter { !$0.isEmpty }.joined(separator: " ").lowercased() == trimmed
        }) {
            duplicateRecipient = existing
            showingDuplicateAlert = true
        } else {
            saveRecipient()
        }
    }

    private func saveRecipient() {
        let newRecipient = Recipient(
            name: name,
            type: type,
            company: company,
            email: savedValues(existing: emails, pending: newEmail).joined(separator: "|"),
            phone: savedValues(existing: phones, pending: newPhone).joined(separator: "|"),
            links: savedValues(existing: links, pending: newLink).joined(separator: "|"),
            photoData: photoData
        )
        modelContext.insert(newRecipient)
        try? modelContext.save()
        onCreated?(newRecipient)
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
#endif
