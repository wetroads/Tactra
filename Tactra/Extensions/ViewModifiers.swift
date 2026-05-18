// Tactra/Extensions/ViewModifiers.swift — 24 Mar 2026 a2
import SwiftUI

struct AvenirFontModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .font(.avenirBody)
    }
}

extension View {
    func avenirFont() -> some View {
        modifier(AvenirFontModifier())
    }
}

// Adaptive cursor colour for text fields on light/dark backgrounds
struct AdaptiveCursorModifier: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        content
            .tint(colorScheme == .dark ? .white : Color.primary)
    }
}

extension View {
    func adaptiveCursor() -> some View {
        modifier(AdaptiveCursorModifier())
    }
}

// NEW: Glass Tile Modifier
struct GlassTileModifier: ViewModifier {
    var cornerRadius: CGFloat
    var color: Color
    
    func body(content: Content) -> some View {
        content
            .padding()
            .background(
                ZStack {
                    // Base blur layer
                    RoundedRectangle(cornerRadius: cornerRadius)
                        .fill(.ultraThinMaterial)
                        .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 5)
                    
                    // Color tint overlay
                    RoundedRectangle(cornerRadius: cornerRadius)
                        .fill(color.opacity(0.1))
                    
                    // Subtle border
                    RoundedRectangle(cornerRadius: cornerRadius)
                        .stroke(Color.white.opacity(0.3), lineWidth: 1)
                }
            )
    }
}

extension View {
    func glassTile(cornerRadius: CGFloat = 20, color: Color = .clear) -> some View {
        modifier(GlassTileModifier(cornerRadius: cornerRadius, color: color))
    }
}

// NEW: Soft Background Modifier
struct SoftBackgroundModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(
                LinearGradient(
                    colors: [
                        Color.blue.opacity(0.03),
                        Color.purple.opacity(0.03),
                        Color.clear
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
            )
    }
}

extension View {
    func softBackground() -> some View {
        modifier(SoftBackgroundModifier())
    }
}
