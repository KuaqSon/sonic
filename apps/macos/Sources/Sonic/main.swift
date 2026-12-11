import AppKit

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
// Agent app: no Dock icon even when run unbundled (the bundle also sets LSUIElement).
app.setActivationPolicy(.accessory)
app.run()
