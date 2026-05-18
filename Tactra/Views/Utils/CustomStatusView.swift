// Tactra/Views/Utils/CustomStatusView.swift — 25 Mar 2026 a5
import SwiftUI

struct CustomStatusView: View {
    var autoShowAdd: Bool = false
    @EnvironmentObject private var subscriptionManager: SubscriptionManager
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var manager = CustomStatusManager.shared
    @State private var newStatusText = ""
    @State private var showingUpgrade = false
    @State private var showingAddField = false
    @FocusState private var isFieldFocused: Bool

    var body: some View {
        List {
            Section(header: Text("Custom Statuses").font(.avenirBody)) {
                if !subscriptionManager.currentTier.canCustomStatus {
                    Button { showingUpgrade = true } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "lock.fill")
                                .foregroundColor(.dashboardGold)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Pro Feature")
                                    .font(.avenirHeadline)
                                    .foregroundColor(.primary)
                                Text("Upgrade to Pro to add your own statuses")
                                    .font(.avenirCaption)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .padding(.vertical, 4)
                    }
                } else {
                    if manager.customStatuses.isEmpty && !showingAddField {
                        Text("No custom statuses yet. Tap + to add one.")
                            .font(.avenirBody)
                            .foregroundStyle(.secondary)
                            .italic()
                    }
                    ForEach(Array(manager.customStatuses), id: \.self) { (status: String) in
                        HStack {
                            Circle()
                                .fill(Color.dashboardGold.opacity(0.7))
                                .frame(width: 10, height: 10)
                            Text(status.capitalized)
                                .font(.avenirBody)
                            Spacer()
                            Text("Custom")
                                .font(.avenirCaption2)
                                .foregroundColor(.dashboardGold)
                            Button {
                                deleteStatus(status)
                            } label: {
                                Image(systemName: "minus.circle.fill")
                                    .foregroundColor(.red)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    if showingAddField {
                        HStack {
                            TextField("New status name", text: $newStatusText)
                                .font(.avenirBody)
                                .focused($isFieldFocused)
                                .onSubmit { saveNewStatus() }
                            Button("Add") { saveNewStatus() }
                                .font(.avenirBody)
                                .foregroundColor(.dashboardGold)
                                .disabled(newStatusText.trimmingCharacters(in: .whitespaces).isEmpty)
                        }
                    }
                }
            }
        }
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("Custom Statuses")
                    .font(.avenirHeadline)
                    .foregroundColor(.primary)
            }
            if subscriptionManager.currentTier.canCustomStatus {
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        showingAddField = true
                        isFieldFocused = true
                    } label: {
                        Image(systemName: "plus")
                            .foregroundColor(.dashboardGold)
                    }
                }
            }
        }
        .onAppear {
            if autoShowAdd && subscriptionManager.currentTier.canCustomStatus {
                showingAddField = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    isFieldFocused = true
                }
            }
        }
        .sheet(isPresented: $showingUpgrade) {
            UpgradeView()
        }
    }

    private func saveNewStatus() {
        let trimmed = newStatusText.trimmingCharacters(in: .whitespaces).lowercased()
        guard !trimmed.isEmpty else { return }
        manager.add(trimmed)
        newStatusText = ""
        showingAddField = false
        isFieldFocused = false
        if autoShowAdd { dismiss() }
    }

    private func deleteStatus(_ status: String) {
        manager.delete(status)
    }

    private func colorForStatus(_ status: String) -> Color {
        switch status {
        case "submitted":       return .blue
        case "discussing":      return .green
        case "passed":          return .gray
        case "meeting set":     return .orange
        case "optioned":        return .purple
        case "assistant read":  return .teal
        case "coverage done":   return .brown
        case "exec read":       return .indigo
        case "negotiating":     return .pink
        case "the silent no":   return .red.opacity(0.7)
        case "call":            return .cyan
        case "left message":    return .orange.opacity(0.7)
        default:                return .secondary
        }
    }

    private func displayName(for status: String) -> String {
        switch status {
        case "submitted":       return "Submitted"
        case "discussing":      return "Discussing"
        case "passed":          return "Passed"
        case "meeting set":     return "Meeting Set"
        case "optioned":        return "Optioned"
        case "assistant read":  return "Assistant Read"
        case "coverage done":   return "Coverage Done"
        case "exec read":       return "Exec Read"
        case "negotiating":     return "Negotiating"
        case "the silent no":   return "The Silent No"
        case "call":            return "Call"
        case "left message":    return "Left Message"
        default:                return status.capitalized
        }
    }
}
