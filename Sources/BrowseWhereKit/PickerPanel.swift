import AppKit
import SwiftUI

/// Floating panel that takes keyboard input without bringing the whole app forward.
final class PickerPanel: NSPanel {
    var onKeyDown: ((NSEvent) -> Void)?
    var onModifiersChanged: ((NSEvent) -> Void)?
    /// System uptime before which clicks are dropped, so the second half of a double-click cannot pick a browser.
    var ignoreClicksUntil: TimeInterval = 0

    init(size: NSSize) {
        super.init(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        title = "Choose a browser"
        level = .popUpMenu
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
    }

    override var canBecomeKey: Bool { true }

    override func sendEvent(_ event: NSEvent) {
        if event.type == .keyDown {
            onKeyDown?(event)
        } else if event.type == .leftMouseDown, event.timestamp < ignoreClicksUntil {
            return
        } else {
            if event.type == .flagsChanged { onModifiersChanged?(event) }
            super.sendEvent(event)
        }
    }

    /// Puts the pointer over the first browser, unless that would push the panel off the screen.
    static func frame(size: NSSize, pointer: NSPoint, screen: NSRect) -> NSRect {
        let x = pointer.x - 40
        let y = pointer.y + PickerView.firstRowCenter - size.height
        return NSRect(
            x: max(screen.minX, min(x, screen.maxX - size.width)),
            y: max(screen.minY, min(y, screen.maxY - size.height)),
            width: size.width, height: size.height)
    }
}

/// Lets the first click pick a browser even when the panel has lost keyboard focus.
final class FirstClickHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
