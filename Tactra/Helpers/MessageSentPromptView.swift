// Tactra/Views/Helpers/MessageSentPromptView.swift — 12 Apr 2026 a1
import SwiftUI
import SwiftData

struct MessageSentPromptView: View {
    let submission: Submission
    var messageText: String? = nil
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 24) {
            VStack(spacing: 10) {
                ZStack {
                    Circle()
                        .fill(Color(red: 0.0, green: 0.65, blue: 0.8).opacity(0.15))
                        .frame(width: 64, height: 64)
                    Image(systemName: "message.fill")
                        .font(.system(size: 26))
                        .foregroundColor(Color(red: 0.0, green: 0.65, blue: 0.8))
                }
                Text("Message Sent")
                    .font(.avenirTitle2)
                    .foregroundColor(.primary)
                Text(submission.recipient?.name ?? "")
                    .font(.avenirSubheadline)
                    .foregroundColor(.secondary)
                if let title = submission.script?.title {
                    Text(title)
                        .font(.avenirCaption)
                        .foregroundColor(.secondary)
                }
            }
            .padding(.top, 32)

            Text("Would you like to log this message to the submission history?")
                .font(.avenirBody)
                .multilineTextAlignment(.center)
                .foregroundColor(.secondary)
                .padding(.horizontal, 32)

            VStack(spacing: 12) {
                Button {
                    saveNote()
                } label: {
                    Text("Log Message")
                        .font(.avenirHeadline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Color(red: 0.0, green: 0.65, blue: 0.8)))
                }

                Button { dismiss() } label: {
                    Text("Not Now")
                        .font(.avenirBody)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Color.secondary.opacity(0.4)))
                }
            }
            .padding(.horizontal, 32)

            Spacer()
        }
        .softBackground()
    }

    private func saveNote() {
        let recipientName = submission.recipient?.name ?? "recipient"
        let trimmedMessage = messageText?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let content = trimmedMessage.isEmpty
            ? "Sent a message to \(recipientName)."
            : "Sent a message to \(recipientName):\n\n\(trimmedMessage)"
        let note = SubmissionNote(
            content: content,
            createdAt: Date(),
            noteType: "general"
        )
        note.submission = submission
        modelContext.insert(note)
        try? modelContext.save()
        dismiss()
    }
}
