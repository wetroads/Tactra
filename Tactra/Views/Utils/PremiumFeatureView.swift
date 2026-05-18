// Tactra/Views/Utils/PremiumFeatureView.swift — 06 Mar 2026 09:00
import SwiftUI
import SwiftData
import ContactsUI

struct PremiumFeatureView: View {
    @Environment(\.modelContext) private var modelContext
    @StateObject private var contactImporter = ContactImporter()
    @State private var showingInfo = false
    @State private var showingContactPicker = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        // NOTE: Do NOT wrap this in a second NavigationStack — it is always presented
        // inside NavigationStack { PremiumFeatureView() } from the call site.
        List {
            Section {
                VStack(alignment: .leading, spacing: 12) {
                    Image(systemName: "person.crop.rectangle.stack")
                        .font(.system(size: 40))
                        .foregroundColor(.recipientGreen)
                        .frame(maxWidth: .infinity, alignment: .center)

                    Text("Import Contacts")
                        .font(.avenirTitle2)
                        .bold()
                        .frame(maxWidth: .infinity, alignment: .center)

                    Text("Quickly add recipients from your device contacts. Names, emails, and phone numbers will be automatically filled.")
                        .font(.avenirSubheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.vertical)
            }

            Section {
                Button {
                    // Use the fixed requestPickerPresentation() which handles
                    // first-use correctly without a separate requestAccess call.
                    contactImporter.requestPickerPresentation()
                    // Mirror the flag so ContactPickerBackground reacts
                    if contactImporter.isShowingPicker {
                        showingContactPicker = true
                    }
                } label: {
                    HStack {
                        Image(systemName: "square.and.arrow.down")
                        Text("Import from Contacts")
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(.recipientGreen)
                .controlSize(.large)

                Button {
                    showingInfo = true
                } label: {
                    HStack {
                        Image(systemName: "info.circle")
                        Text("About Contact Import")
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)

                Button(role: .cancel) {
                    dismiss()
                } label: {
                    HStack {
                        Image(systemName: "xmark.circle")
                        Text("Cancel")
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }

            if let status = contactImporter.importStatus {
                Section {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                        Text(status)
                            .font(.avenirCallout)
                    }
                }
            }
        }
        .navigationTitle("Import Contacts")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Done") { dismiss() }
                    .font(.avenirBody)
            }
        }
        // onChange keeps showingContactPicker in sync with the importer's published flag
        .onChange(of: contactImporter.isShowingPicker) { _, newValue in
            showingContactPicker = newValue
        }
        .alert("Error", isPresented: $contactImporter.showError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(contactImporter.errorMessage)
        }
        // Alert shown when contacts permission is permanently denied
        .alert("Contacts Access Required", isPresented: $contactImporter.showSettingsAlert) {
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("Please enable Contacts access in Settings → Privacy → Contacts to import recipients.")
        }
        .alert("About Contact Import", isPresented: $showingInfo) {
            Button("Got it", role: .cancel) { }
        } message: {
            Text("Contacts are imported as recipients. Only contacts with names will be imported.")
        }
        .background(
            ContactPickerBackground(
                isPresented: $showingContactPicker,
                onSelectContacts: { contacts in
                    contactImporter.importContacts(contacts, context: modelContext)
                }
            )
        )
    }
}

/// Presents CNContactPickerViewController directly from the current UIViewController.
/// This avoids wrapping it in a SwiftUI sheet (which caused the first-use dismissal race condition).
/// CNContactPickerViewController handles its own permission UI and never requires
/// a prior CNContactStore.requestAccess call.
struct ContactPickerBackground: UIViewControllerRepresentable {
    @Binding var isPresented: Bool
    var onSelectContacts: ([CNContact]) -> Void

    func makeUIViewController(context: Context) -> UIViewController {
        UIViewController()
    }

    func updateUIViewController(_ uiViewController: UIViewController, context: Context) {
        if isPresented && uiViewController.presentedViewController == nil {
            let picker = CNContactPickerViewController()
            picker.delegate = context.coordinator
            picker.predicateForEnablingContact = NSPredicate(format: "emailAddresses.@count > 0 OR phoneNumbers.@count > 0")
            uiViewController.present(picker, animated: true)
        } else if !isPresented && uiViewController.presentedViewController != nil {
            uiViewController.dismiss(animated: true)
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, CNContactPickerDelegate {
        var parent: ContactPickerBackground

        init(_ parent: ContactPickerBackground) {
            self.parent = parent
        }

        func contactPickerDidCancel(_ picker: CNContactPickerViewController) {
            DispatchQueue.main.async {
                self.parent.isPresented = false
            }
        }

        func contactPicker(_ picker: CNContactPickerViewController, didSelect contacts: [CNContact]) {
            parent.onSelectContacts(contacts)
            DispatchQueue.main.async {
                self.parent.isPresented = false
            }
        }
    }
}
