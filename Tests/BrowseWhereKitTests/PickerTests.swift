import AppKit
import XCTest
@testable import BrowseWhereKit

@MainActor
final class PickerTests: XCTestCase {
    private let link = URL(string: "https://example.com/a")!
    private let link2 = URL(string: "https://example.org/b")!

    private func press(_ model: PickerModel, _ code: UInt16, _ characters: String = "", isRepeat: Bool = false)
        -> PickerModel.Action
    {
        model.handleKey(code: code, characters: characters, isRepeat: isRepeat)
    }

    func testKeys() {
        let model = PickerModel(urls: [link], browsers: [safari, chrome])
        XCTAssertEqual(press(model, 36), .pick(safari))
        XCTAssertEqual(press(model, 19, "2"), .pick(chrome))
        XCTAssertEqual(press(model, 20, "3"), .none)
        XCTAssertEqual(press(model, 29, "0"), .none)
        XCTAssertEqual(press(model, 53), .cancel)
        XCTAssertEqual(press(model, 125), .none)
        XCTAssertEqual(press(model, 36), .pick(chrome))
        XCTAssertEqual(press(model, 125), .none)
        XCTAssertEqual(model.selection, 0, "wraps to the top")
        XCTAssertEqual(press(model, 126), .none)
        XCTAssertEqual(model.selection, 1, "wraps to the bottom")
    }

    func testHeldKeyDoesNotPick() {
        let model = PickerModel(urls: [link], browsers: [safari])
        XCTAssertEqual(press(model, 36, isRepeat: true), .none)
        XCTAssertEqual(press(model, 18, "1", isRepeat: true), .none)
    }

    func testNoBrowsers() {
        let model = PickerModel(urls: [link], browsers: [])
        XCTAssertEqual(press(model, 125), .none)
        XCTAssertEqual(press(model, 36), .none)
    }

    func testLinkLabel() {
        let web = LinkLabel(urls: [URL(string: "https://www.example.com/a/b?q=1")!])
        XCTAssertEqual(web.title, "example.com")
        XCTAssertEqual(web.detail, "/a/b?q=1")
        XCTAssertEqual(LinkLabel(urls: [URL(string: "https://example.com/")!]).detail, "")
        // Text before "@" is a login, not the site.
        XCTAssertEqual(LinkLabel(urls: [URL(string: "https://apple.com@evil.example/")!]).title, "evil.example")
        XCTAssertEqual(LinkLabel(urls: [URL(fileURLWithPath: "/tmp/page.html")]).title, "page.html")
        XCTAssertEqual(LinkLabel(urls: [link, link2]).title, "2 links")
    }

    func testPanelStaysOnScreenWithPointerOnFirstBrowser() {
        let screen = NSRect(x: 0, y: 0, width: 1000, height: 800)
        let size = NSSize(width: 300, height: 200)
        let middle = PickerPanel.frame(size: size, pointer: NSPoint(x: 500, y: 500), screen: screen)
        XCTAssertTrue(middle.contains(NSPoint(x: 500, y: 500)))
        XCTAssertEqual(middle.maxY - 500, PickerView.headerHeight + PickerView.padding + PickerView.rowHeight / 2)
        for pointer in [NSPoint(x: 0, y: 0), NSPoint(x: 999, y: 0), NSPoint(x: 0, y: 799), NSPoint(x: 999, y: 799)] {
            XCTAssertTrue(screen.contains(PickerPanel.frame(size: size, pointer: pointer, screen: screen)))
        }
    }

    /// Sends real clicks to the first browser, before and after the double-click time.
    func testSecondHalfOfDoubleClickDoesNotPick() async throws {
        _ = NSApplication.shared
        let defaults = UserDefaults(suiteName: "BrowseWhereClickTests")!
        defaults.removePersistentDomain(forName: "BrowseWhereClickTests")
        let opened = expectation(description: "opened")
        var picked: Browser?
        let controller = PickerController(store: BrowserStore(defaults: defaults) { [safari, chrome] }) { _, browser, _ in
            picked = browser
            opened.fulfill()
        }
        controller.show([link])
        let panel = try XCTUnwrap(controller.panel)
        panel.contentView?.layoutSubtreeIfNeeded()
        panel.ignoreClicksUntil = 100

        try click(panel, at: 99)
        try await Task.sleep(for: .milliseconds(100))
        XCTAssertNotNil(controller.panel, "ignores a click that is too early")
        XCTAssertNil(picked)

        try click(panel, at: 101)
        await fulfillment(of: [opened], timeout: 5)
        XCTAssertEqual(picked, safari)
    }

    private func click(_ panel: PickerPanel, at time: TimeInterval) throws {
        let point = NSPoint(x: 40, y: panel.frame.height - PickerView.firstRowCenter)
        for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
            panel.sendEvent(try XCTUnwrap(NSEvent.mouseEvent(
                with: type, location: point, modifierFlags: [], timestamp: time,
                windowNumber: panel.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)))
        }
    }

    /// Sends real key events through the panel, with a stand-in for opening the browser.
    func testPanelOpensAllWaitingLinksInPickedBrowser() async throws {
        _ = NSApplication.shared
        let defaults = UserDefaults(suiteName: "BrowseWherePanelTests")!
        defaults.removePersistentDomain(forName: "BrowseWherePanelTests")
        let opened = expectation(description: "opened")
        var result: ([URL], Browser, Bool)?
        let controller = PickerController(store: BrowserStore(defaults: defaults) { [safari, chrome] }) {
            result = ($0, $1, $2)
            opened.fulfill()
        }
        controller.show([URL(string: "ftp://example.com")!])
        XCTAssertNil(controller.panel, "ignores links that are not web pages")

        controller.show([link])
        controller.show([link2])
        let panel = try XCTUnwrap(controller.panel)
        panel.sendEvent(try key("2", 19, in: panel))
        await fulfillment(of: [opened], timeout: 5)
        XCTAssertEqual(result?.0, [link, link2])
        XCTAssertEqual(result?.1, chrome)
        XCTAssertEqual(result?.2, false)
        XCTAssertNil(controller.panel)

        var cancelled = false
        controller.onCancel = { cancelled = true }
        controller.show([link])
        let second = try XCTUnwrap(controller.panel)
        second.sendEvent(try key("\u{1b}", 53, in: second))
        XCTAssertTrue(cancelled)
        XCTAssertNil(controller.panel)
    }

    func testLinkClosesSettingsLeftOpen() throws {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        _ = delegate.applicationShouldHandleReopen(app, hasVisibleWindows: false)
        let settings = try XCTUnwrap(delegate.settingsWindow)
        XCTAssertTrue(settings.isVisible)

        delegate.application(app, open: [link])
        XCTAssertFalse(settings.isVisible)
        XCTAssertNotNil(delegate.picker.panel)
        delegate.picker.cancel()

        _ = delegate.applicationShouldHandleReopen(app, hasVisibleWindows: false)
        XCTAssertTrue(settings.isVisible, "settings can be opened again")
        settings.orderOut(nil)
    }

    private func key(_ characters: String, _ code: UInt16, in window: NSWindow) throws -> NSEvent {
        try XCTUnwrap(NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0,
            windowNumber: window.windowNumber, context: nil, characters: characters,
            charactersIgnoringModifiers: characters, isARepeat: false, keyCode: code))
    }
}
