// TactraMac/Views/Submissions/MacMessageComposeView.swift — 12 Apr 2026 mac a8
import SwiftUI
import AppKit

struct MacMessageComposeView: View {
    let phone: String
    let recipientName: String
    let projectTitle: String
    let onSent: (String?) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var customText: String = ""
    @State private var showingCustom = false
    @State private var selectedApp: AppChoice = .sms
    @FocusState private var customFocused: Bool

    enum AppChoice { case sms, whatsapp }

    private var firstName: String {
        recipientName.components(separatedBy: " ").first ?? recipientName
    }

    private var hasCountryCode: Bool { phone.hasPrefix("+") }

    private var cleaned: String {
        phone.components(separatedBy: CharacterSet.decimalDigits.inverted).joined()
    }

    private var templates: [(label: String, text: String)] {
        [
            ("Chat", "Hi \(firstName), Hope all is well. I was wondering if you have time for a chat this week?"),
            ("Review", "Hi \(firstName), Hope all is well. I was wondering if you've had a chance to review \(projectTitle) yet?"),
            ("Meeting", "Hi \(firstName), Hope all is well. Would love to set up a meeting if you're available?"),
        ]
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Image(systemName: "message.fill").foregroundColor(Color(red: 0.0, green: 0.65, blue: 0.8))
                Text("Send Message").font(.avenirHeadline)
                Spacer()
                Button("Cancel") { dismiss() }
                    .font(.avenirBody).foregroundColor(.white)
                    .padding(.horizontal, 16).padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Color.scriptBlue))
                    .buttonStyle(.plain)
            }
            .padding(20)
            Divider()

            // Phone
            HStack {
                Text("To").font(.avenirCaption).foregroundColor(.secondary).frame(width: 52, alignment: .trailing)
                Text(phone).font(.avenirBody).foregroundColor(.primary)
                Spacer()
            }
            .padding(.horizontal, 16).padding(.vertical, 10)
            Divider()

            // Templates
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(templates, id: \.label) { template in
                        Button {
                            send(text: template.text)
                        } label: {
                            HStack(alignment: .top, spacing: 12) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 6)
                                        .fill(Color(red: 0.0, green: 0.65, blue: 0.8).opacity(0.15))
                                        .frame(width: 28, height: 28)
                                    Image(systemName: "text.bubble.fill")
                                        .foregroundColor(Color(red: 0.0, green: 0.65, blue: 0.8))
                                        .font(.system(size: 12))
                                }
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(template.label).font(.avenirBody).foregroundColor(.primary)
                                    Text(template.text).font(.avenirCaption).foregroundColor(.secondary)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                                Spacer()
                                Image(systemName: "chevron.right").font(.caption).foregroundColor(.secondary)
                            }
                            .padding(.horizontal, 16).padding(.vertical, 12)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        Divider().padding(.leading, 56)
                    }

                    // Custom
                    if showingCustom {
                        VStack(alignment: .leading, spacing: 8) {
                            TextEditor(text: $customText)
                                .font(.avenirBody)
                                .frame(minHeight: 80)
                                .focused($customFocused)
                                .padding(8)
                                .background(RoundedRectangle(cornerRadius: 8).fill(Color.secondary.opacity(0.1)))
                            Button {
                                let t = customText.trimmingCharacters(in: .whitespacesAndNewlines)
                                if !t.isEmpty { send(text: t) }
                            } label: {
                                Text("Send Custom Message")
                                    .font(.avenirBody).foregroundColor(.white)
                                    .frame(maxWidth: .infinity).padding(.vertical, 8)
                                    .background(RoundedRectangle(cornerRadius: 8).fill(Color(red: 0.0, green: 0.65, blue: 0.8)))
                            }
                            .buttonStyle(.plain)
                            .disabled(customText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        }
                        .padding(16)
                        Divider().padding(.leading, 56)
                    } else {
                        Button {
                            showingCustom = true
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { customFocused = true }
                        } label: {
                            HStack(spacing: 12) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 6)
                                        .fill(Color.dashboardGold.opacity(0.15))
                                        .frame(width: 28, height: 28)
                                    Image(systemName: "pencil")
                                        .foregroundColor(.dashboardGold)
                                        .font(.system(size: 12))
                                }
                                Text("Write my own message").font(.avenirBody).foregroundColor(.primary)
                                Spacer()
                                Image(systemName: "chevron.right").font(.caption).foregroundColor(.secondary)
                            }
                            .padding(.horizontal, 16).padding(.vertical, 12)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        Divider().padding(.leading, 56)
                    }

                    // Skip
                    Button {
                        openApp(text: nil)
                    } label: {
                        HStack(spacing: 12) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(Color.secondary.opacity(0.15))
                                    .frame(width: 28, height: 28)
                                Image(systemName: "arrow.right")
                                    .foregroundColor(.secondary)
                                    .font(.system(size: 12))
                            }
                            Text("Open Messages app").font(.avenirBody).foregroundColor(.primary)
                            Spacer()
                            Image(systemName: "chevron.right").font(.caption).foregroundColor(.secondary)
                        }
                        .padding(.horizontal, 16).padding(.vertical, 12)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }

            Divider()

            // SMS / WhatsApp selector
            VStack(spacing: 8) {
                HStack(spacing: 12) {
                    Button { selectedApp = .sms } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "message.fill")
                            Text("SMS").font(.avenirHeadline)
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity).padding(.vertical, 10)
                        .background(RoundedRectangle(cornerRadius: 10).fill(
                            selectedApp == .sms
                                ? Color(red: 0.0, green: 0.65, blue: 0.8)
                                : Color(red: 0.0, green: 0.65, blue: 0.8).opacity(0.3)
                        ))
                        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(.white, lineWidth: selectedApp == .sms ? 2 : 0))
                    }
                    .buttonStyle(.plain)

                    if hasCountryCode {
                        Button { selectedApp = .whatsapp } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "message.fill")
                                Text("WhatsApp").font(.avenirHeadline)
                            }
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity).padding(.vertical, 10)
                            .background(RoundedRectangle(cornerRadius: 10).fill(
                                selectedApp == .whatsapp
                                    ? Color(red: 0.07, green: 0.73, blue: 0.27)
                                    : Color(red: 0.07, green: 0.73, blue: 0.27).opacity(0.5)
                            ))
                            .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(.white, lineWidth: selectedApp == .whatsapp ? 2 : 0))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 12)
            }
            .padding(.top, 8)
        }
        .frame(width: 460)
        .frame(minHeight: 480)
    }

    private func send(text: String) {
        openApp(text: text)
    }

    private func openApp(text: String?) {
        dismiss()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            switch self.selectedApp {
            case .sms:
                let smsURL: URL?
                if let messageText = text {
                    let encoded = messageText.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
                    smsURL = URL(string: "sms:\(self.phone)?body=\(encoded)")
                } else {
                    smsURL = URL(string: "sms:\(self.phone)")
                }
                if let url = smsURL { NSWorkspace.shared.open(url) }
            case .whatsapp:
                // Try WhatsApp desktop first, fall back to wa.me web
                let waAppURL: URL?
                if let text = text {
                    let encoded = text.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
                    waAppURL = URL(string: "whatsapp://send?phone=\(self.cleaned)&text=\(encoded)")
                } else {
                    waAppURL = URL(string: "whatsapp://send?phone=\(self.cleaned)")
                }
                if let appURL = waAppURL, NSWorkspace.shared.urlForApplication(toOpen: appURL) != nil {
                    NSWorkspace.shared.open(appURL)
                } else {
                    let webURL = URL(string: "https://wa.me/\(self.cleaned)")!
                    NSWorkspace.shared.open(webURL)
                }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                self.onSent(text)
            }
        }
    }
}
