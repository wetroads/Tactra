import SwiftUI

struct AgentAccessPlaceholderView: View {
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 30) {
                Spacer()
                
                // Icon
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [.purple.opacity(0.3), .blue.opacity(0.3)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 120, height: 120)
                    
                    Image(systemName: "person.3.fill")
                        .font(.system(size: 50))
                        .foregroundColor(.purple)
                }
                
                Text("Manager Portal")
                    .font(.custom("Avenir-Heavy", size: 32))
                    .fontWeight(.bold)
                    .foregroundColor(.purple)
                
                Text("Coming Soon")
                    .font(.custom("Avenir-Medium", size: 24))
                    .foregroundColor(.secondary)
                
                VStack(alignment: .leading, spacing: 16) {
                    FeatureRow(icon: "person.badge.plus", text: "Manage multiple clients from one account")
                    FeatureRow(icon: "arrow.left.arrow.right", text: "Switch between client views seamlessly")
                    FeatureRow(icon: "lock.shield", text: "Client data remains private and secure")
                    FeatureRow(icon: "chart.line.uptrend.xyaxis", text: "Track submissions across your entire roster")
                }
                .padding(.horizontal, 40)
                .padding(.top, 20)
                
                Spacer()
                
                Button {
                    dismiss()
                } label: {
                    Text("Got it")
                        .font(.custom("Avenir-Heavy", size: 18))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(
                            LinearGradient(
                                colors: [.purple, .blue],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .cornerRadius(16)
                        .padding(.horizontal, 40)
                }
                .padding(.bottom, 40)
            }
            .background(
                LinearGradient(
                    colors: [
                        Color.purple.opacity(0.05),
                        Color.blue.opacity(0.05),
                        Color.clear
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
            )
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Close") {
                        dismiss()
                    }
                    .font(.avenirBody)
                }
            }
        }
    }
}

struct FeatureRow: View {
    let icon: String
    let text: String
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(.purple)
                .frame(width: 30)
            
            Text(text)
                .font(.custom("Avenir-Book", size: 16))
                .foregroundColor(.primary)
                .fixedSize(horizontal: false, vertical: true)
            
            Spacer()
        }
    }
}
