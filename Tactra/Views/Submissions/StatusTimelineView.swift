// Tactra/Views/Submissions/StatusTimelineView.swift — 17 Apr 2026 a13
import SwiftUI
import SwiftData

struct StatusTimelineView: View {
    let submission: Submission
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @State private var expandedNote: ExpandedNoteWrapper? = nil

    // Direct query avoids SwiftData relationship timing issues on iOS
    @Query private var allNotes: [SubmissionNote]

    init(submission: Submission) {
        self.submission = submission
        let id = submission.persistentModelID
        _allNotes = Query(filter: #Predicate<SubmissionNote> { note in
            note.submission?.persistentModelID == id
        }, sort: \SubmissionNote.createdAt)
    }

    enum EventType {
        case created, statusChange, note, response, draft, archived

        var icon: String {
            switch self {
            case .created: return "plus.circle.fill"
            case .statusChange: return "arrow.triangle.branch"
            case .note: return "note.text"
            case .response: return "bubble.left.fill"
            case .draft: return "doc.badge.clock"
            case .archived: return "archivebox.fill"
            }
        }

        var color: Color {
            switch self {
            case .created: return .green
            case .statusChange: return .blue
            case .note: return .orange
            case .response: return .recipientGreen
            case .draft: return .purple
            case .archived: return .gray
            }
        }
    }

    struct TimelineEvent: Identifiable {
        let id = UUID()
        let date: Date
        let type: EventType
        let description: String
        let detail: String?
        let note: SubmissionNote?
    }

    private var timelineEvents: [TimelineEvent] {
        var events: [TimelineEvent] = []

        // Submission created — use queried notes to avoid relationship timing issues on iOS
        if let date = submission.submittedDate {
            let submissionNote = allNotes.first { $0.noteType == "submission" }
            events.append(TimelineEvent(
                date: date,
                type: .created,
                description: "Submission created",
                detail: submissionNote?.content,
                note: submissionNote
            ))
        }

        // Status changes
        if let history = submission.statusHistory {
            for entry in history {
                if let date = entry.changedAt, let newStatus = entry.newStatus {
                    var description = "Status changed to \(newStatus.capitalized)"
                    if let previous = entry.previousStatus {
                        description = "Status changed from \(previous.capitalized) to \(newStatus.capitalized)"
                    }
                    events.append(TimelineEvent(
                        date: date,
                        type: .statusChange,
                        description: description,
                        detail: entry.changedBy == "system" ? "Automatic change" : nil,
                        note: nil
                    ))
                }
            }
        }

        // Notes — skip "submission" type (already shown as "Submission created")
        for note in allNotes {
            guard note.noteType != "submission", let date = note.createdAt else { continue }
            if note.noteType == "response" {
                let eventDate = note.responseDate ?? date
                events.append(TimelineEvent(
                    date: eventDate,
                    type: .response,
                    description: "Response received",
                    detail: note.content,
                    note: note
                ))
            } else {
                events.append(TimelineEvent(
                    date: date,
                    type: .note,
                    description: "Note added",
                    detail: note.content,
                    note: note
                ))
            }
        }

        // Archived
        if let date = submission.archivedDate, submission.isArchived == true {
            events.append(TimelineEvent(
                date: date,
                type: .archived,
                description: "Submission archived",
                detail: nil,
                note: nil
            ))
        }

        return events.sorted { $0.date > $1.date }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(timelineEvents.enumerated()), id: \.element.id) { index, event in
                        HStack(alignment: .top, spacing: 12) {
                            VStack(spacing: 0) {
                                ZStack {
                                    Circle()
                                        .fill(event.type.color.opacity(0.2))
                                        .frame(width: 40, height: 40)
                                    Image(systemName: event.type.icon)
                                        .font(.system(size: 18))
                                        .foregroundColor(event.type.color)
                                }
                                if index < timelineEvents.count - 1 {
                                    Rectangle()
                                        .fill(Color.secondary.opacity(0.2))
                                        .frame(width: 2, height: 40)
                                        .padding(.top, 4)
                                }
                            }

                            VStack(alignment: .leading, spacing: 6) {
                                Text(event.description)
                                    .font(.avenirHeadline)
                                Text(event.date.formatted(date: .abbreviated, time: .shortened))
                                    .font(.avenirCaption)
                                    .foregroundStyle(.secondary)
                                if let detail = event.detail {
                                    Text(detail)
                                        .font(.avenirSubheadline)
                                        .foregroundColor(event.type.color)
                                        .padding(.top, 2)
                                }
                            }
                            .padding(.bottom, index < timelineEvents.count - 1 ? 20 : 0)

                            Spacer()
                        }
                        .contentShape(Rectangle())
                        .onTapGesture {
                            if let detail = event.detail {
                                expandedNote = ExpandedNoteWrapper(text: detail, note: event.note)
                            }
                        }
                        .padding(.horizontal)
                    }

                    if timelineEvents.isEmpty {
                        VStack(spacing: 20) {
                            Image(systemName: "clock.arrow.circlepath")
                                .font(.system(size: 60))
                                .foregroundStyle(.secondary)
                            Text("No Timeline Events")
                                .font(.avenirTitle2)
                                .bold()
                            Text("Changes to this submission will appear here")
                                .font(.avenirBody)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 60)
                    }
                }
                .padding(.vertical)
            }
            .navigationTitle("Submission Timeline")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .font(.avenirBody.bold())
                        .buttonStyle(.borderedProminent)
                        .buttonBorderShape(.capsule)
                        .tint(.recipientGreen)
                        .controlSize(.regular)
                }
            }
            .sheet(item: $expandedNote) { wrapper in
                TimelineEditNoteSheet(wrapper: wrapper, modelContext: modelContext)
            }
        }
    }
}

private struct ExpandedNoteWrapper: Identifiable {
    var id: String { text }
    let text: String
    let note: SubmissionNote?
}

private struct TimelineEditNoteSheet: View {
    let wrapper: ExpandedNoteWrapper
    let modelContext: ModelContext

    @Environment(\.dismiss) private var dismiss
    @State private var editedText: String = ""
    @FocusState private var focused: Bool

    private var canEdit: Bool { wrapper.note != nil }

    var body: some View {
        NavigationStack {
            Group {
                if canEdit {
                    TextEditor(text: $editedText)
                        .font(.avenirBody)
                        .padding()
                        .focused($focused)
                } else {
                    ScrollView {
                        Text(editedText)
                            .font(.avenirBody)
                            .foregroundColor(.primary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding()
                    }
                }
            }
            .navigationTitle(canEdit ? "Edit Note" : "Note")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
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
                    Button("Save") {
                        saveIfNeeded()
                        dismiss()
                    }
                    .font(.avenirBody.bold())
                    .buttonStyle(.borderedProminent)
                    .buttonBorderShape(.capsule)
                    .tint(.recipientGreen)
                    .controlSize(.regular)
                    .disabled(!canEdit || editedText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onAppear {
                editedText = wrapper.text
                if canEdit { focused = true }
            }
        }
    }

    private func saveIfNeeded() {
        guard let note = wrapper.note else { return }
        let trimmed = editedText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed != wrapper.text else { return }
        note.content = trimmed
        try? modelContext.save()
    }
}
