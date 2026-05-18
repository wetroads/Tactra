// TactraMac/Views/Projects/MacAddProjectView.swift — 02 Apr 2026 mac a5
import SwiftUI
import SwiftData

struct MacAddProjectView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var existingScripts: [Script]

    @State private var title = ""
    @State private var format = "Feature"
    @State private var showingFormatPicker = false
    @State private var showingDuplicateAlert = false
    @State private var duplicateAlertMessage = ""
    @FocusState private var titleFocused: Bool

    var onCreated: ((Script) -> Void)? = nil

    let formats = ["Feature", "TV", "Short", "Package", "Pitch Deck", "Query"]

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
                Text("New Project")
                    .font(.avenirHeadline).foregroundColor(.primary)
                Spacer()
                Button("Save") { checkAndSave() }
                    .disabled(title.isEmpty)
                    .font(.avenirBody).bold()
                    .foregroundColor(title.isEmpty ? .secondary : .dashboardGold)
                    .padding(.horizontal, 16).padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 10)
                        .fill(title.isEmpty ? Color.secondary.opacity(0.1) : Color.dashboardGold.opacity(0.15)))
                    .buttonStyle(.plain)
            }
            .padding(.horizontal, 20).padding(.vertical, 14)
            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    MacFormSection(title: "Project Details") {
                        MacFormRow(label: "Title") {
                            TextField("e.g. Broken Glass", text: $title)
                                .font(.avenirBody)
                                .multilineTextAlignment(.trailing)
                                .focused($titleFocused)
                                .onSubmit { if !title.isEmpty { checkAndSave() } }
                        }
                        Divider().padding(.leading, 16)
                        Button { showingFormatPicker.toggle() } label: {
                            MacFormRow(label: "Format") {
                                HStack(spacing: 4) {
                                    Text(format).font(.avenirBody).foregroundColor(.secondary)
                                    Image(systemName: "chevron.right").font(.caption).foregroundColor(.secondary)
                                }
                            }
                            .frame(maxWidth: .infinity).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .popover(isPresented: $showingFormatPicker, arrowEdge: .trailing) {
                            VStack(spacing: 0) {
                                ForEach(formats, id: \.self) { f in
                                    Button {
                                        format = f
                                        showingFormatPicker = false
                                    } label: {
                                        HStack {
                                            Text(f).font(.avenirBody).foregroundColor(.primary)
                                            Spacer()
                                            if format == f {
                                                Image(systemName: "checkmark").foregroundColor(.dashboardGold)
                                            }
                                        }
                                        .frame(maxWidth: .infinity).contentShape(Rectangle())
                                        .padding(.horizontal, 16).padding(.vertical, 10)
                                    }
                                    .buttonStyle(.plain)
                                    if f != formats.last { Divider() }
                                }
                            }
                            .frame(width: 200)
                        }
                    }
                }
                .padding(24)
            }
        }
        .onAppear { titleFocused = true }
        .sheet(isPresented: $showingDuplicateAlert) {
            MacConfirmSheet(
                title: "Project Already Exists",
                message: duplicateAlertMessage,
                confirmLabel: "OK",
                confirmColor: .scriptBlue,
                icon: "film"
            ) { showingDuplicateAlert = false }
        }
        .frame(minWidth: 400, minHeight: 220)
    }

    private func checkAndSave() {
        let trimmed = title.components(separatedBy: .whitespaces).filter { !$0.isEmpty }.joined(separator: " ").lowercased()
        let exactMatch = existingScripts.first {
            ($0.title ?? "").components(separatedBy: .whitespaces).filter { !$0.isEmpty }.joined(separator: " ").lowercased() == trimmed &&
            ($0.format ?? "") == format
        }
        if exactMatch != nil {
            duplicateAlertMessage = "\"\(title)\" already exists as a \(format)."
            showingDuplicateAlert = true
            return
        }
        let newScript = Script(title: title, format: format)
        modelContext.insert(newScript)
        try? modelContext.save()
        onCreated?(newScript)
        dismiss()
    }
}
