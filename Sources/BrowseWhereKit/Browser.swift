import AppKit

public struct Browser: Identifiable, Equatable, Sendable {
    /// Bundle identifier.
    public let id: String
    public let name: String
    public let appURL: URL

    public init(id: String, name: String, appURL: URL) {
        self.id = id
        self.name = name
        self.appURL = appURL
    }

    @MainActor var icon: NSImage { NSWorkspace.shared.icon(forFile: appURL.path) }
}

enum InstalledBrowsers {
    /// Link pickers, which could send a link straight back here.
    private static let excluded: Set<String> = ["com.tesseractsoftware.multibrowser"]

    @MainActor static func find() -> [Browser] {
        let apps = NSWorkspace.shared.urlsForApplications(toOpen: URL(string: "https://example.com")!)
        return unique(apps.compactMap(browser(at:)), ownID: Bundle.main.bundleIdentifier)
    }

    /// Keeps the first copy of each app, which is the one macOS prefers.
    static func unique(_ browsers: [Browser], ownID: String?) -> [Browser] {
        var seen = excluded
        if let ownID { seen.insert(ownID.lowercased()) }
        return browsers.filter { seen.insert($0.id.lowercased()).inserted }
    }

    private static func browser(at url: URL) -> Browser? {
        guard let id = Bundle(url: url)?.bundleIdentifier else { return nil }
        var name = FileManager.default.displayName(atPath: url.path)
        if name.hasSuffix(".app") { name.removeLast(4) }
        return Browser(id: id, name: name, appURL: url)
    }
}
