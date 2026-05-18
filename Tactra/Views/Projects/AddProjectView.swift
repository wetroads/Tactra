// Tactra/Views/Projects/AddProjectView.swift — 05 Apr 2026 a5
import SwiftUI
import SwiftData

struct AddProjectView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var existingScripts: [Script]

    @State private var title = ""
    @State private var format = "Feature"
    @FocusState private var titleFocused: Bool

    @State private var showingDuplicateAlert = false
    @State private var duplicateAlertMessage = ""

    let formats = ["Feature", "TV", "Short", "Package", "Pitch Deck", "Query"]

    var body: some View {
        NavigationStack {
            Form {
                TextField("Title", text: $title)
                    .font(.avenirBody)
                    .focused($titleFocused)
                Picker(selection: $format) {
                    ForEach(formats, id: \.self) { format in
                        Text(format).tag(format)
                            .font(.avenirBody)
                    }
                } label: {
                    Text("Format").font(.avenirBody)
                }
            }
            .navigationTitle("New Project")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .onAppear { titleFocused = true }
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
                        .disabled(title.isEmpty)
                        .font(.avenirBody.bold())
                        .buttonStyle(.borderedProminent)
                        .buttonBorderShape(.capsule)
                        .tint(.recipientGreen)
                        .controlSize(.regular)
                }
            }
            .alert("Project Already Exists", isPresented: $showingDuplicateAlert) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(duplicateAlertMessage)
            }
        }
    }

    private func checkAndSave() {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        // Exact duplicate: same title AND same format — block it
        let exactMatch = existingScripts.first {
            ($0.title ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == trimmed &&
            ($0.format ?? "") == format
        }

        if exactMatch != nil {
            duplicateAlertMessage = "\"\(title)\" already exists as a \(format). Please choose a different format or title."
            showingDuplicateAlert = true
            return
        }

        saveProject()
    }

    private func saveProject() {
        let script = Script(title: title, format: format)
        modelContext.insert(script)
        dismiss()
    }
}
