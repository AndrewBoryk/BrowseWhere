import AppKit
import XCTest
@testable import BrowseWhereKit

/// Private windows and site rules.
@MainActor
final class FeatureTests: XCTestCase {
    private let link = URL(string: "https://www.example.com/a")!
    private var defaults: UserDefaults!
    private var opened: [(urls: [URL], id: String, isPrivate: Bool)] = []

    override func setUp() async throws {
        _ = NSApplication.shared
        defaults = UserDefaults(suiteName: "BrowseWhereFeatureTests")!
        defaults.removePersistentDomain(forName: "BrowseWhereFeatureTests")
        opened = []
    }

    private func makeStore(_ installed: [Browser] = [safari, chrome, firefox]) -> BrowserStore {
        BrowserStore(defaults: defaults) { installed }
    }

    private func makeController(_ store: BrowserStore) -> PickerController {
        PickerController(store: store) { self.opened.append(($0, $1.id, $2)) }
    }

    private func press(
        _ controller: PickerController, _ code: UInt16, _ characters: String = "", shift: Bool = false
    ) async throws {
        let panel = try XCTUnwrap(controller.panel)
        panel.sendEvent(try XCTUnwrap(NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: shift ? .shift : [], timestamp: 0,
            windowNumber: panel.windowNumber, context: nil, characters: characters,
            charactersIgnoringModifiers: characters, isARepeat: false, keyCode: code)))
        try await settle()
    }

    private func settle() async throws { try await Task.sleep(for: .milliseconds(50)) }

    // MARK: Private windows

    func testLaunchArguments() {
        let a = link.absoluteString
        XCTAssertNil(BrowserLaunch.arguments(urls: [link], browser: chrome, isPrivate: false))
        XCTAssertEqual(BrowserLaunch.arguments(urls: [link], browser: chrome, isPrivate: true), ["--incognito", a])
        XCTAssertEqual(
            BrowserLaunch.arguments(urls: [link, link], browser: firefox, isPrivate: true),
            ["-private-window", a, "-private-window", a])
    }

    func testShiftOpensPrivateWindow() async throws {
        let controller = makeController(makeStore())
        controller.show([link])
        try await press(controller, 19, "@", shift: true)
        XCTAssertEqual(opened.map(\.id), [chrome.id])
        XCTAssertEqual(opened.map(\.isPrivate), [true])
    }

    func testShiftNeverOpensAnOrdinaryWindowInstead() async throws {
        let controller = makeController(makeStore())
        controller.show([link])
        try await press(controller, 18, "!", shift: true)
        try await press(controller, 36, "\r", shift: true)
        XCTAssertTrue(opened.isEmpty)
        XCTAssertNotNil(controller.panel, "still waiting for a choice")
        try await press(controller, 18, "1")
        XCTAssertEqual(opened.map(\.id), [safari.id])
        XCTAssertEqual(opened.map(\.isPrivate), [false])
    }

    // MARK: Site rules

    func testAlwaysForSiteSkipsThePickerNextTime() async throws {
        let controller = makeController(makeStore())
        controller.show([link])
        try await press(controller, 0, "a")
        try await press(controller, 19, "2")
        XCTAssertEqual(opened.count, 1)

        let relaunched = makeController(makeStore())
        relaunched.show([URL(string: "http://example.com/other")!])
        try await settle()
        XCTAssertNil(relaunched.panel)
        XCTAssertEqual(opened.map(\.id), [chrome.id, chrome.id])

        // A different site still asks, even one that ends the same way.
        for other in ["https://mail.example.com", "https://notexample.com", "https://example.com:8080"] {
            relaunched.show([URL(string: other)!])
            XCTAssertNotNil(relaunched.panel, other)
            relaunched.cancel()
        }
    }

    func testRuleForMissingBrowserAsks() {
        makeStore().addRule(site: "example.com", browser: firefox, isPrivate: false)
        let controller = makeController(makeStore([safari, chrome]))
        controller.show([link])
        XCTAssertNotNil(controller.panel)
        controller.cancel()
    }

    func testRuleCanBeReplacedAndRemoved() {
        let store = makeStore()
        store.addRule(site: "example.com", browser: chrome, isPrivate: true)
        store.addRule(site: "example.com", browser: firefox, isPrivate: false)
        XCTAssertEqual(store.rule(for: link)?.browser, firefox)
        store.removeRule(site: "example.com")
        XCTAssertNil(makeStore().rule(for: link))
    }

    func testNoAlwaysOptionForSeveralSitesOrFiles() {
        let other = URL(string: "https://example.org")!
        XCTAssertNil(PickerModel(urls: [link, other], browsers: []).site)
        XCTAssertNil(PickerModel(urls: [URL(fileURLWithPath: "/tmp/a.html")], browsers: []).site)
        XCTAssertEqual(PickerModel(urls: [link, link], browsers: []).site, "example.com")
    }
}
