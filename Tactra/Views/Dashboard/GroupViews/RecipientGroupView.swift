// Tactra/Views/Dashboard/Groups/RecipientGroupView.swift — 12 Apr 2026 a23
import SwiftUI

import SwiftData
import MessageUI

struct RecipientGroupView: View {
    let group: RecipientGroup
    let isExpanded: Bool
    let sortOption: DashboardSortOption
    let index: Int
    let totalCount: Int
    let hInset: CGFloat
    let onToggle: () -> Void
    let onSelectSubmission: (Submission) -> Void
    let onSnooze: (Submission) -> Void
    let onArchive: (Submission) -> Void
    let onDelete: (Submission) -> Void
    @State private var showingEdit = false
    @State private var showingAddSubmission = false
    @State private var showingDeleteRecipient = false
    @State private var activePhone: IdentifiableString? = nil
    @State private var activeEmail: IdentifiableString? = nil
    @State private var activePhoneForMessage: IdentifiableString? = nil
    @State private var showingPhonePicker = false
    @State private var showingEmailPicker = false
    @State private var phonePickerForCall = true
    @Environment(\.modelContext) private var modelContext
    @State private var showingDeleteConfirm = false

    // Colour based on the earliest upcoming follow-up across all submissions in this group
    private var tc: TimeColor {
        let earliest = group.submissions
            .compactMap { $0.followUpDate }
            .min()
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
        Section {
            SwipeActionRow(
                onTap: {
                    if group.submissions.isEmpty {
                        showingEdit = true
                    } else {
                        onToggle()
                    }
                },
                onSnooze: nil,
                onArchive: nil,
                onDelete: { showingDeleteRecipient = true }
            ) {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(group.recipient.name ?? "Unknown")
                            .font(.avenirHeadline)
                            .foregroundColor(tc.text)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                        if let company = group.recipient.company, !company.isEmpty {
                            Text(company)
                                .font(.avenirCaption)
                                .foregroundColor(tc.text.opacity(0.75))
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                        }
                        HStack(spacing: 12) {
                            if let emailField = group.recipient.email, !emailField.isEmpty {
                                let emailList = emailField.split(separator: "|").map(String.init).filter { !$0.isEmpty }
                                Button {
                                    if emailList.count > 1 {
                                        showingEmailPicker = true
                                    } else {
                                        activeEmail = IdentifiableString(emailList.first ?? "")
                                    }
                                } label: {
                                    Image(systemName: "envelope.fill")
                                        .font(.system(size: 14))
                                        .foregroundColor(.white)
                                        .frame(width: 28, height: 28)
                                        .background(Circle().fill(Color.scriptBlue))
                                }
                                .buttonStyle(.plain)
                            }
                            if let phoneField = group.recipient.phone, !phoneField.isEmpty {
                                let phoneList = phoneField.split(separator: "|").map(String.init).filter { !$0.isEmpty }
                                Button {
                                    if phoneList.count > 1 {
                                        phonePickerForCall = true
                                        showingPhonePicker = true
                                    } else {
                                        activePhone = IdentifiableString(phoneList.first ?? "")
                                    }
                                } label: {
                                    Image(systemName: "phone.fill")
                                        .font(.system(size: 14))
                                        .foregroundColor(.white)
                                        .frame(width: 28, height: 28)
                                        .background(Circle().fill(Color.recipientGreen))
                                }
                                .buttonStyle(.plain)
                                Button {
                                    if phoneList.count > 1 {
                                        phonePickerForCall = false
                                        showingPhonePicker = true
                                    } else {
                                        activePhoneForMessage = IdentifiableString(phoneList.first ?? "")
                                    }
                                } label: {
                                    Image(systemName: "message.fill")
                                        .font(.system(size: 14))
                                        .foregroundColor(.white)
                                        .frame(width: 28, height: 28)
                                        .background(Circle().fill(Color(red: 0.0, green: 0.65, blue: 0.8)))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.top, 2)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .layoutPriority(1)

                    Text("\(group.submissions.count)")
                        .font(.avenirHeadline)
                        .foregroundColor(tc.text)
                        .frame(minWidth: 32)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(tc.text.opacity(0.2)))
                        .fixedSize()

                    VStack(spacing: 4) {
                        Button {
                            showingAddSubmission = true
                        } label: {
                            Text("Add")
                                .font(.avenirCaption)
                                .foregroundColor(.black)
                                .frame(minWidth: 44)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(Capsule().fill(Color.white))
                        }
                        .buttonStyle(.plain)

                        Button {
                            showingEdit = true
                        } label: {
                            Text("Edit")
                                .font(.avenirCaption)
                                .foregroundColor(.black)
                                .frame(minWidth: 44)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(Capsule().fill(Color.white))
                        }
                        .buttonStyle(.plain)
                    }

                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.avenirCaption)
                        .foregroundColor(tc.text.opacity(0.7))
                        .padding(.leading, 4)
                }
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 24)
                        .fill(tc.background)
                        .shadow(color: tc.background.opacity(0.3), radius: 4, x: 0, y: 2)
                )
                .clipShape(RoundedRectangle(cornerRadius: 24))
                .padding(.horizontal, hInset)
            }
            .sheet(isPresented: $showingEdit) {
                EditRecipientView(recipient: group.recipient)
            }
            .sheet(isPresented: $showingAddSubmission) {
                AddSubmissionView(preselectedRecipient: group.recipient)
            }
            .sheet(item: $activeEmail) { email in
                if MFMailComposeViewController.canSendMail() {
                    MailView(recipient: group.recipient, overrideEmail: email.value)
                }
            }
            .sheet(item: $activePhone) { phone in
                PhoneOptionsSheet(
                    phone: phone.value,
                    recipientName: group.recipient.name ?? "",
                    recipientID: group.recipient.persistentModelID.hashValue.description
                )
                .presentationDetents([.medium])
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
            .sheet(isPresented: $showingPhonePicker) {
                if let phoneField = group.recipient.phone {
                    let phoneList = phoneField.split(separator: "|").map(String.init).filter { !$0.isEmpty }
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
            }
            .sheet(isPresented: $showingEmailPicker) {
                if let emailField = group.recipient.email {
                    let emailList = emailField.split(separator: "|").map(String.init).filter { !$0.isEmpty }
                    EmailPickerSheet(emails: emailList) { addr in
                        showingEmailPicker = false
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { activeEmail = IdentifiableString(addr) }
                    }
                    .presentationDetents([.medium])
                    .presentationDragIndicator(.visible)
                }
            }
            .sheet(isPresented: $showingDeleteRecipient) {
                DeleteConfirmSheet(
                    title: "Delete Recipient",
                    message: "Delete \(group.recipient.name ?? "this recipient") and all their submissions?",
                    detail: "This cannot be undone.",
                    icon: "person.fill",
                    onDelete: {
                        modelContext.delete(group.recipient)
                        try? modelContext.save()
                    }
                )
                .presentationDetents([.height(320)])
                .presentationDragIndicator(.visible)
            }

            if isExpanded {
                ForEach(sortedSubmissions) { submission in
                    SwipeActionRow(
                        onTap: { onSelectSubmission(submission) },
                        onSnooze: { onSnooze(submission) },
                        onArchive: { onArchive(submission) },
                        onDelete: { onDelete(submission) }
                    ) {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(submission.script?.title ?? "Untitled")
                                        .font(.avenirHeadline)
                                        .foregroundColor(.scriptBlue)
                                        .lineLimit(1)
                                    HStack(spacing: 8) {
                                        RecipientAvatarView(
                                            photoData: submission.recipient?.photoData,
                                            name: submission.recipient?.name ?? "Unknown",
                                            size: 24
                                        )
                                        Text(submission.recipient?.name ?? "Unknown")
                                            .font(.avenirSubheadline)
                                            .foregroundColor(.secondary)
                                    }
                                }
                                Spacer()
                                Text(submission.statusDisplayName)
                                    .font(.avenirCaption)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Capsule().fill(submission.statusColor))
                                    .foregroundColor(.white)
                            }
                            HStack {
                                Spacer()
                                if let followUpDate = submission.followUpDate {
                                    let subTC = TimeColor.forDate(followUpDate)
                                    let isOD = followUpDate <= Date()
                                    let days = Calendar.current.dateComponents([.day],
                                        from: Calendar.current.startOfDay(for: Date()),
                                        to: Calendar.current.startOfDay(for: followUpDate)).day ?? 0
                                    let label = isOD ? "Overdue" : days == 0 ? "Today" : "\(days) days"
                                    Label(label, systemImage: isOD ? "exclamationmark.triangle.fill" : "clock")
                                        .font(.avenirCaption)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(Capsule().fill(subTC.background))
                                        .foregroundColor(subTC.text)
                                }
                            }
                        }
                        .padding()
                        .background(RoundedRectangle(cornerRadius: 16).fill(.ultraThinMaterial)
                            .shadow(color: .black.opacity(0.05), radius: 5, x: 0, y: 2))
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.3), lineWidth: 1))
                    }
                }
            }
        }
    }
}
