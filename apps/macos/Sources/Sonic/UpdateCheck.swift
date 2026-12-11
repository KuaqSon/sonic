import Foundation
import SonicCore

/// GitHub `owner/name` that publishes Sonic releases; nil disables the update check.
let updateRepo: String? = nil

/// One-shot check of the latest GitHub release. Returns its page when it is newer than this build; any error → nil.
func checkForUpdate() async -> URL? {
    guard let updateRepo,
          let api = URL(string: "https://api.github.com/repos/\(updateRepo)/releases/latest"),
          let current = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
    else { return nil }
    struct Release: Decodable {
        let tag_name: String
        let html_url: URL
    }
    do {
        let (data, response) = try await URLSession.shared.data(from: api)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { return nil }
        let release = try JSONDecoder().decode(Release.self, from: data)
        return isVersion(release.tag_name, newerThan: current) ? release.html_url : nil
    } catch {
        return nil
    }
}
