import Observation
import SwiftUI

/// State the first-run window shows; re-read whenever the window becomes key.
@Observable
@MainActor
final class OnboardingModel {
    var spotlightOn = spotlightHoldsCommandSpace()
    /// Set once the user pressed "Cấp quyền"; folders are not probed before that (no early prompts).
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
                    Text("Thiết lập Sonic").font(.title.weight(.semibold))
                    Text("Hai bước, làm một lần. Sau đó bấm \(settings.shortcut) là Sonic hiện ra.")
                        .foregroundStyle(.secondary)
                }

                step(1, "Nhường ⌘Space cho Sonic") {
                    Text("macOS dành ⌘Space cho Spotlight. Hãy tắt phím tắt đó trong Cài đặt hệ thống → Bàn phím → Phím tắt bàn phím → Spotlight, để Sonic dùng được.")
                        .foregroundStyle(.secondary)
                    HStack {
                        if model.spotlightOn {
                            StatusLabel(text: "Spotlight vẫn đang giữ ⌘Space", icon: "exclamationmark.triangle.fill", color: .orange)
                        } else {
                            StatusLabel(text: "⌘Space đã trống", icon: "checkmark.circle.fill", color: .green)
                        }
                        Spacer()
                        Button("Mở System Settings") {
                            if let url = URL(string: "x-apple.systempreferences:com.apple.Keyboard-Settings.extension") {
                                NSWorkspace.shared.open(url)
                            }
                        }
                    }
                }

                step(2, "Cho phép đọc ba thư mục") {
                    Text("Sonic tìm tệp trong ~/Desktop, ~/Documents và ~/Downloads. Sonic chỉ đọc tên các mục nằm trực tiếp trong ba thư mục này. macOS sẽ hỏi quyền cho từng thư mục.")
                        .foregroundStyle(.secondary)
                    HStack(spacing: 12) {
                        ForEach(SettingsModel.folders, id: \.self) { name in folder(name) }
                        Spacer()
                        if model.granted {
                            Button("Cấp quyền") { app.grantFolderAccess() }
                        } else {
                            Button("Cấp quyền") { app.grantFolderAccess() }.buttonStyle(.borderedProminent)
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
                Button("Để sau") { app.postponeOnboarding() }
                Button("Xong") { app.finishOnboarding() }.keyboardShortcut(.defaultAction)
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

    /// Folder name; after "Cấp quyền" it carries the read result.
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
