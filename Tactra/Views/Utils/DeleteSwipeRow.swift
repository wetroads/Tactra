import SwiftUI

/// A lightweight swipe-left-to-delete wrapper for tiles in LazyVStack/ScrollView.
/// Swipe from the right edge to reveal Delete. Shows a confirmation alert with
/// a warning that all associated submissions will also be removed.
struct DeleteSwipeRow: View {
    let onDelete: () -> Void
    let itemName: String
    let content: AnyView

    @State private var offset: CGFloat = 0
    @State private var isDragging = false
    @State private var showingConfirm = false

    private let deleteWidth: CGFloat = 80
    private let threshold: CGFloat = 60
    private let edgeLimit: CGFloat = 60

    init(itemName: String, onDelete: @escaping () -> Void, @ViewBuilder content: () -> some View) {
        self.itemName = itemName
        self.onDelete = onDelete
        self.content = AnyView(content())
    }

    var body: some View {
        ZStack(alignment: .trailing) {
            if offset < 0 {
                RoundedRectangle(cornerRadius: 20)
                    .fill(Color.red)
                    .overlay(alignment: .trailing) {
                        HStack(spacing: 6) {
                            if offset < -threshold {
                                Text("Delete")
                                    .font(.avenirHeadline)
                                    .foregroundColor(.white)
                            }
                            Image(systemName: "trash")
                                .font(.title3)
                                .fontWeight(.semibold)
                                .foregroundColor(.white)
                        }
                        .padding(.trailing, 20)
                    }
            }
            content
                .offset(x: offset)
        }
        .gesture(
            DragGesture(minimumDistance: 15, coordinateSpace: .global)
                .onChanged { value in
                    let dx = value.translation.width
                    let dy = value.translation.height
                    let startX = value.startLocation.x
                    guard dx < 0,
                          abs(dx) > abs(dy) * 1.2,
                          startX >= (screenWidth() - edgeLimit)
                    else { return }
                    isDragging = true
                    let limit = deleteWidth + 20
                    offset = -dx > limit ? -(limit + (-dx - limit) * 0.2) : dx
                }
                .onEnded { _ in
                    guard isDragging else { return }
                    isDragging = false
                    if offset < -threshold {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { offset = 0 }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                            showingConfirm = true
                        }
                    } else {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { offset = 0 }
                    }
                }
        )
        .alert("Delete \(itemName)?", isPresented: $showingConfirm) {
            Button("Cancel", role: .cancel) { }
            Button("Delete", role: .destructive) { onDelete() }
        } message: {
            Text("This will permanently delete \"\(itemName)\" and all of its associated submissions. This cannot be undone.")
        }
    }

    private func screenWidth() -> CGFloat {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first?.screen.bounds.width ?? 390
    }
}
