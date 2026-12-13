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
            Section("General") {
                LabeledContent("Sonic shortcut") {
                    if model.isRecording {
                        Text("Press a new shortcut…")
                    } else {
                        keycaps
                    }
                    Button(model.isRecording ? "Cancel" : "Change…") {
                        model.isRecording ? app.stopRecording() : app.startRecording()
                    }
                }
                if let rejected = model.rejectedShortcut {
                    warning("Could not register \(rejected); still using \(model.shortcut).")
                }
                if !model.hotKeyRegistered {
                    warning("The shortcut \(model.shortcut) is not registered. Choose another shortcut.")
                }
                if model.spotlightConflict {
                    warning("Spotlight is using ⌘Space. Turn off its shortcut in System Settings → Keyboard → Keyboard Shortcuts, or choose another shortcut.")
                }
                LabeledContent("Sonic window position") {
                    Button("Reset to Center") { UserDefaults.standard.removeObject(forKey: LauncherPanel.positionKey) }
                }
                Toggle("Launch at login", isOn: Binding(
                    get: { model.launchAtLogin == .enabled },
                    set: { model.setLaunchAtLogin($0) }
                ))
                if model.launchAtLogin == .requiresApproval {
                    warning("Allow Sonic in System Settings → General → Login Items.")
                }
                if let error = model.loginError { warning(error) }
            }

            Section("Updates") {
                Toggle("Check for updates at launch", isOn: $model.checkUpdates)
                LabeledContent("Version \(Self.version)") {
                    switch model.update {
                    case .upToDate?: StatusLabel(text: "Up to date", icon: "checkmark.circle.fill", color: .green)
                    case .available(let version, let url)?:
                        Text("Version \(version) is available")
                        Button("Download") { NSWorkspace.shared.open(url) }.buttonStyle(.borderedProminent)
                    case .failed?: StatusLabel(text: "Could not check", icon: "exclamationmark.triangle.fill", color: .orange)
                    case nil: EmptyView()
                    }
                    Button("Check Now") { app.checkUpdateNow() }.disabled(model.isCheckingUpdate)
                }
            }

            Section {
                ForEach(SettingsModel.folders, id: \.self) { name in
                    LabeledContent {
                        switch model.filesEnabled ? model.readable[name] : nil {
                        case true?: StatusLabel(text: "Allowed", icon: "checkmark.circle.fill", color: .green)
                        case false?:
                            StatusLabel(text: "Denied", icon: "exclamationmark.triangle.fill", color: .orange)
                            Button("Open System Settings") {
                                if let url = Self.privacyURL { NSWorkspace.shared.open(url) }
                            }
                        case nil: Text("Not granted")
                        }
                    } label: {
                        Label(name, systemImage: "folder")
                    }
                }
                if !model.filesEnabled {
                    LabeledContent("Sonic cannot read these three folders yet.") {
                        Button("Grant Access") { app.grantFolderAccess() }.buttonStyle(.borderedProminent)
                    }
                }
            } header: {
                Text("Folder access")
            } footer: {
                Text("Denied folders are skipped; Sonic keeps working.")
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            Section("About") {
                HStack(spacing: 12) {
                    SonicMark(size: 48)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Sonic").font(.headline)
                        Text("Version \(Self.version)").foregroundStyle(.secondary)
                        Text("A fast launcher for macOS: find apps, files and folders.")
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
                    Button("Quit Sonic") { NSApp.terminate(nil) }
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
