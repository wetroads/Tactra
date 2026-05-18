// TactraMac/Views/Settings/MacFeedbackView.swift — 29 Mar 2026 mac a6
import SwiftUI

enum MacFeedbackType {
    case bugReport, suggestion

    var title: String {
        switch self {
        case .bugReport:  return "Report a Bug"
        case .suggestion: return "Suggestion Box"
        }
    }

    var placeholder: String {
        switch self {
        case .bugReport:  return "Describe the bug you encountered..."
        case .suggestion: return "Share your idea to improve Tactra..."
        }
    }

    var subject: String {
        switch self {
        case .bugReport:  return "Tactra Bug Report"
        case .suggestion: return "Tactra Suggestion"
        }
    }
}

struct MacFeedbackView: View {
    let type: MacFeedbackType
    var onSent: (() -> Void)? = nil

    @Environment(\.dismiss) private var dismiss
    @State private var messageText = ""
    @State private var emailText = ""
    @State private var isSending = false
    @State private var showResult = false
    @State private var resultSuccess = false
    @FocusState private var isFocused: Bool

    private static let bugFormID  = "xzdjvrgw"
    private static let suggFormID = "xvzwqaqg"

    var body: some View {
        VStack(spacing: 0) {

            // Header
            HStack {
                Image(systemName: type == .bugReport ? "ladybug.fill" : "lightbulb.fill")
                    .foregroundColor(type == .bugReport ? .red : .yellow)
                Text(type.title)
                    .font(.avenirHeadline)
                    .foregroundColor(.primary)
                Spacer()
            }
            .padding(20)
            Divider()

            // Content
            VStack(spacing: 12) {
                Text(type.placeholder)
                    .font(.avenirBody)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)

                TextField("Your email (optional)", text: $emailText)
                    .font(.avenirBody)
                    .textFieldStyle(.roundedBorder)

                TextEditor(text: $messageText)
                    .font(.avenirBody)
                    .frame(maxWidth: .infinity, minHeight: 120, maxHeight: .infinity)
                    .padding(8)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Color.primary.opacity(0.05)))
                    .focused($isFocused)
                    .onAppear { isFocused = true }

                if showResult {
                    Text(resultSuccess ? "✅ Sent — thank you!" : "❌ Something went wrong. Please try again.")
                        .font(.avenirBody)
                        .foregroundColor(resultSuccess ? .green : .red)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(16)

            Divider()

            // Buttons
            HStack(spacing: 12) {
                Button {
                    dismiss()
                } label: {
                    Text("Cancel")
                        .font(.avenirBody)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(RoundedRectangle(cornerRadius: 8).fill(Color.secondary.opacity(0.5)))
                        .contentShape(RoundedRectangle(cornerRadius: 8))
                }
                .buttonStyle(.plain)

                if isSending {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                } else {
                    Button {
                        Task { await send() }
                    } label: {
                        Text("Send")
                            .font(.avenirBody)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(RoundedRectangle(cornerRadius: 8)
                                .fill(messageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? Color.secondary.opacity(0.3) : Color.recipientGreen))
                            .contentShape(RoundedRectangle(cornerRadius: 8))
                    }
                    .buttonStyle(.plain)
                    .disabled(messageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .padding(16)
        }
        .frame(minWidth: 480, minHeight: 360)
    }

    private func send() async {
        isSending = true
        showResult = false
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let fullBody: String
        switch type {
        case .bugReport:
            fullBody = """
            \(messageText)

            ---
            App Version: \(version)
            Platform: macOS
            """
        case .suggestion:
            fullBody = messageText
        }

        let formID = type == .bugReport ? Self.bugFormID : Self.suggFormID
        resultSuccess = await MacFeedbackService.send(formID: formID, subject: type.subject, body: fullBody, email: emailText)
        isSending = false
        showResult = true
        if resultSuccess {
            try? await Task.sleep(nanoseconds: 800_000_000)
            await MainActor.run { dismiss(); onSent?() }
        }
    }
}

// MARK: - Feedback Service

enum MacFeedbackService {
    static func send(formID: String, subject: String, body: String, email: String) async -> Bool {
        guard let url = URL(string: "https://formspree.io/f/\(formID)") else { return false }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        var payload: [String: String] = ["subject": subject, "message": body]
        let trimmed = email.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { payload["email"] = trimmed }

        guard let bodyData = try? JSONSerialization.data(withJSONObject: payload) else { return false }
        request.httpBody = bodyData

        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            return status == 200 || status == 202
        } catch {
            return false
        }
    }
}
