// TactraMac/Views/Settings/MacHelpPanelView.swift — 12 Apr 2026 mac a8
import SwiftUI

// MARK: - Models

struct HelpSection: Identifiable {
    let id = UUID()
    let title: String
    let icon: String
    let color: Color
    let items: [HelpItem]
}

struct HelpItem: Identifiable {
    let id = UUID()
    let question: String
    let answer: String
}

struct MacHelpPanelView: View {

    private var versionString: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }

    private var buildString: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? ""
    }

    @State private var showingEmailUs = false

    let helpSections = [
        HelpSection(
            title: "Getting Started",
            icon: "rocket.fill",
            color: .scriptBlue,
            items: [
                HelpItem(question: "Adding a Project", answer: "Click 'New Project' in the toolbar. Enter the title and select a format (Feature, TV, Short, Package, Pitch Deck, or Query). You can't have two projects with identical title and format."),
                HelpItem(question: "Adding a Recipient", answer: "Click 'New Recipient' in the toolbar. Enter the name, set the recipient type, and optionally add a photo. You can add multiple email addresses and phone numbers — tap the Email or Phone row to add the first entry, then use + on the last entry to add more. If a recipient with the same name already exists you'll be warned."),
                HelpItem(question: "Creating a Submission", answer: "Click 'New Submission' in the toolbar. Select a project and recipient, then set the method, status, and follow-up date. You can also add a submission directly from a project or recipient's detail panel."),
                HelpItem(question: "Adding New Projects or Recipients on the Fly", answer: "When creating a submission, if the project or recipient doesn't exist yet, click the field and choose 'Add New Project' or 'Add New Recipient' from the top of the picker sheet. After saving it's automatically selected for your submission.")
            ]
        ),
        HelpSection(
            title: "Navigation",
            icon: "sidebar.left",
            color: .orange,
            items: [
                HelpItem(question: "Sidebar", answer: "Use the sidebar to navigate between views. The Tactra section contains Submissions, Projects, Status, Time, and Recipients. Utilities and Account sections are below."),
                HelpItem(question: "Submissions View", answer: "Shows all active submissions colour-coded by follow-up urgency — red for overdue, orange for today, yellow for tomorrow, blue for this week, green for next week, purple for this month, and teal for next month. Use the sort picker to order by Follow Up, Recipient, or Project."),
                HelpItem(question: "Projects & Recipients Views", answer: "Lists all your projects or recipients sorted by urgency — most urgent at the top. Recipient rows now show the contact photo when one has been added. Tap any row to open an accordion below showing details and action buttons (New Submission, Edit, Email, Call, Message, Delete). If a recipient has multiple phone numbers or email addresses, clicking Call, Message, or Email shows a picker to choose which to use. If the project or recipient has 2 or more submissions they also appear in the right detail panel."),
                HelpItem(question: "Status & Time Views", answer: "Groups submissions by status or time period. Headers are colour-coded by their most urgent submission. Tap a header to open its submissions in the right panel — or directly if there's only one. Tap the header again to close."),
                HelpItem(question: "Toolbar Buttons", answer: "New Submission, New Project, and New Recipient buttons are always available in the toolbar when your subscription allows editing.")
            ]
        ),
        HelpSection(
            title: "Managing Submissions",
            icon: "tray.full",
            color: .dashboardGold,
            items: [
                HelpItem(question: "Editing a Submission", answer: "Click any submission row to open the edit panel. If the recipient has a photo, it appears in the header beside the project title. Make your changes and click Save. Every status change is automatically recorded in the timeline."),
                HelpItem(question: "Follow-up Date", answer: "Set your follow-up date using the date picker in the edit panel. Notifications reschedule automatically when you save."),
                HelpItem(question: "Archiving", answer: "Use the Archive button inside the submission edit panel. A confirmation dialog appears before archiving. Archived submissions move to the Archive section in the sidebar."),
                HelpItem(question: "Deleting", answer: "Use the Delete button inside the submission edit panel. A confirmation dialog appears before permanently removing the submission. This cannot be undone."),
                HelpItem(question: "Submission Timeline", answer: "The timeline inside each submission shows a full history of status changes, notes, and responses.")
            ]
        ),
        HelpSection(
            title: "Notifications & Dock Badge",
            icon: "bell.fill",
            color: .red,
            items: [
                HelpItem(question: "When Do Notifications Fire?", answer: "Follow-up notifications fire at 9:00 AM on the day your follow-up is due. If you set a same-day time, the notification fires at that exact time."),
                HelpItem(question: "Updating Notifications", answer: "Notifications update automatically whenever you change a follow-up date or archive a submission. You don't need to do anything manually."),
                HelpItem(question: "Dock Badge", answer: "The Tactra Dock icon displays a badge count showing the number of overdue follow-ups. It updates automatically on launch and whenever your submissions change. Make sure Badges are enabled for Tactra in System Settings → Notifications.")
            ]
        ),
        HelpSection(
            title: "iCloud Sync",
            icon: "icloud.fill",
            color: .scriptBlue,
            items: [
                HelpItem(question: "How Sync Works", answer: "Tactra uses iCloud to keep your data in sync across Mac, iPhone, and iPad. Changes made on any device appear on the others automatically."),
                HelpItem(question: "Enabling iCloud", answer: "Make sure you're signed into iCloud on your Mac and that Tactra has iCloud access enabled in System Settings → Apple ID → iCloud."),
                HelpItem(question: "Sync Delays", answer: "iCloud sync typically happens within a few seconds. If a change doesn't appear immediately, wait a moment or switch away and back to the relevant view to trigger a refresh.")
            ]
        ),
        HelpSection(
            title: "Plans & Limits",
            icon: "star.fill",
            color: .dashboardGold,
            items: [
                HelpItem(question: "Free Plan", answer: "Includes 1 project, 1 recipient, and 1 submission. Great for trying the app before committing."),
                HelpItem(question: "Lite Plan", answer: "Includes 2 projects, 4 recipients, and 8 submissions. Good for writers with a focused slate."),
                HelpItem(question: "Standard Plan", answer: "Unlimited projects, recipients, and submissions on iPhone. iPad editing is limited. Mac access is read-only on Standard."),
                HelpItem(question: "All Platforms Plan", answer: "Full editing on Mac, iPhone, and iPad. Includes archive, reports, custom statuses, and calendar integration. Required for Mac editing."),
                HelpItem(question: "What Happens If I Downgrade?", answer: "Your data is always preserved — nothing is ever deleted when you downgrade. The Mac switches to browse-only mode if your plan no longer includes Mac editing."),
                HelpItem(question: "Restoring Purchases", answer: "If your subscription isn't showing, go to the Subscription section in the sidebar and click 'Restore Purchases'.")
            ]
        ),
        HelpSection(
            title: "Data Management",
            icon: "square.and.arrow.up.fill",
            color: .purple,
            items: [
                HelpItem(question: "Backup & Restore", answer: "Go to Utilities → Backup & Restore to save a backup of your data. You can export the backup file to iCloud Drive or any location using the share sheet."),
                HelpItem(question: "Exporting Data", answer: "In the Submissions view, use the Export button to save your submissions as a file. The export requires the file access entitlement and will prompt you to choose a save location."),
                HelpItem(question: "Archive", answer: "Archived submissions are kept indefinitely in the Archive section. They can be restored or permanently deleted at any time."),
                HelpItem(question: "Custom Statuses", answer: "Create your own submission statuses in Utilities → Custom Statuses. Custom statuses sync via iCloud and are available across all your devices.")
            ]
        )
    ]

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                ForEach(Array(helpSections.enumerated()), id: \.element.id) { index, section in
                    MacHelpSectionView(section: section, expandedByDefault: index == 0)
                }

                // Feedback & Support
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "envelope.fill")
                            .font(.title3)
                            .foregroundColor(.blue)
                            .frame(width: 32)
                        Text("Feedback & Support")
                            .font(.avenirHeadline)
                            .foregroundColor(.primary)
                        Spacer()
                    }
                    .padding()
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(.ultraThinMaterial)
                    )

                    LazyVStack(spacing: 8) {
                        Button {
                            showingEmailUs = true
                        } label: {
                            MacHelpLinkRow(icon: "envelope.fill", color: .blue, title: "Email Us", subtitle: "info@jbhentertainment.com")
                        }
                        .buttonStyle(.plain)
                        .sheet(isPresented: $showingEmailUs) {
                            MacHelpEmailComposeView()
                        }
                    }
                    .padding(.leading, 40)
                }
                .padding(.horizontal, 16)

                // About
                VStack(alignment: .leading, spacing: 8) {
                    Label("Tactra", systemImage: "doc.text.magnifyingglass")
                        .font(.avenirHeadline)
                        .foregroundColor(.dashboardGold)
                    Text("Version \(versionString) (\(buildString))")
                        .font(.avenirSubheadline)
                        .foregroundColor(.secondary)
                    Divider().padding(.vertical, 4)
                    Text("© JBH Entertainment 2026")
                        .font(.avenirCaption)
                        .foregroundColor(.secondary)
                    Text("Built by screenwriters, for the industry.")
                        .font(.avenirCaption)
                        .foregroundColor(.secondary)
                        .italic()
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 12).fill(.ultraThinMaterial))
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
            .padding(.vertical, 16)
        }
        .navigationTitle("Help & FAQ")
    }
}

