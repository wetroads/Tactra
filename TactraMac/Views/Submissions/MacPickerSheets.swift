// TactraMac/Views/Submissions/MacPickerSheets.swift — 25 Apr 2026 mac a5
import SwiftUI
import SwiftData

// MARK: - Project Picker Sheet

struct MacProjectPickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Script.createdAt, order: .reverse) private var scripts: [Script]
    @Binding var selectedScript: Script?
    var onAddNew: () -> Void

    @State private var search = ""

    private var filtered: [Script] {
        search.isEmpty ? scripts : scripts.filter { ($0.title ?? "").localizedCaseInsensitiveContains(search) }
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
                Text("Select Project").font(.avenirHeadline)
                Spacer()
                Button("Cancel") { dismiss() }.font(.avenirBody).opacity(0).disabled(true)
                    .padding(.horizontal, 16).padding(.vertical, 8)
            }
            .padding(.horizontal, 20).padding(.vertical, 14)
            Divider()

            TextField("Search", text: $search)
                .textFieldStyle(.roundedBorder)
                .padding(.horizontal, 16).padding(.vertical, 10)
                .onAppear { DispatchQueue.main.async { NSApp.keyWindow?.makeFirstResponder(nil) } }
            Divider()

            ScrollView {
                LazyVStack(spacing: 0) {
                    Button {
                        dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { onAddNew() }
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "plus.circle.fill").foregroundColor(.scriptBlue)
                            Text("Add New Project").font(.avenirBody).foregroundColor(.scriptBlue)
                            Spacer()
                        }
                        .padding(.horizontal, 20).padding(.vertical, 14)
                        .frame(maxWidth: .infinity).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    Divider()

                    ForEach(filtered) { script in
                        Button {
                            selectedScript = script
                            dismiss()
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(script.title ?? "Untitled").font(.avenirBody).foregroundColor(.primary)
                                    Text(script.format ?? "").font(.avenirCaption).foregroundColor(.secondary)
                                }
                                Spacer()
                                if selectedScript?.id == script.id {
                                    Image(systemName: "checkmark").foregroundColor(.dashboardGold)
                                }
                            }
                            .padding(.horizontal, 20).padding(.vertical, 12)
                            .frame(maxWidth: .infinity).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        Divider()
                    }
                }
            }
        }
        .frame(width: 320)
        .frame(minHeight: 500)
        .frame(maxHeight: .infinity)
        .onAppear {
            if scripts.isEmpty {
                dismiss()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { onAddNew() }
            }
        }
    }
}

// MARK: - Recipient Picker Sheet

struct MacRecipientPickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Recipient.name) private var recipients: [Recipient]
    @Binding var selectedRecipient: Recipient?
    var onAddNew: () -> Void

    @State private var search = ""

    private var filtered: [Recipient] {
        search.isEmpty ? recipients : recipients.filter { ($0.name ?? "").localizedCaseInsensitiveContains(search) }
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
                Text("Select Recipient").font(.avenirHeadline)
                Spacer()
                Button("Cancel") { dismiss() }.font(.avenirBody).opacity(0).disabled(true)
                    .padding(.horizontal, 16).padding(.vertical, 8)
            }
            .padding(.horizontal, 20).padding(.vertical, 14)
            Divider()

            TextField("Search", text: $search)
                .textFieldStyle(.roundedBorder)
                .padding(.horizontal, 16).padding(.vertical, 10)
                .onAppear { DispatchQueue.main.async { NSApp.keyWindow?.makeFirstResponder(nil) } }
            Divider()

            ScrollView {
                LazyVStack(spacing: 0) {
                    Button {
                        dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { onAddNew() }
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "person.badge.plus").foregroundColor(.recipientGreen)
                            Text("Add New Recipient").font(.avenirBody).foregroundColor(.recipientGreen)
                            Spacer()
                        }
                        .padding(.horizontal, 20).padding(.vertical, 14)
                        .frame(maxWidth: .infinity).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    Divider()

                    ForEach(filtered) { recipient in
                        Button {
                            selectedRecipient = recipient
                            dismiss()
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(recipient.name ?? "Unknown").font(.avenirBody).foregroundColor(.primary)
                                    if let company = recipient.company, !company.isEmpty {
                                        Text(company).font(.avenirCaption).foregroundColor(.secondary)
                                    } else {
                                        Text((recipient.type ?? "").capitalized).font(.avenirCaption).foregroundColor(.secondary)
                                    }
                                }
                                Spacer()
                                if selectedRecipient?.id == recipient.id {
                                    Image(systemName: "checkmark").foregroundColor(.dashboardGold)
                                }
                            }
                            .padding(.horizontal, 20).padding(.vertical, 12)
                            .frame(maxWidth: .infinity).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        Divider()
                    }
                }
            }
        }
        .frame(width: 320)
        .frame(minHeight: 500)
        .frame(maxHeight: .infinity)
        .onAppear {
            if recipients.isEmpty {
                dismiss()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { onAddNew() }
            }
        }
    }
}

