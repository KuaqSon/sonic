import AppKit

/// The launcher window. Non-activating: it takes keyboard input without activating Sonic,
/// so hiding it returns focus to wherever the user was.
@MainActor
final class LauncherPanel: NSPanel {
    /// UserDefaults key of the top-left point the user dragged the panel to; absent means the default place.
    static let positionKey = "launcherTopLeft"
    private let controller: LauncherViewController
    private var shownOrigin = NSPoint.zero

    init(controller: LauncherViewController) {
        self.controller = controller
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: LauncherViewController.width, height: LauncherViewController.height),
            // A titled window with its title bar hidden: the system draws the corners, border and shadow.
            styleMask: [.titled, .fullSizeContentView, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        titleVisibility = .hidden
        titlebarAppearsTransparent = true
        for button in [NSWindow.ButtonType.closeButton, .miniaturizeButton, .zoomButton] {
            standardWindowButton(button)?.isHidden = true
        }
        isMovableByWindowBackground = true  // drag any empty part of the panel
        animationBehavior = .none  // show() runs its own fade
        level = .popUpMenu
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        contentView = controller.view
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

    // ⌘-shortcuts (⌘Enter, ⌘C) for the selected result, ⌘, for settings; everything else goes through normal handling.
    // There is no main menu, so standard edit shortcuts are mapped here.
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        if controller.handleKeyEquivalent(event) { return true }
        if event.modifierFlags.intersection([.command, .shift, .option, .control]) == .command {
            let action: Selector? = switch event.charactersIgnoringModifiers?.lowercased() {
            case "x": #selector(NSText.cut(_:))
            case "c": #selector(NSText.copy(_:))
            case "v": #selector(NSText.paste(_:))
            case "a": #selector(NSText.selectAll(_:))
            case "z": Selector(("undo:"))
            case ",": #selector(AppDelegate.showSettings(_:))  // reaches the app delegate via the responder chain
            default: nil
            }
            if let action { return NSApp.sendAction(action, to: nil, from: self) }
        }
        return super.performKeyEquivalent(with: event)
    }

    func toggle() {
        isVisible ? hide() : show()
    }

    func show() {
        controller.reset()
        let mouse = NSEvent.mouseLocation
        guard let screen = NSScreen.screens.first(where: { NSMouseInRect(mouse, $0.frame, false) }) ?? NSScreen.main
        else { return }
        let signpost = launcherSignposter.beginInterval("show")  // after the guard: every begin gets its end
        let area = screen.visibleFrame
        var topLeft = NSPoint(x: area.midX - frame.width / 2, y: area.maxY - area.height / 4)
        // A position the user dragged the panel to wins, as long as it is still on a connected screen.
        if let saved = UserDefaults.standard.string(forKey: Self.positionKey).map(NSPointFromString),
           NSScreen.screens.contains(where: {
               $0.visibleFrame.intersects(NSRect(x: saved.x, y: saved.y - frame.height, width: frame.width, height: frame.height))
           }) {
            topLeft = saved
        }
        setFrameTopLeftPoint(topLeft)
        shownOrigin = frame.origin

        alphaValue = 0
        orderFrontRegardless()
        invalidateShadow()  // shadow follows the rounded content
        makeKey()
        makeFirstResponder(controller.field)
        // One-shot approximation of the first frame: the panel is ordered front and its content committed;
        // the 0.1 s fade-in is still running when this fires.
        DispatchQueue.main.async { launcherSignposter.endInterval("show", signpost) }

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
        if frame.origin != shownOrigin {  // the user dragged it: reopen here from now on
            UserDefaults.standard.set(NSStringFromPoint(NSPoint(x: frame.minX, y: frame.maxY)), forKey: Self.positionKey)
        }
        controller.discardMarkedText()
        orderOut(nil)
    }
}
