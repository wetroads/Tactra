// Tactra/Views/Submissions/AddNoteView.swift — 05 Apr 2026 a3
import SwiftUI
import SwiftData

struct AddNoteView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @Bindable var submission: Submission
    @State private var noteText = ""
    @FocusState private var noteFocused: Bool

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextEditor(text: $noteText)
                        .font(.avenirBody)
                        .frame(minHeight: 120)
                        .focused($noteFocused)
                }
                Section {
                    Text("Created: \(Date().formatted(date: .abbreviated, time: .shortened))")
                        .font(.avenirCaption)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("New Note")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .onAppear { noteFocused = true }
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
                    Button("Save") { saveNote() }
                        .disabled(noteText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        .font(.avenirBody.bold())
                        .buttonStyle(.borderedProminent)
                        .buttonBorderShape(.capsule)
                        .tint(.recipientGreen)
                        .controlSize(.regular)
                }
            }
        }
    }

    private func saveNote() {
        let note = SubmissionNote(content: noteText)
        note.submission = submission
        if submission.notes == nil { submission.notes = [] }
        submission.notes?.append(note)
        modelContext.insert(note)
        submission.updateActivity()
        dismiss()
    }
}
