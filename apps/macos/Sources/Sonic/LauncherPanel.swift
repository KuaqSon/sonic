import AppKit

/// The launcher window. Non-activating: it takes keyboard input without activating Sonic,
/// so hiding it returns focus to wherever the user was.
@MainActor
final class LauncherPanel: NSPanel, NSTextFieldDelegate {
    private static let width: CGFloat = 680
    private let field = NSTextField(string: "")

    init() {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: Self.width, height: 64),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        level = .popUpMenu
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true

        let background = NSVisualEffectView()
        background.material = .popover
        background.blendingMode = .behindWindow
        background.state = .active
        background.wantsLayer = true
        background.layer?.cornerRadius = 16
        background.layer?.masksToBounds = true
        contentView = background

        field.isBordered = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.font = .systemFont(ofSize: 22)
        field.delegate = self
        field.frame = NSRect(x: 20, y: 16, width: Self.width - 40, height: 32)
        background.addSubview(field)
    }

    override var canBecomeKey: Bool { true }

    override func resignKey() {
        super.resignKey()
        hide()
    }

    // Esc with nothing focused.
    override func cancelOperation(_ sender: Any?) {
        hide()
    }

    // Esc in the field: its field editor handles cancelOperation itself, so intercept it here.
    func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
        guard selector == #selector(NSResponder.cancelOperation(_:)) else { return false }
        hide()
        return true
    }

    func toggle() {
        isVisible ? hide() : show()
    }

    func show() {
        let mouse = NSEvent.mouseLocation
        guard let screen = NSScreen.screens.first(where: { NSMouseInRect(mouse, $0.frame, false) }) ?? NSScreen.main
        else { return }
        let area = screen.visibleFrame
        setFrameTopLeftPoint(NSPoint(x: area.midX - frame.width / 2, y: area.maxY - area.height / 4))

        alphaValue = 0
        orderFrontRegardless()
        makeKey()
        makeFirstResponder(field)

        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.1
            animator().alphaValue = 1
        }
        if let layer = contentView?.layer {
            // Scale around the center; layer-backed views anchor at the bottom-left.
            let (w, h) = (layer.bounds.width / 2, layer.bounds.height / 2)
            var from = CATransform3DMakeTranslation(w, h, 0)
            from = CATransform3DScale(from, 0.98, 0.98, 1)
            from = CATransform3DTranslate(from, -w, -h, 0)
            let scale = CABasicAnimation(keyPath: "transform")
            scale.fromValue = NSValue(caTransform3D: from)
            scale.toValue = NSValue(caTransform3D: CATransform3DIdentity)
            scale.duration = 0.1
            scale.timingFunction = CAMediaTimingFunction(name: .easeOut)
            layer.add(scale, forKey: "show")
        }
    }

    func hide() {
        // orderOut triggers resignKey, which calls hide() again; that re-entry is a no-op.
        guard isVisible else { return }
        orderOut(nil)
    }
}
