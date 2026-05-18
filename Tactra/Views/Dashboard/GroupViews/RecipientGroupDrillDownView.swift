// Tactra/Views/Dashboard/Groups/RecipientGroupDrillDownView.swift — 12 Apr 2026 a22
import SwiftUI


struct RecipientGroupDrillDownView: View {
    let group: RecipientGroup
    let sortOption: DashboardSortOption
    let hInset: CGFloat
    let onBack: () -> Void
    let onSelectSubmission: (Submission) -> Void
    let onSnooze: (Submission) -> Void
    let onArchive: (Submission) -> Void
    let onDelete: (Submission) -> Void

    @State private var showingEdit = false
    @State private var showingAddSubmission = false
    @State private var activePhone: IdentifiableString? = nil
    @State private var activeEmail: IdentifiableString? = nil
    @State private var activePhoneForMessage: IdentifiableString? = nil
    @State private var showingPhonePicker = false
    @State private var showingEmailPicker = false

    private var hasPhone: Bool {
        guard let phone = group.recipient.phone else { return false }
        return !phone.split(separator: "|").filter { !$0.isEmpty }.isEmpty
    }
    private var hasEmail: Bool {
        guard let email = group.recipient.email else { return false }
        return !email.split(separator: "|").filter { !$0.isEmpty }.isEmpty
    }
    private var hasContact: Bool { hasPhone || hasEmail }

    private var tc: TimeColor {
        let earliest = group.submissions.compactMap { $0.followUpDate }.min()
        return TimeColor.forDate(earliest)
    }

    var sortedSubmissions: [Submission] {
        switch sortOption {
        case .followUp:  return group.submissions.sorted { ($0.followUpDate ?? .distantFuture) < ($1.followUpDate ?? .distantFuture) }
        case .recipient: return group.submissions.sorted { ($0.recipient?.name ?? "") < ($1.recipient?.name ?? "") }
        case .project:   return group.submissions.sorted { ($0.script?.title ?? "") < ($1.script?.title ?? "") }
        }
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 8) {
                headerPill
                ForEach(sortedSubmissions) { submission in
                    SwipeActionRow(
                        onTap: { onSelectSubmission(submission) },
                        onSnooze: { onSnooze(submission) },
                        onArchive: { onArchive(submission) },
                        onDelete: { onDelete(submission) }
                    ) {
                        AllSubmissionsRow(
                            submission: submission,
                            onSnooze: { onSnooze(submission) },
                            hInset: hInset
                        )
                    }
                }
            }
            .padding(.vertical, 8)
        }
        .sheet(isPresented: $showingEdit) {
            EditRecipientView(recipient: group.recipient)
                .presentationDetents([.large])
        }
        .sheet(isPresented: $showingAddSubmission) { AddSubmissionView(preselectedRecipient: group.recipient) }
        .sheet(item: $activePhone) { phone in
            PhoneOptionsSheet(phone: phone.value, recipientName: group.recipient.name ?? "")
                .presentationDetents([.height(360)])
                .presentationDragIndicator(.visible)
        }
        .sheet(item: $activePhoneForMessage) { phone in
            MessageOptionsSheet(
                phone: phone.value,
                recipientName: group.recipient.name ?? ""
            )
            .presentationDetents([.height(240)])
            .presentationDragIndicator(.visible)
        }
        .sheet(item: $activeEmail) { email in
            MailView(recipient: group.recipient, overrideEmail: email.value)
        }
        .sheet(isPresented: $showingPhonePicker) {
            let phoneList = (group.recipient.phone ?? "").split(separator: "|").map(String.init).filter { !$0.isEmpty }
            PhonePickerSheet(
                phones: phoneList,
                onCallSelected: { num in
                    showingPhonePicker = false
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { activePhone = IdentifiableString(num) }
                },
                onMessageSelected: { num in
                    showingPhonePicker = false
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { activePhoneForMessage = IdentifiableString(num) }
                }
            )
            .presentationDetents([.medium])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showingEmailPicker) {
            let emailList = (group.recipient.email ?? "").split(separator: "|").map(String.init).filter { !$0.isEmpty }
            EmailPickerSheet(emails: emailList) { addr in
                showingEmailPicker = false
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { activeEmail = IdentifiableString(addr) }
            }
            .presentationDetents([.medium])
            .presentationDragIndicator(.visible)
        }
    }

    @ViewBuilder
    private var headerPill: some View {
        HStack(spacing: 0) {
            // Left — back
            Image(systemName: "chevron.left")
                .font(.system(size: 28, weight: .semibold))
                .foregroundColor(.white)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
                .onTapGesture { onBack() }

            // Centre — name + company + contact icons
            VStack(alignment: .leading, spacing: 8) {
                Text(group.recipient.name ?? "Unknown")
                    .font(.avenirHeadline)
                    .foregroundColor(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                if let company = group.recipient.company, !company.isEmpty {
                    Text(company)
                        .font(.avenirCaption)
                        .foregroundColor(.white.opacity(0.75))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
                if hasContact {
                    HStack(spacing: 16) {
                        if hasPhone {
                            Button {
                                let phoneList = (group.recipient.phone ?? "").split(separator: "|").map(String.init).filter { !$0.isEmpty }
                                if phoneList.count > 1 {
                                    showingPhonePicker = true
                                }
                                else { activePhone = IdentifiableString(phoneList.first ?? "") }
                            } label: {
                                ZStack {
                                    Circle().fill(Color.green.opacity(0.25)).frame(width: 34, height: 34)
                                    Image(systemName: "phone.fill").foregroundColor(.green).font(.system(size: 14))
                                }
                            }
                            .buttonStyle(.plain)
                            Button {
                                let phoneList = (group.recipient.phone ?? "").split(separator: "|").map(String.init).filter { !$0.isEmpty }
                                if phoneList.count > 1 {
                                    showingPhonePicker = true
                                } else {
                                    activePhoneForMessage = IdentifiableString(phoneList.first ?? "")
                                }
                            } label: {
                                ZStack {
                                    Circle().fill(Color(red: 0.0, green: 0.65, blue: 0.8).opacity(0.25)).frame(width: 34, height: 34)
                                    Image(systemName: "message.fill").foregroundColor(Color(red: 0.0, green: 0.65, blue: 0.8)).font(.system(size: 14))
                                }
                            }
                            .buttonStyle(.plain)
                        }
                        if hasEmail {
                            Button {
                                let emailList = (group.recipient.email ?? "").split(separator: "|").map(String.init).filter { !$0.isEmpty }
                                if emailList.count > 1 { showingEmailPicker = true }
                                else { activeEmail = IdentifiableString(emailList.first ?? "") }
                            } label: {
                                ZStack {
                                    Circle().fill(Color.blue.opacity(0.25)).frame(width: 34, height: 34)
                                    Image(systemName: "envelope.fill").foregroundColor(.blue).font(.system(size: 14))
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.leading, 12)
            .padding(.trailing, 8)

            // Right — Add + Edit
            VStack(spacing: 4) {
                Button { showingAddSubmission = true } label: {
                    Text("Add")
                        .font(.avenirCaption)
                        .foregroundColor(.black)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(Color.white))
                }
                .buttonStyle(.plain)
                Button { showingEdit = true } label: {
                    Text("Edit")
                        .font(.avenirCaption)
                        .foregroundColor(.black)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(Color.white))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 24)
                .fill(Color(white: 0.2))
                .shadow(color: .black.opacity(0.3), radius: 4, x: 0, y: 2)
        )
        .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(Color.white.opacity(0.6), lineWidth: 1.5))
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .padding(.horizontal, hInset)
    }
}
