// Tactra/Views/Recipients/EditRecipientView.swift — 25 Apr 2026 a23
import SwiftUI
import SwiftData
import PhotosUI
import UIKit
import MessageUI

struct EditRecipientView: View {
    let recipient: Recipient
    let canDelete: Bool
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var name: String = ""
    @State private var company: String = ""
    @State private var emails: [String] = []
    @State private var phones: [String] = []
    @State private var links: [String] = []
    @State private var type: String = "producer"

    @State private var showingTypePicker = false
    @State private var showingDelete = false
    @State private var showingAddSubmission = false
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var photoData: Data?
    @State private var showingPhotoLibrary = false
    @State private var showingCameraPicker = false
    @State private var activePhone: IdentifiableString?
    @State private var activePhoneForMessage: IdentifiableString?
    @State private var activeEmail: IdentifiableString?
    @State private var showingPhonePicker = false
    @State private var showingEmailPicker = false
    @FocusState private var focusedField: Field?
    enum Field { case name, company }

    init(recipient: Recipient, canDelete: Bool = true) {
        self.recipient = recipient
        self.canDelete = canDelete
    }

    let types = ["producer", "director", "manager", "agent", "studio", "investor", "contest", "fellowship"]

    private var emailList: [String] {
        emails.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
    }

    private var phoneList: [String] {
        phones.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section(header: Text("Photo").font(.avenirCaption)) {
                    HStack(spacing: 14) {
                        RecipientAvatarView(photoData: photoData, name: name, size: 68)
                        VStack(alignment: .leading, spacing: 10) {
                            Button {
                                showingPhotoLibrary = true
                            } label: {
                                Label(photoData == nil ? "Add Photo" : "Replace Photo", systemImage: "photo")
                                    .font(.avenirBody)
                                    .foregroundColor(.scriptBlue)
                            }
                            .buttonStyle(.plain)
                            if UIImagePickerController.isSourceTypeAvailable(.camera) {
                                Button {
                                    showingCameraPicker = true
                                } label: {
                                    Label(photoData == nil ? "Take Photo" : "Retake Photo", systemImage: "camera")
                                        .font(.avenirBody)
                                        .foregroundColor(.recipientGreen)
                                }
                            }
                            if photoData != nil {
                                Button(role: .destructive) {
                                    photoData = nil
                                    selectedPhotoItem = nil
                                } label: {
                                    Label("Remove Photo", systemImage: "trash")
                                        .font(.avenirBody)
                                }
                            }
                        }
                        Spacer()
                    }
                    .padding(.vertical, 4)
                }

                if !emailList.isEmpty || !phoneList.isEmpty {
                    Section {
                        HStack(spacing: 14) {
                            if !phoneList.isEmpty {
                                Button {
                                    if phoneList.count > 1 {
                                        showingPhonePicker = true
                                    } else {
                                        activePhone = IdentifiableString(phoneList.first ?? "")
                                    }
                                } label: {
                                    EditRecipientActionIcon(icon: "phone.fill", color: .recipientGreen)
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel("Call")
                            }

                            if !emailList.isEmpty {
                                Button {
                                    if emailList.count > 1 {
                                        showingEmailPicker = true
                                    } else {
                                        activeEmail = IdentifiableString(emailList.first ?? "")
                                    }
                                } label: {
                                    EditRecipientActionIcon(icon: "envelope.fill", color: .scriptBlue)
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel("Email")
                            }

                            if !phoneList.isEmpty {
                                Button {
                                    if phoneList.count > 1 {
                                        showingPhonePicker = true
                                    } else {
                                        activePhoneForMessage = IdentifiableString(phoneList.first ?? "")
                                    }
                                } label: {
                                    EditRecipientActionIcon(icon: "message.fill", color: Color(red: 0.0, green: 0.65, blue: 0.8))
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel("Message")
                            }

                            Spacer()
                        }
                        .padding(.vertical, 4)
                    }
                }

                TextField("Name", text: $name)
                    .font(.avenirBody)
                    .focused($focusedField, equals: .name)
                TextField("Company", text: $company)
                    .font(.avenirBody)
                    .focused($focusedField, equals: .company)
                Section(header: Text("Email").font(.avenirCaption)) {
                    ForEach(emails.indices, id: \.self) { index in
                        HStack {
                            TextField("email@example.com", text: $emails[index])
                                .font(.avenirBody)
                                .textInputAutocapitalization(.never)
                                .keyboardType(.emailAddress)
                            if index == emails.count - 1 {
                                Button { emails.append("") } label: {
                                    Image(systemName: "plus.circle.fill").foregroundColor(.scriptBlue)
                                }
                                .buttonStyle(.plain)
                            }
                            Button { emails.remove(at: index) } label: {
                                Image(systemName: "minus.circle.fill").foregroundColor(.red.opacity(0.7))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    if emails.isEmpty {
                        Button { emails.append("") } label: {
                            Label("Add Email", systemImage: "plus.circle")
                                .font(.avenirBody)
                                .foregroundColor(.scriptBlue)
                        }
                        .buttonStyle(.plain)
                    }
                }

                Section(header: Text("Phone").font(.avenirCaption)) {
                    ForEach(phones.indices, id: \.self) { index in
                        HStack {
                            TextField("+61 400 000 000", text: $phones[index])
                                .font(.avenirBody)
                                .keyboardType(.default)
                            if index == phones.count - 1 {
                                Button { phones.append("") } label: {
                                    Image(systemName: "plus.circle.fill").foregroundColor(.recipientGreen)
                                }
                                .buttonStyle(.plain)
                            }
                            Button { phones.remove(at: index) } label: {
                                Image(systemName: "minus.circle.fill").foregroundColor(.red.opacity(0.7))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    if phones.isEmpty {
                        Button { phones.append("") } label: {
                            Label("Add Phone", systemImage: "plus.circle")
                                .font(.avenirBody)
                                .foregroundColor(.recipientGreen)
                        }
                        .buttonStyle(.plain)
                    }
                }

                Section(header: Text("Links").font(.avenirCaption)) {
                    ForEach(links.indices, id: \.self) { index in
                        HStack {
                            TextField("https://", text: $links[index])
                                .font(.avenirBody)
                                .textInputAutocapitalization(.never)
                                .keyboardType(.URL)
                            if let url = linkURL(from: links[index]) {
                                Button {
                                    UIApplication.shared.open(url)
                                } label: {
                                    Image(systemName: "arrow.up.forward.square")
                                        .foregroundColor(.dashboardGold)
                                }
                                .buttonStyle(.plain)
                            }
                            if index == links.count - 1 {
                                Button { links.append("") } label: {
                                    Image(systemName: "plus.circle.fill").foregroundColor(.dashboardGold)
                                }
                                .buttonStyle(.plain)
                            }
                            Button { links.remove(at: index) } label: {
                                Image(systemName: "minus.circle.fill").foregroundColor(.red.opacity(0.7))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    if links.isEmpty {
                        Button { links.append("") } label: {
                            Label("Add Link", systemImage: "plus.circle")
                                .font(.avenirBody)
                                .foregroundColor(.dashboardGold)
                        }
                        .buttonStyle(.plain)
                    }
                }

                HStack {
                    Text("Type")
                        .font(.avenirBody)
                    Spacer()
                    Text(type.capitalized)
                        .font(.avenirBody)
                        .foregroundColor(.secondary)
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .contentShape(Rectangle())
                .onTapGesture { showingTypePicker = true }

                Section {
                    Button("Add Submission") { showingAddSubmission = true }
                        .font(.avenirBody.bold())
                        .buttonStyle(.borderedProminent)
                        .buttonBorderShape(.capsule)
                        .tint(.recipientGreen)
                        .controlSize(.large)
                        .frame(maxWidth: .infinity)
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }

                if canDelete {
                    Section {
                        Button("Delete Recipient") { showingDelete = true }
                            .font(.avenirBody.bold())
                            .buttonStyle(.borderedProminent)
                            .buttonBorderShape(.capsule)
                            .tint(.red)
                            .controlSize(.large)
                            .frame(maxWidth: .infinity)
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                    }
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Edit Recipient")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                        .font(.avenirBody)
                        .buttonStyle(.borderedProminent)
                        .buttonBorderShape(.capsule)
                        .tint(.scriptBlue)
                        .controlSize(.regular)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") {
                        recipient.name = name.isEmpty ? nil : name
                        recipient.company = company.isEmpty ? nil : company
                        let cleanEmails = emails.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
                        let cleanPhones = phones.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
                        let cleanLinks = links.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
                        recipient.email = cleanEmails.isEmpty ? nil : cleanEmails.joined(separator: "|")
                        recipient.phone = cleanPhones.isEmpty ? nil : cleanPhones.joined(separator: "|")
                        recipient.links = cleanLinks.isEmpty ? nil : cleanLinks.joined(separator: "|")
                        recipient.photoData = photoData
                        recipient.type = type
                        try? modelContext.save()
                        dismiss()
                    }
                    .font(.avenirBody.bold())
                    .buttonStyle(.borderedProminent)
                    .buttonBorderShape(.capsule)
                    .tint(.recipientGreen)
                    .controlSize(.regular)
                }
            }
        }
        .onAppear {
            name = recipient.name ?? ""
            company = recipient.company ?? ""
            emails = (recipient.email ?? "").split(separator: "|").map(String.init).filter { !$0.isEmpty }
            phones = (recipient.phone ?? "").split(separator: "|").map(String.init).filter { !$0.isEmpty }
            links = (recipient.links ?? "").split(separator: "|").map(String.init).filter { !$0.isEmpty }
            photoData = recipient.photoData
            type = recipient.type ?? "producer"
        }
        .photosPicker(isPresented: $showingPhotoLibrary, selection: $selectedPhotoItem, matching: .images)
        .onChange(of: selectedPhotoItem) { _, newItem in
            guard let newItem else { return }
            Task {
                if let data = try? await newItem.loadTransferable(type: Data.self) {
                    photoData = compressedPhotoData(from: data)
                }
            }
        }
        .sheet(isPresented: $showingAddSubmission) {
            AddSubmissionView(preselectedRecipient: recipient)
        }
        .sheet(item: $activePhone) { phone in
            PhoneOptionsSheet(
                phone: phone.value,
                recipientName: recipient.name ?? name,
                recipientID: recipient.persistentModelID.hashValue.description
            )
            .presentationDetents([.medium])
            .presentationDragIndicator(.visible)
        }
        .sheet(item: $activePhoneForMessage) { phone in
            MessageOptionsSheet(
                phone: phone.value,
                recipientName: recipient.name ?? name
            )
            .presentationDetents([.height(240)])
            .presentationDragIndicator(.visible)
        }
        .sheet(item: $activeEmail) { email in
            if MFMailComposeViewController.canSendMail() {
                MailView(recipient: recipient, overrideEmail: email.value)
            }
        }
        .sheet(isPresented: $showingPhonePicker) {
            PhonePickerSheet(
                phones: phoneList,
                onCallSelected: { number in
                    showingPhonePicker = false
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                        activePhone = IdentifiableString(number)
                    }
                },
                onMessageSelected: { number in
                    showingPhonePicker = false
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                        activePhoneForMessage = IdentifiableString(number)
                    }
                }
            )
            .presentationDetents([.medium])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showingEmailPicker) {
            EmailPickerSheet(emails: emailList) { email in
                showingEmailPicker = false
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    activeEmail = IdentifiableString(email)
                }
            }
            .presentationDetents([.medium])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showingCameraPicker) {
            CameraImagePickerRepresentable(sourceType: .camera) { image in
                photoData = compressedPhotoData(from: image)
                showingCameraPicker = false
            } onCancel: {
                showingCameraPicker = false
            }
            .ignoresSafeArea()
        }
        .fullScreenCover(isPresented: $showingTypePicker) {
            RecipientTypePickerSheet(
                selectedType: $type,
                types: types
            )
        }
        .sheet(isPresented: $showingDelete) {
            DeleteConfirmSheet(
                title: "Delete Recipient",
                message: "Delete \(recipient.name ?? "this recipient") and all their submissions?",
                detail: "This cannot be undone.",
                icon: "person.fill",
                onDelete: {
                    modelContext.delete(recipient)
                    try? modelContext.save()
                    dismiss()
                }
            )
            .presentationDetents([.height(320)])
            .presentationDragIndicator(.visible)
        }
    }

    private func compressedPhotoData(from data: Data) -> Data {
        guard let image = UIImage(data: data) else { return data }
        return compressedPhotoData(from: image) ?? data
    }

    private func compressedPhotoData(from image: UIImage) -> Data? {
        let maxSide: CGFloat = 512
        let longestSide = max(image.size.width, image.size.height)
        let resizeScale = longestSide > maxSide ? maxSide / longestSide : 1
        let targetSize = CGSize(width: image.size.width * resizeScale, height: image.size.height * resizeScale)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: targetSize, format: format)
        let resizedImage = renderer.image { _ in
            UIColor.systemBackground.setFill()
            UIBezierPath(rect: CGRect(origin: .zero, size: targetSize)).fill()
            image.draw(in: CGRect(origin: .zero, size: targetSize))
        }
        return resizedImage.jpegData(compressionQuality: 0.72)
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

private struct EditRecipientActionIcon: View {
    let icon: String
    let color: Color

    var body: some View {
        Image(systemName: icon)
            .font(.system(size: 15, weight: .semibold))
            .foregroundColor(.white)
            .frame(width: 34, height: 34)
            .background(Circle().fill(color))
            .accessibilityHidden(true)
    }
}
