// Tactra/Views/Dashboard/Main/DashboardGroupSelector.swift — 05 Apr 2026 a6
import SwiftUI
import SwiftData

struct DashboardGroupSelector: View {
    @Binding var groupOption: DashboardGroupOption
    var onReset: (() -> Void)? = nil
    @State private var dragOffset: CGFloat = 0
    @State private var isDragging = false
    
    private let itemCount = DashboardGroupOption.allCases.count
    private let horizontalPadding: CGFloat = 16
    
    private var currentIndex: Int {
        DashboardGroupOption.allCases.firstIndex(of: groupOption) ?? 0
    }
    
    private var dragIndex: Int {
        let index = currentIndex + Int(round(dragOffset / 70))
        return max(0, min(itemCount - 1, index))
    }
    
    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                // Background track
                Capsule()
                    .fill(.ultraThinMaterial)
                    .frame(height: 52)
                    .shadow(color: .black.opacity(0.1), radius: 5, x: 0, y: 2)
                
                // Sliding indicator
                HStack {
                    ForEach(0..<itemCount, id: \.self) { index in
                        Spacer()
                    }
                }
                .overlay(
                    Capsule()
                        .fill(.ultraThinMaterial)
                        .overlay(
                            Capsule()
                                .stroke(Color.primary.opacity(0.15), lineWidth: 1)
                        )
                        .frame(width: 77, height: 58)
                        .offset(x: CGFloat(currentIndex) * 70 + dragOffset - CGFloat(itemCount - 1) * 35, y: -3)
                        .animation(isDragging ? nil : .spring(response: 0.3, dampingFraction: 0.7), value: currentIndex)
                )
                
                // Icons and labels with TAP GESTURE added
                HStack(spacing: 0) {
                    ForEach(Array(DashboardGroupOption.allCases.enumerated()), id: \.element) { index, option in
                        let isSelected = groupOption == option
                        VStack(spacing: 2) {
                            Image(systemName: iconForOption(option))
                                .font(.system(size: 20))
                                .foregroundColor(isSelected ? colorForOption(option) : .primary)
                            
                            Text(option.rawValue)
                                .font(.custom("Avenir-Medium", size: 11))
                                .foregroundColor(isSelected ? colorForOption(option) : .primary)
                        }
                        .frame(width: 70)
                        .scaleEffect(isDragging && index == dragIndex ? 1.15 : 1.0)
                        .onTapGesture {
                            if groupOption == option {
                                onReset?()
                            } else {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                    groupOption = option
                                    dragOffset = 0
                                }
                            }
                        }
                        .animation(.spring(response: 0.2), value: isDragging)
                        .animation(.spring(response: 0.2), value: dragIndex)
                    }
                }
                .highPriorityGesture(
                    DragGesture(minimumDistance: 5)
                        .onChanged { value in
                            isDragging = true
                            dragOffset = value.translation.width
                        }
                        .onEnded { value in
                            let predictedIndex = dragIndex
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                groupOption = DashboardGroupOption.allCases[predictedIndex]
                                dragOffset = 0
                            }
                            isDragging = false
                        }
                )
            }
        }
        .padding(.horizontal, horizontalPadding)
        .frame(height: 75)
    }
    
    private func colorForOption(_ option: DashboardGroupOption) -> Color {
        switch option {
        case .time:       return .orange
        case .status:     return .purple
        case .all:        return .dashboardGold
        case .projects:   return .scriptBlue
        case .recipients: return .recipientGreen
        }
    }

    private func iconForOption(_ option: DashboardGroupOption) -> String {
        switch option {
        case .time:       return "clock"
        case .status:     return "chart.bar"
        case .all:        return "square.grid.2x2"
        case .projects:   return "doc.text"
        case .recipients: return "person.2"
        }
    }
}
