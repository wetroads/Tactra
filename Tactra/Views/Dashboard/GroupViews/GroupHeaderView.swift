import SwiftUI

struct GroupHeaderView: View {
    let title: String
    let count: Int
    let color: Color
    let isExpanded: Bool
    let onToggle: () -> Void
    
    var body: some View {
        Button(action: onToggle) {
            HStack {
                Text(title)
                    .font(.avenirHeadline)
                    .foregroundColor(color)
                
                Spacer()
                
                Text("\(count) submission\(count == 1 ? "" : "s")")
                    .font(.avenirCaption)
                    .foregroundStyle(.secondary)
                
                Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                    .font(.avenirCaption)
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 8)
        }
        .buttonStyle(.plain)
    }
}

struct ScriptGroupHeader: View {
    let script: Script
    let count: Int
    let isExpanded: Bool
    let onToggle: () -> Void
    
    var body: some View {
        GroupHeaderView(
            title: script.title ?? "Untitled",
            count: count,
            color: .scriptBlue,
            isExpanded: isExpanded,
            onToggle: onToggle
        )
    }
}

struct StatusGroupHeader: View {
    let displayName: String
    let color: Color
    let count: Int
    let isExpanded: Bool
    let onToggle: () -> Void
    
    var body: some View {
        HStack {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
            
            GroupHeaderView(
                title: displayName,
                count: count,
                color: color,
                isExpanded: isExpanded,
                onToggle: onToggle
            )
        }
    }
}

struct TimeGroupHeader: View {
    let period: TimePeriod
    let count: Int
    let isExpanded: Bool
    let onToggle: () -> Void
    
    var body: some View {
        GroupHeaderView(
            title: period.rawValue,
            count: count,
            color: .primary,
            isExpanded: isExpanded,
            onToggle: onToggle
        )
    }
}
