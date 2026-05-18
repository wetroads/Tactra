// Tactra/Views/App/ContentView.swift — 10 Apr 2026 a25
import SwiftUI
import SwiftData

struct ContentView: View {
    @State private var selectedTab = 0
    @EnvironmentObject private var notificationManager: NotificationManager
    @EnvironmentObject private var subscriptionManager: SubscriptionManager
    @State private var screenWidth: CGFloat = 390

    @Query(filter: #Predicate<Submission> { $0.isArchived != true }) private var activeSubmissions: [Submission]
    @Query private var allProjects: [Script]
    @Query private var allRecipients: [Recipient]

    private var isReadOnly: Bool {
        subscriptionManager.currentTier.isReadOnly(
            projects: allProjects.count,
            recipients: allRecipients.count,
            submissions: activeSubmissions.count
        )
    }

    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @State private var showCoachMark = false
    @State private var onboardingHighlightTab: Int? = nil
    @State private var onboardingHighlightColor: Color = .dashboardGold

    @State private var showingAddProject = false
    @State private var showingAddRecipient = false

    @AppStorage("hasSeenNotificationPrompt") private var hasSeenNotificationPrompt = false
    @State private var showNotificationPrePrompt = false

    private let tabCount = 5
    private let edgeZone: CGFloat = 60

    private var swipeEnabled: Bool { selectedTab != 0 && selectedTab != 4 && !showCoachMark }

    private func navigateTab(direction: Int) {
        let newTab = selectedTab + direction
        guard newTab >= 0 && newTab < tabCount else { return }
        withAnimation(.easeInOut(duration: 0.2)) {
            selectedTab = newTab
        }
    }

    var body: some View {
        ZStack {
            ZStack(alignment: .bottom) {
                Group {
                    switch selectedTab {
                    case 0: DashboardView()
                    case 1: NavigationStack { UtilsView() }
                    case 4:
                        if isReadOnly && !showCoachMark {
                            iPhoneReadOnlyPrompt()
                        } else {
                            AddSubmissionViewFromTab(selectedTab: $selectedTab)
                        }
                    default: DashboardView()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.bottom, 49)

                iPhoneTabBar(
                    selectedTab: $selectedTab,
                    badgeCount: notificationManager.badgeCount,
                    onboardingHighlightTab: showCoachMark ? onboardingHighlightTab : nil,
                    onboardingHighlightColor: onboardingHighlightColor
                )
            }
            .ignoresSafeArea(edges: .bottom)
            .background(
                GeometryReader { geo in
                    Color.clear
                        .onAppear { screenWidth = geo.size.width }
                        .onChange(of: geo.size.width) { _, newWidth in screenWidth = newWidth }
                }
            )
            .simultaneousGesture(
                DragGesture(minimumDistance: 30, coordinateSpace: .global)
                    .onEnded { value in
                        guard swipeEnabled else { return }
                        let startX = value.startLocation.x
                        let isHorizontal = abs(value.translation.width) > abs(value.translation.height) * 1.5
                        let isMidScreen = startX > edgeZone && startX < (screenWidth - edgeZone)
                        guard isHorizontal && isMidScreen else { return }
                        if value.translation.width < -80 {
                            navigateTab(direction: 1)
                        } else if value.translation.width > 80 {
                            navigateTab(direction: -1)
                        }
                    }
            )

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
        .sheet(isPresented: $showingAddProject) { AddProjectView() }
        .sheet(isPresented: $showingAddRecipient) { AddRecipientView() }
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
        .onOpenURL { url in
            guard url.scheme == "tactra", url.host == "time",
                  let tier = url.pathComponents.last else { return }
            selectedTab = 0
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                NotificationCenter.default.post(
                    name: .widgetDeepLink,
                    object: nil,
                    userInfo: ["tier": tier]
                )
            }
        }
    }
}

// MARK: - iPhone Tab Bar

struct iPhoneTabBar: View {
    @Binding var selectedTab: Int
    let badgeCount: Int
    var onboardingHighlightTab: Int? = nil
    var onboardingHighlightColor: Color = .dashboardGold

    @State private var glowOn = false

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
                    VStack(spacing: 3) {
                        ZStack(alignment: .topTrailing) {
                            Image(systemName: item.icon)
                                .font(.system(size: 20))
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
                            .font(.system(size: 10))
                            .foregroundColor(isSelected ? .dashboardGold : .secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .strokeBorder(isOnboardingHighlight ? Color.white : Color.clear, lineWidth: 3)
                    )
                    .padding(.horizontal, 2)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 8)
        .padding(.bottom, 20)
        .background(.ultraThinMaterial)
        .overlay(Divider(), alignment: .top)
        .onAppear {
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) {
                glowOn = true
            }
        }
        .onChange(of: onboardingHighlightTab) { _, _ in
            glowOn = false
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) {
                glowOn = true
            }
        }
    }
}

// MARK: - iPhone Read-Only Prompt

struct iPhoneReadOnlyPrompt: View {
    @EnvironmentObject private var subscriptionManager: SubscriptionManager
    @State private var showingUpgrade = false

    private var message: String {
        switch subscriptionManager.currentTier {
        case .free:
            return "Free accounts are limited to 1 project, 1 recipient, and 1 submission. Delete some data or upgrade to continue adding."
        case .lite:
            return "Lite accounts are limited to 2 projects, 4 recipients, and 8 submissions. Delete some data or upgrade to continue adding."
        default:
            return "You've reached your plan's limits. Delete some data or upgrade to continue adding."
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Spacer()
                Image(systemName: "tray.full.fill")
                    .font(.system(size: 56))
                    .foregroundColor(.dashboardGold.opacity(0.8))
                VStack(spacing: 10) {
                    Text("You've Reached Your Limit")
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
                }
                Spacer()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .softBackground()
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showingUpgrade) {
                UpgradeView()
            }
        }
    }
}
