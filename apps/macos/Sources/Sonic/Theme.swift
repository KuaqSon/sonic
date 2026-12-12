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

/// The logo: two `›` chevrons, round caps, accent color. Drawn on a 24-unit grid scaled to `size`.
struct SonicMark: View {
    var size: CGFloat

    var body: some View {
        Path { path in
            for x in [5.5, 12.5] {
                path.move(to: CGPoint(x: x, y: 6))
                path.addLine(to: CGPoint(x: x + 6, y: 12))
                path.addLine(to: CGPoint(x: x, y: 18))
            }
        }
        .stroke(Color(nsColor: Theme.accent), style: StrokeStyle(lineWidth: 2.6, lineCap: .round, lineJoin: .round))
        .frame(width: 24, height: 24)
        .scaleEffect(size / 24)
        .frame(width: size, height: size)
    }
}
