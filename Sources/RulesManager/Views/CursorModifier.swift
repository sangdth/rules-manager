import SwiftUI
import AppKit

/// A view modifier that changes the cursor to a pointing hand when hovering
struct PointingHandCursorModifier: ViewModifier {
    @State private var isHovering = false
    
    func body(content: Content) -> some View {
        content
            .onHover { hovering in
                isHovering = hovering
                DispatchQueue.main.async {
                    if isHovering {
                        NSCursor.pointingHand.push()
                    } else {
                        NSCursor.pop()
                    }
                }
            }
    }
}

extension View {
    /// Applies a pointing hand cursor when hovering over this view
    func pointingHandCursor() -> some View {
        modifier(PointingHandCursorModifier())
    }
}

