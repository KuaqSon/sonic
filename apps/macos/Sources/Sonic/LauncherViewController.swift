import AppKit
import SonicCore
import SwiftUI

/// Search row, sectioned list and action bar in a fixed-size frame. Searches synchronously on every text change.
@MainActor
final class LauncherViewController: NSViewController, NSTextFieldDelegate, NSTableViewDataSource, NSTableViewDelegate {
    static let width: CGFloat = 750
    static let height: CGFloat = 475
    private static let searchHeight: CGFloat = 60
    private static let footerHeight: CGFloat = 40
    private static let headerHeight: CGFloat = 26
    private static let rowHeight: CGFloat = 38
    private static let fileIcon = symbol("doc", size: 20)
    private static let folderIcon = symbol("folder", size: 20)
    private static let iconQueue = DispatchQueue(label: "dev.qson.sonic.icons", qos: .utility)

    private enum Row {
        case header(String)
        case item(Item)
    }

    let field: NSTextField = SearchField(string: "")
    private let tableView = NSTableView()
    private let scrollView = NSScrollView()
    private let message = NSTextField(wrappingLabelWithString: "")
    private var lastSelectedRow = -1
    private let hint = label(size: 12, color: Theme.fg2)
    /// The three action buttons and the separator before the gear; shown only while a result is selected.
    private var actionViews: [NSView] = []
    private let icons = NSCache<NSString, NSImage>()
    private let catalog: CatalogStore
    private let usage: UsageStore
    private var rows: [Row] = []
    private var itemCount = 0
    private var query = ""

    init(catalog: CatalogStore, usage: UsageStore) {
        self.catalog = catalog
        self.usage = usage
        super.init(nibName: nil, bundle: nil)
        catalog.onChange = { [weak self] appsChanged in self?.catalogChanged(appsChanged: appsChanged) }
    }

    private func catalogChanged(appsChanged: Bool) {
        if appsChanged {
            icons.removeAllObjects()  // an updated app may have a new icon
            prerenderIcons()
        }
        // The list on screen never reorders by itself; only an empty one (opened before the first scan) fills in.
        if rows.isEmpty, isViewLoaded, view.window?.isVisible == true { update() }
    }

