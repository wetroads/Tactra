// Tactra/Views/Recipients/AddRecipientView.swift — 25 Apr 2026 a15
import SwiftUI
import SwiftData
import PhotosUI
import UIKit
import Vision
import VisionKit

struct AddRecipientView: View {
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
    @FocusState private var focusedField: Field?
    enum Field { case name, company }

    @State private var showingTypePicker = false
    @State private var showingDuplicateAlert = false
    @State private var duplicateRecipient: Recipient? = nil
    @StateObject private var contactImporter = ContactImporter()
    @State private var showingContactImportResult = false
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var photoData: Data?
    @State private var showingPhotoLibrary = false
    @State private var showingCameraPicker = false
    @State private var showingBusinessCardScanner = false
    @State private var showingScanError = false
    @State private var scanErrorMessage = ""

    let types = ["producer", "director", "manager", "agent", "studio", "investor", "contest", "fellowship"]

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                Form {
                    // Import from Contacts pill
                    Section {
                        Button {
                            contactImporter.requestPickerPresentation()
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "person.crop.circle.badge.plus")
                                    .font(.system(size: 16))
                                Text("Import from Contacts")
                                    .font(.avenirBody)
                            }
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(RoundedRectangle(cornerRadius: 12).fill(Color.scriptBlue))
                        }
                        .buttonStyle(.plain)
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))

                        Button {
                            showingBusinessCardScanner = true
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "viewfinder.rectangular")
                                    .font(.system(size: 16))
                                Text("Scan Business Card")
                                    .font(.avenirBody)
                            }
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(RoundedRectangle(cornerRadius: 12).fill(Color.recipientGreen))
                        }
                        .buttonStyle(.plain)
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                    }

                    Section(header: Text("Photo").font(.avenirCaption)) {
                        HStack(spacing: 14) {
                            RecipientAvatarView(photoData: photoData, name: name, size: 68)
                            VStack(alignment: .leading, spacing: 10) {
                                let photoLabel = photoData == nil ? "Add Photo" : "Replace Photo"
                                Button {
                                    showingPhotoLibrary = true
                                } label: {
                                    Label(photoLabel, systemImage: "photo")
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

                    TextField("Name", text: $name)
                        .font(.avenirBody)
                        .focused($focusedField, equals: .name)
                        .id("name")
                    
                    TextField("Company", text: $company)
                        .font(.avenirBody)
                        .focused($focusedField, equals: .company)
                        .id("company")
                    
                    // Email entries
                    Section(header: Text("Email").font(.avenirCaption)) {
                        ForEach($emails, id: \.self) { $addr in
                            HStack {
                                TextField("email@example.com", text: $addr)
                                    .font(.avenirBody)
                                    .textInputAutocapitalization(.never)
                                    .keyboardType(.emailAddress)
                                if addr == emails.last {
                                    Button { emails.append("") } label: {
                                        Image(systemName: "plus.circle.fill").foregroundColor(.scriptBlue)
                                    }
                                    .buttonStyle(.plain)
                                }
                                Button { emails.removeAll { $0 == addr } } label: {
                                    Image(systemName: "minus.circle.fill").foregroundColor(.red.opacity(0.7))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        if emails.isEmpty {
                            TextField("email@example.com", text: $newEmail)
                                .font(.avenirBody)
                                .textInputAutocapitalization(.never)
                                .keyboardType(.emailAddress)
                                .onSubmit {
                                    let t = newEmail.trimmingCharacters(in: .whitespacesAndNewlines)
                                    if !t.isEmpty { emails.append(t); newEmail = "" }
                                }
                        }
                    }

                    // Phone entries
                    Section(header: Text("Phone").font(.avenirCaption)) {
                        ForEach($phones, id: \.self) { $num in
                            HStack {
                                TextField("+61 400 000 000", text: $num)
                                    .font(.avenirBody)
                                    .keyboardType(.default)
                                if num == phones.last {
                                    Button { phones.append("") } label: {
                                        Image(systemName: "plus.circle.fill").foregroundColor(.recipientGreen)
                                    }
                                    .buttonStyle(.plain)
                                }
                                Button { phones.removeAll { $0 == num } } label: {
                                    Image(systemName: "minus.circle.fill").foregroundColor(.red.opacity(0.7))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        if phones.isEmpty {
                            TextField("+61 400 000 000", text: $newPhone)
                                .font(.avenirBody)
                                .keyboardType(.default)
                                .onSubmit {
                                    let t = newPhone.trimmingCharacters(in: .whitespacesAndNewlines)
                                    if !t.isEmpty { phones.append(t); newPhone = "" }
                                }
                        }
                    }

                    // Links entries
                    Section(header: Text("Links").font(.avenirCaption)) {
                        ForEach(links.indices, id: \.self) { index in
                            HStack {
                                TextField("https://", text: $links[index])
                                    .font(.avenirBody)
                                    .textInputAutocapitalization(.never)
                                    .keyboardType(.URL)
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
                            TextField("https://", text: $newLink)
                                .font(.avenirBody)
                                .textInputAutocapitalization(.never)
                                .keyboardType(.URL)
                                .onSubmit {
                                    let t = newLink.trimmingCharacters(in: .whitespacesAndNewlines)
                                    if !t.isEmpty { links.append(t); newLink = "" }
                                }
                        }
                    }

                    // Full-screen type picker row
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
                    .id("typePicker")
                }
                .scrollDismissesKeyboard(.interactively)
                .toolbar {
                    ToolbarItemGroup(placement: .keyboard) {
                        Spacer()
                        Button("Done") { focusedField = nil }
                            .font(.avenirBody.bold())
                            .foregroundColor(.recipientGreen)
                    }
                }
            }
            .navigationTitle("New Recipient")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .onAppear { focusedField = .name }
            .photosPicker(isPresented: $showingPhotoLibrary, selection: $selectedPhotoItem, matching: .images)
            .onChange(of: selectedPhotoItem) { _, newItem in
                guard let newItem else { return }
                Task {
                    if let data = try? await newItem.loadTransferable(type: Data.self) {
                        photoData = compressedPhotoData(from: data)
                    }
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .font(.avenirBody)
                        .buttonStyle(.borderedProminent)
                        .buttonBorderShape(.capsule)
                        .tint(.scriptBlue)
                        .controlSize(.regular)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { checkAndSave() }
                        .disabled(name.isEmpty)
                        .font(.avenirBody.bold())
                        .buttonStyle(.borderedProminent)
                        .buttonBorderShape(.capsule)
                        .tint(.recipientGreen)
                        .controlSize(.regular)
                }
            }
            .sheet(isPresented: $showingTypePicker) {
                RecipientTypePickerSheet(selectedType: $type, types: types)
            }
            .sheet(isPresented: $contactImporter.isShowingPicker) {
                CNContactPickerRepresentable { contacts in
                    contactImporter.importContacts(contacts, context: modelContext)
                    contactImporter.isShowingPicker = false
                    if contactImporter.importStatus != nil {
                        showingContactImportResult = true
                    }
                }
                .ignoresSafeArea()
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
            .fullScreenCover(isPresented: $showingBusinessCardScanner) {
                BusinessCardScannerRepresentable { draft in
                    applyBusinessCardDraft(draft)
                    showingBusinessCardScanner = false
                } onCancel: {
                    showingBusinessCardScanner = false
                } onError: { message in
                    scanErrorMessage = message
                    showingScanError = true
                    showingBusinessCardScanner = false
                }
                .ignoresSafeArea()
            }
            .alert("Import Complete", isPresented: $showingContactImportResult) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(contactImporter.importStatus ?? "")
            }
            .alert("Scan Failed", isPresented: $showingScanError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(scanErrorMessage)
            }
            .alert("Contacts Access", isPresented: $contactImporter.showSettingsAlert) {
                Button("Open Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
                Button("Cancel", role: .cancel) { }
            } message: {
                Text(contactImporter.errorMessage)
            }
            .alert("Recipient Already Exists", isPresented: $showingDuplicateAlert) {
                Button("Cancel", role: .cancel) { }
                Button("Add Anyway") { saveRecipient() }
            } message: {
                if let dup = duplicateRecipient {
                    Text("\"\(dup.name ?? name)\" already exists as a \((dup.type ?? "").capitalized). Do you still want to add a duplicate?")
                } else {
                    Text("A recipient with this name already exists. Do you still want to add a duplicate?")
                }
            }
        }
    }

    private func checkAndSave() {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if let existing = existingRecipients.first(where: {
            ($0.name ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == trimmed
        }) {
            duplicateRecipient = existing
            showingDuplicateAlert = true
        } else {
            saveRecipient()
        }
    }

    private func saveRecipient() {
        let allEmails = (emails + [newEmail]).map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        let allPhones = (phones + [newPhone]).map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        let allLinks = (links + [newLink]).map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        let recipient = Recipient(name: name, type: type, company: company, email: allEmails.joined(separator: "|"), phone: allPhones.joined(separator: "|"), links: allLinks.joined(separator: "|"), photoData: photoData)
        modelContext.insert(recipient)
        dismiss()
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

    private func removeLink(_ value: String) {
        links.removeAll { $0 == value }
    }

    private func applyBusinessCardDraft(_ draft: BusinessCardDraft) {
        if !draft.name.isEmpty {
            name = draft.name
        }
        if !draft.company.isEmpty {
            company = draft.company
        }
        emails = mergedValues(existing: emails, incoming: draft.emails)
        phones = mergedValues(existing: phones, incoming: draft.phones)
        links = mergedValues(existing: links, incoming: draft.links)
    }

    private func mergedValues(existing: [String], incoming: [String]) -> [String] {
        var seen = Set<String>()
        return (existing + incoming).compactMap { raw in
            let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { return nil }
            let key = trimmed.lowercased()
            guard !seen.contains(key) else { return nil }
            seen.insert(key)
            return trimmed
        }
    }
}

// MARK: - CNContact Picker UIKit Bridge
import Contacts
import ContactsUI

struct CNContactPickerRepresentable: UIViewControllerRepresentable {
    let onSelect: ([CNContact]) -> Void

    func makeUIViewController(context: Context) -> CNContactPickerViewController {
        let picker = CNContactPickerViewController()
        picker.delegate = context.coordinator
        picker.predicateForEnablingContact = NSPredicate(value: true)
        return picker
    }

    func updateUIViewController(_ uiViewController: CNContactPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(onSelect: onSelect) }

    class Coordinator: NSObject, CNContactPickerDelegate {
        let onSelect: ([CNContact]) -> Void
        init(onSelect: @escaping ([CNContact]) -> Void) { self.onSelect = onSelect }
        func contactPickerDidCancel(_ picker: CNContactPickerViewController) {}
        func contactPicker(_ picker: CNContactPickerViewController, didSelect contacts: [CNContact]) {
            onSelect(contacts)
        }
        func contactPicker(_ picker: CNContactPickerViewController, didSelect contact: CNContact) {
            onSelect([contact])
        }
    }
}

struct CameraImagePickerRepresentable: UIViewControllerRepresentable {
    let sourceType: UIImagePickerController.SourceType
    let onImagePicked: (UIImage) -> Void
    let onCancel: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onImagePicked: onImagePicked, onCancel: onCancel)
    }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = sourceType
        picker.allowsEditing = false
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    final class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let onImagePicked: (UIImage) -> Void
        let onCancel: () -> Void

        init(onImagePicked: @escaping (UIImage) -> Void, onCancel: @escaping () -> Void) {
            self.onImagePicked = onImagePicked
            self.onCancel = onCancel
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            onCancel()
        }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            if let image = info[.originalImage] as? UIImage {
                onImagePicked(image)
            } else {
                onCancel()
            }
        }
    }
}

struct BusinessCardDraft {
    var name: String = ""
    var company: String = ""
    var emails: [String] = []
    var phones: [String] = []
    var links: [String] = []

    var isEmpty: Bool {
        name.isEmpty && company.isEmpty && emails.isEmpty && phones.isEmpty && links.isEmpty
    }
}

struct BusinessCardScannerRepresentable: UIViewControllerRepresentable {
    let onRecognized: (BusinessCardDraft) -> Void
    let onCancel: () -> Void
    let onError: (String) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onRecognized: onRecognized, onCancel: onCancel, onError: onError)
    }

    func makeUIViewController(context: Context) -> VNDocumentCameraViewController {
        let controller = VNDocumentCameraViewController()
        controller.delegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ uiViewController: VNDocumentCameraViewController, context: Context) {}

    final class Coordinator: NSObject, VNDocumentCameraViewControllerDelegate {
        let onRecognized: (BusinessCardDraft) -> Void
        let onCancel: () -> Void
        let onError: (String) -> Void

        init(
            onRecognized: @escaping (BusinessCardDraft) -> Void,
            onCancel: @escaping () -> Void,
            onError: @escaping (String) -> Void
        ) {
            self.onRecognized = onRecognized
            self.onCancel = onCancel
            self.onError = onError
        }

        func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) {
            onCancel()
        }

        func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFailWithError error: Error) {
            onError("The business card scan failed. \(error.localizedDescription)")
        }

        func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan) {
            let images = (0..<scan.pageCount).map { scan.imageOfPage(at: $0) }

            recognizeText(in: images) { draft, errorMessage in
                if let draft, !draft.isEmpty {
                    self.onRecognized(draft)
                } else {
                    self.onError(errorMessage ?? "We couldn't read enough information from that card. Please try again or add the recipient manually.")
                }
            }
        }

        private func recognizeText(in images: [UIImage], completion: @escaping (BusinessCardDraft?, String?) -> Void) {
            let group = DispatchGroup()
            var allLines: [String] = []
            var recognitionFailed = false

            for image in images {
                group.enter()
                recognizeText(in: image) { lines in
                    allLines.append(contentsOf: lines)
                    if lines.isEmpty {
                        recognitionFailed = true
                    }
                    group.leave()
                }
            }

            group.notify(queue: .main) {
                let draft = BusinessCardParser.makeDraft(from: allLines)
                if draft.isEmpty && recognitionFailed {
                    completion(nil, "We couldn't detect readable text on that card.")
                } else {
                    completion(draft, nil)
                }
            }
        }

        private func recognizeText(in image: UIImage, completion: @escaping ([String]) -> Void) {
            guard let cgImage = image.cgImage else {
                completion([])
                return
            }

            let request = VNRecognizeTextRequest { request, _ in
                let observations = request.results as? [VNRecognizedTextObservation] ?? []
                let lines = observations.compactMap { $0.topCandidates(1).first?.string.trimmingCharacters(in: .whitespacesAndNewlines) }
                DispatchQueue.main.async {
                    completion(lines.filter { !$0.isEmpty })
                }
            }
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true
            request.recognitionLanguages = ["en-AU", "en-US"]

            DispatchQueue.global(qos: .userInitiated).async {
                do {
                    try VNImageRequestHandler(cgImage: cgImage, options: [:]).perform([request])
                } catch {
                    DispatchQueue.main.async {
                        completion([])
                    }
                }
            }
        }
    }
}

