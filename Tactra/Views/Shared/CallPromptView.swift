// Tactra/Views/Shared/CallPromptView.swift — 30 Mar 2026 a7
import SwiftUI
import SwiftData

// MARK: - CallPromptView

struct CallPromptView: View {
    let record: CallRecord
    let onDismiss: () -> Void
    let onLogged: () -> Void

    @Environment(\.modelContext) private var modelContext
    @Query private var allSubmissions: [Submission]
    @Query private var allRecipients: [Recipient]

    @State private var showingLog = false

    private var matchedSubmission: Submission? {
        guard let sid = record.submissionID else { return nil }
        return allSubmissions.first { $0.stableID.uuidString == sid }
    }

    private var matchedRecipient: Recipient? {
        allRecipients.first { $0.persistentModelID.hashValue.description == record.recipientID }
    }

    var body: some View {
        promptView
        #if os(iOS)
            .fullScreenCover(isPresented: $showingLog) {
                CallLogView(
                    record: record,
                    submission: matchedSubmission,
                    recipient: matchedRecipient,
                    onCancel: { showingLog = false; onDismiss() },
                    onSaved: { showingLog = false; onLogged() }
                )
            }
        #else
            .sheet(isPresented: $showingLog) {
                CallLogView(
                    record: record,
                    submission: matchedSubmission,
                    recipient: matchedRecipient,
                    onCancel: { showingLog = false; onDismiss() },
                    onSaved: { showingLog = false; onLogged() }
                )
                .frame(minWidth: 480, minHeight: 500)
            }
        #endif
    }

    private var promptView: some View {
        VStack(spacing: 24) {
            VStack(spacing: 10) {
                ZStack {
                    Circle()
                        .fill(Color.recipientGreen.opacity(0.15))
                        .frame(width: 64, height: 64)
                    Image(systemName: "phone.fill")
                        .font(.system(size: 26))
                        .foregroundColor(.recipientGreen)
                }
                Text("Log a call note?")
                    .font(.avenirTitle2).bold()
                Text("Would you like to log a note or response from your call with")
                    .font(.avenirBody)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 8)
                Text(record.recipientName)
                    .font(.avenirHeadline)
                    .foregroundColor(.primary)
                    .multilineTextAlignment(.center)
                Text(record.calledAt.formatted(date: .abbreviated, time: .shortened))
                    .font(.avenirCaption)
                    .foregroundColor(.secondary)
            }

            VStack(spacing: 12) {
                Button {
                    showingLog = true
                } label: {
                    Text("Yes, log it")
                        .font(.avenirBody).bold()
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Color.recipientGreen))
                        .contentShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)

                Button {
                    onDismiss()
                } label: {
                    Text("Not now")
                        .font(.avenirBody)
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Color.secondary.opacity(0.12)))
                        .contentShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(28)
        #if os(iOS)
        .frame(maxWidth: 420)
        #else
        .frame(width: 400)
        #endif
    }
}

// MARK: - CallLogView

private struct CallLogView: View {
    let record: CallRecord
    let submission: Submission?
    let recipient: Recipient?
    let onCancel: () -> Void
    let onSaved: () -> Void

    @Environment(\.modelContext) private var modelContext
    @StateObject private var customStatusManager = CustomStatusManager.shared

    enum LogType: String, CaseIterable {
        case note = "Note"
        case response = "Response"

        var color: Color {
            switch self {
            case .note:     return .dashboardGold
            case .response: return .recipientGreen
            }
        }
        var icon: String {
            switch self {
            case .note:     return "note.text.badge.plus"
            case .response: return "plus.bubble.fill"
            }
        }
    }

    @State private var logType: LogType = .note
    @State private var text: String = ""
    @State private var selectedStatus: String = ""
    @State private var showingStatusPicker = false

