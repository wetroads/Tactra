import SwiftUI

struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    var trend: String? = nil
    var trendDirection: TrendDirection = .neutral
    var action: (() -> Void)? = nil
    
    enum TrendDirection {
        case up, down, neutral
        
        var icon: String {
            switch self {
            case .up: return "arrow.up"
            case .down: return "arrow.down"
            case .neutral: return "minus"
            }
        }
        
        var color: Color {
            switch self {
            case .up: return .green
            case .down: return .red
            case .neutral: return .secondary
            }
        }
    }
    
    var body: some View {
        if let action = action {
            Button(action: action) {
                cardContent
            }
            .buttonStyle(.plain)
        } else {
            cardContent
        }
    }
    
    var cardContent: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .font(.avenirTitle2)
                    .foregroundColor(color)
                Spacer()
                
                if let trend = trend {
                    HStack(spacing: 2) {
                        Image(systemName: trendDirection.icon)
                            .font(.avenirCaption)
                        Text(trend)
                            .font(.avenirCaption)
                    }
                    .foregroundColor(trendDirection.color)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(trendDirection.color.opacity(0.1))
                    .cornerRadius(4)
                }
            }
            
            Text(value)
                .font(.avenirLargeTitle)
                .fontWeight(.bold)
                .foregroundColor(color)
            
            Text(title)
                .font(.avenirCaption)
                .foregroundStyle(.secondary)
        }
        .glassTile(cornerRadius: 20, color: color)
    }
}
