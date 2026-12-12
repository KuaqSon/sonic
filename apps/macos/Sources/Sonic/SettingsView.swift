import Carbon.HIToolbox
import Observation
import ServiceManagement
import SonicCore
import SwiftUI

/// State the settings window shows. The hotkey itself lives in `AppDelegate`.
@Observable
@MainActor
final class SettingsModel {
    static let folders = ["Desktop", "Documents", "Downloads"]

    /// Carbon key code and modifier mask of the launcher shortcut.
    var keyCode: Int
    var modifiers: Int
    var hotKeyRegistered = false
    var isRecording = false
    /// Set when the last recorded shortcut could not be registered.
    var rejectedShortcut: String?
    /// Whether launch checks GitHub for a newer release; off means no request at launch.
    var checkUpdates: Bool {
        didSet { UserDefaults.standard.set(checkUpdates, forKey: "checkUpdates") }
    }
    /// Result of the last update check; nil until one finishes.
    var update: UpdateResult?
    var isCheckingUpdate = false

    var launchAtLogin = SMAppService.Status.notRegistered
    var loginError: String?
    var spotlightOn = false
    var readable: [String: Bool] = [:]
    let catalog: CatalogStore
    /// Folders are probed only once file scanning is on; probing earlier triggers unexplained macOS prompts.
    var filesEnabled: Bool { catalog.filesEnabled }

    init(catalog: CatalogStore) {
        self.catalog = catalog
        let defaults = UserDefaults.standard
        keyCode = defaults.object(forKey: "hotKeyCode") as? Int ?? kVK_Space
        modifiers = defaults.object(forKey: "hotKeyModifiers") as? Int ?? cmdKey
        checkUpdates = defaults.object(forKey: "checkUpdates") as? Bool ?? true
    }

    var shortcut: String { shortcutString(keyCode: keyCode, carbonModifiers: modifiers) }
    var spotlightConflict: Bool { spotlightOn && keyCode == kVK_Space && modifiers == cmdKey }

    /// Re-reads system state; called whenever the settings window becomes key.
    func refresh() {
        launchAtLogin = SMAppService.mainApp.status
        spotlightOn = spotlightHoldsCommandSpace()
        if filesEnabled { for name in Self.folders { readable[name] = Self.isReadable(name) } }
    }

    /// Whether `~/<name>` can be listed (this is what triggers the macOS permission prompt).
    static func isReadable(_ name: String) -> Bool {
        let home = FileManager.default.homeDirectoryForCurrentUser
        return (try? FileManager.default.contentsOfDirectory(atPath: home.appending(path: name).path)) != nil
    }

    func setLaunchAtLogin(_ on: Bool) {
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            loginError = nil
        } catch {
            loginError = error.localizedDescription
        }
        launchAtLogin = SMAppService.mainApp.status
    }
}

struct SettingsView: View {
    @Bindable var model: SettingsModel
    let app: AppDelegate

    private static let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
    private static let privacyURL = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_FilesAndFolders")

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            group("Chung") {
                row {
                    Text("Phím tắt gọi Sonic")
                    Spacer()
                    if model.isRecording {
                        Text("Nhấn phím tắt mới…").foregroundStyle(Color(nsColor: Theme.fg2))
                    } else {
                        keycaps
                    }
                    Button(model.isRecording ? "Huỷ" : "Đổi…") {
                        model.isRecording ? app.stopRecording() : app.startRecording()
                    }
                    .buttonStyle(SonicButtonStyle())
                }
                if let rejected = model.rejectedShortcut {
                    warning("Không đăng ký được \(rejected), vẫn dùng \(model.shortcut).")
                }
                if !model.hotKeyRegistered {
                    warning("Phím tắt \(model.shortcut) chưa được đăng ký. Hãy chọn phím tắt khác.")
                }
                if model.spotlightConflict {
                    warning("Spotlight đang dùng ⌘Space. Tắt phím tắt của Spotlight trong Cài đặt hệ thống → Bàn phím → Phím tắt bàn phím, hoặc chọn phím tắt khác.")
                }
                divider
                row {
                    Text("Khởi động cùng máy")
                    Spacer()
                    toggle("Khởi động cùng máy", isOn: Binding(
                        get: { model.launchAtLogin == .enabled },
                        set: { model.setLaunchAtLogin($0) }
                    ))
                }
                if model.launchAtLogin == .requiresApproval {
                    warning("Cần cho phép Sonic trong Cài đặt hệ thống → Cài đặt chung → Mục đăng nhập.")
                }
                if let error = model.loginError { warning(error) }
            }

