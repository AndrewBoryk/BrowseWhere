import AppKit
import SwiftUI

@MainActor
public final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private let store = BrowserStore()
    private let status = DefaultBrowserStatus()
    private(set) lazy var picker = PickerController(store: store)
    private(set) var settingsWindow: NSWindow?

    public override init() { super.init() }

    public func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.mainMenu = Self.makeMenu()
        picker.onCancel = { [weak self] in
            // Hiding gives focus back to the app the link came from.
            if self?.settingsWindow?.isVisible != true { NSApp.hide(nil) }
        }
        // False when macOS started the app to open a link.
        let openedDirectly = notification.userInfo?[NSApplication.launchIsDefaultUserInfoKey] as? Bool ?? true
        if openedDirectly { showSettings() }
    }

    public func application(_ application: NSApplication, open urls: [URL]) {
        // A link brings the whole app forward, including settings left open behind other windows.
        settingsWindow?.orderOut(nil)
        picker.show(urls)
    }

    public func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        showSettings()
        return false
    }

    public func windowDidBecomeKey(_ notification: Notification) {
        store.refresh()
        status.refresh()
    }

    private func showSettings() {
        if settingsWindow == nil {
            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 460, height: 560),
                styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false)
            window.title = "BrowseWhere Settings"
            window.contentView = NSHostingView(rootView: SettingsView(store: store, status: status))
            window.isReleasedWhenClosed = false
            window.delegate = self
            window.center()
            settingsWindow = window
        }
        NSApp.activate()
        settingsWindow?.makeKeyAndOrderFront(nil)
        // macOS can refuse to activate the app, such as when it is opened from Terminal. Without this, the window
        // would then open behind the app in front.
        settingsWindow?.orderFrontRegardless()
    }

    /// Never visible, because the app has no menu bar, but it makes Command-W and Command-Q work.
    private static func makeMenu() -> NSMenu {
        let menu = NSMenu()
        menu.addItem(withTitle: "Close", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        menu.addItem(withTitle: "Quit BrowseWhere", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        let item = NSMenuItem()
        item.submenu = menu
        let main = NSMenu()
        main.addItem(item)
        return main
    }
}
