// Tactra/Views/Utils/HelpView.swift — 12 Apr 2026 a10
import SwiftUI
import MessageUI

struct HelpView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var showingBugReport = false
    @State private var showingSuggestion = false
    @State private var showingEmailUs = false

    private var versionString: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }

    private var buildString: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? ""
    }

    let helpSections = [
        HelpSection(
            title: "Getting Started",
            icon: "rocket.fill",
            color: .scriptBlue,
            items: [
                HelpItem(question: "Adding a Project", answer: "Tap the Projects tab, then the + button. Enter the title and select a format (Feature, TV, Short, Package, Pitch Deck, or Query). If a project with the same title already exists in a different format that's fine — but you can't have two projects with identical title and format."),
                HelpItem(question: "Adding a Recipient", answer: "Tap the Recipients tab, then the + button. You can add a recipient manually, import from Contacts, or scan a business card. The form also supports an optional photo — choose one from your library or take one with the camera. You can add multiple email addresses and phone numbers per recipient, and if a name already exists you'll be warned before saving."),
                HelpItem(question: "Creating a Submission", answer: "Tap the New Submission tab, select a project and recipient, then set the method, status, and follow-up period. You can also add a submission directly from a project or recipient's detail screen."),
                HelpItem(question: "Adding New Projects or Recipients on the Fly", answer: "When creating a submission, if the project or recipient doesn't exist yet, tap the field and choose 'Add New Project' or 'Add New Recipient' from the top of the picker. After saving, it's automatically selected for your submission so you don't lose your place."),
                HelpItem(question: "Import from Contacts", answer: "Import from Contacts pulls in the contact's name, company, email addresses, phone numbers, and contact photo when available. After importing, you can still edit the recipient type, photo, and details at any time."),
                HelpItem(question: "Scan Business Card", answer: "Use 'Scan Business Card' from the New Recipient screen to capture a card with the camera. Tactra reads likely fields such as name, company, email, phone, and website, then prefills the form for you to review and correct before saving.")
            ]
        ),
        HelpSection(
            title: "Gestures",
            icon: "hand.draw.fill",
            color: .orange,
            items: [
                HelpItem(question: "Navigating Between Tabs", answer: "Swipe left or right in the middle of the screen to move between tabs. This works on the Dashboard (between All, Projects, Status, Time, Recipients) and on the main tab bar (Dashboard, Projects, Recipients, Utils, New Submission). Note: swiping is disabled on the New Submission tab to avoid accidentally losing a half-filled form."),
                HelpItem(question: "Snooze & Archive (Left Edge)", answer: "Swipe right starting from the left edge of the screen on any submission row to reveal Snooze and Archive actions. A confirmation dialog will appear before archiving."),
                HelpItem(question: "Delete Submission (Right Edge)", answer: "Swipe left starting from the right edge of the screen on any submission row to reveal the Delete action. A confirmation dialog will appear before anything is deleted."),
                HelpItem(question: "Delete Project or Recipient", answer: "Tap the Edit button on any project or recipient group header to open the edit screen, then tap Delete Project or Delete Recipient. A confirmation warns you that all associated submissions will also be permanently removed."),
                HelpItem(question: "Tip: Edge vs Middle", answer: "The left and right 60pt of the screen are reserved for row actions. Swipes that start in the middle of the screen navigate between tabs.")
            ]
        ),
        HelpSection(
            title: "Managing Submissions",
            icon: "tray.full",
            color: .dashboardGold,
            items: [
                HelpItem(question: "Updating Status", answer: "Tap any submission to open it. Change the status by tapping the Status field — a full-screen picker appears with all built-in and custom statuses. Every change is automatically recorded in the timeline."),
                HelpItem(question: "Recipient Photos in Submissions", answer: "If a recipient has a photo, Tactra shows it on recipient cards and beside the recipient name in active submission views. In Edit Submission, the recipient photo also appears in the header so you can quickly confirm you're updating the right contact."),
                HelpItem(question: "Meeting Set", answer: "When you set a submission's status to 'Meeting Set' in either the edit or new submission screen, you'll be prompted to add the meeting to your calendar after saving. Details are prefilled from the submission. You can adjust the date, time, title, location, and notes before adding."),
                HelpItem(question: "Snoozing", answer: "Swipe from the left edge and tap the clock icon to snooze a submission from the dashboard. Inside the edit screen, use the Follow Up slider to set when you'd like to be reminded — options include Today (+3 hours), Tomorrow (9am), or specific days ahead. The notification reschedules automatically as you move the slider."),
                HelpItem(question: "Archiving", answer: "Swipe from the left edge and tap Archive, or use the Archive button inside the submission edit screen. A confirmation dialog appears before archiving. Archived submissions are removed from the dashboard but preserved in Utils → Archive."),
                HelpItem(question: "Deleting", answer: "Swipe from the right edge and tap Delete. A confirmation dialog shows the project and recipient before permanently removing the submission. This cannot be undone."),
                HelpItem(question: "Follow-up Date", answer: "Set your follow-up reminder using the Follow Up slider. Options are: Overdue, Today (+3 hours from now), Tomorrow (9am), or 2–66 days ahead (at 9am). The notification reschedules immediately as you drag."),
                HelpItem(question: "Submission Timeline", answer: "Tap the timeline row inside any submission to see a full history of status changes, notes, and responses. Tap any note or response in the timeline to expand and read the full text.")
            ]
        ),
        HelpSection(
            title: "Notifications",
            icon: "bell.fill",
            color: .red,
            items: [
                HelpItem(question: "When Do Notifications Fire?", answer: "Follow-up notifications fire at 9:00 AM on the day your follow-up is due. If you set Today on the slider, the notification fires 3 hours from now. Tomorrow and all future days fire at 9am."),
                HelpItem(question: "Updating Notifications", answer: "Notifications update automatically whenever you change a follow-up date — whether through editing a submission, snoozing, or archiving. You don't need to do anything manually."),
                HelpItem(question: "Badge Count", answer: "The red badge on the Dashboard tab shows the number of submissions with follow-ups due today or overdue. It updates whenever submissions change."),
                HelpItem(question: "Mac Dock Badge", answer: "On Mac, the Tactra Dock icon displays a badge count showing the number of overdue follow-ups. This updates automatically on launch and whenever your submissions change.")
            ]
        ),
        HelpSection(
            title: "Dashboard",
            icon: "house.fill",
            color: .recipientGreen,
            items: [
                HelpItem(question: "Grouping Views", answer: "Use the tabs at the top of the Dashboard to switch between Time, Status, All, Projects, and Recipients. You can also swipe left or right in the middle of the screen to move between them. Tap the active tab again at any time to close any open group and return to the full list."),
                HelpItem(question: "Colour Coding", answer: "Submissions are colour coded by urgency: red for overdue, orange for today, yellow for tomorrow, blue for this week, green for next week, purple for this month, teal for next month, and grey for future. Group headers in Projects, Recipients, and Status views use the colour of their most urgent submission."),
                HelpItem(question: "Time View", answer: "Groups submissions by urgency: Overdue, Today, Tomorrow, This Week, Next Week, This Month, and Future. Tap a group header to drill down and see its submissions — each coloured by their status. If a group only has one submission, tapping it opens that submission directly. Tap the header pill again to go back."),
                HelpItem(question: "Status View", answer: "Groups submissions by their current status. Headers are colour coded by the most urgent follow-up in that group. Tap a header to open its submissions in the detail view — or directly if there's only one."),
                HelpItem(question: "Projects & Recipients Views", answer: "Shows all your projects or recipients sorted by urgency. Tap any row to open an info panel below it showing details and action buttons. If a recipient has multiple phone numbers or email addresses, tapping Call, Message, or Email shows a picker so you can choose which to use. If there are 2 or more submissions, they open in the right panel for selection."),
                HelpItem(question: "Sorting", answer: "Tap the sort icon (↑↓) in the top-right of the dashboard to order submissions by Follow Up date, Recipient, or Project. This applies across all grouping views.")
            ]
        ),
        HelpSection(
            title: "iPad",
            icon: "ipad",
            color: .scriptBlue,
            items: [
                HelpItem(question: "iPad Editing", answer: "All tiers can add and edit submissions on iPad up to their plan's limits. Once you exceed the limit for your tier, the iPad switches to browse-only mode — you can still view all your data but editing is locked until you're back under the limit or upgrade."),
                HelpItem(question: "iPad Editing Limits", answer: "Free & Lite: up to 2 projects, 4 recipients, and 8 submissions. Standard: up to 4 projects, 8 recipients, and 16 submissions. Pro: unlimited editing on both iPhone and iPad."),
                HelpItem(question: "Why Are iPad Limits Different?", answer: "iPhone Standard is unlimited because iPhone is your primary working device. iPad limits exist to keep the experience fair — your iPhone data syncs via iCloud, so without iPad limits a Standard user could effectively get Pro-level iPad access for free."),
                HelpItem(question: "Browse Mode", answer: "When your iPad is in browse-only mode, all your submissions are still visible and fully readable. Notifications continue to fire as normal. You just can't add or edit until you upgrade or reduce your data below the limit."),
                HelpItem(question: "iCloud Sync", answer: "Tactra uses iCloud to keep your data in sync across iPhone and iPad. Changes made on one device appear on the other automatically. Make sure iCloud is enabled for Tactra in your device Settings.")
            ]
        ),
        HelpSection(
            title: "Plans & Limits",
            icon: "star.fill",
            color: .dashboardGold,
            items: [
                HelpItem(question: "Free Plan", answer: "Includes 1 project, 1 recipient, and 1 submission. Great for trying the app before committing."),
                HelpItem(question: "Lite Plan", answer: "Includes 2 projects, 4 recipients, and 8 submissions. Backups included. Good for writers with a focused slate."),
                HelpItem(question: "Standard Plan", answer: "Unlimited projects, recipients, and submissions on iPhone. iPad editing limited to 4 projects, 8 recipients, and 16 submissions. Includes delete and rename. Best for active writers managing a full slate on iPhone."),
                HelpItem(question: "Pro Plan", answer: "Everything in Standard, plus unlimited iPad editing, archive, reports, custom statuses, calendar integration, and contact import. Best for writers who want the full experience across all devices."),
                HelpItem(question: "What Happens If I Downgrade?", answer: "Your data is always preserved — nothing is ever deleted when you downgrade. If your data exceeds your new plan's limits, the app switches to browse-only mode on the affected device until you're back under the limit or upgrade again."),
                HelpItem(question: "Restoring Purchases", answer: "If you've previously subscribed and your purchases aren't showing, go to Utils → Subscription and tap 'Restore Purchases'.")
            ]
        ),
        HelpSection(
            title: "Data Management",
            icon: "square.and.arrow.up.fill",
            color: .purple,
            items: [
                HelpItem(question: "Creating a Backup", answer: "Go to Utils → Backup & Restore → Save Backup to Device. Give your backup a meaningful name (e.g. 'Before Festival Push') or leave it blank for an auto-generated timestamp. Your backups are stored privately on your device."),
                HelpItem(question: "Exporting a Backup", answer: "In Utils → Backup & Restore, tap Export / Share to save the backup to iCloud, email it to yourself, or send it anywhere via the share sheet. Useful for keeping an off-device copy."),
                HelpItem(question: "Restoring from a Backup", answer: "Go to Utils → Backup & Restore → Restore from Saved Backup. A list of all your saved backups appears with their name, date, and size. Tap the one you want and confirm — this replaces ALL current data so make sure you back up first if needed."),
                HelpItem(question: "Importing an External File", answer: "If you have a backup file stored in iCloud or received from another device, tap Import External File to browse for it and restore from it."),
                HelpItem(question: "Deleting a Backup", answer: "In the Saved Backups list on the Backup & Restore screen, swipe left on any backup to delete it."),
                HelpItem(question: "Deleting a Project", answer: "Tap the Edit button on any project group header, then tap Delete Project. A confirmation will warn you that all associated submissions will also be removed."),
                HelpItem(question: "Deleting a Recipient", answer: "Tap the Edit button on any recipient group header, then tap Delete Recipient. All associated submissions are also removed."),
                HelpItem(question: "Reports", answer: "View detailed statistics in Utils → Reports. Covers submission rates, response times, follow-up analysis, pipeline status, and more. Export any report as PDF, CSV, or JSON."),
                HelpItem(question: "Archive", answer: "View all archived submissions in Utils → Archive. Archived items are kept indefinitely and can be restored or permanently deleted at any time."),
                HelpItem(question: "Custom Statuses", answer: "Pro users can create their own submission statuses to suit their workflow. Go to Utils → Custom Statuses, or tap 'Add Custom Status' directly from the status picker when creating or editing a submission — the keyboard opens ready to type. After saving, the new status is automatically selected. Swipe left in Custom Statuses to delete one.")
            ]
        ),
        HelpSection(
            title: "Widget",
            icon: "rectangle.on.rectangle",
            color: .recipientGreen,
            items: [
                HelpItem(question: "Adding the Widget", answer: "Long-press your iPhone home screen, tap the + button, search for Tactra, and choose the small or medium widget. The medium widget shows four tiles — Overdue, Today, Tomorrow, and Next Week — with colour-coded counts."),
                HelpItem(question: "What the Colours Mean", answer: "Red = overdue follow-ups. Gold = due today. Amber = due tomorrow. Green = due in the next 7 days after tomorrow. Dimmed tiles mean zero submissions in that category. Submissions beyond 8 days are not shown in the widget."),
                HelpItem(question: "Keeping the Widget Current", answer: "The widget updates automatically whenever you open Tactra. iOS also refreshes it in the background every few hours. If it looks stale, simply open the app and it will update immediately."),
                HelpItem(question: "Tapping the Widget", answer: "Tapping the widget opens Tactra directly to the dashboard so you can act on your follow-ups straight away."),
                HelpItem(question: "Widget & Plans", answer: "The widget is available on all plans including Free — no upgrade required.")
            ]
        )
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(
                    colors: [
                        Color.scriptBlue.opacity(0.03),
                        Color.dashboardGold.opacity(0.03),
                        Color.clear
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                ScrollView {
                    LazyVStack(spacing: 16) {
                        ForEach(helpSections) { section in
                            HelpSectionView(section: section)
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
                                RoundedRectangle(cornerRadius: 16)
                                    .fill(.ultraThinMaterial)
                                    .shadow(color: .black.opacity(0.05), radius: 5, x: 0, y: 2)
                            )

                            LazyVStack(spacing: 8) {
                                Button {
                                    showingBugReport = true
                                } label: {
                                    HelpLinkRow(icon: "ladybug.fill", color: .red, title: "Report a Bug", subtitle: "Send us details about any issues")
                                }
                                .buttonStyle(.plain)

                                Button {
                                    showingSuggestion = true
                                } label: {
                                    HelpLinkRow(icon: "lightbulb.fill", color: .yellow, title: "Suggestion Box", subtitle: "Share your ideas for new features")
                                }
                                .buttonStyle(.plain)

                                Button {
                                    showingEmailUs = true
                                } label: {
                                    HelpLinkRow(icon: "envelope.fill", color: .blue, title: "Email Us", subtitle: "support@jbhentertainment.com")
                                }
                                .buttonStyle(.plain)
                                .sheet(isPresented: $showingEmailUs) {
                                    SupportMailView(
                                        toAddress: "info@jbhentertainment.com",
                                        subject: "Question about Tactra",
                                        body: "\n\nI have a question about the app:\n\n\n\n"
                                    )
                                }
                            }
                            .padding(.leading, 40)

                            // About
                            VStack(alignment: .leading, spacing: 12) {
                                Text("About")
                                    .font(.avenirTitle2)
                                    .fontWeight(.bold)
                                    .foregroundColor(.secondary)

                                VStack(alignment: .leading, spacing: 8) {
                                    Label("Tactra", systemImage: "doc.text.magnifyingglass")
                                        .font(.avenirHeadline)
                                        .foregroundColor(.dashboardGold)

                                    Text("Version \(versionString) (\(buildString))")
                                        .font(.avenirSubheadline)
                                        .foregroundColor(.secondary)

                                    Divider()
                                        .padding(.vertical, 4)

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
                                .background(
                                    RoundedRectangle(cornerRadius: 16)
                                        .fill(.ultraThinMaterial)
                                        .shadow(color: .black.opacity(0.05), radius: 5, x: 0, y: 2)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16)
                                        .stroke(Color.white.opacity(0.3), lineWidth: 1)
                                )
                            }
                            .padding(.horizontal, 16)
                        }
                    }
                    .padding(.vertical, 16)
                }
            }
            .navigationTitle("Help")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .font(.avenirBody)
                }
            }
            .sheet(isPresented: $showingBugReport) {
                FeedbackFormView(type: .bugReport)
                    .frame(minWidth: UIDevice.current.userInterfaceIdiom == .pad ? 540 : nil)
            }
            .sheet(isPresented: $showingSuggestion) {
                FeedbackFormView(type: .suggestion)
                    .frame(minWidth: UIDevice.current.userInterfaceIdiom == .pad ? 540 : nil)
            }
        }
    }
}

