// Tactra/Views/Helpers/EmailSentPromptView.swift — 12 Apr 2026 a8
import SwiftUI
import SwiftData

struct EmailSentPromptView: View {
    let submission: Submission
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    private var generatedBody: String {
        let firstName = submission.recipient?.name?.components(separatedBy: " ").first ?? "there"
        let title = submission.script?.title ?? "my script"
        return "Hi \(firstName),\n\nHope all is well.\n\nI'm just following up to see if you've had a chance to look at '\(title)'?"
    }

    var body: some View {
        VStack(spacing: 24) {
            VStack(spacing: 10) {
                ZStack {
                    Circle()
                        .fill(Color.scriptBlue.opacity(0.15))
                        .frame(width: 64, height: 64)
                    Image(systemName: "envelope.fill")
                        .font(.system(size: 26))
                        .foregroundColor(.scriptBlue)
                }
                Text("Email Sent")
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

            Text("Would you like to log this email to the submission history?")
                .font(.avenirBody)
                .multilineTextAlignment(.center)
                .foregroundColor(.secondary)
                .padding(.horizontal, 32)

            VStack(spacing: 12) {
                Button {
                    saveNote()
                } label: {
                    Text("Log Email")
                        .font(.avenirHeadline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Color.scriptBlue))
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
        let note = SubmissionNote(
            content: generatedBody,
            createdAt: Date(),
            noteType: "general"
        )
        note.submission = submission
        modelContext.insert(note)
        try? modelContext.save()
        dismiss()
    }
}
