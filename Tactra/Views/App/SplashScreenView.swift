// Tactra/Views/App/SplashScreenView.swift — 16 Mar 2026 16:00 AEDT a3
import SwiftUI
import Combine

struct SplashScreenView: View {
    private var versionString: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "v\(version) build \(build)"
    }

    let roles = [
        (text: "Screenwriters", color: Color.scriptBlue),
        (text: "Producers", color: Color.recipientGreen),
        (text: "Directors", color: Color.orange),
        (text: "Managers", color: Color.purple)
    ]
    
    var body: some View {
        ZStack {
            Color(.systemBackground)
                .ignoresSafeArea()
            
            VStack(spacing: 20) {
                Spacer()
                
                // App Icon
                if let iconImage = Bundle.main.icon {
                    Image(uiImage: iconImage)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 120, height: 120)
                        .clipShape(RoundedRectangle(cornerRadius: 24))
                        .shadow(radius: 10)
                } else {
                    Image(systemName: "doc.text.magnifyingglass")
                        .font(.system(size: 80))
                        .foregroundColor(.dashboardGold)
                }
                
                // App Name - Updated to Tactra
                Text("Tactra")
                    .font(.custom("Avenir-Light", size: 36))
                    
                    .foregroundColor(.dashboardGold)
                    .padding(.top, 10)
                
                // Roles - stacked vertically
                VStack(spacing: 12) {
                    Text("For")
                        .font(.custom("Avenir-Book", size: 16))
                        .foregroundColor(.secondary)
                    
                    VStack(spacing: 8) {
                        ForEach(roles, id: \.text) { role in
                            Text(role.text)
                                .font(.custom("Avenir-Medium", size: 16))
                                .foregroundColor(role.color)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 8)
                                .frame(maxWidth: .infinity)
                                .background(
                                    Capsule()
                                        .fill(role.color.opacity(0.15))
                                        .overlay(
                                            Capsule()
                                                .stroke(role.color.opacity(0.3), lineWidth: 1)
                                        )
                                )
                        }
                    }
                    .padding(.horizontal, 40)
                }
                
                Spacer()
                
                // Loading indicator
                VStack(spacing: 12) {
                    ProgressView()
                        .scaleEffect(1.2)
                        .tint(.dashboardGold)
                    
                    Text("Loading your projects...")
                        .font(.custom("Avenir-Book", size: 14))
                        .foregroundColor(.secondary)
                }
                
                // Version
                Text(versionString)
                    .font(.custom("Avenir-Book", size: 11))
                    .foregroundColor(.secondary.opacity(0.5))

                // Copyright
                Text("© JBH Entertainment 2026")
                    .font(.custom("Avenir-Book", size: 12))
                    .foregroundColor(.secondary.opacity(0.6))
                    .padding(.bottom, 20)
            }
            .padding(.horizontal, 20)
        }
    }
}
