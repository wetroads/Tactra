// Tactra/Views/Dashboard/RowViews/SwipeActionRow.swift — 24 Apr 2026 a7
import SwiftUI

struct SwipeActionRow<Content: View>: View {
    let content: Content
    let onTap: (() -> Void)?
    let onSnooze: (() -> Void)?
    let onArchive: (() -> Void)?
    let onDelete: (() -> Void)?
    let hInset: CGFloat

    @State private var offset: CGFloat = 0
    @State private var dragDirection: DragDirection = .none
    @State private var screenWidth: CGFloat = 390
    @State private var showArchiveConfirm = false

    private var edgeLimit: CGFloat {
        UIDevice.current.userInterfaceIdiom == .pad ? 120 : 50
    }

    private var snoozeThreshold: CGFloat { screenWidth * 0.20 }
    private var archiveThreshold: CGFloat { screenWidth * 0.50 }
    private var deleteThreshold: CGFloat  { screenWidth * 0.20 }

    enum DragDirection { case none, right, left }

    private var zone: Zone {
        if offset > archiveThreshold { return .archive }
        if offset > snoozeThreshold  { return .snooze }
        if offset < -deleteThreshold { return .delete }
        return .none
    }

    enum Zone { case none, snooze, archive, delete }

    init(onTap: (() -> Void)? = nil,
         onSnooze: (() -> Void)? = nil,
         onArchive: (() -> Void)? = nil,
         onDelete: (() -> Void)? = nil,
         hInset: CGFloat = 12,
         @ViewBuilder content: () -> Content) {
        self.content   = content()
        self.onTap     = onTap
        self.onSnooze  = onSnooze
        self.onArchive = onArchive
        self.onDelete  = onDelete
        self.hInset    = hInset
    }

    var body: some View {
        ZStack {
            // Background — fixed, never moves
            if dragDirection == .right && (onSnooze != nil || onArchive != nil) {
                RoundedRectangle(cornerRadius: 24)
                    .fill(zone == .archive ? Color.yellow : Color.orange)
                    .padding(.horizontal, hInset)
                    .overlay(alignment: .leading) {
                        HStack(spacing: 6) {
                            Image(systemName: zone == .archive ? "archivebox" : "clock")
                                .font(.title3).fontWeight(.semibold).foregroundColor(.white)
                            if zone != .none {
                                Text(zone == .archive ? "Archive" : "Snooze")
                                    .font(.avenirHeadline).foregroundColor(.white)
                            }
                        }
                        .padding(.leading, hInset + 20)
                    }
            } else if dragDirection == .left && onDelete != nil {
                RoundedRectangle(cornerRadius: 24)
                    .fill(Color.red)
                    .padding(.horizontal, hInset)
                    .overlay(alignment: .trailing) {
                        HStack(spacing: 6) {
                            if zone == .delete {
                                Text("Delete").font(.avenirHeadline).foregroundColor(.white)
                            }
                            Image(systemName: "trash")
                                .font(.title3).fontWeight(.semibold).foregroundColor(.white)
                        }
                        .padding(.trailing, hInset + 20)
                    }
            }

            // Row content — slides over the background
            content
                .offset(x: offset)
        }
        // Capture row width via GeometryReader - use this for edge detection, not screen width
        .background(
            GeometryReader { geo in
                Color.clear.onAppear {
                    screenWidth = geo.size.width
                }
                .onChange(of: geo.size.width) { _, newWidth in
                    screenWidth = newWidth
                }
            }
        )
        .gesture(
            DragGesture(minimumDistance: 20, coordinateSpace: .global)
                .onChanged { value in
                    let dx = value.translation.width
                    let dy = value.translation.height
                    let globalStartX = value.startLocation.x

                    guard abs(dx) > abs(dy) * 1.5 else { return }

                    if dx > 0 {
                        guard globalStartX <= edgeLimit else { return }
                        guard onSnooze != nil || onArchive != nil else { return }
                        dragDirection = .right
                        offset = dx > archiveThreshold
                            ? archiveThreshold + (dx - archiveThreshold) * 0.2
                            : dx
                    } else {
                        guard globalStartX >= (screenWidth - edgeLimit) else { return }
                        guard onDelete != nil else { return }
                        dragDirection = .left
                        let limit = screenWidth * 0.4
                        offset = -dx > limit
                            ? -(limit + (-dx - limit) * 0.2)
                            : dx
                    }
                }
                .onEnded { value in
                    guard dragDirection != .none else { return }
                    let dx = value.translation.width
                    let dy = value.translation.height
                    guard abs(dx) > abs(dy) * 1.5 else { resetSwipe(); return }

                    let triggered = zone
                    resetSwipe()

                    if triggered != .none {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                            switch triggered {
                            case .snooze:  onSnooze?()
                            case .archive: showArchiveConfirm = true
                            case .delete:  onDelete?()
                            case .none:    break
                            }
                        }
                    }
                }
        )
        .onTapGesture {
            guard dragDirection == .none else { return }
            onTap?()
        }
        .sheet(isPresented: $showArchiveConfirm) {
            DeleteConfirmSheet(
                title: "Archive Submission",
                message: "This submission will be moved to the archive.",
                detail: "It will be removed from your dashboard but preserved in Utils → Archive.",
                icon: "archivebox",
                confirmLabel: "Archive",
                confirmColor: .dashboardGold,
                onDelete: { onArchive?() }
            )
        }
    }

    private func resetSwipe() {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
            offset = 0
            dragDirection = .none
        }
    }
}
