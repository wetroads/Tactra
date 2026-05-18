// Tactra/Views/App/AddSubmissionFromTab.swift — 08 Mar 2026 a1
import SwiftUI

struct AddSubmissionViewFromTab: View {
    @Binding var selectedTab: Int
    @EnvironmentObject private var notificationManager: NotificationManager

    @State private var resetTrigger = 0

    var body: some View {
        AddSubmissionView(selectedTab: $selectedTab, resetTrigger: $resetTrigger)
            .environmentObject(notificationManager)
            .onChange(of: selectedTab) { _, newTab in
                if newTab == 4 {
                    resetTrigger += 1
                }
            }
    }
}
