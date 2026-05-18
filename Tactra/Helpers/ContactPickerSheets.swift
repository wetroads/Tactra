// Tactra/Views/Helpers/ContactPickerSheets.swift — 12 Apr 2026 a2
import SwiftUI

// MARK: - IdentifiableString
struct IdentifiableString: Identifiable {
    let id: String
    var value: String { id }
    init(_ value: String) { self.id = value }
}

// MARK: - Phone Picker Sheet

struct PhonePickerSheet: View {
    let phones: [String]
    let onCallSelected: (String) -> Void
    var onMessageSelected: ((String) -> Void)? = nil
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(phones, id: \.self) { num in
                    Section(header: Text(num).font(.avenirCaption)) {
                        Button {
                            onCallSelected(num)
                            dismiss()
                        } label: {
                            Label("Call", systemImage: "phone.fill")
                                .font(.avenirBody)
                                .foregroundColor(.recipientGreen)
                        }
                        if let onMessage = onMessageSelected {
                            Button {
                                onMessage(num)
                                dismiss()
                            } label: {
                                Label("Message", systemImage: "message.fill")
                                    .font(.avenirBody)
                                    .foregroundColor(Color(red: 0.0, green: 0.65, blue: 0.8))
                            }
                        }
                    }
                }
            }
            .navigationTitle("Choose Number")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .font(.avenirBody)
                        .buttonStyle(.borderedProminent)
                        .buttonBorderShape(.capsule)
                        .tint(.scriptBlue)
                }
            }
        }
    }
}

// MARK: - Email Picker Sheet

struct EmailPickerSheet: View {
    let emails: [String]
    let onSelected: (String) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(emails, id: \.self) { addr in
                    Button {
                        onSelected(addr)
                        dismiss()
                    } label: {
                        Label(addr, systemImage: "envelope.fill")
                            .font(.avenirBody)
                            .foregroundColor(.scriptBlue)
                    }
                }
            }
            .navigationTitle("Choose Email")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .font(.avenirBody)
                        .buttonStyle(.borderedProminent)
                        .buttonBorderShape(.capsule)
                        .tint(.scriptBlue)
                }
            }
        }
    }
}
