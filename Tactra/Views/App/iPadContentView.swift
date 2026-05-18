// Tactra/Views/App/iPadContentView.swift — 11 Apr 2026 a26
import SwiftUI
import SwiftData

// MARK: - iPad Root

struct iPadContentView: View {
    @State private var selectedTab = 0
    @EnvironmentObject private var notificationManager: NotificationManager
    @EnvironmentObject private var subscriptionManager: SubscriptionManager

    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @AppStorage("hasSeenNotificationPrompt") private var hasSeenNotificationPrompt = false
    @State private var showNotificationPrePrompt = false
    @State private var showCoachMark = false
    @State private var onboardingHighlightTab: Int? = nil
    @State private var onboardingHighlightColor: Color = .dashboardGold
    @State private var showingAddProject = false
    @State private var showingAddRecipient = false

    // SwiftData counts for iPad limit evaluation
    @Query private var allProjects: [Script]
    @Query private var allRecipients: [Recipient]
    @Query(filter: #Predicate<Submission> { $0.isArchived != true }) private var activeSubmissions: [Submission]

    private var canEdit: Bool {
        if showCoachMark { return true }
        let tier = subscriptionManager.currentTier
        return !tier.iPadIsReadOnly(
            projects: allProjects.count,
            recipients: allRecipients.count,
            submissions: activeSubmissions.count
        )
    }

    var body: some View {
        ZStack {
            ZStack(alignment: .bottom) {
                // MARK: Tab Content
                Group {
                    switch selectedTab {
                    case 0: iPadDashboardView()
                    case 1: NavigationStack { UtilsView() }
                    case 4:
                        if canEdit {
                            AddSubmissionViewFromTab(selectedTab: $selectedTab)
                        } else {
                            NavigationStack {
                                iPadUpgradePrompt(
                                    tier: subscriptionManager.currentTier,
                                    onDismiss: { selectedTab = 0 }
                                )
                            }
                        }
                    default: iPadDashboardView()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.bottom, 70)

                // MARK: Bottom Tab Bar
                iPadTabBar(
                    selectedTab: $selectedTab,
                    badgeCount: notificationManager.badgeCount,
                    onboardingHighlightTab: showCoachMark ? onboardingHighlightTab : nil,
                    onboardingHighlightColor: onboardingHighlightColor
                )
            }
            .ignoresSafeArea(edges: .bottom)

            // MARK: Coach mark overlay — first launch only
            if showCoachMark {
                OnboardingCoachMarkView(
                    isVisible: $showCoachMark,
                    onComplete: {
                        hasCompletedOnboarding = true
                        onboardingHighlightTab = nil
                    },
                    onTabChange: { tab, color in
                        withAnimation(.easeInOut(duration: 0.2)) {
                            selectedTab = tab
                            onboardingHighlightTab = tab
                            onboardingHighlightColor = color
                        }
                    }
                )
                .ignoresSafeArea()
            }
        }
        .onChange(of: selectedTab) { _, newTab in
            guard !showCoachMark else { return }
            if newTab == 2 {
                showingAddProject = true
                selectedTab = 0
            } else if newTab == 3 {
                showingAddRecipient = true
                selectedTab = 0
            }
        }
        .sheet(isPresented: $showingAddProject) {
            AddProjectView()
        }
        .sheet(isPresented: $showingAddRecipient) {
            AddRecipientView()
                .presentationDetents([.large])
        }
        .onAppear {
            if !hasCompletedOnboarding {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                    withAnimation { showCoachMark = true }
                }
            } else if !hasSeenNotificationPrompt {
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                    showNotificationPrePrompt = true
                }
            }
        }
        .sheet(isPresented: $showNotificationPrePrompt) {
            NotificationPrePromptView {
                hasSeenNotificationPrompt = true
                notificationManager.requestAuthorization()
            } onSkip: {
                hasSeenNotificationPrompt = true
            }
            .presentationDetents([.fraction(0.65)])
        }
        .onChange(of: showCoachMark) { _, isShowing in
            if !isShowing && hasCompletedOnboarding && !hasSeenNotificationPrompt {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    showNotificationPrePrompt = true
                }
            }
        }
    }
}

