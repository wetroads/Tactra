// TactraMac/Views/App/MacOnboardingView.swift — 05 Apr 2026 mac a2
import SwiftUI

struct MacOnboardingView: View {
    @Binding var isPresented: Bool
    @State private var currentStep = 0
    @State private var animatingGlow = false

    private let steps: [MacOnboardingStep] = [
        MacOnboardingStep(
            title: "Welcome to Tactra",
            subtitle: "The professional way to track every screenplay submission, follow-up, and response — all in one place.",
            highlightedItem: nil,
            accentColor: .dashboardGold
        ),
        MacOnboardingStep(
            title: "Start with Projects",
            subtitle: "Add your screenplays and scripts in the Projects view. Every submission needs a project to attach to.",
            highlightedItem: "Projects",
            accentColor: .scriptBlue
        ),
        MacOnboardingStep(
            title: "Add your Recipients",
            subtitle: "Build your list of producers, agents, managers and studios in the Recipients view. Add as many as you need.",
            highlightedItem: "Recipients",
            accentColor: .recipientGreen
        ),
        MacOnboardingStep(
            title: "Track a Submission",
            subtitle: "Hit New Submission in the toolbar to link a project with a recipient, set a follow-up date, and go live on your dashboard.",
            highlightedItem: "Submissions",
            accentColor: Color.purple
        ),
        MacOnboardingStep(
            title: "Colour-coded urgency",
            subtitle: "Every submission is colour coded by follow-up urgency — red for overdue, through to grey for future. You'll always know what needs attention first.",
            highlightedItem: "Status",
            accentColor: .orange
        ),
        MacOnboardingStep(
            title: "You're ready to go",
            subtitle: "Tactra will remind you when follow-ups are due and keep every submission organised across all your devices.",
            highlightedItem: nil,
            accentColor: .dashboardGold
        )
    ]

    private var step: MacOnboardingStep { steps[currentStep] }
    private var isFirst: Bool { currentStep == 0 }
    private var isLast: Bool { currentStep == steps.count - 1 }

