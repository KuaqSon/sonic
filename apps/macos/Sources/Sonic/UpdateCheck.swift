import Foundation
import SonicCore

/// GitHub `owner/name` that publishes Sonic releases.
let updateRepo = "KuaqSon/sonic"

enum UpdateResult: Equatable {
    case upToDate
    /// `version` is the release tag without a leading `v`; `url` is the release page.
    case available(version: String, url: URL)
    case failed
}

/// One-shot check of the latest GitHub release against this build's version.
func checkForUpdate() async -> UpdateResult {
    guard let api = URL(string: "https://api.github.com/repos/\(updateRepo)/releases/latest"),
          let current = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
    else { return .failed }
    struct Release: Decodable {
        let tag_name: String
        let html_url: URL
    }
    do {
        let (data, response) = try await URLSession.shared.data(from: api)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { return .failed }
        let release = try JSONDecoder().decode(Release.self, from: data)
        guard isVersion(release.tag_name, newerThan: current) else { return .upToDate }
        let tag = release.tag_name
        return .available(version: tag.hasPrefix("v") ? String(tag.dropFirst()) : tag, url: release.html_url)
    } catch {
        return .failed
    }
}