            group("Cập nhật") {
                row {
                    Text("Kiểm tra bản mới khi khởi động")
                    Spacer()
                    toggle("Kiểm tra bản mới khi khởi động", isOn: $model.checkUpdates)
                }
                divider
                row {
                    Text("Phiên bản \(Self.version)")
                    Spacer()
                    switch model.update {
                    case .upToDate?: status("Đang dùng bản mới nhất", icon: "checkmark", color: Theme.ok)
                    case .available(let version, let url)?:
                        status("Có bản \(version)", color: Theme.fg)
                        Button("Tải về") { NSWorkspace.shared.open(url) }.buttonStyle(SonicButtonStyle(prominent: true))
                    case .failed?: status("Không kiểm tra được", icon: "exclamationmark.triangle.fill", color: Theme.warn)
                    case nil: EmptyView()
                    }
                    Button("Kiểm tra ngay") { app.checkUpdateNow() }
                        .buttonStyle(SonicButtonStyle())
                        .disabled(model.isCheckingUpdate)
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                group("Quyền đọc thư mục") {
                    ForEach(Array(SettingsModel.folders.enumerated()), id: \.element) { index, name in
                        if index > 0 { divider }
                        row {
                            Image(systemName: "folder").foregroundStyle(Color(nsColor: Theme.fg2))
                            Text(name)
                            Spacer()
                            switch model.filesEnabled ? model.readable[name] : nil {
                            case true?: status("Đã cho phép", icon: "checkmark", color: Theme.ok)
                            case false?:
                                status("Bị từ chối", icon: "exclamationmark.triangle.fill", color: Theme.warn)
                                Button("Mở System Settings") {
                                    if let url = Self.privacyURL { NSWorkspace.shared.open(url) }
                                }
                                .buttonStyle(SonicButtonStyle())
                            case nil: status("Chưa cấp quyền", color: Theme.fg2)
                            }
                        }
                    }
                    if !model.filesEnabled {
                        divider
                        row {
                            Spacer()
                            Button("Cấp quyền") { app.grantFolderAccess() }.buttonStyle(SonicButtonStyle(prominent: true))
                        }
                    }
                }
                Text("Thư mục bị từ chối sẽ được bỏ qua, Sonic vẫn chạy bình thường.")
                    .font(.system(size: 12))
                    .foregroundStyle(Color(nsColor: Theme.fg2))
            }

            HStack {
                Spacer()
                Button("Thoát Sonic") { NSApp.terminate(nil) }.buttonStyle(SonicButtonStyle())
            }
        }
        .font(.system(size: 13))
        .foregroundStyle(Color(nsColor: Theme.fg))
        .padding(.vertical, 20)
        .padding(.horizontal, 24)
        .frame(width: 620)
        .fixedSize(horizontal: false, vertical: true)
    }

    // MARK: Building blocks

    /// Group title, then a card holding its rows.
    private func group(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Color(nsColor: Theme.fg2))
            VStack(spacing: 0) { content() }
                .background(Color(nsColor: Theme.card), in: RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Color(nsColor: Theme.line)))
        }
    }

    private func row(@ViewBuilder content: () -> some View) -> some View {
        HStack(spacing: 10) { content() }
            .padding(.horizontal, 14)
            .frame(minHeight: 44)
    }

    private var divider: some View {
        Rectangle().fill(Color(nsColor: Theme.line)).frame(height: 1).padding(.leading, 14)
    }

    private func toggle(_ label: String, isOn: Binding<Bool>) -> some View {
        Toggle(label, isOn: isOn).labelsHidden().toggleStyle(.switch).tint(Color(nsColor: Theme.accent))
    }

    /// One keycap per modifier, then one for the key.
    private var keycaps: some View {
        let shortcut = model.shortcut
        let modifiers = shortcut.prefix { "⌃⌥⇧⌘".contains($0) }
        let keys = modifiers.map(String.init) + [String(shortcut.dropFirst(modifiers.count))]
        return HStack(spacing: 4) {
            ForEach(Array(keys.enumerated()), id: \.offset) { _, key in
                Text(key)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color(nsColor: Theme.fg3))
                    .padding(.horizontal, 6)
                    .frame(minWidth: 22, minHeight: 22)
                    .background(Color(nsColor: Theme.key), in: RoundedRectangle(cornerRadius: 6))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(shortcut)
    }

    /// Warning line inside a card, right under the row it belongs to.
    private func warning(_ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Image(systemName: "exclamationmark.triangle.fill")
            Text(text).fixedSize(horizontal: false, vertical: true)
        }
        .font(.system(size: 12))
        .foregroundStyle(Color(nsColor: Theme.warn))
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 14)
        .padding(.bottom, 10)
    }

    private func status(_ text: String, icon: String? = nil, color: NSColor) -> some View {
        StatusLabel(text: text, icon: icon, color: color)
    }
}

/// Status text with an optional leading SF Symbol, tinted with a theme color.
struct StatusLabel: View {
    let text: String
    var icon: String?
    let color: NSColor

    var body: some View {
        HStack(spacing: 4) {
            if let icon { Image(systemName: icon) }
            Text(text)
        }
        .foregroundStyle(Color(nsColor: color))
    }
}

/// Secondary button (28 high, radius 7, `key` fill); `prominent` fills it with the accent instead.
struct SonicButtonStyle: ButtonStyle {
    var prominent = false
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13))
            .foregroundStyle(prominent ? Color(red: 0x0b / 255, green: 0x12 / 255, blue: 0x20 / 255) : Color(nsColor: Theme.fg))
            .padding(.horizontal, 12)
            .frame(height: 28)
            .background(Color(nsColor: prominent ? Theme.accent : Theme.key), in: RoundedRectangle(cornerRadius: 7))
            .contentShape(RoundedRectangle(cornerRadius: 7))
            .opacity(!isEnabled ? 0.5 : configuration.isPressed ? 0.75 : 1)
    }
}
