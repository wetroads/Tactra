// Tactra/Views/Submissions/SubmissionPickerSheets.swift — 05 Apr 2026 a5
import SwiftUI

// MARK: - Project Picker Sheet
struct ProjectPickerSheet: View {
    let items: [Script]
    @Binding var selectedItem: Script?
    let onAddNew: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var searchText = ""

    private var filtered: [Script] {
        guard !searchText.isEmpty else { return items }
        return items.filter { ($0.title ?? "").localizedCaseInsensitiveContains(searchText) }
    }

    var body: some View {
        NavigationStack {
            List {
                HStack {
                    Image(systemName: "plus.circle.fill").foregroundColor(.scriptBlue)
                    Text("Add New Project").font(.avenirBody).foregroundColor(.scriptBlue)
                    Spacer()
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    dismiss()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { onAddNew() }
                }

                HStack {
                    Text("None").font(.avenirBody).foregroundColor(.secondary).italic()
                    Spacer()
                    if selectedItem == nil {
                        Image(systemName: "checkmark").foregroundColor(.dashboardGold)
                    }
                }
                .contentShape(Rectangle())
                .onTapGesture { selectedItem = nil; dismiss() }

                ForEach(filtered) { item in
                    HStack {
                        Text(item.title ?? "Untitled").font(.avenirBody).foregroundColor(.primary)
                        Spacer()
                        if selectedItem?.id == item.id {
                            Image(systemName: "checkmark").foregroundColor(.dashboardGold)
                        }
                    }
                    .contentShape(Rectangle())
                    .onTapGesture { selectedItem = item; dismiss() }
                }
            }
            .navigationTitle("Select Project")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .searchable(text: $searchText, prompt: "Search...")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Cancel") { dismiss() }
                        .font(.avenirBody)
                        .buttonStyle(.borderedProminent)
                        .buttonBorderShape(.capsule)
                        .tint(.scriptBlue)
                        .controlSize(.regular)
                }
            }
        }
#if os(iOS)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationContentInteraction(.scrolls)
        #endif
    }
}

// MARK: - Recipient Picker Sheet
struct RecipientPickerSheet: View {
    let items: [Recipient]
    @Binding var selectedItem: Recipient?
    let onAddNew: () -> Void
    let onImportContact: (() -> Void)?

    @Environment(\.dismiss) private var dismiss
    @State private var searchText = ""

    private var filtered: [Recipient] {
        guard !searchText.isEmpty else { return items }
        return items.filter { ($0.name ?? "").localizedCaseInsensitiveContains(searchText) }
    }

    var body: some View {
        NavigationStack {
            List {
                HStack {
                    Image(systemName: "person.badge.plus").foregroundColor(.recipientGreen)
                    Text("Add New Recipient").font(.avenirBody).foregroundColor(.recipientGreen)
                    Spacer()
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    dismiss()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { onAddNew() }
                }

                if onImportContact != nil {
                    HStack {
                        Image(systemName: "person.crop.rectangle.stack").foregroundColor(.recipientGreen)
                        Text("Import from Contacts").font(.avenirBody).foregroundColor(.recipientGreen)
                        Spacer()
                    }
                    .contentShape(Rectangle())
                    .onTapGesture {
                        dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { onImportContact?() }
                    }
                }

                HStack {
                    Text("None").font(.avenirBody).foregroundColor(.secondary).italic()
                    Spacer()
                    if selectedItem == nil {
                        Image(systemName: "checkmark").foregroundColor(.dashboardGold)
                    }
                }
                .contentShape(Rectangle())
                .onTapGesture { selectedItem = nil; dismiss() }

                ForEach(filtered) { item in
                    HStack {
                        Text(item.name ?? "Unknown").font(.avenirBody).foregroundColor(.primary)
                        Spacer()
                        if selectedItem?.id == item.id {
                            Image(systemName: "checkmark").foregroundColor(.dashboardGold)
                        }
                    }
                    .contentShape(Rectangle())
                    .onTapGesture { selectedItem = item; dismiss() }
                }
            }
            .navigationTitle("Select Recipient")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .searchable(text: $searchText, prompt: "Search...")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Cancel") { dismiss() }
                        .font(.avenirBody)
                        .buttonStyle(.borderedProminent)
                        .buttonBorderShape(.capsule)
                        .tint(.scriptBlue)
                        .controlSize(.regular)
                }
            }
        }
#if os(iOS)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationContentInteraction(.scrolls)
        #endif
    }
}

// MARK: - Recipient Type Picker Sheet
struct RecipientTypePickerSheet: View {
    @Binding var selectedType: String
    let types: [String]
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(types, id: \.self) { t in
                    HStack {
                        Text(t.capitalized).font(.avenirBody).foregroundColor(.primary)
                        Spacer()
                        if selectedType == t {
                            Image(systemName: "checkmark").foregroundColor(.dashboardGold)
                        }
                    }
                    .contentShape(Rectangle())
                    .onTapGesture { selectedType = t; dismiss() }
                }
            }
            .navigationTitle("Select Type")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Cancel") { dismiss() }
                        .font(.avenirBody)
                        .buttonStyle(.borderedProminent)
                        .buttonBorderShape(.capsule)
                        .tint(.scriptBlue)
                        .controlSize(.regular)
                }
            }
        }
#if os(iOS)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationContentInteraction(.scrolls)
        #endif
    }
}

// MARK: - Status Picker Sheet
struct StatusPickerSheet: View {
    let statuses: [String]
    @Binding var selectedStatus: String
    let onAddCustom: () -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                HStack {
                    Image(systemName: "plus.circle.fill").foregroundColor(.scriptBlue)
                    Text("Add Custom Status").font(.avenirBody).foregroundColor(.scriptBlue)
                    Spacer()
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    dismiss()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { onAddCustom() }
                }

                ForEach(statuses, id: \.self) { s in
                    HStack {
                        Text(s.capitalized).font(.avenirBody).foregroundColor(.primary)
                        Spacer()
                        if selectedStatus == s {
                            Image(systemName: "checkmark").foregroundColor(.dashboardGold)
                        }
                    }
                    .contentShape(Rectangle())
                    .onTapGesture { selectedStatus = s; dismiss() }
                }
            }
            .navigationTitle("Select Status")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Cancel") { dismiss() }
                        .font(.avenirBody)
                        .buttonStyle(.borderedProminent)
                        .buttonBorderShape(.capsule)
                        .tint(.scriptBlue)
                        .controlSize(.regular)
                }
            }
        }
#if os(iOS)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationContentInteraction(.scrolls)
        #endif
    }
}