    var body: some View {
        ZStack {
            // Background
            LinearGradient(
                colors: [Color.black, Color(white: 0.07)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            HStack(spacing: 0) {
                // Left — sidebar illustration
                sidebarIllustration
                    .frame(width: 220)

                Divider()
                    .background(Color.white.opacity(0.08))

                // Right — content
                VStack(alignment: .leading, spacing: 0) {
                    // Skip
                    HStack {
                        Spacer()
                        Button("Skip") { dismiss() }
                            .font(.avenirBody)
                            .foregroundColor(.secondary)
                            .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 36)
                    .padding(.top, 28)

                    Spacer()

                    // Icon
                    ZStack {
                        Circle()
                            .fill(step.accentColor.opacity(0.12))
                            .frame(width: 72, height: 72)
                        Circle()
                            .fill(step.accentColor.opacity(0.06))
                            .frame(width: 88, height: 88)
                        Image(systemName: step.icon)
                            .font(.system(size: 30))
                            .foregroundColor(step.accentColor)
                    }
                    .padding(.horizontal, 36)
                    .padding(.bottom, 24)

                    // Title
                    Text(step.title)
                        .font(.avenirTitle)
                        .foregroundColor(.white)
                        .padding(.horizontal, 36)
                        .padding(.bottom, 12)

                    // Subtitle
                    Text(step.subtitle)
                        .font(.avenirBody)
                        .foregroundColor(Color.white.opacity(0.6))
                        .lineSpacing(4)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 36)

                    Spacer()

                    // Progress dots
                    HStack(spacing: 6) {
                        ForEach(0..<steps.count, id: \.self) { i in
                            Capsule()
                                .fill(i == currentStep ? step.accentColor : Color.white.opacity(0.2))
                                .frame(width: i == currentStep ? 20 : 6, height: 6)
                                .animation(.spring(response: 0.3, dampingFraction: 0.7), value: currentStep)
                        }
                    }
                    .padding(.horizontal, 36)
                    .padding(.bottom, 20)

                    // Buttons
                    HStack(spacing: 12) {
                        if !isFirst {
                            Button {
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                    currentStep -= 1
                                    animatingGlow = false
                                }
                                triggerGlow()
                            } label: {
                                Text("Back")
                                    .font(.avenirBody)
                                    .foregroundColor(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(
                                        RoundedRectangle(cornerRadius: 10)
                                            .fill(Color.white.opacity(0.1))
                                    )
                            }
                            .buttonStyle(.plain)
                        }

                        Button {
                            if isLast {
                                dismiss()
                            } else {
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                    currentStep += 1
                                    animatingGlow = false
                                }
                                triggerGlow()
                            }
                        } label: {
                            HStack(spacing: 8) {
                                Text(isLast ? "Get Started" : "Next")
                                    .font(.avenirBody)
                                if !isLast {
                                    Image(systemName: "arrow.right")
                                        .font(.caption)
                                }
                            }
                            .foregroundColor(.black)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(step.accentColor)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 36)
                    .padding(.bottom, 36)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .frame(width: 720, height: 460)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .onAppear { triggerGlow() }
    }

    // MARK: - Sidebar Illustration

    private var sidebarIllustration: some View {
        VStack(alignment: .leading, spacing: 0) {
            // App title area
            HStack(spacing: 8) {
                Image(systemName: "film.stack")
                    .font(.system(size: 14))
                    .foregroundColor(.dashboardGold)
                Text("Tactra")
                    .font(.avenirBody)
                    .foregroundColor(.white)
            }
            .padding(.horizontal, 16)
            .padding(.top, 28)
            .padding(.bottom, 20)

            sidebarSection("Tactra", items: [
                ("doc.text",                "Submissions",  MacSidebarIllustrationItem.submissions),
                ("film",                    "Projects",     MacSidebarIllustrationItem.projects),
                ("circle.lefthalf.filled",  "Status",       MacSidebarIllustrationItem.other),
                ("clock",                   "Time",         MacSidebarIllustrationItem.other),
                ("person.2",                "Recipients",   MacSidebarIllustrationItem.recipients),
            ])

            sidebarSection("Utilities", items: [
                ("archivebox.fill", "Archive",  MacSidebarIllustrationItem.other),
                ("chart.bar.fill",  "Reports",  MacSidebarIllustrationItem.other),
                ("tag.fill",        "Custom Statuses", MacSidebarIllustrationItem.other),
            ])

            Spacer()
        }
        .frame(maxHeight: .infinity)
        .background(Color.white.opacity(0.03))
    }

    @ViewBuilder
    private func sidebarSection(_ title: String, items: [(String, String, MacSidebarIllustrationItem)]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title)
                .font(.system(size: 10))
                .foregroundColor(Color.white.opacity(0.3))
                .padding(.horizontal, 16)
                .padding(.bottom, 4)
                .padding(.top, 12)

            ForEach(items, id: \.1) { icon, label, itemType in
                let isHighlighted = step.highlightedItem == label
                HStack(spacing: 8) {
                    Image(systemName: icon)
                        .font(.system(size: 12))
                        .foregroundColor(isHighlighted ? step.accentColor : Color.white.opacity(0.45))
                        .frame(width: 16)
                    Text(label)
                        .font(.system(size: 12, design: .default))
                        .foregroundColor(isHighlighted ? .white : Color.white.opacity(0.45))
                    Spacer()
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    RoundedRectangle(cornerRadius: 7)
                        .fill(isHighlighted ? step.accentColor.opacity(0.18) : Color.clear)
                        .overlay(
                            RoundedRectangle(cornerRadius: 7)
                                .strokeBorder(
                                    isHighlighted ? step.accentColor.opacity(animatingGlow ? 0.8 : 0.2) : Color.clear,
                                    lineWidth: 1
                                )
                        )
                        .shadow(color: isHighlighted ? step.accentColor.opacity(animatingGlow ? 0.5 : 0.0) : .clear,
                                radius: animatingGlow ? 8 : 0)
                )
                .padding(.horizontal, 6)
                .animation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true), value: animatingGlow)
            }
        }
    }

    // MARK: - Helpers

    private func triggerGlow() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            withAnimation { animatingGlow = true }
        }
    }

    private func dismiss() {
        UserDefaults.standard.set(true, forKey: "mac_onboarding_complete")
        withAnimation(.easeInOut(duration: 0.2)) {
            isPresented = false
        }
    }
}

// MARK: - Step model

private struct MacOnboardingStep {
    let title: String
    let subtitle: String
    let highlightedItem: String?
    let accentColor: Color

    var icon: String {
        switch highlightedItem {
        case "Projects":    return "film"
        case "Recipients":  return "person.2.fill"
        case "Submissions": return "plus.circle.fill"
        case "Status":      return "circle.lefthalf.filled"
        default:            return "sparkles"
        }
    }
}

private enum MacSidebarIllustrationItem {
    case submissions, projects, recipients, other
}