enum BusinessCardParser {
    static func makeDraft(from rawLines: [String]) -> BusinessCardDraft {
        let lines = normalizedLines(from: rawLines)
        var draft = BusinessCardDraft()

        draft.emails = unique(matches(for: emailPattern, in: lines))
        draft.phones = unique(phoneMatches(in: lines))
        draft.links = unique(linkMatches(in: lines))
        draft.company = companyLine(in: lines, excluding: Set(draft.emails + draft.phones + draft.links)) ?? ""
        draft.name = guessedName(in: lines, excluding: Set(draft.emails + draft.phones + draft.links + [draft.company])) ?? ""

        return draft
    }

    private static let emailPattern = #"[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}"#
    private static let urlPattern = #"((https?:\/\/)?(www\.)?[A-Z0-9.-]+\.[A-Z]{2,}([\/A-Z0-9._~:\/?#\[\]@!$&'()*+,;=-]*)?)"#

    private static func normalizedLines(from rawLines: [String]) -> [String] {
        unique(rawLines.map {
            $0.replacingOccurrences(of: "•", with: " ")
                .replacingOccurrences(of: "|", with: " ")
                .trimmingCharacters(in: .whitespacesAndNewlines)
        }.filter { !$0.isEmpty })
    }

    private static func companyLine(in lines: [String], excluding excluded: Set<String>) -> String? {
        let keywords = ["productions", "production", "entertainment", "pictures", "studios", "studio", "media", "management", "agency", "agents", "films", "film", "company", "corp", "inc", "ltd", "llc"]
        return lines.first { line in
            let lower = line.lowercased()
            return !excluded.contains(line) && keywords.contains { lower.contains($0) }
        }
    }