    private var prefill: String { "Called \(record.recipientName), " }
    private var canSave: Bool { !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {

                    // Coloured Note / Response type selector
                    HStack(spacing: 12) {
                        ForEach(LogType.allCases, id: \.self) { type in
                            Button {
                                withAnimation(.easeInOut(duration: 0.15)) { logType = type }
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: type.icon)
                                        .font(.system(size: 15))
                                    Text(type.rawValue)
                                        .font(.avenirBody).bold()
                                }
                                .foregroundColor(logType == type ? .white : type.color)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(logType == type ? type.color : type.color.opacity(0.12))
                                )
                                .contentShape(RoundedRectangle(cornerRadius: 12))
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    // Text entry with coloured accent border
                    VStack(alignment: .leading, spacing: 6) {
                        Text(logType == .note ? "Note" : "What did they say?")
                            .font(.avenirCaption)
                            .foregroundColor(logType.color)
                        TextEditor(text: $text)
                            .font(.avenirBody)
                            .frame(minHeight: 140)
                            #if os(iOS)
                            .scrollContentBackground(.hidden)
                            #endif
                            .padding(10)
                            .background(
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(logType.color.opacity(0.06))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12)
                                            .stroke(logType.color.opacity(0.25), lineWidth: 1.5)
                                    )
                            )
                    }

                    // Status row — always shown if linked to a submission
                    if submission != nil {
                        Divider()
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Submission Status")
                                .font(.avenirCaption)
                                .foregroundColor(.secondary)
                            Button {
                                showingStatusPicker = true
                            } label: {
                                HStack {
                                    Text(selectedStatus.capitalized)
                                        .font(.avenirBody)
                                        .foregroundColor(.primary)
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 12)
                                .background(
                                    RoundedRectangle(cornerRadius: 10)
                                        .fill(Color.secondary.opacity(0.08))
                                )
                                .contentShape(RoundedRectangle(cornerRadius: 10))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(20)
            }
            .navigationTitle("Log Call — \(record.recipientName)")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .safeAreaInset(edge: .bottom) {
                bottomButtons
            }
            .toolbar {
                // Empty — buttons are in safeAreaInset
            }
            .sheet(isPresented: $showingStatusPicker) {
                StatusPickerSheet(
                    statuses: customStatusManager.allStatuses,
                    selectedStatus: $selectedStatus,
                    onAddCustom: {}
                )
            }
        }
        .onAppear {
            text = prefill
            selectedStatus = submission?.status ?? "submitted"
        }
    }

    // Big coloured Cancel / Save buttons pinned to bottom
    private var bottomButtons: some View {
        HStack(spacing: 12) {
            Button {
                onCancel()
            } label: {
                Text("Cancel")
                    .font(.avenirBody).bold()
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(RoundedRectangle(cornerRadius: 14).fill(Color.scriptBlue))
                    .contentShape(RoundedRectangle(cornerRadius: 14))
            }
            .buttonStyle(.plain)

            Button {
                save()
            } label: {
                Text("Save")
                    .font(.avenirBody).bold()
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        RoundedRectangle(cornerRadius: 14)
                            .fill(canSave ? Color.recipientGreen : Color.secondary.opacity(0.3))
                    )
                    .contentShape(RoundedRectangle(cornerRadius: 14))
            }
            .buttonStyle(.plain)
            .disabled(!canSave)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial)
    }

    private func save() {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        let note = SubmissionNote(
            content: trimmed,
            createdAt: Date(),
            noteType: logType == .response ? "response" : "note",
            responseDate: logType == .response ? record.calledAt : nil
        )
        note.submission = submission
        if let sub = submission {
            if sub.notes == nil { sub.notes = [] }
            sub.notes?.append(note)

            let old = sub.status
            if !selectedStatus.isEmpty && old != selectedStatus {
                sub.status = selectedStatus
                let h = StatusHistory(
                    previousStatus: old,
                    newStatus: selectedStatus,
                    changedAt: Date(),
                    changedBy: "user"
                )
                h.submission = sub
                if sub.statusHistory == nil { sub.statusHistory = [] }
                sub.statusHistory?.append(h)
                modelContext.insert(h)
            }
        }
        modelContext.insert(note)

        record.isDismissed = true
        record.markPrompted(deviceID: CallPromptManager.deviceID)
        try? modelContext.save()
        onSaved()
    }
}
