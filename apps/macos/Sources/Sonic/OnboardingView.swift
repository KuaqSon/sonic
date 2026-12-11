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
    let app: AppDelegate

    var body: some View {
        Form {
            Section("Bước 1: Giải phóng ⌘Space") {
                Text("macOS dành ⌘Space cho Spotlight. Hãy tắt phím tắt đó trong Cài đặt hệ thống → Bàn phím → Phím tắt bàn phím → Spotlight, để Sonic dùng được.")
                Button("Mở cài đặt Bàn phím…") {
                    if let url = URL(string: "x-apple.systempreferences:com.apple.Keyboard-Settings.extension") {
                        NSWorkspace.shared.open(url)
                    }
                }
                if model.spotlightOn {
                    Label("Spotlight vẫn đang giữ ⌘Space.", systemImage: "exclamationmark.triangle.fill").foregroundStyle(.orange)
                } else {
                    Label("⌘Space đã trống.", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
                }
            }

            Section("Bước 2: Quyền truy cập thư mục") {
                Text("Sonic tìm tệp trong ~/Desktop, ~/Documents và ~/Downloads. Sonic chỉ đọc tên các mục nằm trực tiếp trong ba thư mục này. macOS sẽ hỏi quyền cho từng thư mục.")
                Button("Cấp quyền") { app.grantFolderAccess() }
                if model.granted {
                    ForEach(SettingsModel.folders, id: \.self) { name in
                        LabeledContent("~/\(name)", value: model.readable[name] == true ? "Đọc được" : "Không đọc được")
                    }
                }
            }

            Section {
                Text("Có thể bỏ qua từng bước và làm sau trong Cài đặt Sonic.").foregroundStyle(.secondary)
                Button("Xong") { app.finishOnboarding() }.keyboardShortcut(.defaultAction)
            }
        }
        .formStyle(.grouped)
        .frame(width: 460)
        .fixedSize(horizontal: false, vertical: true)
    }
}