// MARK: - Section View

struct MacHelpSectionView: View {
    let section: HelpSection
    var expandedByDefault: Bool = false
    @State private var isExpanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button(action: { withAnimation { isExpanded.toggle() } }) {
                HStack {
                    Image(systemName: section.icon)
                        .font(.title3)
                        .foregroundColor(section.color)
                        .frame(width: 32)
                    Text(section.title)
                        .font(.avenirHeadline)
                        .foregroundColor(.primary)
                    Spacer()
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.avenirCaption)
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(Color.secondary.opacity(0.1)))
                }
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(.ultraThinMaterial)
                )
            }
            .buttonStyle(.plain)
            .onAppear { if expandedByDefault { isExpanded = true } }

            if isExpanded {
                LazyVStack(spacing: 8) {
                    ForEach(section.items) { item in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(item.question)
                                .font(.avenirHeadline)
                                .foregroundColor(section.color)
                            Text(item.answer)
                                .font(.avenirSubheadline)
                                .foregroundColor(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 10)
                                .fill(Color.primary.opacity(0.04))
                        )
                    }
                }
                .padding(.leading, 40)
            }
        }
        .padding(.horizontal, 16)
    }
}

// MARK: - Mac Help Email Compose View

struct MacHelpEmailComposeView: View {
    @Environment(\.dismiss) private var dismiss

