// Tactra/Views/App/OnboardingCoachMarkView.swift — 04 Apr 2026 a19
import SwiftUI

struct OnboardingCoachMarkView: View {
    @Binding var isVisible: Bool
    let onComplete: () -> Void
    var onTabChange: ((Int, Color) -> Void)? = nil

    @State private var currentStep = 0
    @State private var glowOn = false

    private let steps: [OnboardingStep] = [
        OnboardingStep(
            title: "Start with Projects",
            subtitle: "Add your screenplays and scripts here first. Every submission needs a project to attach to.",
            illustration: .tabBar(highlightedTab: 2),
            accentColor: .scriptBlue
        ),
        OnboardingStep(
            title: "Add your Recipients",
            subtitle: "Build your list of producers, agents, managers and studios you're submitting to.",
            illustration: .tabBar(highlightedTab: 3),
            accentColor: .dashboardGold
        ),
        OnboardingStep(
            title: "Track a Submission",
            subtitle: "Tap New Submission, link a project with a recipient, set a follow-up date and go live on your dashboard.",
            illustration: .tabBar(highlightedTab: 4),
            accentColor: .recipientGreen
        ),
        OnboardingStep(
            title: "Utilities & Settings",
            subtitle: "Find your archive, reports, custom statuses, backup and subscription settings here.",
            illustration: .tabBar(highlightedTab: 1),
            accentColor: Color(white: 0.7)
        ),
        OnboardingStep(
            title: "Search your Dashboard",
            subtitle: "Tap the search icon in the bottom toolbar of your dashboard to find any submission fast.",
            illustration: .toolbar(highlightSide: .left),
            accentColor: .scriptBlue
        ),
        OnboardingStep(
            title: "Sort your Dashboard",
            subtitle: "Tap the sort icon in the bottom toolbar of your dashboard to change the order submissions appear.",
            illustration: .toolbar(highlightSide: .right),
            accentColor: .dashboardGold
        )
    ]

    private var step: OnboardingStep { steps[currentStep] }
    private var isFirst: Bool { currentStep == 0 }
    private var isLast: Bool { currentStep == steps.count - 1 }