    private static func guessedName(in lines: [String], excluding excluded: Set<String>) -> String? {
        let titles = Set(["mr", "mrs", "ms", "dr", "producer", "director", "manager", "agent", "founder", "ceo", "executive", "assistant"])

        return lines.first { line in
            guard !excluded.contains(line) else { return false }
            let words = line
                .replacingOccurrences(of: ",", with: " ")
                .split(separator: " ")
                .map { String($0).trimmingCharacters(in: .punctuationCharacters) }
                .filter { !$0.isEmpty }
            guard words.count >= 2 && words.count <= 4 else { return false }
            let lowerWords = words.map { $0.lowercased() }
            guard lowerWords.allSatisfy({ !titles.contains($0) }) else { return false }
            return words.allSatisfy { word in
                guard let first = word.first else { return false }
                return first.isUppercase
            }
        }
    }

    private static func matches(for pattern: String, in lines: [String]) -> [String] {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return [] }
        return lines.flatMap { line in
            let range = NSRange(line.startIndex..., in: line)
            return regex.matches(in: line, options: [], range: range).compactMap {
                Range($0.range, in: line).map { String(line[$0]) }
            }
        }
    }

    private static func phoneMatches(in lines: [String]) -> [String] {
        guard let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.phoneNumber.rawValue) else { return [] }
        return lines.flatMap { line in
            let range = NSRange(line.startIndex..., in: line)
            return detector.matches(in: line, options: [], range: range).compactMap { $0.phoneNumber }
        }
    }

    private static func linkMatches(in lines: [String]) -> [String] {
        guard let regex = try? NSRegularExpression(pattern: urlPattern, options: [.caseInsensitive]) else { return [] }
        return lines.flatMap { line in
            let range = NSRange(line.startIndex..., in: line)
            return regex.matches(in: line, options: [], range: range).compactMap { match -> String? in
                guard let matchRange = Range(match.range(at: 1), in: line) else { return nil }
                let raw = String(line[matchRange]).trimmingCharacters(in: .punctuationCharacters)
                guard !raw.contains("@") else { return nil }
                if raw.lowercased().hasPrefix("http://") || raw.lowercased().hasPrefix("https://") {
                    return raw
                }
                return "https://\(raw)"
            }
        }
    }

    private static func unique(_ values: [String]) -> [String] {
        var seen = Set<String>()
        return values.compactMap { value in
            let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { return nil }
            let key = trimmed.lowercased()
            guard !seen.contains(key) else { return nil }
            seen.insert(key)
            return trimmed
        }
    }
}
