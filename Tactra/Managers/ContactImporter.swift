// Tactra/Managers/ContactImporter.swift — 12 Apr 2026 a2
import SwiftUI
import SwiftData
import Contacts
import Combine
#if os(iOS)
import UIKit
#endif

// ContactImporter handles Contacts permission in a way that is safe for first-use.
//
// Root cause of the recurring "Add Contacts on first use" bug:
// The previous implementation called CNContactStore.requestAccess THEN tried to show
// CNContactPickerViewController inside a callback, which created a race condition
// between the permission dialog dismissal and the sheet presentation — iOS would
// sometimes silently drop the sheet. The fix: always use CNContactPickerViewController
// (which handles permissions itself and never needs a prior requestAccess call) and
// check permission status purely to decide whether to show a pre-flight Settings alert.
class ContactImporter: ObservableObject {
    @Published var isShowingPicker = false
    @Published var importStatus: String?
    @Published var showError = false
    @Published var errorMessage = ""
    @Published var showSettingsAlert = false
    @Published var showDuplicateWarning = false
    @Published var duplicateWarningMessage = ""

    /// Call this before presenting the picker.
    /// If permission is .notDetermined, we go straight to the picker —
    /// CNContactPickerViewController will handle the system prompt internally.
    /// If permission is .denied/.restricted, we show a Settings alert instead.
    func requestPickerPresentation() {
        let status = CNContactStore.authorizationStatus(for: .contacts)
        switch status {
        case .notDetermined, .authorized, .limited:
            // Safe to show picker — it will request access if needed
            DispatchQueue.main.async { self.isShowingPicker = true }
        case .denied, .restricted:
            DispatchQueue.main.async {
                self.errorMessage = "Contacts access is denied. Please enable it in Settings → Privacy → Contacts."
                self.showSettingsAlert = true
            }
        @unknown default:
            DispatchQueue.main.async { self.isShowingPicker = true }
        }
    }

    func importContacts(_ contacts: [CNContact], context: ModelContext) {
        var importedCount = 0
        var skippedCount = 0
        var duplicateNames: [String] = []

        // Fetch existing recipient names for duplicate detection
        let fetchDescriptor = FetchDescriptor<Recipient>()
        let existing = (try? context.fetch(fetchDescriptor)) ?? []
        let existingNames = Set(existing.compactMap { $0.name?.trimmingCharacters(in: .whitespaces).lowercased() })

        for contact in contacts {
            let fullName = "\(contact.givenName) \(contact.familyName)".trimmingCharacters(in: .whitespaces)

            guard !fullName.isEmpty else {
                skippedCount += 1
                continue
            }

            if existingNames.contains(fullName.lowercased()) {
                duplicateNames.append(fullName)
                continue
            }

            let email = contact.emailAddresses.map { $0.value as String }.filter { !$0.isEmpty }.joined(separator: "|")
            let phone = contact.phoneNumbers.map { $0.value.stringValue }.filter { !$0.isEmpty }.joined(separator: "|")
            let company = contact.organizationName
            let photoData = compressedPhotoData(from: contact.thumbnailImageData ?? contact.imageData)

            let recipient = Recipient(
                name: fullName,
                type: "contact",
                company: company,
                email: email,
                phone: phone,
                photoData: photoData
            )

            context.insert(recipient)
            importedCount += 1
        }

        do {
            try context.save()
            importStatus = importedCount == 1
                ? "Imported 1 contact"
                : "Imported \(importedCount) contacts"
            if skippedCount > 0 {
                importStatus? += " (\(skippedCount) skipped)"
            }
            if !duplicateNames.isEmpty {
                let names = duplicateNames.joined(separator: ", ")
                duplicateWarningMessage = duplicateNames.count == 1
                    ? "\(names) already exists as a recipient and was not imported."
                    : "The following already exist as recipients and were not imported: \(names)."
                showDuplicateWarning = true
            }
        } catch {
            errorMessage = "Failed to save contacts: \(error.localizedDescription)"
            showError = true
        }
    }

    private func compressedPhotoData(from data: Data?) -> Data? {
        #if os(iOS)
        guard let data,
              let image = UIImage(data: data),
              let compressed = image.jpegData(compressionQuality: 0.72) else { return data }
        return compressed
        #else
        return data
        #endif
    }
}