    var body: some View {
        ZStack {
            Color.black.opacity(0.7)
                .ignoresSafeArea()

            GeometryReader { geo in
                let isIPad = UIDevice.current.userInterfaceIdiom == .pad
                let cardWidth: CGFloat = isIPad ? 640 : min(geo.size.width - 40, 500)
                let cardHeight: CGFloat = isIPad ? 420 : 500

                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        cardContent(cardWidth: cardWidth, cardHeight: cardHeight, isIPad: isIPad)
                        Spacer()
                    }
                    Spacer()
                }
            }
        }
        .onAppear {
            startGlow()
            fireTabChange(for: 0)
        }
    }

    @ViewBuilder
    private func cardContent(cardWidth: CGFloat, cardHeight: CGFloat, isIPad: Bool) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 24)
                .fill(Color(white: 0.1))
                .shadow(color: .black.opacity(0.4), radius: 30, x: 0, y: 10)

            if isIPad {
                HStack(spacing: 0) {
                    illustrationPanel(isIPad: true)
                        .frame(width: 200)
                        .id("illustration-\(currentStep)")
                    Divider().background(Color.white.opacity(0.08))
                    contentPanel(isIPad: true)
                }
                .clipShape(RoundedRectangle(cornerRadius: 24))
            } else {
                VStack(spacing: 0) {
                    illustrationPanel(isIPad: false)
                        .frame(height: 150)
                        .id("illustration-\(currentStep)")
                    Divider().background(Color.white.opacity(0.08))
                    contentPanel(isIPad: false)
                }
                .clipShape(RoundedRectangle(cornerRadius: 24))
            }
        }
        .frame(width: cardWidth, height: cardHeight)
    }

    // MARK: - Illustration Panel

    @ViewBuilder
    private func illustrationPanel(isIPad: Bool) -> some View {
        ZStack {
            Color.white.opacity(0.03)
            switch step.illustration {
            case .tabBar(let highlightedTab):
                tabBarIllustration(highlightedTab: highlightedTab, isIPad: isIPad)
            case .toolbar(let side):
                toolbarIllustration(highlightSide: side, isIPad: isIPad)
            }
        }
        .onAppear { startGlow() }
    }

    @ViewBuilder
    private func tabBarIllustration(highlightedTab: Int, isIPad: Bool) -> some View {
        let tabs: [(String, String)] = [
            ("house.fill",        "Dashboard"),
            ("wrench.and.screwdriver.fill", "Utils"),
            ("doc.text.fill",     "New\nProject"),
            ("person.2.fill",     "New\nRecipient"),
            ("plus.circle.fill",  "New\nSubmission")
        ]

        VStack {
            Spacer()
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
                .overlay(
                    HStack(spacing: 0) {
                        ForEach(0..<tabs.count, id: \.self) { i in
                            let isHighlighted = i == highlightedTab
                            VStack(spacing: 3) {
                                Image(systemName: tabs[i].0)
                                    .font(.system(size: isIPad ? 20 : 14))
                                    .foregroundColor(isHighlighted ? step.accentColor : Color.white.opacity(0.3))
                                if !isIPad {
                                    Text(tabs[i].1)
                                        .font(.system(size: 7))
                                        .foregroundColor(isHighlighted ? step.accentColor : Color.white.opacity(0.25))
                                        .lineLimit(2)
                                        .multilineTextAlignment(.center)
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, isIPad ? 10 : 8)
                            .background(
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(isHighlighted ? step.accentColor.opacity(0.35) : Color.clear)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8)
                                            .strokeBorder(
                                                isHighlighted ? step.accentColor.opacity(glowOn ? 1.0 : 0.6) : Color.clear,
                                                lineWidth: 2
                                            )
                                    )
                                    .shadow(
                                        color: isHighlighted ? step.accentColor.opacity(glowOn ? 1.0 : 0.3) : .clear,
                                        radius: glowOn ? 18 : 4
                                    )
                            )
                            .padding(.horizontal, 2)
                        }
                    }
                    .padding(.horizontal, 6)
                )
                .padding(.horizontal, isIPad ? 16 : 12)

            Text("Tab Bar")
                .font(.system(size: 9))
                .foregroundColor(Color.white.opacity(0.2))
                .padding(.top, 6)
                .padding(.bottom, isIPad ? 20 : 14)
        }
    }

    @ViewBuilder
    private func toolbarIllustration(highlightSide: HighlightSide, isIPad: Bool) -> some View {
        VStack(spacing: 0) {
            Spacer()
            RoundedRectangle(cornerRadius: 4)
                .fill(Color.white.opacity(0.04))
                .frame(height: isIPad ? 36 : 28)
                .padding(.horizontal, isIPad ? 16 : 12)

            RoundedRectangle(cornerRadius: 10)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
                .frame(height: isIPad ? 52 : 44)
                .overlay(
                    HStack {
                        let leftHighlighted = highlightSide == .left
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: isIPad ? 18 : 16))
                            .foregroundColor(leftHighlighted ? step.accentColor : Color.white.opacity(0.3))
                            .padding(8)
                            .shadow(color: leftHighlighted ? step.accentColor.opacity(glowOn ? 1.0 : 0.3) : .clear,
                                    radius: glowOn ? 18 : 4)

                        Spacer()

                        Text("Dashboard")
                            .font(.system(size: isIPad ? 12 : 10))
                            .foregroundColor(Color.white.opacity(0.35))

                        Spacer()

                        let rightHighlighted = highlightSide == .right
                        Image(systemName: "arrow.up.arrow.down")
                            .font(.system(size: isIPad ? 18 : 16))
                            .foregroundColor(rightHighlighted ? step.accentColor : Color.white.opacity(0.3))
                            .padding(8)
                            .shadow(color: rightHighlighted ? step.accentColor.opacity(glowOn ? 1.0 : 0.3) : .clear,
                                    radius: glowOn ? 18 : 4)
                    }
                    .padding(.horizontal, 16)
                )
                .padding(.horizontal, isIPad ? 16 : 12)

            Text("Dashboard bottom toolbar")
                .font(.system(size: 9))
                .foregroundColor(Color.white.opacity(0.2))
                .padding(.top, 6)
                .padding(.bottom, isIPad ? 20 : 14)
        }
    }

    // MARK: - Content Panel

    @ViewBuilder
    private func contentPanel(isIPad: Bool) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Spacer()
                Button("Skip") { completeDismiss() }
                    .font(.avenirBody)
                    .foregroundColor(.secondary)
                    .buttonStyle(.plain)
            }
            .padding(.horizontal, 24)
            .padding(.top, 20)

            Spacer()

            ZStack {
                Circle()
                    .fill(step.accentColor.opacity(0.12))
                    .frame(width: isIPad ? 64 : 52, height: isIPad ? 64 : 52)
                Circle()
                    .fill(step.accentColor.opacity(0.06))
                    .frame(width: isIPad ? 80 : 66, height: isIPad ? 80 : 66)
                Image(systemName: step.icon)
                    .font(.system(size: isIPad ? 26 : 22))
                    .foregroundColor(step.accentColor)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, isIPad ? 16 : 10)

            Text(step.title)
                .font(isIPad ? .avenirTitle : .avenirTitle2)
                .foregroundColor(.white)
                .padding(.horizontal, 24)
                .padding(.bottom, 8)

            Text(step.subtitle)
                .font(.avenirBody)
                .foregroundColor(Color.white.opacity(0.6))
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 24)

            Spacer()

            HStack(spacing: 6) {
                ForEach(0..<steps.count, id: \.self) { i in
                    Capsule()
                        .fill(i == currentStep ? step.accentColor : Color.white.opacity(0.2))
                        .frame(width: i == currentStep ? 18 : 6, height: 6)
                        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: currentStep)
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 12)

            HStack(spacing: 10) {
                if !isFirst {
                    Button { advance(by: -1) } label: {
                        Text("Back")
                            .font(.avenirBody)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.1)))
                    }
                    .buttonStyle(.plain)
                }

                Button {
                    if isLast { completeDismiss() } else { advance(by: 1) }
                } label: {
                    HStack(spacing: 8) {
                        Text(isLast ? "Get Started" : "Next")
                            .font(.avenirBody)
                        if !isLast {
                            Image(systemName: "arrow.right").font(.caption)
                        }
                    }
                    .foregroundColor(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(RoundedRectangle(cornerRadius: 10).fill(step.accentColor))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Helpers

    private func advance(by delta: Int) {
        let nextStep = currentStep + delta
        guard nextStep >= 0 && nextStep < steps.count else { return }
        fireTabChange(for: nextStep)
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            currentStep = nextStep
        }
    }

    private func fireTabChange(for stepIndex: Int) {
        let idx = min(max(stepIndex, 0), steps.count - 1)
        let color = steps[idx].accentColor
        if case .tabBar(let tab) = steps[idx].illustration {
            onTabChange?(tab, color)
        } else {
            onTabChange?(0, color)
        }
    }

    private func startGlow() {
        glowOn = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) {
                glowOn = true
            }
        }
    }

    private func completeDismiss() {
        onTabChange?(0, .clear)
        withAnimation(.easeInOut(duration: 0.2)) {
            isVisible = false
        }
        onComplete()
    }
}

// MARK: - Models

private struct OnboardingStep {
    let title: String
    let subtitle: String
    let illustration: IllustrationType
    let accentColor: Color

    var icon: String {
        switch illustration {
        case .tabBar(let tab):
            switch tab {
            case 1: return "film"
            case 2: return "person.2.fill"
            case 3: return "wrench.and.screwdriver.fill"
            case 4: return "plus.circle.fill"
            default: return "sparkles"
            }
        case .toolbar(let side):
            return side == .left ? "magnifyingglass" : "arrow.up.arrow.down"
        }
    }
}

private enum IllustrationType {
    case tabBar(highlightedTab: Int)
    case toolbar(highlightSide: HighlightSide)
}

private enum HighlightSide {
    case left, right
}