    private let toAddress = "info@jbhentertainment.com"
    private let subject = "Question about Tactra"
    @State private var bodyText = "\n\nI have a question about the app:\n\n\n\n"

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Image(systemName: "envelope.fill")
                    .foregroundColor(.scriptBlue)
                Text("Email Us")
                    .font(.avenirHeadline)
                Spacer()
                Button("Cancel") { dismiss() }
                    .font(.avenirBody)
                    .foregroundColor(.secondary)
                    .buttonStyle(.plain)
            }
            .padding(20)

            Divider()

            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    Text("To")
                        .font(.avenirCaption).foregroundColor(.secondary)
                        .frame(width: 52, alignment: .trailing)
                    Text(toAddress)
                        .font(.avenirBody).foregroundColor(.primary)
                    Spacer()
                }
                .padding(.horizontal, 16).padding(.vertical, 10)

                Divider().padding(.leading, 76)

                HStack(spacing: 8) {
                    Text("Subject")
                        .font(.avenirCaption).foregroundColor(.secondary)
                        .frame(width: 52, alignment: .trailing)
                    Text(subject)
                        .font(.avenirBody).foregroundColor(.primary)
                    Spacer()
                }
                .padding(.horizontal, 16).padding(.vertical, 10)
            }

            Divider()

            TextEditor(text: $bodyText)
                .font(.avenirBody)
                .padding(16)
                .frame(minHeight: 200)

            Divider()

            VStack(spacing: 8) {
                Button {
                    openInMail()
                    dismiss()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "arrow.up.forward.app")
                        Text("Open in Mail to Send")
                    }
                    .font(.avenirHeadline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Color.scriptBlue))
                    .contentShape(RoundedRectangle(cornerRadius: 8))
                }
                .buttonStyle(.plain)

                Button { dismiss() } label: {
                    Text("Cancel")
                        .font(.avenirBody).foregroundColor(.secondary)
                        .frame(maxWidth: .infinity).padding(.vertical, 10)
                        .contentShape(RoundedRectangle(cornerRadius: 8))
                }
                .buttonStyle(.plain)
            }
            .padding(16)
        }
        .frame(minWidth: 520, minHeight: 440)
    }

    private func openInMail() {
        let allowedChars = CharacterSet.urlQueryAllowed.subtracting(CharacterSet(charactersIn: "+&="))
        let encSubject = subject.addingPercentEncoding(withAllowedCharacters: allowedChars) ?? ""
        let encBody = bodyText.addingPercentEncoding(withAllowedCharacters: allowedChars) ?? ""
        let urlString = "mailto:\(toAddress)?subject=\(encSubject)&body=\(encBody)"
        if let url = URL(string: urlString) {
            NSWorkspace.shared.open(url)
        }
    }
}


struct MacHelpLinkRow: View {
    let icon: String
    let color: Color
    let title: String
    let subtitle: String

    var body: some View {
        HStack {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(color)
                .frame(width: 32)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.avenirHeadline)
                    .foregroundColor(.primary)
                Text(subtitle)
                    .font(.avenirCaption)
                    .foregroundColor(.secondary)
            }
            Spacer()
            Image(systemName: "arrow.up.right")
                .font(.avenirCaption)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(Color.primary.opacity(0.04))
        )
    }
}
