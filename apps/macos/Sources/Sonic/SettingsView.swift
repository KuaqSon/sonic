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

    // Stock grouped form and controls, so the window follows the system's current look.
    var body: some View {
        Form {
            Section("Chung") {
                LabeledContent("Phím tắt gọi Sonic") {
                    if model.isRecording {
                        Text("Nhấn phím tắt mới…")
                    } else {
                        keycaps
                    }
                    Button(model.isRecording ? "Huỷ" : "Đổi…") {
                        model.isRecording ? app.stopRecording() : app.startRecording()
                    }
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
                LabeledContent("Vị trí cửa sổ Sonic") {
                    Button("Đặt lại về giữa") { UserDefaults.standard.removeObject(forKey: LauncherPanel.positionKey) }
                }
                Toggle("Khởi động cùng máy", isOn: Binding(
                    get: { model.launchAtLogin == .enabled },
                    set: { model.setLaunchAtLogin($0) }
                ))
                if model.launchAtLogin == .requiresApproval {
                    warning("Cần cho phép Sonic trong Cài đặt hệ thống → Cài đặt chung → Mục đăng nhập.")
                }
                if let error = model.loginError { warning(error) }
            }

            Section("Cập nhật") {
                Toggle("Kiểm tra bản mới khi khởi động", isOn: $model.checkUpdates)
                LabeledContent("Phiên bản \(Self.version)") {
                    switch model.update {
                    case .upToDate?: StatusLabel(text: "Đang dùng bản mới nhất", icon: "checkmark.circle.fill", color: .green)
                    case .available(let version, let url)?:
                        Text("Có bản \(version)")
                        Button("Tải về") { NSWorkspace.shared.open(url) }.buttonStyle(.borderedProminent)
                    case .failed?: StatusLabel(text: "Không kiểm tra được", icon: "exclamationmark.triangle.fill", color: .orange)
                    case nil: EmptyView()
                    }
                    Button("Kiểm tra ngay") { app.checkUpdateNow() }.disabled(model.isCheckingUpdate)
                }
            }

            Section {
                ForEach(SettingsModel.folders, id: \.self) { name in
                    LabeledContent {
                        switch model.filesEnabled ? model.readable[name] : nil {
                        case true?: StatusLabel(text: "Đã cho phép", icon: "checkmark.circle.fill", color: .green)
                        case false?:
                            StatusLabel(text: "Bị từ chối", icon: "exclamationmark.triangle.fill", color: .orange)
                            Button("Mở System Settings") {
                                if let url = Self.privacyURL { NSWorkspace.shared.open(url) }
                            }
                        case nil: Text("Chưa cấp quyền")
                        }
                    } label: {
                        Label(name, systemImage: "folder")
                    }
                }
                if !model.filesEnabled {
                    LabeledContent("Sonic chưa được đọc ba thư mục này.") {
                        Button("Cấp quyền") { app.grantFolderAccess() }.buttonStyle(.borderedProminent)
                    }
                }
            } header: {
                Text("Quyền đọc thư mục")
            } footer: {
                Text("Thư mục bị từ chối sẽ được bỏ qua, Sonic vẫn chạy bình thường.")
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            Section("Giới thiệu") {
                HStack(spacing: 12) {
                    SonicMark(size: 48)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Sonic").font(.headline)
                        Text("Phiên bản \(Self.version)").foregroundStyle(.secondary)
                        Text("Trình khởi chạy nhanh cho macOS: tìm ứng dụng, tệp và thư mục.")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    if let url = URL(string: "https://github.com/\(updateRepo)") {
                        Link("GitHub", destination: url)
                    }
                }
            }

            Section {
                HStack {
                    Spacer()
                    Button("Thoát Sonic") { NSApp.terminate(nil) }
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 540)
        .fixedSize(horizontal: false, vertical: true)
    }

    /// One keycap per modifier, then one for the key.
    private var keycaps: some View {
        let shortcut = model.shortcut
        let modifiers = shortcut.prefix { "⌃⌥⇧⌘".contains($0) }
        let keys = modifiers.map(String.init) + [String(shortcut.dropFirst(modifiers.count))]
        return HStack(spacing: 4) {
            ForEach(Array(keys.enumerated()), id: \.offset) { _, key in
                Text(key)
                    .font(.callout.weight(.medium))
                    .foregroundStyle(.primary)
                    .padding(.horizontal, 6)
                    .frame(minWidth: 22, minHeight: 22)
                    .background(.quaternary, in: RoundedRectangle(cornerRadius: 6))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(shortcut)
    }

    /// Warning line right under the row it belongs to.
    private func warning(_ text: String) -> some View {
        Label(text, systemImage: "exclamationmark.triangle.fill")
            .font(.callout)
            .foregroundStyle(.orange)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// Status text with an optional leading SF Symbol; the symbol carries the color, the text stays readable.
struct StatusLabel: View {
    let text: String
    var icon: String?
    let color: Color

    var body: some View {
        HStack(spacing: 4) {
            if let icon { Image(systemName: icon).foregroundStyle(color) }
            Text(text)
        }
    }
}
