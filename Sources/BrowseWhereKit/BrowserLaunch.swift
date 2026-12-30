import AppKit

/// Opens links in a browser, in an ordinary or a private window.
enum BrowserLaunch {
    private static let privateFlags = [
        "com.google.Chrome": "--incognito",
        "com.google.Chrome.beta": "--incognito",
        "com.google.Chrome.dev": "--incognito",
        "com.google.Chrome.canary": "--incognito",
        "org.chromium.Chromium": "--incognito",
        "com.brave.Browser": "--incognito",
        "com.vivaldi.Vivaldi": "--incognito",
        "com.microsoft.edgemac": "--inprivate",
        "org.mozilla.firefox": "-private-window",
        "org.mozilla.firefoxdeveloperedition": "-private-window",
        "org.mozilla.nightly": "-private-window",
    ]

    /// False for Safari, among others, which gives apps no way to open a private window.
    static func supportsPrivate(_ browser: Browser) -> Bool { privateFlags[browser.id] != nil }

    /// Command line that opens the links, or nil if an ordinary open does the job.
    static func arguments(urls: [URL], browser: Browser, isPrivate: Bool) -> [String]? {
        guard isPrivate, let flag = privateFlags[browser.id] else { return nil }
        // Repeated for each link because Firefox needs that. Chromium browsers do not mind.
        return urls.flatMap { [flag, $0.absoluteString] }
    }

    @MainActor static func open(_ urls: [URL], in browser: Browser, isPrivate: Bool) async throws {
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = true
        guard let arguments = arguments(urls: urls, browser: browser, isPrivate: isPrivate) else {
            _ = try await NSWorkspace.shared.open(
                urls, withApplicationAt: browser.appURL, configuration: configuration)
            return
        }

        // A browser reads its command line only at launch. The new copy hands the links to the one already
        // running, then quits.
        let running = NSRunningApplication.runningApplications(withBundleIdentifier: browser.id).first
        configuration.arguments = arguments
        configuration.createsNewApplicationInstance = true
        _ = try await NSWorkspace.shared.openApplication(at: browser.appURL, configuration: configuration)
        running?.activate()
    }
}
