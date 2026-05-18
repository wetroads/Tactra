// Tactra/Views/Utils/UtilsView.swift — 05 Apr 2026 a11
import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct UtilsView: View {
    @EnvironmentObject private var subscriptionManager: SubscriptionManager
    @State private var showingHelp = false
    @State private var showingUpgrade = false
    @State private var isRestoring = false
    @State private var showRestoreAlert = false
    @State private var restoreAlertMessage = ""
    @State private var showingBugReport = false
    @State private var showingSuggestion = false
    @Environment(\.modelContext) private var modelContext

    @Query(filter: #Predicate<Submission> { submission in
        submission.isArchived == true
    }) private var archivedSubmissions: [Submission]

    private var archivedCount: Int { archivedSubmissions.count }

    var body: some View {
        NavigationStack {
            List {

                // Current plan — always visible at top
                Section {
                    Button { showingUpgrade = true } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Current Plan: \(subscriptionManager.currentTier.displayName)")
                                    .font(.avenirHeadline)
                                if subscriptionManager.currentTier < .allPlatforms {
                                    Text("Tap to upgrade")
                                        .font(.avenirCaption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            Spacer()
                            if subscriptionManager.currentTier < .allPlatforms {
                                Text("Upgrade")
                                    .font(.avenirCaption).bold()
                                    .padding(.horizontal, 12).padding(.vertical, 6)
                                    .background(Capsule().fill(Color.purple.opacity(0.15)))
                                    .foregroundColor(.purple)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .listRowBackground(RoundedRectangle(cornerRadius: 16).fill(.ultraThinMaterial).padding(.vertical, 2))
                }

                Section(header: Text("Utilities").font(.avenirBody)) {
                    // Reports Button — Pro only
                    if subscriptionManager.currentTier.canViewReports {
                        NavigationLink {
                            ReportsView()
                        } label: {
                            HStack {
                                Image(systemName: "chart.bar.fill")
                                    .foregroundColor(.dashboardGold)
                                    .frame(width: 30)
                                Text("Reports")
                                    .font(.avenirHeadline)
                            }
                        }
                        .listRowBackground(RoundedRectangle(cornerRadius: 16).fill(.ultraThinMaterial).padding(.vertical, 2))
                    } else {
                        Button { showingUpgrade = true } label: {
                            HStack {
                                Image(systemName: "chart.bar.fill")
                                    .foregroundColor(.dashboardGold)
                                    .frame(width: 30)
                                Text("Reports")
                                    .font(.avenirHeadline)
                                Spacer()
                                lockedBadge(tier: .pro)
                            }
                        }
                        .buttonStyle(.plain)
                        .listRowBackground(RoundedRectangle(cornerRadius: 16).fill(.ultraThinMaterial).padding(.vertical, 2))
                    }

                    // Archive Button — Pro only
                    if subscriptionManager.currentTier.canArchive {
                        NavigationLink {
                            ArchiveView()
                        } label: {
                            HStack {
                                Image(systemName: "archivebox.fill")
                                    .foregroundColor(.gray)
                                    .frame(width: 30)
                                Text("Archive")
                                    .font(.avenirHeadline)
                                Spacer()
                                if archivedCount > 0 {
                                    Text("\(archivedCount)")
                                        .font(.avenirCaption)
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                        .listRowBackground(RoundedRectangle(cornerRadius: 16).fill(.ultraThinMaterial).padding(.vertical, 2))
                    } else {
                        Button { showingUpgrade = true } label: {
                            HStack {
                                Image(systemName: "archivebox.fill")
                                    .foregroundColor(.gray)
                                    .frame(width: 30)
                                Text("Archive")
                                    .font(.avenirHeadline)
                                Spacer()
                                lockedBadge(tier: .pro)
                            }
                        }
                        .buttonStyle(.plain)
                        .listRowBackground(RoundedRectangle(cornerRadius: 16).fill(.ultraThinMaterial).padding(.vertical, 2))
                    }

                    // Custom Statuses — Pro only
                    if subscriptionManager.currentTier.canCustomStatus {
                        NavigationLink {
                            CustomStatusView()
                        } label: {
                            HStack {
                                Image(systemName: "tag.fill")
                                    .foregroundColor(.dashboardGold)
                                    .frame(width: 30)
                                Text("Custom Statuses")
                                    .font(.avenirHeadline)
                            }
                        }
                        .listRowBackground(RoundedRectangle(cornerRadius: 16).fill(.ultraThinMaterial).padding(.vertical, 2))
                    } else {
                        Button { showingUpgrade = true } label: {
                            HStack {
                                Image(systemName: "tag.fill")
                                    .foregroundColor(.dashboardGold)
                                    .frame(width: 30)
                                Text("Custom Statuses")
                                    .font(.avenirHeadline)
                                Spacer()
                                lockedBadge(tier: .pro)
                            }
                        }
                        .buttonStyle(.plain)
                        .listRowBackground(RoundedRectangle(cornerRadius: 16).fill(.ultraThinMaterial).padding(.vertical, 2))
                    }

                    // Manager Portal — Pro (coming soon)
                    NavigationLink {
                        AgentAccessPlaceholderView()
                    } label: {
                        HStack {
                            Image(systemName: "person.badge.key.fill")
                                .foregroundColor(.purple)
                                .frame(width: 30)
                            Text("Manager Portal")
                                .font(.avenirHeadline)
                            
                        }
                    }
                    .listRowBackground(RoundedRectangle(cornerRadius: 16).fill(.ultraThinMaterial).padding(.vertical, 2))
                }

                Section(header: Text("Data").font(.avenirBody)) {
                    // Backup & Restore — Lite+
                    if subscriptionManager.currentTier.canBackup {
                        NavigationLink {
                            BackupRestoreView()
                        } label: {
                            HStack {
                                Image(systemName: "externaldrive.fill")
                                    .foregroundColor(.scriptBlue)
                                    .frame(width: 30)
                                Text("Backup & Restore")
                                    .font(.avenirHeadline)
                                Spacer()
                            }
                        }
                        .listRowBackground(RoundedRectangle(cornerRadius: 16).fill(.ultraThinMaterial).padding(.vertical, 2))
                    } else {
                        Button { showingUpgrade = true } label: {
                            HStack {
                                Image(systemName: "externaldrive.fill")
                                    .foregroundColor(.scriptBlue)
                                    .frame(width: 30)
                                Text("Backup & Restore")
                                    .font(.avenirHeadline)
                                Spacer()
                                lockedBadge(tier: .lite)
                            }
                        }
                        .buttonStyle(.plain)
                        .listRowBackground(RoundedRectangle(cornerRadius: 16).fill(.ultraThinMaterial).padding(.vertical, 2))
                    }
                }

                Section(header: Text("Feedback").font(.avenirBody)) {
                    Button {
                        showingBugReport = true
                    } label: {
                        HStack {
                            Image(systemName: "ladybug.fill").foregroundColor(.red).frame(width: 30)
                            Text("Report a Bug").font(.avenirHeadline)
                            Spacer()
                            Image(systemName: "chevron.right").font(.avenirCaption).foregroundStyle(.secondary)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .listRowBackground(RoundedRectangle(cornerRadius: 16).fill(.ultraThinMaterial).padding(.vertical, 2))

                    Button {
                        showingSuggestion = true
                    } label: {
                        HStack {
                            Image(systemName: "lightbulb.fill").foregroundColor(.yellow).frame(width: 30)
                            Text("Suggestion Box").font(.avenirHeadline)
                            Spacer()
                            Image(systemName: "chevron.right").font(.avenirCaption).foregroundStyle(.secondary)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .listRowBackground(RoundedRectangle(cornerRadius: 16).fill(.ultraThinMaterial).padding(.vertical, 2))
                }

                Section(header: Text("Support").font(.avenirBody)) {
                    NavigationLink {
                        HelpView()
                    } label: {
                        HStack {
                            Image(systemName: "questionmark.circle.fill").foregroundColor(.blue).frame(width: 30)
                            Text("Help & FAQ").font(.avenirHeadline)
                        }
                    }
                    .listRowBackground(RoundedRectangle(cornerRadius: 16).fill(.ultraThinMaterial).padding(.vertical, 2))

                    Button {
                        Task {
                            isRestoring = true
                            await subscriptionManager.restorePurchases()
                            isRestoring = false
                            restoreAlertMessage = subscriptionManager.currentTier > .free
                                ? "Your purchases have been restored. Current plan: \(subscriptionManager.currentTier.displayName)."
                                : "No previous purchases found."
                            showRestoreAlert = true
                        }
                    } label: {
                        HStack {
                            Image(systemName: "arrow.clockwise.circle.fill").foregroundColor(.green).frame(width: 30)
                            Text("Restore Purchases").font(.avenirHeadline)
                            Spacer()
                            if isRestoring {
                                ProgressView().scaleEffect(0.8)
                            } else {
                                Image(systemName: "chevron.right").font(.avenirCaption).foregroundStyle(.secondary)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .disabled(isRestoring)
                    .listRowBackground(RoundedRectangle(cornerRadius: 16).fill(.ultraThinMaterial).padding(.vertical, 2))
                }

                // ── DEBUG remove before release ──
                // Section hidden — refreshTier() still available via SubscriptionManager
                // ── END DEBUG ──

            }
            .listStyle(.plain)
            .background(
                LinearGradient(
                    colors: [Color.purple.opacity(0.03), Color.blue.opacity(0.03), Color.clear],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
            )
            .navigationTitle("Utils")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .principal) {
                    VStack(spacing: 2) {
                        Text("Utils")
                            .font(.avenirLargeTitle)
                            .foregroundColor(.dashboardGold)
                        Rectangle()
                            .fill(LinearGradient(colors: [.clear, .dashboardGold, .clear], startPoint: .leading, endPoint: .trailing))
                            .frame(height: 1)
                            .padding(.horizontal, 8)
                    }
                }
            }
            .sheet(isPresented: $showingUpgrade) {
                UpgradeView()
            }
            .sheet(isPresented: $showingBugReport) {
                FeedbackFormView(type: .bugReport)
                    
            }
            .sheet(isPresented: $showingSuggestion) {
                FeedbackFormView(type: .suggestion)
                    
            }
            .alert("Restore Purchases", isPresented: $showRestoreAlert) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(restoreAlertMessage)
            }
        }
    }

    private func lockedBadge(tier: SubscriptionTier) -> some View {
        HStack(spacing: 4) {
            Image(systemName: "lock.fill").font(.caption2)
            Text(tier.displayName)
                .font(.avenirCaption)
        }
        .padding(.horizontal, 8).padding(.vertical, 4)
        .background(Capsule().fill(Color.purple.opacity(0.12)))
        .foregroundColor(.purple)
    }
}

// MARK: - Feedback Form

enum FeedbackType {
    case bugReport, suggestion

    var title: String {
        switch self {
        case .bugReport:  return "Report a Bug"
        case .suggestion: return "Suggestion Box"
        }
    }

    var placeholder: String {
        switch self {
        case .bugReport:  return "Describe the bug you encountered..."
        case .suggestion: return "Share your idea to improve Tactra..."
        }
    }

    var subject: String {
        switch self {
        case .bugReport:  return "Tactra Bug Report"
        case .suggestion: return "Tactra Suggestion"
        }
    }
}

struct FeedbackFormView: View {
    let type: FeedbackType
    @Environment(\.dismiss) private var dismiss
    @State private var messageText = ""
    @State private var emailText = ""
    @State private var isSending = false
    @State private var showResult = false
    @State private var resultSuccess = false
    @FocusState private var isFocused: Bool

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Text(type.placeholder)
                    .font(.avenirBody)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal)
                    .padding(.top, 8)

                TextField("Your email (optional)", text: $emailText)
                    .font(.avenirBody)
                    #if os(iOS)
                    .keyboardType(.emailAddress)
                    #endif
                    #if os(iOS)
                    .textContentType(.emailAddress)
                    #endif
                    #if os(iOS)
                    .autocapitalization(.none)
                    #endif
                    .padding(12)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(.ultraThinMaterial)
                    )
                    .padding(.horizontal)

                TextEditor(text: $messageText)
                    .font(.avenirBody)
                    .padding(12)
                    .frame(maxWidth: .infinity, minHeight: 120, maxHeight: .infinity)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(.ultraThinMaterial)
                    )
                    .padding(.horizontal)
                    .focused($isFocused)
                    .onAppear { isFocused = true }

                if showResult {
                    Text(resultSuccess ? "✅ Sent — thank you!" : "❌ Something went wrong. Please try again.")
                        .font(.avenirBody)
                        .foregroundColor(resultSuccess ? .green : .red)
                        .padding(.horizontal)
                }
            }
            .navigationTitle(type.title)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if isSending {
                        ProgressView().tint(.dashboardGold)
                    } else if showResult && resultSuccess {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                            .font(.system(size: 20))
                    } else {
                        Button("Send") {
                            Task { await send() }
                        }
                        .font(.avenirHeadline)
                        .foregroundColor(messageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? .gray : .dashboardGold)
                        .disabled(messageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }
                #if os(iOS)
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { isFocused = false }
                        .font(.avenirBody)
                }
                #endif
            }
            #if os(iOS)
            .ignoresSafeArea(.keyboard, edges: .bottom)
            #endif
        }
    }

    private func send() async {
        isSending = true
        showResult = false

        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let fullBody: String
        switch type {
        case .bugReport:
            #if os(iOS)
            let deviceInfo = "Device: \(UIDevice.current.model)\niOS: \(UIDevice.current.systemVersion)"
            #else
            let deviceInfo = "Platform: macOS"
            #endif
            fullBody = """
            \(messageText)

            ---
            App Version: \(version)
            \(deviceInfo)
            """
        case .suggestion:
            fullBody = messageText
        }

        resultSuccess = await FeedbackService.send(subject: type.subject, body: fullBody, email: emailText)
        isSending = false
        showResult = true

        if resultSuccess {
            try? await Task.sleep(nanoseconds: 1_200_000_000) // show green tick for 1.2s
            dismiss()
        }
    }
}

// MARK: - Feedback Service

enum FeedbackService {
    private static let bugReportFormID  = "xzdjvrgw"
    private static let suggestionFormID = "xvzwqaqg"

    static func send(subject: String, body: String, email: String) async -> Bool {
        let formID = subject.contains("Bug") ? bugReportFormID : suggestionFormID
        guard let url = URL(string: "https://formspree.io/f/\(formID)") else { return false }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        var payload: [String: String] = [
            "subject": subject,
            "message": body
        ]
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedEmail.isEmpty {
            payload["email"] = trimmedEmail
        }

        guard let body = try? JSONSerialization.data(withJSONObject: payload) else { return false }
        request.httpBody = body

        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            return status == 200 || status == 202
        } catch {
            return false
        }
    }
}