    /// Rasterizes every app icon off the main thread, so showing a result never pays for the first draw.
    /// A row shown before its icon is ready loads it synchronously (see `tableView(_:viewFor:row:)`).
    private func prerenderIcons() {
        let paths = catalog.items.filter { $0.kind == .app }.map(\.url.path)
        Self.iconQueue.async {
            for path in paths {
                var rect = CGRect(x: 0, y: 0, width: 64, height: 64)  // the 28pt cell at 2x, as an icon size
                guard let bitmap = NSWorkspace.shared.icon(forFile: path)
                    .cgImage(forProposedRect: &rect, context: nil, hints: nil) else { continue }
                DispatchQueue.main.async {
                    MainActor.assumeIsolated {
                        let icon = NSImage(cgImage: bitmap, size: NSSize(width: 28, height: 28))
                        self.icons.setObject(icon, forKey: path as NSString)
                    }
                }
            }
        }
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    override func loadView() {
        let (w, h) = (Self.width, Self.height)
        // Corners, border and shadow come from the system window frame (see LauncherPanel).
        let background = NSVisualEffectView(frame: NSRect(x: 0, y: 0, width: w, height: h))
        background.material = .popover
        background.blendingMode = .behindWindow
        background.state = .active
        background.wantsLayer = true  // the show animation scales this layer

        // Search row: magnifier, field, line below.
        let magnifier = NSImageView(frame: NSRect(x: 16, y: h - 42, width: 24, height: 24))
        magnifier.image = Self.symbol("magnifyingglass", size: 21, weight: .semibold)
        magnifier.contentTintColor = Theme.fg2
        background.addSubview(magnifier)

        field.isBordered = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.font = .systemFont(ofSize: 22)
        field.textColor = Theme.fg
        field.placeholderAttributedString = NSAttributedString(
            string: "Search apps, files, folders…",
            attributes: [.font: NSFont.systemFont(ofSize: 22), .foregroundColor: Theme.fg2])
        field.delegate = self
        field.frame = NSRect(x: 52, y: h - 45, width: w - 68, height: 30)
        background.addSubview(field)
        background.addSubview(line(NSRect(x: 0, y: h - Self.searchHeight, width: w, height: 1)))

        // List: everything between the search row and the footer, 6pt padding top and bottom.
        let column = NSTableColumn(identifier: .init("item"))
        column.width = w
        tableView.addTableColumn(column)
        tableView.headerView = nil
        tableView.rowHeight = Self.rowHeight
        tableView.intercellSpacing = .zero
        tableView.style = .inset  // system row insets and rounded selection
        tableView.backgroundColor = .clear
        tableView.refusesFirstResponder = true  // keep typing focus in the field
        tableView.dataSource = self
        tableView.delegate = self
        tableView.target = self
        tableView.doubleAction = #selector(rowDoubleClicked)  // a single click only selects

        scrollView.documentView = tableView
        scrollView.drawsBackground = false
        scrollView.hasVerticalScroller = true
        scrollView.scrollerStyle = .overlay
        // 2pt wider than the panel on each side: the system's 10pt row inset becomes 8pt. Row content sits
        // 8pt inside the selection, so everything in the panel starts 16pt from the edges.
        scrollView.frame = listFrame.insetBy(dx: -2, dy: 6)
        scrollView.scrollerInsets = NSEdgeInsets(top: 0, left: 0, bottom: 0, right: 2)
        background.addSubview(scrollView)

        message.isSelectable = false
        message.isHidden = true
        background.addSubview(message)

        // Footer: line above, mark and hint on the left; actions, separator and gear on the right.
        background.addSubview(line(NSRect(x: 0, y: Self.footerHeight - 1, width: w, height: 1)))
        let mark = InertHostingView(rootView: SonicMark(size: 20))
        mark.frame = NSRect(x: 14, y: 10, width: 20, height: 20)  // the icon art has its own margin
        background.addSubview(mark)

        var x = w - 16
        let gear = NSButton(image: Self.symbol("gearshape", size: 14) ?? NSImage(), target: self, action: #selector(openSettings))
        gear.isBordered = false
        gear.contentTintColor = Theme.fg2
        gear.refusesFirstResponder = true
        gear.setAccessibilityLabel("Open Sonic settings")
        gear.frame = NSRect(x: x - 20, y: 10, width: 20, height: 20)
        background.addSubview(gear)
        x -= 20 + 12
        let separator = line(NSRect(x: x - 1, y: 12, width: 1, height: 16))
        background.addSubview(separator)
        x -= 1 + 12

        let actionButtons = [
            actionButton("Open", keys: ["↵"], color: Theme.fg, action: #selector(openSelected)),
            actionButton("Show in Finder", keys: ["⌘", "↵"], color: Theme.fg2, action: #selector(revealSelected)),
            actionButton("Copy Path", keys: ["⌘", "C"], color: Theme.fg2, action: #selector(copySelected)),
        ]
        for button in actionButtons.reversed() {
            button.frame.origin = NSPoint(x: x - button.frame.width, y: 10)
            background.addSubview(button)
            x -= button.frame.width + 16
        }
        actionViews = actionButtons + [separator]
        hint.frame = NSRect(x: 40, y: 12, width: x + 16 - 12 - 40, height: 15)
        background.addSubview(hint)

        view = background
    }

    /// Clears the query and shows the empty-query state (recents or the hint message); called on every show.
    func reset() {
        discardMarkedText()
        field.stringValue = ""
        update()
    }

    /// Drops any half-composed input-method text so it cannot come back on the next show.
    func discardMarkedText() {
        guard let editor = field.currentEditor() else { return }
        (editor as? NSTextView)?.unmarkText()
        editor.inputContext?.discardMarkedText()
    }

    // MARK: Text field

    func controlTextDidChange(_ obj: Notification) {
        let signpost = launcherSignposter.beginInterval("query")
        update()
        tableView.layoutSubtreeIfNeeded()  // include row layout in the measured interval
        launcherSignposter.endInterval("query", signpost, "\(self.itemCount) results")
    }

    // Called only for keys the input method did not consume, so Enter mid-composition never lands here.
    func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
        switch selector {
        case #selector(NSResponder.cancelOperation(_:)): hidePanel()
        case #selector(NSResponder.moveUp(_:)): moveSelection(by: -1)
        case #selector(NSResponder.moveDown(_:)): moveSelection(by: 1)
        case #selector(NSResponder.insertNewline(_:)): if let item = selected { open(item) }
        default: return false
        }
        return true
    }

    /// ⌘Enter reveals, ⌘C copies the selected item's path. Input methods do not use ⌘ keys.
    func handleKeyEquivalent(_ event: NSEvent) -> Bool {
        guard event.modifierFlags.intersection([.command, .shift, .option, .control]) == .command, let item = selected
        else { return false }
        switch event.keyCode {
        case 36, 76:  // Return, keypad Enter
            reveal(item)
            return true
        default:
            guard event.charactersIgnoringModifiers?.lowercased() == "c",
                  (field.currentEditor()?.selectedRange.length ?? 0) == 0
            else { return false }
            copyPath(item)
            return true
        }
    }

    // MARK: Actions

    private var selected: Item? {
        guard rows.indices.contains(tableView.selectedRow), case .item(let item) = rows[tableView.selectedRow]
        else { return nil }
        return item
    }

    @objc private func rowDoubleClicked() {
        guard rows.indices.contains(tableView.clickedRow), case .item(let item) = rows[tableView.clickedRow]
        else { return }
        open(item)
    }

    @objc private func openSelected() { if let item = selected { open(item) } }
    @objc private func revealSelected() { if let item = selected { reveal(item) } }
    @objc private func copySelected() { if let item = selected { copyPath(item) } }

    @objc private func openSettings() {
        NSApp.sendAction(#selector(AppDelegate.showSettings(_:)), to: nil, from: self)
    }

    private func open(_ item: Item) {
        hidePanel()
        // Async: the synchronous open(_:) blocks the main thread while the app launches, keeping the panel on screen.
        Task {
            do {
                _ = try await NSWorkspace.shared.open(item.url, configuration: NSWorkspace.OpenConfiguration())
                usage.record(item)
            } catch {
                catalog.reloadAll()
            }
        }
    }

    private func reveal(_ item: Item) {
        hidePanel()
        guard FileManager.default.fileExists(atPath: item.url.path) else {
            catalog.reloadAll()
            return
        }
        NSWorkspace.shared.activateFileViewerSelecting([item.url])
        usage.record(item)
    }

    private func copyPath(_ item: Item) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(item.url.path, forType: .string)
    }

    private func hidePanel() {
        (view.window as? LauncherPanel)?.hide()
    }

    /// Moves to the next item row in that direction, skipping headers; stays put at either end.
    private func moveSelection(by delta: Int) {
        var row = tableView.selectedRow + delta
        while rows.indices.contains(row) {
            if case .item = rows[row] { return select(row) }
            row += delta
        }
    }

    private func select(_ row: Int) {
        tableView.selectRowIndexes([row], byExtendingSelection: false)
        if row > 0, case .header = rows[row - 1] { tableView.scrollRowToVisible(row - 1) }  // keep its header in view
        tableView.scrollRowToVisible(row)
    }

    private func updateActions() {
        let enabled = selected != nil
        for view in actionViews { view.isHidden = !enabled }
    }

    // MARK: States

    private var listFrame: NSRect {
        NSRect(x: 0, y: Self.footerHeight, width: Self.width, height: Self.height - Self.searchHeight - Self.footerHeight)
    }

    /// Rebuilds the list for the current query: recents when it is empty, search results otherwise.
    private func update() {
        query = field.stringValue
        let empty = fold(query).isEmpty
        let items = empty
            ? recents(in: catalog.items, usage: usage.all)
            : search(query: query, in: catalog.items, usage: usage.all, now: .now)
        let apps = items.filter { $0.kind == .app }
        let others = items.filter { $0.kind != .app }
        rows = []
        if !apps.isEmpty { rows += [.header(empty ? "Recent Applications" : "Applications")] + apps.map(Row.item) }
        if !others.isEmpty { rows += [.header(empty ? "Recent Files and Folders" : "Files and Folders")] + others.map(Row.item) }
        itemCount = items.count

        switch (empty, items.isEmpty) {
        case (true, true):
            hint.stringValue = ""
            showMessage(nil, "Type to search apps, files, folders")
        case (true, false):
            hint.stringValue = "Recent · ↑↓ to select"
        case (false, true):
            hint.stringValue = "Accents are optional"
            showMessage(
                "No results for “\(query)”",
                "Sonic only searches apps and the items directly inside Desktop, Documents and Downloads.")
        case (false, false):
            hint.stringValue = "\(items.count) \(items.count == 1 ? "result" : "results") · ↑↓ to select"
        }
        message.isHidden = !items.isEmpty

        tableView.reloadData()
        if items.isEmpty { tableView.deselectAll(nil) } else { select(1) }  // row 0 is always a header
        updateActions()
    }

    /// Centers an optional title (15 semibold) over a detail line (13, secondary) in the list area.
    private func showMessage(_ title: String?, _ detail: String) {
        let center = NSMutableParagraphStyle()
        center.alignment = .center
        center.paragraphSpacing = 6
        let text = NSMutableAttributedString()
        if let title {
            text.append(NSAttributedString(string: title + "\n", attributes: [
                .font: NSFont.systemFont(ofSize: 15, weight: .semibold), .foregroundColor: Theme.fg, .paragraphStyle: center,
            ]))
        }
        text.append(NSAttributedString(string: detail, attributes: [
            .font: NSFont.systemFont(ofSize: 13), .foregroundColor: Theme.fg2, .paragraphStyle: center,
        ]))
        message.attributedStringValue = text
        let list = listFrame
        let width = list.width - 80
        let height = ceil(message.sizeThatFits(NSSize(width: width, height: list.height)).height)
        message.frame = NSRect(x: 40, y: (list.midY - height / 2).rounded(), width: width, height: height)
    }

    // MARK: Table

    func numberOfRows(in tableView: NSTableView) -> Int { rows.count }

    func tableView(_ tableView: NSTableView, heightOfRow row: Int) -> CGFloat {
        if case .header = rows[row] { Self.headerHeight } else { Self.rowHeight }
    }

    func tableView(_ tableView: NSTableView, shouldSelectRow row: Int) -> Bool {
        if case .item = rows[row] { true } else { false }
    }

    /// A click on blank space would clear the selection; put the last item row back while results exist.
    func tableViewSelectionDidChange(_ notification: Notification) {
        if tableView.selectedRow >= 0 {
            lastSelectedRow = tableView.selectedRow
        } else if rows.indices.contains(lastSelectedRow), case .item = rows[lastSelectedRow] {
            tableView.selectRowIndexes([lastSelectedRow], byExtendingSelection: false)
        }
        updateActions()
    }

    func tableView(_ tableView: NSTableView, rowViewForRow row: Int) -> NSTableRowView? {
        SelectionRowView()
    }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        switch rows[row] {
        case .header(let title):
            let cell = tableView.makeView(withIdentifier: HeaderCell.identifier, owner: nil) as? HeaderCell ?? HeaderCell()
            cell.title.stringValue = title
            return cell
        case .item(let item):
            let cell = tableView.makeView(withIdentifier: ItemCell.identifier, owner: nil) as? ItemCell ?? ItemCell()
            switch item.kind {
            case .app:
                let key = item.url.path as NSString
                if icons.object(forKey: key) == nil {
                    icons.setObject(NSWorkspace.shared.icon(forFile: item.url.path), forKey: key)
                }
                cell.configure(item, query: query, icon: icons.object(forKey: key), tint: nil)
            case .file: cell.configure(item, query: query, icon: Self.fileIcon, tint: Theme.fg2)
            case .folder: cell.configure(item, query: query, icon: Self.folderIcon, tint: Theme.fg2)
            }
            return cell
        }
    }

    // MARK: Builders

    private static func symbol(_ name: String, size: CGFloat, weight: NSFont.Weight = .regular) -> NSImage? {
        NSImage(systemSymbolName: name, accessibilityDescription: nil)?
            .withSymbolConfiguration(.init(pointSize: size, weight: weight))
    }

    private func line(_ frame: NSRect) -> NSBox {
        let box = NSBox(frame: frame)
        box.boxType = .custom
        box.titlePosition = .noTitle
        box.borderWidth = 0
        box.fillColor = Theme.line
        return box
    }

    /// Label followed by one 20×20 keycap per key; the whole group is one click target.
    private func actionButton(_ title: String, keys: [String], color: NSColor, action: Selector) -> NSButton {
        let button = ActionButton(title: "", target: self, action: action)
        button.isBordered = false
        button.refusesFirstResponder = true
        button.setAccessibilityLabel(title)
        let text = label(size: 12, color: color)
        text.setAccessibilityElement(false)  // the button's label already speaks for them
        text.stringValue = title
        // `intrinsicContentSize` comes out a few points short and truncates the title.
        var x = ceil(text.sizeThatFits(NSSize(width: CGFloat.greatestFiniteMagnitude, height: 15)).width) + 1
        text.frame = NSRect(x: 0, y: 2, width: x, height: 15)
        button.addSubview(text)
        x += 6
        for key in keys {
            let cap = NSBox(frame: NSRect(x: x, y: 0, width: 20, height: 20))
            cap.boxType = .custom
            cap.titlePosition = .noTitle
            cap.borderWidth = 0
            cap.cornerRadius = 5
            cap.fillColor = Theme.key
            cap.contentViewMargins = .zero
            cap.setAccessibilityElement(false)
            let glyph = label(size: 12, color: Theme.fg3)
            glyph.stringValue = key
            glyph.alignment = .center
            glyph.setAccessibilityElement(false)
            glyph.frame = NSRect(x: 0, y: 2, width: 20, height: 15)
            cap.contentView?.addSubview(glyph)
            button.addSubview(cap)
            x += 24
        }
        button.frame = NSRect(x: 0, y: 0, width: x - 4, height: 20)
        return button
    }
}

@MainActor
private func label(size: CGFloat, weight: NSFont.Weight = .regular, color: NSColor) -> NSTextField {
    let label = NSTextField(labelWithString: "")
    label.font = .systemFont(ofSize: size, weight: weight)
    label.textColor = color
    label.lineBreakMode = .byTruncatingTail
    return label
}

/// Search field whose field editor draws the caret in the accent color.
private final class SearchField: NSTextField {
    override class var cellClass: AnyClass? {
        get { SearchFieldCell.self }
        set {}
    }
}

private final class SearchFieldCell: NSTextFieldCell {
    override func setUpFieldEditorAttributes(_ textObj: NSText) -> NSText {
        let editor = super.setUpFieldEditorAttributes(textObj)
        (editor as? NSTextView)?.insertionPointColor = Theme.accent
        return editor
    }
}

/// Hosting view that never takes mouse events, so it cannot steal focus from the search field.
private final class InertHostingView<Content: View>: NSHostingView<Content> {
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
}

/// Clicks on the label or keycaps land on the button itself.
private final class ActionButton: NSButton {
    override func hitTest(_ point: NSPoint) -> NSView? {
        super.hitTest(point) == nil ? nil : self
    }
}

/// System selection. The table is never first responder, so force the active (accent) look.
private final class SelectionRowView: NSTableRowView {
    override var isEmphasized: Bool {
        get { true }
        set {}
    }
}

private final class HeaderCell: NSTableCellView {
    static let identifier = NSUserInterfaceItemIdentifier("header")
    let title = label(size: 12, weight: .semibold, color: Theme.fg2)

    init() {
        let width = LauncherViewController.width
        super.init(frame: NSRect(x: 0, y: 0, width: width, height: 26))
        identifier = Self.identifier
        title.frame = NSRect(x: 2, y: 5, width: width - 4, height: 15)
        title.autoresizingMask = [.width]
        addSubview(title)
    }

    required init?(coder: NSCoder) { fatalError("not used") }
}

/// One line: icon 28, name, parent path, kind label on the right; 10pt gaps, 8pt inside the selection (the system insets the cell 6pt, plus 2).
private final class ItemCell: NSTableCellView {
    static let identifier = NSUserInterfaceItemIdentifier("item")
    private let icon = NSImageView()
    private let name = label(size: 15, color: Theme.fg)
    private let path = label(size: 11, color: Theme.fg2)
    private let kind = label(size: 11, color: Theme.fg2)

    init() {
        super.init(frame: NSRect(x: 0, y: 0, width: LauncherViewController.width, height: 38))
        identifier = Self.identifier
        icon.imageScaling = .scaleProportionallyUpOrDown
        [icon, name, path, kind].forEach(addSubview)
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    private var shown: (name: String, query: String, tinted: Bool) = ("", "", false)

    /// White content on the accent selection, system label colors otherwise.
    override var backgroundStyle: NSView.BackgroundStyle {
        didSet { applyColors() }
    }

    private func applyColors() {
        let selected = backgroundStyle == .emphasized
        let secondary: NSColor = selected ? .alternateSelectedControlTextColor : Theme.fg2
        name.attributedStringValue = Self.highlighted(shown.name, query: shown.query, selected: selected)
        path.textColor = secondary
        kind.textColor = secondary
        icon.contentTintColor = shown.tinted ? secondary : nil
    }

    func configure(_ item: Item, query: String, icon image: NSImage?, tint: NSColor?) {
        icon.image = image
        shown = (item.name, query, tint != nil)
        applyColors()
        path.stringValue = item.kind == .app
            ? "" : (item.url.deletingLastPathComponent().path as NSString).abbreviatingWithTildeInPath
        kind.stringValue = kindLabel(for: item)
        layoutContent()
    }

    override func resizeSubviews(withOldSize oldSize: NSSize) {
        super.resizeSubviews(withOldSize: oldSize)
        layoutContent()
    }

    /// The name keeps its full width unless it would push into the kind label; the path takes what is left.
    private func layoutContent() {
        icon.frame = NSRect(x: 2, y: (bounds.midY - 14).rounded(), width: 28, height: 28)
        let kindWidth = Self.fitWidth(kind)
        let kindX = bounds.width - 2 - kindWidth
        place(kind, x: kindX, width: kindWidth)
        let nameWidth = max(0, min(Self.fitWidth(name), kindX - 10 - 36))
        place(name, x: 36, width: nameWidth)  // 8pt after the icon, counting the label's own 2pt padding
        let pathX = 36 + nameWidth + 10
        place(path, x: pathX, width: max(0, kindX - 10 - pathX))
    }

    /// Width the text needs right now. `intrinsicContentSize` can lag behind a reused cell's new text,
    /// which truncated names that had room.
    private static func fitWidth(_ field: NSTextField) -> CGFloat {
        ceil(field.sizeThatFits(NSSize(width: CGFloat.greatestFiniteMagnitude, height: 38)).width) + 1
    }

    private func place(_ field: NSTextField, x: CGFloat, width: CGFloat) {
        let height = ceil(field.sizeThatFits(NSSize(width: CGFloat.greatestFiniteMagnitude, height: 38)).height)
        field.frame = NSRect(x: x, y: ((bounds.height - height) / 2).rounded(), width: width, height: height)
    }

    /// The contiguous match in semibold fg, the rest in fg3; the whole name semibold fg when there is none.
    private static func highlighted(_ name: String, query: String, selected: Bool) -> NSAttributedString {
        let truncate = NSMutableParagraphStyle()
        truncate.lineBreakMode = .byTruncatingTail
        let strong: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 15, weight: .semibold), .paragraphStyle: truncate,
            .foregroundColor: selected ? NSColor.alternateSelectedControlTextColor : Theme.fg,
        ]
        guard let range = highlightRange(query: query, in: name) else {
            return NSAttributedString(string: name, attributes: strong)
        }
        let text = NSMutableAttributedString(string: name, attributes: [
            .font: NSFont.systemFont(ofSize: 15), .paragraphStyle: truncate,
            .foregroundColor: selected ? NSColor.alternateSelectedControlTextColor : Theme.fg3,
        ])
        text.setAttributes(strong, range: NSRange(range, in: name))
        return text
    }
}
