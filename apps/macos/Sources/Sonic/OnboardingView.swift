import Observation
import SwiftUI

/// State the first-run window shows; re-read whenever the window becomes key.
@Observable
@MainActor
final class OnboardingModel {
    var spotlightOn = spotlightHoldsCommandSpace()
    /// Set once the user pressed "Grant Access"; folders are not probed before that (no early prompts).
    var granted = false
    var readable: [String: Bool] = [:]

    func refresh() {
        spotlightOn = spotlightHoldsCommandSpace()
        if granted { for name in SettingsModel.folders { readable[name] = SettingsModel.isReadable(name) } }
    }
}

struct OnboardingView: View {
    let model: OnboardingModel
    let settings: SettingsModel
    let app: AppDelegate

    // Stock controls and system colors, so the window follows the system's current look.
    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    SonicMark(size: 56)
                    Text("Set Up Sonic").font(.title.weight(.semibold))
                    Text("Two steps, done once. After that, press \(settings.shortcut) to bring up Sonic.")
                        .foregroundStyle(.secondary)
                }

                step(1, "Free ⌘Space for Sonic") {
                    Text("macOS reserves ⌘Space for Spotlight. Turn that shortcut off in System Settings → Keyboard → Keyboard Shortcuts → Spotlight so Sonic can use it.")
                        .foregroundStyle(.secondary)
                    HStack {
                        if model.spotlightOn {
                            StatusLabel(text: "Spotlight still holds ⌘Space", icon: "exclamationmark.triangle.fill", color: .orange)
                        } else {
                            StatusLabel(text: "⌘Space is free", icon: "checkmark.circle.fill", color: .green)
                        }
                        Spacer()
                        Button("Open System Settings") {
                            if let url = URL(string: "x-apple.systempreferences:com.apple.Keyboard-Settings.extension") {
                                NSWorkspace.shared.open(url)
                            }
                        }
                    }
                }

                step(2, "Allow reading three folders") {
                    Text("Sonic finds files in ~/Desktop, ~/Documents and ~/Downloads. It only reads the names of the items directly inside these three folders. macOS will ask for permission for each folder.")
                        .foregroundStyle(.secondary)
                    HStack(spacing: 12) {
                        ForEach(SettingsModel.folders, id: \.self) { name in folder(name) }
                        Spacer()
                        if model.granted {
                            Button("Grant Access") { app.grantFolderAccess() }
                        } else {
                            Button("Grant Access") { app.grantFolderAccess() }.buttonStyle(.borderedProminent)
                        }
                    }
                }
            }
            .padding(.horizontal, 28)
            .padding(.top, 36)
            .padding(.bottom, 20)

            Divider()
            HStack(spacing: 8) {
                Spacer()
                Button("Later") { app.postponeOnboarding() }
                Button("Done") { app.finishOnboarding() }.keyboardShortcut(.defaultAction)
            }
            .padding(.horizontal, 28)
            .frame(height: 56)
        }
        .controlSize(.large)
        .frame(width: 600)
        .fixedSize(horizontal: false, vertical: true)
    }

    /// A numbered step in a system group box.
    private func step(_ number: Int, _ title: String, @ViewBuilder content: () -> some View) -> some View {
        GroupBox {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "\(number).circle.fill")
                    .font(.title2)
                    .foregroundStyle(.secondary)
                VStack(alignment: .leading, spacing: 10) {
                    Text(title).font(.headline)
                    content().fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(8)
        }
    }

    /// Folder name; after "Grant Access" it carries the read result.
    private func folder(_ name: String) -> some View {
        HStack(spacing: 4) {
            if !model.granted {
                Image(systemName: "folder").foregroundStyle(.secondary)
            } else if model.readable[name] == true {
                Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
            } else {
                Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
            }
            Text(name)
        }
    }
}
