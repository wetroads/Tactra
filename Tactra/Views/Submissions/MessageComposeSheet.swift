// Tactra/Views/Submissions/MessageComposeSheet.swift — 12 Apr 2026 a10
import SwiftUI

struct MessageComposeSheet: View {
    let phone: String
    let recipientName: String
    let projectTitle: String
    let onSend: (URL, String?) -> Void  // Parent handles URL open + prompt

    @Environment(\.dismiss) private var dismiss
    @State private var customText: String = ""
    @State private var showingCustom: Bool = false
    @FocusState private var customFocused: Bool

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
        NavigationStack {
            VStack(spacing: 0) {
                // Phone pill
                Text(phone)
                    .font(.avenirCaption)
                    .foregroundColor(.secondary)
                    .padding(.top, 20)
                    .padding(.bottom, 16)

                Divider()

                ScrollView {
                    VStack(spacing: 0) {
                        if !showingCustom {
                            // Templates
                            ForEach(templates, id: \.label) { template in
                                Button {
                                    send(text: template.text)
                                } label: {
                                    HStack(alignment: .top, spacing: 16) {
                                        ZStack {
                                            RoundedRectangle(cornerRadius: 8)
                                                .fill(Color(red: 0.0, green: 0.65, blue: 0.8).opacity(0.15))
                                                .frame(width: 32, height: 32)
                                            Image(systemName: "text.bubble.fill")
                                                .foregroundColor(Color(red: 0.0, green: 0.65, blue: 0.8))
                                                .font(.system(size: 14))
                                        }
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(template.label)
                                                .font(.avenirBody)
                                                .foregroundColor(.primary)
                                            Text(template.text)
                                                .font(.avenirCaption)
                                                .foregroundColor(.secondary)
                                                .fixedSize(horizontal: false, vertical: true)
                                        }
                                        Spacer()
                                        Image(systemName: "chevron.right")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                    .padding(.horizontal, 20)
                                    .padding(.vertical, 14)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                Divider().padding(.leading, 56)
                            }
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
                                        .font(.avenirBody)
                                        .foregroundColor(.white)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 10)
                                        .background(RoundedRectangle(cornerRadius: 10).fill(Color(red: 0.0, green: 0.65, blue: 0.8)))
                                }
                                .buttonStyle(.plain)
                                .disabled(customText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                            }
                            .padding(.horizontal, 20)
                            .padding(.vertical, 14)
                            Divider().padding(.leading, 56)
                        } else {
                            Button {
                                showingCustom = true
                                DispatchQueue.main.async {
                                    customFocused = true
                                }
                            } label: {
                                HStack(spacing: 16) {
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 8)
                                            .fill(Color.dashboardGold.opacity(0.15))
                                            .frame(width: 32, height: 32)
                                        Image(systemName: "pencil")
                                            .foregroundColor(.dashboardGold)
                                            .font(.system(size: 14))
                                    }
                                    Text("Write my own message")
                                        .font(.avenirBody)
                                        .foregroundColor(.primary)
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                .padding(.horizontal, 20)
                                .padding(.vertical, 14)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            Divider().padding(.leading, 56)
                        }

                        // Skip
                        Button {
                            buildAndSend(text: nil)
                        } label: {
                            HStack(spacing: 16) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(Color.secondary.opacity(0.15))
                                        .frame(width: 32, height: 32)
                                    Image(systemName: "arrow.right")
                                        .foregroundColor(.secondary)
                                        .font(.system(size: 14))
                                }
                                Text("Open Messages app")
                                    .font(.avenirBody)
                                    .foregroundColor(.primary)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            .padding(.horizontal, 20)
                            .padding(.vertical, 14)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        Divider()
                    }
                }

                if !showingCustom {
                    // SMS / WhatsApp selector at bottom
                    VStack(spacing: 12) {
                        Divider()
                        HStack(spacing: 12) {
                            Button {
                                selectedApp = .sms
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: "message.fill")
                                    Text("SMS")
                                        .font(.avenirHeadline)
                                }
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(RoundedRectangle(cornerRadius: 12).fill(
                                    selectedApp == .sms
                                        ? Color(red: 0.0, green: 0.65, blue: 0.8)
                                        : Color(red: 0.0, green: 0.65, blue: 0.8).opacity(0.3)
                                ))
                                .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(.white, lineWidth: selectedApp == .sms ? 2 : 0))
                            }
                            .buttonStyle(.plain)

                            if hasCountryCode {
                                Button {
                                    selectedApp = .whatsapp
                                } label: {
                                    HStack(spacing: 8) {
                                        Image(systemName: "message.fill")
                                        Text("WhatsApp")
                                            .font(.avenirHeadline)
                                    }
                                    .foregroundColor(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                                    .background(RoundedRectangle(cornerRadius: 12).fill(
                                        selectedApp == .whatsapp
                                            ? Color(red: 0.07, green: 0.73, blue: 0.27)
                                            : Color(red: 0.07, green: 0.73, blue: 0.27).opacity(0.5)
                                    ))
                                    .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(.white, lineWidth: selectedApp == .whatsapp ? 2 : 0))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 8)
                    }
                }
            }
            .navigationTitle("Send Message")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .font(.avenirBody)
                        .buttonStyle(.borderedProminent)
                        .buttonBorderShape(.capsule)
                        .tint(.scriptBlue)
                }
            }
        }
    }

    enum AppChoice { case sms, whatsapp }
    @State private var selectedApp: AppChoice = .sms

    private func send(text: String) {
        UIPasteboard.general.string = text
        buildAndSend(text: text)
    }

    private func buildAndSend(text: String?) {
        let url: URL?
        switch selectedApp {
        case .sms:
            if let text = text {
                let encoded = text.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
                url = URL(string: "sms:\(phone)&body=\(encoded)")
            } else {
                url = URL(string: "sms:\(phone)")
            }
        case .whatsapp:
            if let text = text {
                let encoded = text.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
                url = URL(string: "whatsapp://send?phone=\(cleaned)&text=\(encoded)")
            } else {
                url = URL(string: "whatsapp://send?phone=\(cleaned)")
            }
        }
        if let url = url {
            dismiss()
            onSend(url, text)
        } else {
            dismiss()
        }
    }
}