// MARK: - Status Picker Sheet

struct MacStatusPickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var customStatusManager = CustomStatusManager.shared
    @Binding var selectedStatus: String
    var onAddNew: () -> Void

    @State private var search = ""
    @State private var showingAddField = false
    @State private var newStatusText = ""

    private var filtered: [String] {
        search.isEmpty ? customStatusManager.allStatuses :
            customStatusManager.allStatuses.filter { $0.localizedCaseInsensitiveContains(search) }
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
                Text("Select Status").font(.avenirHeadline)
                Spacer()
                Button("Cancel") { dismiss() }.font(.avenirBody).opacity(0).disabled(true)
                    .padding(.horizontal, 16).padding(.vertical, 8)
            }
            .padding(.horizontal, 20).padding(.vertical, 14)
            Divider()

            TextField("Search statuses...", text: $search)
                .textFieldStyle(.roundedBorder)
                .padding(.horizontal, 16).padding(.vertical, 10)
            Divider()

            ScrollView {
                LazyVStack(spacing: 0) {
                    // Add custom status inline
                    if showingAddField {
                        HStack(spacing: 8) {
                            TextField("New status name...", text: $newStatusText)
                                .textFieldStyle(.roundedBorder).font(.avenirBody)
                                .onSubmit { saveCustomStatus() }
                            Button { saveCustomStatus() } label: {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(.dashboardGold).font(.title3)
                            }
                            .buttonStyle(.plain)
                            .disabled(newStatusText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                            Button { newStatusText = ""; showingAddField = false } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(.secondary).font(.title3)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal, 20).padding(.vertical, 12)
                        Divider()
                    } else {
                        Button {
                            showingAddField = true
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "plus.circle.fill").foregroundColor(.dashboardGold)
                                Text("Add Custom Status").font(.avenirBody).foregroundColor(.dashboardGold)
                                Spacer()
                            }
                            .padding(.horizontal, 20).padding(.vertical, 14)
                            .frame(maxWidth: .infinity).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        Divider()
                    }

                    ForEach(filtered, id: \.self) { status in
                        Button {
                            selectedStatus = status
                            dismiss()
                        } label: {
                            HStack {
                                Text(status.capitalized).font(.avenirBody).foregroundColor(.primary)
                                Spacer()
                                if selectedStatus == status {
                                    Image(systemName: "checkmark").foregroundColor(.dashboardGold)
                                }
                            }
                            .padding(.horizontal, 20).padding(.vertical, 12)
                            .frame(maxWidth: .infinity).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        Divider()
                    }
                }
            }
        }
        .frame(width: 320)
        .frame(minHeight: 500)
        .frame(maxHeight: .infinity)
    }

    private func saveCustomStatus() {
        let trimmed = newStatusText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        customStatusManager.add(trimmed)
        selectedStatus = trimmed.lowercased()
        newStatusText = ""
        showingAddField = false
        dismiss()
    }
}

// MARK: - Method Picker Sheet

struct MacMethodPickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var selectedMethod: String

    private let methods = ["email", "hard copy", "online form", "competition entry", "digital submission"]

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button("Cancel") { dismiss() }
                    .font(.avenirBody).foregroundColor(.white)
                    .padding(.horizontal, 16).padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Color.scriptBlue))
                    .buttonStyle(.plain)
                Spacer()
                Text("Select Method").font(.avenirHeadline)
                Spacer()
                Button("Cancel") { dismiss() }.font(.avenirBody).opacity(0).disabled(true)
                    .padding(.horizontal, 16).padding(.vertical, 8)
            }
            .padding(.horizontal, 20).padding(.vertical, 14)
            Divider()

            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(methods, id: \.self) { m in
                        Button {
                            selectedMethod = m
                            dismiss()
                        } label: {
                            HStack {
                                Text(m.capitalized).font(.avenirBody).foregroundColor(.primary)
                                Spacer()
                                if selectedMethod == m {
                                    Image(systemName: "checkmark").foregroundColor(.dashboardGold)
                                }
                            }
                            .padding(.horizontal, 20).padding(.vertical, 12)
                            .frame(maxWidth: .infinity).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        Divider()
                    }
                }
            }
        }
        .frame(width: 320)
        .frame(minHeight: 300)
        .frame(maxHeight: .infinity)
    }
}
