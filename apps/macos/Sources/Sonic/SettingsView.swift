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
    var updateURL: URL?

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
    let model: SettingsModel
    let app: AppDelegate

    var body: some View {
        Form {
            Section("Phím tắt") {
                LabeledContent("Mở Sonic") {
                    Button(model.isRecording ? "Nhấn phím tắt mới… (Esc để huỷ)" : model.shortcut) {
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
            }

            Section("Khởi động") {
                Toggle("Mở Sonic khi đăng nhập", isOn: Binding(
                    get: { model.launchAtLogin == .enabled },
                    set: { model.setLaunchAtLogin($0) }
                ))
                if model.launchAtLogin == .requiresApproval {
                    warning("Cần cho phép Sonic trong Cài đặt hệ thống → Cài đặt chung → Mục đăng nhập.")
                }
                if let error = model.loginError { warning(error) }
            }

            Section("Quyền truy cập thư mục") {
                ForEach(SettingsModel.folders, id: \.self) { name in
                    LabeledContent("~/\(name)", value: model.readable[name].map { $0 ? "Đọc được" : "Không đọc được" } ?? "Chưa cấp quyền")
                }
                if !model.filesEnabled {
                    Button("Cấp quyền") { app.grantFolderAccess() }
                }
                Button("Mở cài đặt Quyền riêng tư…") {
                    if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_FilesAndFolders") {
                        NSWorkspace.shared.open(url)
                    }
                }
            }

            Section {
                if let url = model.updateURL {
                    Link("Có bản mới", destination: url)
                } else {
                    LabeledContent("Phiên bản", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?")
                }
                Button("Thoát Sonic") { NSApp.terminate(nil) }
            }
        }
        .formStyle(.grouped)
        .frame(width: 460)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func warning(_ text: String) -> some View {
        Label(text, systemImage: "exclamationmark.triangle.fill").foregroundStyle(.orange)
    }
}
