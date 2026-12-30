import AppKit
import Observation

/// State of one showing of the picker.
@MainActor @Observable
final class PickerModel {
    enum Action: Equatable {
        case pick(Browser)
        case cancel
        case none
    }

    private(set) var urls: [URL]
    let browsers: [Browser]
    var selection = 0
    /// True while Shift is held.
    var isPrivate = false
    var alwaysForSite = false

    init(urls: [URL], browsers: [Browser]) {
        self.urls = urls
        self.browsers = browsers
    }

    func add(_ more: [URL]) {
        urls += more.filter { !urls.contains($0) }
    }

    /// The one site all the links belong to, if there is one.
    var site: String? {
        let sites = Set(urls.map(SiteRule.site(of:)))
        return sites.count == 1 ? sites.first ?? nil : nil
    }

    func canPick(_ browser: Browser) -> Bool { !isPrivate || BrowserLaunch.supportsPrivate(browser) }

    /// Number row and keypad. Codes rather than characters, because Shift turns "1" into "!".
    private static let digitCodes: [UInt16: Int] = [
        18: 1, 19: 2, 20: 3, 21: 4, 23: 5, 22: 6, 26: 7, 28: 8, 25: 9,
        83: 1, 84: 2, 85: 3, 86: 4, 87: 5, 88: 6, 89: 7, 91: 8, 92: 9,
    ]

    func handleKey(code: UInt16, characters: String, isRepeat: Bool) -> Action {
        switch code {
        case 125, 124: move(by: 1)
        case 126, 123: move(by: -1)
        case 53: return .cancel
        // A held key may have been pressed in another app, so repeats never pick.
        case 36, 76:
            if !isRepeat { return pick(at: selection) }
        default:
            if isRepeat { return .none }
            if let digit = Self.digitCodes[code] { return pick(at: digit - 1) }
            if characters.lowercased() == "a", site != nil { alwaysForSite.toggle() }
        }
        return .none
    }

    private func pick(at index: Int) -> Action {
        guard browsers.indices.contains(index), canPick(browsers[index]) else { return .none }
        return .pick(browsers[index])
    }

    private func move(by step: Int) {
        guard !browsers.isEmpty else { return }
        selection = (selection + step + browsers.count) % browsers.count
    }
}

/// The link as the header shows it: site first, so it stays readable when the rest is cut off.
struct LinkLabel: Equatable {
    let title: String
    let detail: String

    init(urls: [URL]) {
        guard let first = urls.first else {
            title = ""
            detail = ""
            return
        }
        if urls.count > 1 {
            title = "\(urls.count) links"
            detail = urls.map { $0.host() ?? $0.lastPathComponent }.joined(separator: ", ")
        } else if first.isFileURL {
            title = first.lastPathComponent
            detail = first.deletingLastPathComponent().path
        } else {
            title = SiteRule.site(of: first) ?? first.absoluteString
            let path = first.path() == "/" ? "" : first.path()
            detail = path + (first.query().map { "?\($0)" } ?? "")
        }
    }
}
