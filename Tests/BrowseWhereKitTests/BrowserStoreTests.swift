import XCTest
@testable import BrowseWhereKit

func browser(_ id: String, _ name: String) -> Browser {
    Browser(id: id, name: name, appURL: URL(fileURLWithPath: "/Applications/\(name).app"))
}

let safari = browser("com.apple.Safari", "Safari")
let chrome = browser("com.google.Chrome", "Google Chrome")
let firefox = browser("org.mozilla.firefox", "Firefox")
let edge = browser("com.microsoft.edgemac", "Edge")

@MainActor
final class BrowserStoreTests: XCTestCase {
    private func makeDefaults() -> UserDefaults {
        let name = "BrowseWhereTests"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        addTeardownBlock { UserDefaults.standard.removePersistentDomain(forName: name) }
        return defaults
    }

    func testFirstRunShowsSafariAndChrome() {
        let store = BrowserStore(defaults: makeDefaults()) { [firefox, chrome, edge, safari] }
        XCTAssertEqual(store.browsers, [safari, chrome, edge, firefox])
        XCTAssertEqual(store.pickable, [safari, chrome])
    }

    func testShowsEverythingWhenNothingIsEnabled() {
        let store = BrowserStore(defaults: makeDefaults()) { [firefox, edge] }
        XCTAssertEqual(store.pickable, [edge, firefox])
    }

    func testChoicesSurviveRelaunch() {
        let defaults = makeDefaults()
        let installed = [safari, chrome, firefox]
        let store = BrowserStore(defaults: defaults) { installed }
        store.setEnabled(true, id: firefox.id)
        store.setEnabled(false, id: safari.id)
        store.move(from: [2], to: 0)

        let relaunched = BrowserStore(defaults: defaults) { installed }
        XCTAssertEqual(relaunched.browsers, [firefox, safari, chrome])
        XCTAssertEqual(relaunched.pickable, [firefox, chrome])
    }

    func testMoveDown() {
        let store = BrowserStore(defaults: makeDefaults()) { [safari, chrome, firefox] }
        store.move(from: [0], to: 3)
        XCTAssertEqual(store.browsers, [chrome, firefox, safari])
    }

    func testRemovedBrowserKeepsItsSettingsForReinstall() {
        let defaults = makeDefaults()
        var installed = [safari, chrome, firefox]
        let store = BrowserStore(defaults: defaults) { installed }
        store.move(from: [2], to: 0)
        installed = [safari, chrome]
        store.refresh()
        XCTAssertEqual(store.pickable, [safari, chrome])
        store.move(from: [1], to: 0)
        installed = [safari, chrome, firefox]
        store.refresh()
        XCTAssertEqual(store.browsers, [chrome, safari, firefox])
    }

    func testPickersAndDuplicatesAreNotListed() {
        let old = browser("com.TesseractSoftware.MultiBrowser", "MultiBrowser")
        let own = browser("app.me", "Me")
        XCTAssertEqual(InstalledBrowsers.unique([old, safari, own, safari], ownID: "app.me"), [safari])
    }
}
