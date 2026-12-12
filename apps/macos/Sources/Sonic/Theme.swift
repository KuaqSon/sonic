import AppKit
import SwiftUI

/// Launcher colors: all system semantic colors, so they follow the appearance, the contrast
/// settings and the accent color chosen in System Settings.
enum Theme {
    static let fg = NSColor.labelColor
    static let fg2 = NSColor.secondaryLabelColor
    /// The part of a result name outside the match.
    static let fg3 = NSColor.secondaryLabelColor
    static let line = NSColor.separatorColor
    /// Keycap fill.
    static let key = NSColor.quaternarySystemFill
    static let accent = NSColor.controlAccentColor
}

/// The logo: the app icon.
struct SonicMark: View {
    var size: CGFloat

    var body: some View {
        Image(nsImage: NSApp.applicationIconImage)
            .resizable()
            .interpolation(.high)
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}
