// TactraMac/Views/Utils/SnoozeSwipeRow.swift — 10 Apr 2026 mac a1
import SwiftUI

/// A swipe-right-to-snooze/archive wrapper for submission rows.
/// Swipe from the left edge to reveal Snooze (20% width) or Archive (50% width).
struct SnoozeSwipeRow<Content: View>: View {
    let onSnooze: (() -> Void)?
    let onArchive: (() -> Void)?
    let content: Content

    @State private var offset: CGFloat = 0
    @State private var isDragging = false
    @State private var showingArchiveConfirm = false
    @State private var rowWidth: CGFloat = 800

    private var snoozeThreshold: CGFloat { rowWidth * 0.20 }
    private var archiveThreshold: CGFloat { rowWidth * 0.50 }
    private let edgeLimit: CGFloat = 60

    private var zone: Zone {
        if offset > archiveThreshold { return .archive }
        if offset > snoozeThreshold  { return .snooze }
        return .none
    }

    enum Zone { case none, snooze, archive }

    init(onSnooze: (() -> Void)? = nil,
         onArchive: (() -> Void)? = nil,
         @ViewBuilder content: () -> Content) {
        self.onSnooze = onSnooze
        self.onArchive = onArchive
        self.content = content()
    }

    var body: some View {
        ZStack {
            // Background
            if offset > 0 {
                RoundedRectangle(cornerRadius: 16)
                    .fill(zone == .archive ? Color.yellow : Color.orange)
                    .overlay(alignment: .leading) {
                        HStack(spacing: 6) {
                            Image(systemName: zone == .archive ? "archivebox" : "clock.arrow.circlepath")
                                .font(.title3)
                                .fontWeight(.semibold)
                                .foregroundColor(.white)
                            Text(zone == .archive ? "Archive" : "Snooze")
                                .font(.custom("Avenir-Heavy", size: 15))
                                .foregroundColor(.white)
                        }
                        .padding(.leading, 20)
                    }
            }

            // Row content
            content
                .offset(x: offset)
        }
        .background(
            GeometryReader { geo in
                Color.clear
                    .onAppear { rowWidth = geo.size.width }
                    .onChange(of: geo.size.width) { _, w in rowWidth = w }
            }
        )
        .gesture(
            DragGesture(minimumDistance: 15, coordinateSpace: .global)
                .onChanged { value in
                    let dx = value.translation.width
                    let dy = value.translation.height
                    let startX = value.startLocation.x
                    guard dx > 0,
                          abs(dx) > abs(dy) * 1.2,
                          startX <= edgeLimit
                    else { return }
                    isDragging = true
                    let limit = archiveThreshold + 20
                    offset = dx > limit ? limit + (dx - limit) * 0.2 : dx
                }
                .onEnded { _ in
                    guard isDragging else { return }
                    isDragging = false
                    let triggered = zone
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                        offset = 0
                    }
                    if triggered != .none {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                            switch triggered {
                            case .snooze:  onSnooze?()
                            case .archive: showingArchiveConfirm = true
                            case .none:    break
                            }
                        }
                    }
                }
        )
        .alert("Archive Submission", isPresented: $showingArchiveConfirm) {
            Button("Archive", role: .destructive) { onArchive?() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This submission will be moved to the archive and removed from your dashboard.")
        }
    }
}
