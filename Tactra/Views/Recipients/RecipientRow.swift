// Tactra/Views/Recipients/RecipientRow.swift — 11 Apr 2026 a3
import SwiftUI

struct RecipientRow: View {
    let recipient: Recipient
    @State private var showingMessageSheet = false
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            RecipientAvatarView(recipient: recipient, size: 48)

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(recipient.name ?? "Unknown")
                        .font(.avenirHeadline)
                    if recipient.type == "contact" {
                        Image(systemName: "person.crop.square")
                            .font(.avenirCaption)
                            .foregroundStyle(.blue)
                    }
                }

                Text(recipient.type?.capitalized ?? "Unknown")
                    .font(.avenirSubheadline)
                    .foregroundStyle(.secondary)

                HStack(spacing: 12) {
                    if let phone = recipient.phone, !phone.isEmpty {
                        Button {
                            if let url = URL(string: "tel://\(phone)") {
                                UIApplication.shared.open(url)
                            }
                        } label: {
                            Image(systemName: "phone.circle.fill")
                                .foregroundStyle(.green)
                        }
                        .buttonStyle(.plain)

                        Button {
                            showingMessageSheet = true
                        } label: {
                            Image(systemName: "message.circle.fill")
                                .foregroundStyle(Color(red: 0.0, green: 0.65, blue: 0.8))
                        }
                        .buttonStyle(.plain)
                        .sheet(isPresented: $showingMessageSheet) {
                            MessageOptionsSheet(
                                phone: phone,
                                recipientName: recipient.name ?? ""
                            )
                            .presentationDetents([.height(240)])
                            .presentationDragIndicator(.visible)
                        }
                    }

                    if let email = recipient.email, !email.isEmpty {
                        Button {
                            if let url = URL(string: "mailto:\(email)") {
                                UIApplication.shared.open(url)
                            }
                        } label: {
                            Image(systemName: "envelope.circle.fill")
                                .foregroundStyle(.blue)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .font(.avenirTitle3)
            }
        }
    }
}










