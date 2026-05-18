// TactraMac/Views/Projects/MacEditProjectView.swift — 26 Mar 2026 mac a1
import SwiftUI
import SwiftData

struct MacEditProjectView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var notificationManager: NotificationManager

    @Bindable var script: Script

    @State private var title: String
    @State private var format: String
    @State private var showingFormatPicker = false
    @State private var showingDeleteConfirm = false

    let formats = ["Feature", "TV", "Short", "Package", "Pitch Deck", "Query"]

    init(script: Script) {
        self.script = script
        _title = State(initialValue: script.title ?? "")
        _format = State(initialValue: script.format ?? "Feature")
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
                Text("Edit Project")
                    .font(.avenirHeadline).foregroundColor(.primary)
                Spacer()
                Button("Save") { save() }
                    .disabled(title.isEmpty)
                    .font(.avenirBody)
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
                                .font(.avenirBody).multilineTextAlignment(.trailing)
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

                    Button {
                        showingDeleteConfirm = true
                    } label: {
                        HStack {
                            Image(systemName: "trash")
                            Text("Delete Project")
                        }
                        .font(.avenirBody)
                        .foregroundColor(.red)
                        .frame(maxWidth: .infinity)
                        .padding(12)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Color.red.opacity(0.1))
                            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.red.opacity(0.3), lineWidth: 1)))
                    }
                    .buttonStyle(.plain)
                }
                .padding(24)
            }
        }
        .sheet(isPresented: $showingDeleteConfirm) {
            MacConfirmSheet(
                title: "Delete Project",
                message: "Delete \(title) and all its submissions?\n\nThis cannot be undone.",
                confirmLabel: "Delete",
                confirmColor: .red,
                icon: "trash"
            ) {
                for sub in script.submissions ?? [] {
                    notificationManager.removeNotification(for: sub)
                }
                modelContext.delete(script)
                try? modelContext.save()
                dismiss()
            }
        }
        .frame(minWidth: 400, minHeight: 260)
    }

    private func save() {
        script.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        script.format = format
        try? modelContext.save()
        dismiss()
    }
}
