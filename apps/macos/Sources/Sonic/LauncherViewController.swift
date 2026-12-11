import AppKit
import SonicCore

/// Search field plus results table. Searches synchronously on every text change.
@MainActor
final class LauncherViewController: NSViewController, NSTextFieldDelegate, NSTableViewDataSource, NSTableViewDelegate {
    static let width: CGFloat = 680
    private static let fieldHeight: CGFloat = 64
    private static let rowHeight: CGFloat = 44
    private static let maxVisibleRows = 8

    let field = NSTextField(string: "")
    private let tableView = NSTableView()
    private let scrollView = NSScrollView()
    private let icons = NSCache<NSString, NSImage>()
    private let catalog: CatalogStore
    private let usage: UsageStore
    private var results: [Item] = []

    init(catalog: CatalogStore, usage: UsageStore) {
        self.catalog = catalog
        self.usage = usage
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    override func loadView() {
        let background = NSVisualEffectView(frame: NSRect(x: 0, y: 0, width: Self.width, height: Self.fieldHeight))
        background.material = .popover
        background.blendingMode = .behindWindow
        background.state = .active
        background.wantsLayer = true
        background.layer?.cornerRadius = 16
        background.layer?.masksToBounds = true

        field.isBordered = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.font = .systemFont(ofSize: 22)
        field.delegate = self
        field.frame = NSRect(x: 20, y: 16, width: Self.width - 40, height: 32)
        field.autoresizingMask = [.minYMargin]  // stays pinned to the top as the panel grows
        background.addSubview(field)

        let column = NSTableColumn(identifier: .init("item"))
        column.width = Self.width - 16
        tableView.addTableColumn(column)
        tableView.headerView = nil
        tableView.rowHeight = Self.rowHeight
        tableView.intercellSpacing = .zero
        tableView.style = .fullWidth
        tableView.backgroundColor = .clear
        tableView.refusesFirstResponder = true  // keep typing focus in the field
        tableView.dataSource = self
        tableView.delegate = self
        tableView.target = self
        tableView.action = #selector(rowClicked)

        scrollView.documentView = tableView
        scrollView.drawsBackground = false
        scrollView.hasVerticalScroller = true
        scrollView.scrollerStyle = .overlay
        scrollView.isHidden = true
        background.addSubview(scrollView)

        view = background
    }

    /// Clears the query and the list; called on every show.
    func reset() {
        discardMarkedText()
        field.stringValue = ""
        showResults([])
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
        showResults(search(query: field.stringValue, in: catalog.items, usage: usage.all, now: .now))
        tableView.layoutSubtreeIfNeeded()  // include row layout in the measured interval
        launcherSignposter.endInterval("query", signpost, "\(self.results.count) results")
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
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(item.url.path, forType: .string)
            return true
        }
    }

    // MARK: Actions

    private var selected: Item? {
        results.indices.contains(tableView.selectedRow) ? results[tableView.selectedRow] : nil
    }

    @objc private func rowClicked() {
        if results.indices.contains(tableView.clickedRow) { open(results[tableView.clickedRow]) }
    }

    private func open(_ item: Item) {
        hidePanel()
        guard FileManager.default.fileExists(atPath: item.url.path), NSWorkspace.shared.open(item.url) else {
            catalog.reloadAll()
            return
        }
        usage.record(item)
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

    private func hidePanel() {
        (view.window as? LauncherPanel)?.hide()
    }

    private func moveSelection(by delta: Int) {
        guard !results.isEmpty else { return }
        select(max(0, min(results.count - 1, tableView.selectedRow + delta)))
    }

    private func select(_ row: Int) {
        tableView.selectRowIndexes([row], byExtendingSelection: false)
        tableView.scrollRowToVisible(row)
    }

    private func showResults(_ items: [Item]) {
        results = items
        // Resize without animation, keeping the top edge fixed.
        let rows = CGFloat(min(items.count, Self.maxVisibleRows))
        let listHeight = rows * Self.rowHeight
        let height = Self.fieldHeight + (rows > 0 ? listHeight + 8 : 0)
        if let window = view.window, window.frame.height != height {
            var frame = window.frame
            frame.origin.y = frame.maxY - height
            frame.size.height = height
            window.setFrame(frame, display: false)
            window.invalidateShadow()
        }
        scrollView.frame = NSRect(x: 8, y: 8, width: Self.width - 16, height: listHeight)
        scrollView.isHidden = rows == 0
        tableView.reloadData()
        if !items.isEmpty { select(0) }
    }

    // MARK: Table

    func numberOfRows(in tableView: NSTableView) -> Int { results.count }

    func tableView(_ tableView: NSTableView, rowViewForRow row: Int) -> NSTableRowView? {
        EmphasizedRowView()
    }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        let cell = tableView.makeView(withIdentifier: ResultCell.identifier, owner: nil) as? ResultCell
            ?? ResultCell()
        let item = results[row]
        let key = item.url.path as NSString
        if icons.object(forKey: key) == nil {
            icons.setObject(NSWorkspace.shared.icon(forFile: item.url.path), forKey: key)
        }
        cell.configure(item, icon: icons.object(forKey: key))
        return cell
    }
}

/// The table is never first responder, so force the accent selection color.
private final class EmphasizedRowView: NSTableRowView {
    override var isEmphasized: Bool {
        get { true }
        set {}
    }
}

private final class ResultCell: NSTableCellView {
    static let identifier = NSUserInterfaceItemIdentifier("result")
    private let icon = NSImageView()
    private let name = NSTextField(labelWithString: "")
    private let kind = NSTextField(labelWithString: "")
    private let path = NSTextField(labelWithString: "")

    init() {
        let width = LauncherViewController.width - 16  // the single column's width
        super.init(frame: NSRect(x: 0, y: 0, width: width, height: 44))
        identifier = Self.identifier

        icon.frame = NSRect(x: 12, y: 8, width: 28, height: 28)
        icon.imageScaling = .scaleProportionallyUpOrDown

        name.font = .systemFont(ofSize: 14)
        name.lineBreakMode = .byTruncatingTail
        name.frame = NSRect(x: 52, y: 13, width: width - 164, height: 18)
        name.autoresizingMask = [.width]

        kind.font = .systemFont(ofSize: 11)
        kind.textColor = .secondaryLabelColor
        kind.alignment = .right
        kind.frame = NSRect(x: width - 100, y: 14, width: 88, height: 16)
        kind.autoresizingMask = [.minXMargin]

        path.font = .systemFont(ofSize: 11)
        path.textColor = .secondaryLabelColor
        path.lineBreakMode = .byTruncatingMiddle
        path.frame = NSRect(x: 52, y: 5, width: width - 164, height: 15)
        path.autoresizingMask = [.width]

        [icon, name, kind, path].forEach(addSubview)
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    func configure(_ item: Item, icon image: NSImage?) {
        icon.image = image
        name.stringValue = item.name
        switch item.kind {
        case .app:
            kind.stringValue = "Ứng dụng"
            path.isHidden = true
            name.frame.origin.y = 13
        case .file, .folder:
            kind.stringValue = item.kind == .file ? "Tệp" : "Thư mục"
            path.isHidden = false
            path.stringValue = (item.url.deletingLastPathComponent().path as NSString).abbreviatingWithTildeInPath
            name.frame.origin.y = 21
        }
    }
}
