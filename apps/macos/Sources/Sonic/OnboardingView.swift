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

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    SonicMark(size: 28)
                    Text("Thiết lập Sonic").font(.system(size: 24, weight: .medium))
                    Text("Hai bước, làm một lần. Sau đó bấm \(settings.shortcut) là Sonic hiện ra.")
                        .foregroundStyle(Color(nsColor: Theme.fg2))
                }

                step(1, "Nhường ⌘Space cho Sonic") {
                    Text("macOS dành ⌘Space cho Spotlight. Hãy tắt phím tắt đó trong Cài đặt hệ thống → Bàn phím → Phím tắt bàn phím → Spotlight, để Sonic dùng được.")
                    HStack {
                        if model.spotlightOn {
                            StatusLabel(text: "Spotlight vẫn đang giữ ⌘Space", icon: "exclamationmark.triangle.fill", color: Theme.warn)
                        } else {
                            StatusLabel(text: "⌘Space đã trống", icon: "checkmark", color: Theme.ok)
                        }
                        Spacer()
                        Button("Mở System Settings") {
                            if let url = URL(string: "x-apple.systempreferences:com.apple.Keyboard-Settings.extension") {
                                NSWorkspace.shared.open(url)
                            }
                        }
                        .buttonStyle(SonicButtonStyle())
                    }
                }

                step(2, "Cho phép đọc ba thư mục") {
                    Text("Sonic tìm tệp trong ~/Desktop, ~/Documents và ~/Downloads. Sonic chỉ đọc tên các mục nằm trực tiếp trong ba thư mục này. macOS sẽ hỏi quyền cho từng thư mục.")
                    HStack(spacing: 8) {
                        ForEach(SettingsModel.folders, id: \.self) { name in chip(name) }
                        Spacer()
                        Button("Cấp quyền") { app.grantFolderAccess() }.buttonStyle(SonicButtonStyle(prominent: true))
                    }
                }
            }
            .padding(.horizontal, 28)
            .padding(.top, 28)
            .padding(.bottom, 20)

            Rectangle().fill(Color(nsColor: Theme.line)).frame(height: 1)
            HStack(spacing: 8) {
                Spacer()
                Button("Để sau") { app.postponeOnboarding() }.buttonStyle(SonicButtonStyle())
                Button("Xong") { app.finishOnboarding() }
                    .buttonStyle(SonicButtonStyle())
                    .keyboardShortcut(.defaultAction)
            }
            .padding(.horizontal, 28)
            .frame(height: 60)
        }
        .font(.system(size: 13))
        .foregroundStyle(Color(nsColor: Theme.fg))
        .frame(width: 640)
        .fixedSize(horizontal: false, vertical: true)
        .ignoresSafeArea(.container, edges: .top)  // the transparent title bar is not part of the layout
    }

    /// Card with a numbered circle beside its title and content.
    private func step(_ number: Int, _ title: String, @ViewBuilder content: () -> some View) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(number)")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Color(nsColor: Theme.fg3))
                .frame(width: 26, height: 26)
                .background(Color(nsColor: Theme.key), in: Circle())
            VStack(alignment: .leading, spacing: 10) {
                Text(title).font(.system(size: 15, weight: .medium))
                content()
                    .foregroundStyle(Color(nsColor: Theme.fg2))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(nsColor: Theme.card), in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color(nsColor: Theme.line)))
    }

    /// Folder chip; after "Cấp quyền" it carries the read result.
    private func chip(_ name: String) -> some View {
        HStack(spacing: 5) {
            Text("~/\(name)").foregroundStyle(Color(nsColor: Theme.fg))
            if model.granted {
                if model.readable[name] == true {
                    Image(systemName: "checkmark").foregroundStyle(Color(nsColor: Theme.ok))
                } else {
                    Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(Color(nsColor: Theme.warn))
                }
            }
        }
        .font(.system(size: 12))
        .padding(.horizontal, 10)
        .frame(height: 26)
        .background(Color(nsColor: Theme.key), in: RoundedRectangle(cornerRadius: 7))
    }
}
