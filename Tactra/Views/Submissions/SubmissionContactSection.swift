import SwiftUI

struct SubmissionContactSection: View {
    let recipient: Recipient
    @Binding var showingMailComposer: Bool
    
    var body: some View {
        Section(header: Text("Contact").font(.avenirBody)) {
            if let phone = recipient.phone, !phone.isEmpty {
                Button {
                    if let url = URL(string: "tel://\(phone)") {
                        UIApplication.shared.open(url)
                    }
                } label: {
                    HStack {
                        Image(systemName: "phone.fill")
                            .frame(width: 24)
                            .foregroundStyle(.green)
                        Text(phone)
                            .font(.avenirBody)
                        Spacer()
                        Image(systemName: "arrow.up.forward")
                            .font(.avenirCaption)
                            .foregroundStyle(.secondary)
                    }
                }
                .buttonStyle(.plain)
            }
            
            if let email = recipient.email, !email.isEmpty {
                Button {
                    showingMailComposer = true
                } label: {
                    HStack {
                        Image(systemName: "envelope.fill")
                            .frame(width: 24)
                            .foregroundStyle(.blue)
                        Text(email)
                            .font(.avenirBody)
                        Spacer()
                        Image(systemName: "arrow.up.forward")
                            .font(.avenirCaption)
                            .foregroundStyle(.secondary)
                    }
                }
                .buttonStyle(.plain)
            }
        }
    }
}
