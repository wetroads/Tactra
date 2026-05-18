import SwiftUI

struct RecipientsGroupSelector: View {
    @Binding var groupOption: RecipientsGroupOption
    
    var body: some View {
        HStack(spacing: 0) {
            ForEach(RecipientsGroupOption.allCases, id: \.self) { option in
                Button {
                    withAnimation {
                        groupOption = option
                    }
                } label: {
                    VStack(spacing: 4) {
                        Text(option.rawValue)
                            .font(.avenirHeadline)
                            .fontWeight(groupOption == option ? .bold : .regular)
                        
                        Rectangle()
                            .fill(groupOption == option ? Color.recipientGreen : Color.clear)
                            .frame(height: 2)
                    }
                    .foregroundColor(groupOption == option ? .recipientGreen : .secondary)
                    .padding(.vertical, 8)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .background(Color.secondary.opacity(0.1))
    }
}

struct RecipientsGroupingHeader: View {
    let title: String
    let count: Int
    let isExpanded: Bool
    let color: Color
    let onToggle: () -> Void
    
    var body: some View {
        Button(action: onToggle) {
            HStack {
                Text(title)
                    .font(.avenirHeadline)
                    .foregroundColor(color)
                Spacer()
                Text("\(count)")
                    .font(.avenirCaption)
                    .foregroundStyle(.secondary)
                Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                    .font(.avenirCaption)
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 4)
        }
        .buttonStyle(.plain)
    }
}
