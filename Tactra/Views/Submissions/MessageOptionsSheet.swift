// Tactra/Views/Submissions/MessageOptionsSheet.swift — 11 Apr 2026 a2
import SwiftUI

struct MessageOptionsSheet: View {
    let phone: String
    var recipientName: String = ""

    @Environment(\.dismiss) private var dismiss

    private var hasCountryCode: Bool { phone.hasPrefix("+") }

    private var cleaned: String {
        phone.components(separatedBy: CharacterSet.decimalDigits.inverted).joined()
    }

    var body: some View {
        VStack(spacing: 0) {
            Text(phone)
                .font(.avenirCaption)
                .foregroundColor(.secondary)
                .padding(.top, 20)
                .padding(.bottom, 16)

            Divider()

            messageOptionRow(icon: "message.fill", color: Color(red: 0.0, green: 0.65, blue: 0.8), label: "SMS") {
                if let url = URL(string: "sms:\(phone)") {
                    UIApplication.shared.open(url)
                }
                dismiss()
            }

            Divider().padding(.leading, 56)

            if hasCountryCode {
                messageOptionRow(icon: "logo.whatsapp", color: Color(red: 0.07, green: 0.73, blue: 0.27), label: "WhatsApp") {
                    if let url = URL(string: "whatsapp://send?phone=\(cleaned)") {
                        UIApplication.shared.open(url)
                    }
                    dismiss()
                }
            } else {
                HStack(spacing: 16) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color.secondary.opacity(0.3))
                            .frame(width: 32, height: 32)
                        Image(systemName: "message.fill")
                            .foregroundColor(.secondary)
                            .font(.system(size: 15))
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text("WhatsApp")
                            .font(.avenirBody)
                            .foregroundColor(.secondary)
                        Text("Add country code to phone number (e.g. +61)")
                            .font(.avenirCaption)
                            .foregroundColor(.secondary.opacity(0.7))
                    }
                    Spacer()
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 14)
            }

            Divider()

            Button {
                dismiss()
            } label: {
                Text("Cancel")
                    .font(.avenirBody)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
            }
            .buttonStyle(.plain)
        }
    }

    private func messageOptionRow(icon: String, color: Color, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 16) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(color.opacity(0.15))
                        .frame(width: 32, height: 32)
                    Image(systemName: icon)
                        .foregroundColor(color)
                        .font(.system(size: 15))
                }
                Text(label)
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
    }
}
