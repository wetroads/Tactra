// Tactra/Views/App/NotificationPrePromptView.swift — 07 Mar 2026 11:25 AEDT
import SwiftUI

struct NotificationPrePromptView: View {
    let onAllow: () -> Void
    let onSkip: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var showSkipWarning = false

    var body: some View {
        VStack(spacing: 0) {
            // Handle
            Capsule()
                .fill(Color.secondary.opacity(0.3))
                .frame(width: 36, height: 4)
                .padding(.top, 12)
                .padding(.bottom, 8)

            ScrollView {
                VStack(spacing: 14) {
                    // Icon + title
                    HStack(spacing: 14) {
                        ZStack {
                            Circle()
                                .fill(Color.dashboardGold.opacity(0.15))
                                .frame(width: 44, height: 44)
                            Image(systemName: "bell.badge.fill")
                                .font(.system(size: 20))
                                .foregroundColor(.dashboardGold)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Stay on Top of Follow-ups")
                                .font(.avenirHeadline)
                                .foregroundColor(.primary)
                            Text("Tactra needs notifications to remind you when to follow up.")
                                .font(.avenirCaption)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 20)

                    // Feature bullets
                    VStack(alignment: .leading, spacing: 10) {
                        NotificationFeatureRow(icon: "clock.fill", color: .scriptBlue,
                            text: "Reminders fire exactly when your follow-up is due")
                        NotificationFeatureRow(icon: "slider.horizontal.3", color: .dashboardGold,
                            text: "Snooze from 1 hour to a month with a single slider")
                        NotificationFeatureRow(icon: "bell.slash.fill", color: .recipientGreen,
                            text: "Auto-cancelled when a submission is passed or archived")
                    }
                    .padding(14)
                    .background(RoundedRectangle(cornerRadius: 14).fill(Color(.secondarySystemGroupedBackground)))
                    .padding(.horizontal, 20)
                }
                .padding(.vertical, 8)
            }

            // Buttons — always pinned at bottom
            VStack(spacing: 10) {
                Button {
                    dismiss()
                    onAllow()
                } label: {
                    Text("Allow Notifications")
                        .font(.avenirHeadline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Color.green))
                }

                Button {
                    showSkipWarning = true
                } label: {
                    Text("No Thanks")
                        .font(.avenirHeadline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Color.red))
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 28)
            .background(Color(.systemGroupedBackground))
        }
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
        .interactiveDismissDisabled(true)
        .alert("Notifications are important", isPresented: $showSkipWarning) {
            Button("Allow Notifications", role: .none) {
                dismiss()
                onAllow()
            }
            Button("Skip Anyway", role: .destructive) {
                dismiss()
                onSkip()
            }
        } message: {
            Text("Without notifications, Tactra can't remind you when to follow up. You may miss time-sensitive opportunities. You can enable them later in iOS Settings.")
        }
    }
}

// MARK: - Feature row
private struct NotificationFeatureRow: View {
    let icon: String
    let color: Color
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                Circle()
                    .fill(color.opacity(0.15))
                    .frame(width: 28, height: 28)
                Image(systemName: icon)
                    .font(.system(size: 12))
                    .foregroundColor(color)
            }
            Text(text)
                .font(.avenirBody)
                .foregroundColor(.primary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer()
        }
    }
}
