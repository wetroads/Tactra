// Tactra/Extensions/ColorExtensions.swift — 23 Mar 2026 a9
import SwiftUI

extension Color {
    static let dashboardGold: Color = {
        #if os(macOS)
        return Color(nsColor: NSColor(name: nil) { appearance in
            if appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua {
                return NSColor(red: 1.0, green: 0.84, blue: 0.0, alpha: 1)
            } else {
                return NSColor(red: 0.75, green: 0.55, blue: 0.0, alpha: 1)
            }
        })
        #else
        return Color(uiColor: UIColor { trait in
            trait.userInterfaceStyle == .dark
                ? UIColor(red: 1.0,  green: 0.84, blue: 0.0, alpha: 1)
                : UIColor(red: 0.75, green: 0.55, blue: 0.0, alpha: 1)
        })
        #endif
    }()

    static let scriptBlue     = Color(red: 0.0, green: 0.47, blue: 0.80)
    static let recipientGreen = Color(red: 0.0, green: 0.62, blue: 0.28)
}