// MARK: - Reusable row for feedback links

struct HelpLinkRow: View {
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

            Image(systemName: "chevron.right")
                .font(.avenirCaption)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(.systemBackground).opacity(0.5))
        )
    }
}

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

// MARK: - Section View

struct HelpSectionView: View {
    let section: HelpSection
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
                    RoundedRectangle(cornerRadius: 16)
                        .fill(.ultraThinMaterial)
                        .shadow(color: .black.opacity(0.05), radius: 5, x: 0, y: 2)
                )
            }
            .buttonStyle(.plain)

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
                            RoundedRectangle(cornerRadius: 12)
                                .fill(Color(.systemBackground).opacity(0.5))
                        )
                    }
                }
                .padding(.leading, 40)
            }
        }
        .padding(.horizontal, 16)
    }
}

// MARK: - Support Mail View

struct SupportMailView: UIViewControllerRepresentable {
    let toAddress: String
    let subject: String
    let body: String
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> MFMailComposeViewController {
        let vc = MFMailComposeViewController()
        vc.mailComposeDelegate = context.coordinator
        vc.setToRecipients([toAddress])
        vc.setSubject(subject)
        vc.setMessageBody(body, isHTML: false)
        return vc
    }

    func updateUIViewController(_ uiViewController: MFMailComposeViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(dismiss: dismiss) }

    class Coordinator: NSObject, MFMailComposeViewControllerDelegate {
        let dismiss: DismissAction
        init(dismiss: DismissAction) { self.dismiss = dismiss }

        func mailComposeController(_ controller: MFMailComposeViewController,
                                   didFinishWith result: MFMailComposeResult,
                                   error: Error?) {
            dismiss()
        }
    }
}
