import AppKit

@MainActor
final class PickerController {
    typealias Opener = @MainActor ([URL], Browser, _ isPrivate: Bool) async throws -> Void

    private let store: BrowserStore
    private let openLinks: Opener
    private(set) var model: PickerModel?
    private(set) var panel: PickerPanel?
    private var clickMonitor: Any?

    /// Called after a cancel, so the app can hand focus back.
    var onCancel: () -> Void = {}

    init(store: BrowserStore, openLinks: @escaping Opener = BrowserLaunch.open) {
        self.store = store
        self.openLinks = openLinks
    }

    func show(_ urls: [URL]) {
        let urls = urls.filter { ["http", "https", "file"].contains($0.scheme?.lowercased()) }
        guard !urls.isEmpty else { return }
        store.refresh()

        var unruled: [URL] = []
        for url in urls {
            if let (rule, browser) = store.rule(for: url) {
                open([url], in: browser, isPrivate: rule.isPrivate)
            } else {
                unruled.append(url)
            }
        }
        if !unruled.isEmpty { present(unruled) }
    }

    /// Shows the picker, even for sites that have a rule.
    private func present(_ urls: [URL]) {
        if let model {
            model.add(urls)
            panel?.makeKeyAndOrderFront(nil)
            return
        }

        let model = PickerModel(urls: urls, browsers: store.pickable)
        let size = NSSize(width: PickerView.width, height: PickerView.height(browserCount: model.browsers.count))
        let panel = PickerPanel(size: size)
        panel.contentView = FirstClickHostingView(
            rootView: PickerView(model: model) { [weak self] in
                self?.pick($0, isPrivate: NSEvent.modifierFlags.contains(.shift))
            })
        panel.onKeyDown = { [weak self] event in self?.handle(event) }
        panel.onModifiersChanged = { [weak model] event in
            model?.isPrivate = event.modifierFlags.contains(.shift)
        }
        model.isPrivate = NSEvent.modifierFlags.contains(.shift)

        let pointer = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { NSMouseInRect(pointer, $0.frame, false) } ?? NSScreen.main
        let visible = screen?.visibleFrame ?? NSRect(origin: .zero, size: size)
        panel.setFrame(PickerPanel.frame(size: size, pointer: pointer, screen: visible), display: true)

        // Counted from the click that opened the link, so a deliberate click is not held up for longer than needed.
        let sinceClick = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: .leftMouseDown)
        panel.ignoreClicksUntil = ProcessInfo.processInfo.systemUptime - sinceClick + NSEvent.doubleClickInterval

        self.model = model
        self.panel = panel
        NSApp?.unhideWithoutActivation()
        panel.makeKeyAndOrderFront(nil)

        // Reports clicks in other apps only, so losing focus to a pop-up does not drop the link.
        clickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            MainActor.assumeIsolated { self?.cancel() }
        }
    }

    func cancel() {
        guard model != nil else { return }
        close()
        onCancel()
    }

    private func handle(_ event: NSEvent) {
        guard let model, event.modifierFlags.isDisjoint(with: [.command, .control, .option]) else { return }
        model.isPrivate = event.modifierFlags.contains(.shift)
        let action = model.handleKey(
            code: event.keyCode, characters: event.characters ?? "", isRepeat: event.isARepeat)
        switch action {
        case .pick(let browser): pick(browser, isPrivate: model.isPrivate)
        case .cancel: cancel()
        case .none: break
        }
    }

    private func pick(_ browser: Browser, isPrivate: Bool) {
        guard let model else { return }
        model.isPrivate = isPrivate
        guard model.canPick(browser) else { return }
        if model.alwaysForSite, let site = model.site {
            store.addRule(site: site, browser: browser, isPrivate: isPrivate)
        }
        close()
        open(model.urls, in: browser, isPrivate: isPrivate)
    }

    private func open(_ urls: [URL], in browser: Browser, isPrivate: Bool) {
        Task {
            do {
                try await openLinks(urls, browser, isPrivate)
            } catch {
                let alert = NSAlert()
                alert.messageText = "Could not open the link in \(browser.name)"
                alert.informativeText = error.localizedDescription
                NSApp.activate()
                alert.runModal()
                present(urls)
            }
        }
    }

    private func close() {
        if let clickMonitor { NSEvent.removeMonitor(clickMonitor) }
        clickMonitor = nil
        panel?.orderOut(nil)
        panel = nil
        model = nil
    }
}