// MARK: - Custom Bottom Tab Bar

struct iPadTabBar: View {
    @Binding var selectedTab: Int
    let badgeCount: Int
    var onboardingHighlightTab: Int? = nil
    var onboardingHighlightColor: Color = .dashboardGold

    private let items: [(label: String, icon: String)] = [
        ("Dashboard",      "house.fill"),
        ("Utils",          "wrench.and.screwdriver.fill"),
        ("New\nProject",   "doc.text.fill"),
        ("New\nRecipient", "person.2.fill"),
        ("New\nSubmission","plus.circle.fill")
    ]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(0..<items.count, id: \.self) { index in
                let item = items[index]
                let isSelected = selectedTab == index
                let isOnboardingHighlight = onboardingHighlightTab == index
                Button {
                    selectedTab = index
                } label: {
                    VStack(spacing: 4) {
                        ZStack(alignment: .topTrailing) {
                            Image(systemName: item.icon)
                                .font(.system(size: 22))
                                .foregroundColor(isSelected ? .dashboardGold : .primary.opacity(0.5))
                            if index == 0 && badgeCount > 0 {
                                Text("\(badgeCount)")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 4)
                                    .padding(.vertical, 2)
                                    .background(Capsule().fill(.red))
                                    .offset(x: 10, y: -6)
                            }
                        }
                        Text(item.label)
                            .font(.custom("Avenir", size: 10))
                            .foregroundColor(isSelected ? .dashboardGold : .secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 10)
                            .fill(isOnboardingHighlight ? onboardingHighlightColor.opacity(0.35) : Color.clear)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .strokeBorder(isOnboardingHighlight ? onboardingHighlightColor : Color.clear, lineWidth: 2)
                            )
                            .shadow(color: isOnboardingHighlight ? onboardingHighlightColor.opacity(0.9) : .clear, radius: 20)
                    )
                    .padding(.horizontal, 4)
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 20)
        .background(.ultraThinMaterial)
        .overlay(Divider(), alignment: .top)
    }
}

// MARK: - iPad Upgrade Prompt

struct iPadUpgradePrompt: View {
    let tier: SubscriptionTier
    let onDismiss: () -> Void
    @EnvironmentObject private var subscriptionManager: SubscriptionManager
    @State private var showingUpgrade = false

    private var title: String {
        switch tier {
        case .free, .lite:
            return "You've Reached Your iPad Limit"
        case .standard:
            return "Upgrade to Pro for Unlimited iPad Editing"
        default:
            return "Upgrade to Pro for Full iPad Access"
        }
    }

    private var message: String {
        switch tier {
        case .free, .lite:
            return "Free and Lite plans allow up to 2 projects, 4 recipients, and 8 submissions on iPad. Upgrade to Standard for more, or Pro for unlimited access."
        case .standard:
            return "Standard plans allow up to 4 projects, 8 recipients, and 16 submissions on iPad. Upgrade to Pro for unlimited editing on all devices."
        default:
            return "Upgrade to Pro to add and edit submissions on iPad.\nYour data is always available to browse on any tier."
        }
    }

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            Image(systemName: "lock.ipad")
                .font(.system(size: 56))
                .foregroundColor(.dashboardGold.opacity(0.8))

            VStack(spacing: 10) {
                Text(title)
                    .font(.custom("Avenir-Heavy", size: 22))
                    .foregroundColor(.primary)
                    .multilineTextAlignment(.center)

                Text(message)
                    .font(.custom("Avenir", size: 15))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
            }

            VStack(spacing: 12) {
                Button {
                    showingUpgrade = true
                } label: {
                    Text("Upgrade Now")
                        .font(.custom("Avenir-Heavy", size: 16))
                        .foregroundColor(.black)
                        .frame(maxWidth: 280)
                        .padding(.vertical, 14)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Color.dashboardGold))
                }

                Button("Maybe Later") { onDismiss() }
                    .font(.custom("Avenir", size: 14))
                    .foregroundColor(.secondary)
            }

            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .softBackground()
        .sheet(isPresented: $showingUpgrade) {
            UpgradeView()
        }
    }
}
