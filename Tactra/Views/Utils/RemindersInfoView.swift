import SwiftUI

struct RemindersInfoView: View {
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 30) {
                Image(systemName: "bell.badge.fill")
                    .font(.system(size: 80))
                    .foregroundColor(.orange)
                
                Text("Reminders Integration")
                    .font(.avenirLargeTitle)
                    .fontWeight(.bold)
                    .foregroundColor(.orange)
                
                Text("Coming Soon")
                    .font(.avenirTitle2)
                    .foregroundColor(.secondary)
                
                Text("We're working on integrating with the Apple Reminders app. Soon you'll be able to sync your follow-ups directly to Reminders.")
                    .font(.avenirBody)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
                
                Text("This feature will allow you to:\n• Create reminders for each follow-up\n• Get native iOS reminders\n• Sync across all your devices")
                    .font(.avenirSubheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(.systemBackground))
            .navigationTitle("Reminders")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .font(.avenirBody)
                }
            }
        }
    }
}
