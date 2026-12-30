import Foundation
import Observation

/// Sends one site's links straight to a browser, without the picker.
struct SiteRule: Codable, Equatable, Identifiable {
    let site: String
    let browserID: String
    let isPrivate: Bool

    var id: String { site }

    /// The host without "www.", plus the port if there is one. Nil for files.
    static func site(of url: URL) -> String? {
        guard !url.isFileURL, var host = url.host()?.lowercased(), !host.isEmpty else { return nil }
        if host.hasSuffix(".") { host.removeLast() }
        if host.hasPrefix("www.") { host.removeFirst(4) }
        return url.port.map { "\(host):\($0)" } ?? host
    }
}

/// The installed browsers, in the user's order, and which of them the picker shows.
@MainActor @Observable
public final class BrowserStore {
    public private(set) var browsers: [Browser] = []
    public private(set) var enabledIDs: Set<String> = []
    private(set) var rules: [SiteRule] = []

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let findInstalled: () -> [Browser]

    private static let orderKey = "browserOrder"
    private static let enabledKey = "enabledBrowsers"
    private static let rulesKey = "siteRules"
    private static let firstRunIDs = ["com.apple.Safari", "com.google.Chrome"]

    public init(defaults: UserDefaults = .standard, findInstalled: (() -> [Browser])? = nil) {
        self.defaults = defaults
        self.findInstalled = findInstalled ?? { InstalledBrowsers.find() }
        refresh()
    }

    /// What the picker shows. Falls back to every browser so a link always has somewhere to go.
    public var pickable: [Browser] {
        let enabled = browsers.filter { enabledIDs.contains($0.id) }
        return enabled.isEmpty ? browsers : enabled
    }

    public func refresh() {
        rules = load(Self.rulesKey) ?? []
        let installed = findInstalled()
        let order = savedOrder ?? Self.firstRunIDs
        let known = order.compactMap { id in installed.first { $0.id == id } }
        let others = installed
            .filter { !order.contains($0.id) }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        browsers = known + others
        enabledIDs = Set(defaults.stringArray(forKey: Self.enabledKey) ?? Self.firstRunIDs)
    }

    public func setEnabled(_ enabled: Bool, id: String) {
        if enabled { enabledIDs.insert(id) } else { enabledIDs.remove(id) }
        defaults.set(enabledIDs.sorted(), forKey: Self.enabledKey)
    }

    public func move(from source: IndexSet, to destination: Int) {
        let moving = source.map { browsers[$0] }
        let insertAt = destination - source.count { $0 < destination }
        var reordered = browsers.enumerated().filter { !source.contains($0.offset) }.map(\.element)
        reordered.insert(contentsOf: moving, at: insertAt)
        saveOrder(reordered.map(\.id))
        browsers = reordered
    }

    // MARK: Site rules

    func addRule(site: String, browser: Browser, isPrivate: Bool) {
        rules.removeAll { $0.site == site }
        rules.append(SiteRule(site: site, browserID: browser.id, isPrivate: isPrivate))
        rules.sort { $0.site < $1.site }
        save(rules, Self.rulesKey)
    }

    func removeRule(site: String) {
        rules.removeAll { $0.site == site }
        save(rules, Self.rulesKey)
    }

    /// The rule for a link and its browser. Nil if that browser is gone, so the picker shows instead.
    func rule(for url: URL) -> (rule: SiteRule, browser: Browser)? {
        guard let site = SiteRule.site(of: url), let rule = rules.first(where: { $0.site == site }),
            let browser = browsers.first(where: { $0.id == rule.browserID })
        else { return nil }
        return (rule, browser)
    }

    // MARK: Storage

    private func saveOrder(_ ids: [String]) {
        // Remember browsers that are missing right now, in case they are reinstalled.
        let missing = (savedOrder ?? []).filter { !ids.contains($0) }
        defaults.set(ids + missing, forKey: Self.orderKey)
    }

    private func save(_ value: some Encodable, _ key: String) {
        defaults.set(try? JSONEncoder().encode(value), forKey: key)
    }

    private func load<Value: Decodable>(_ key: String) -> Value? {
        defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(Value.self, from: $0) }
    }

    private var savedOrder: [String]? { defaults.stringArray(forKey: Self.orderKey) }
}
