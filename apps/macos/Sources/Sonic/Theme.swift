import AppKit
import SwiftUI

/// Shared palette. Every color resolves per appearance (dark / light) at draw time.
/// SwiftUI uses them through `Color(nsColor:)`, e.g. `Color(nsColor: Theme.fg)`.
enum Theme {
    static let fg = dynamic(hex(0xf3f4f6), hex(0x16171a))
    static let fg2 = dynamic(hex(0xa9adb6), hex(0x5a5e66))
    static let fg3 = dynamic(hex(0xc6c9d0), hex(0x3d4047))
    static let line = dynamic(NSColor(white: 1, alpha: 0.09), NSColor(white: 0, alpha: 0.09))
    static let edge = dynamic(NSColor(white: 1, alpha: 0.14), NSColor(white: 1, alpha: 0.70))
    static let key = dynamic(NSColor(white: 1, alpha: 0.10), NSColor(white: 0, alpha: 0.07))
    static let card = dynamic(NSColor(white: 1, alpha: 0.05), NSColor(white: 0, alpha: 0.04))
    static let warn = dynamic(hex(0xffb86b), hex(0x8a4b00))
    static let ok = dynamic(hex(0x7bd698), hex(0x1c6b3a))
    static let accent = hex(0x4c8dff)
    static let selection = dynamic(accent.withAlphaComponent(0.26), accent.withAlphaComponent(0.18))

    private static func dynamic(_ dark: NSColor, _ light: NSColor) -> NSColor {
        NSColor(name: nil) { $0.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? dark : light }
    }

    private static func hex(_ rgb: Int) -> NSColor {
        NSColor(
            srgbRed: CGFloat((rgb >> 16) & 0xff) / 255, green: CGFloat((rgb >> 8) & 0xff) / 255,
            blue: CGFloat(rgb & 0xff) / 255, alpha: 1)
    }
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
