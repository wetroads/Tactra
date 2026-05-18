// Tactra/Views/Projects/EditProjectView.swift — 05 Apr 2026 a8
import SwiftUI
import SwiftData

struct EditProjectView: View {
    @Bindable var script: Script
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var notificationManager: NotificationManager

    let formats = ["Feature", "TV", "Short", "Package", "Pitch Deck", "Query"]
    @State private var showingDelete = false
    @State private var showingAddSubmission = false

    var body: some View {
        NavigationStack {
            Form {
                TextField("Title", text: Binding(
                    get: { script.title ?? "" },
                    set: { script.title = $0 }
                ))
                .font(.avenirBody)
                Picker("Format", selection: Binding(
                    get: { script.format ?? "Feature" },
                    set: { script.format = $0 }
                )) {
                    ForEach(formats, id: \.self) { format in
                        Text(format).tag(format)
                            .font(.avenirBody)
                    }
                }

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

                Section {
                    Button("Delete Project") { showingDelete = true }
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
            .navigationTitle("Edit Project")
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
                    Button("Save") { dismiss() }
                        .font(.avenirBody.bold())
                        .buttonStyle(.borderedProminent)
                        .buttonBorderShape(.capsule)
                        .tint(.recipientGreen)
                        .controlSize(.regular)
                }
            }
            .sheet(isPresented: $showingAddSubmission) {
                AddSubmissionView(preselectedScript: script)
            }
            .sheet(isPresented: $showingDelete) {
                DeleteConfirmSheet(
                    title: "Delete Project",
                    message: "Delete \(script.title ?? "this project") and all its submissions?",
                    detail: "This cannot be undone.",
                    icon: "film",
                    onDelete: {
                        for submission in script.submissions ?? [] {
                            notificationManager.removeNotification(for: submission)
                            modelContext.delete(submission)
                        }
                        modelContext.delete(script)
                        try? modelContext.save()
                        dismiss()
                    }
                )
                .presentationDetents([.height(320)])
                .presentationDragIndicator(.visible)
            }
        }
    }
}
