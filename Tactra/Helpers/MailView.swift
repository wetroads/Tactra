// Tactra/Views/Helpers/MailView.swift — 12 Apr 2026 a4
import SwiftUI
import MessageUI

struct MailView: UIViewControllerRepresentable {
    @Environment(\.dismiss) private var dismiss
    let recipient: Recipient
    var script: Script? = nil
    var overrideEmail: String? = nil
    var onSent: (() -> Void)? = nil

    func makeUIViewController(context: Context) -> MFMailComposeViewController {
        let mailComposer = MFMailComposeViewController()
        mailComposer.mailComposeDelegate = context.coordinator

        let emailToUse = overrideEmail ?? (recipient.email ?? "").split(separator: "|").first.map(String.init) ?? ""
        if !emailToUse.isEmpty {
            mailComposer.setToRecipients([emailToUse])
        }

        if let script = script {
            let subject = "\(script.title ?? "Script") Query"
            mailComposer.setSubject(subject)
            let firstName = recipient.name?.components(separatedBy: " ").first ?? "there"
            let body = """
            Hi \(firstName),

            Hope all is well.

            I'm just following up to see if you've had a chance to look at '\(script.title ?? "my script")'?
            """
            mailComposer.setMessageBody(body, isHTML: false)
        } else {
            let firstName = recipient.name?.components(separatedBy: " ").first ?? "there"
            let body = "Hi \(firstName),\n\nHope all is well.\n\n"
            mailComposer.setMessageBody(body, isHTML: false)
        }

        return mailComposer
    }

    func updateUIViewController(_ uiViewController: MFMailComposeViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, MFMailComposeViewControllerDelegate {
        var parent: MailView

        init(_ parent: MailView) {
            self.parent = parent
        }

        func mailComposeController(_ controller: MFMailComposeViewController, didFinishWith result: MFMailComposeResult, error: Error?) {
            let sent = result == .sent
            parent.dismiss()
            if sent {
                // Small delay to let the sheet dismiss before showing the prompt
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    self.parent.onSent?()
                }
            }
        }
    }
}
