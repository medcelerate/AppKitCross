// A key child window (a popover) or sheet leaves its parent's chrome drawing active, as
// on macOS, where the parent stays main (ADR-0056 round 4: the Sibyl main window's title
// row greyed while a popover was up on Windows).
//
// Round 5: the menu row, the hosting environment (`controlActiveState`) and a SwiftUI
// sidebar's selection follow `_appearsActive` too, and re-evaluate when the child gains
// or loses the keyboard.
import XCTest
@testable import AppKit
@testable import SwiftUI

@MainActor
private func allViews(_ v: NSView) -> [NSView] { [v] + v.subviews.flatMap(allViews) }

/// The view's pixels, drawn as the window would draw it now.
@MainActor
private func pixels(_ v: NSView) -> Data {
    let rep = v.bitmapImageRepForCachingDisplay(in: v.bounds)!
    v.cacheDisplay(in: v.bounds, to: rep)
    return Data(UnsafeBufferPointer(start: rep.bitmapData, count: rep.bytesPerRow * rep.pixelsHigh))
}

@MainActor
private final class SelectionBox { var value: Int? = 2 }

/// A borderless window that takes the keyboard, as `_NSPopoverWindow` does.
private final class PopoverLikeWindow: NSWindow {
    override var canBecomeKey: Bool { true }
}

final class ChildWindowActiveLookTests: XCTestCase, @unchecked Sendable {
    func testAKeyChildWindowKeepsItsParentLookingActive() {
        MainActor.assumeIsolated {
            let parent = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 300, height: 200), styleMask: [.titled, .closable], backing: .buffered, defer: false)
            parent.title = "Parent"
            parent.makeKeyAndOrderFront(nil)
            XCTAssertTrue(parent.isKeyWindow)
            XCTAssertTrue(parent._appearsActive)

            let child = NSWindow(contentRect: NSRect(x: 20, y: 20, width: 100, height: 80), styleMask: [.titled], backing: .buffered, defer: false)
            parent.addChildWindow(child, ordered: .above)
            child.makeKeyAndOrderFront(nil)
            XCTAssertTrue(child.isKeyWindow)
            XCTAssertFalse(parent.isKeyWindow, "the popover took the keyboard")
            XCTAssertTrue(parent._appearsActive, "the parent of a key popover keeps its active chrome")

            // Another top-level window: the parent is neither key nor the parent of a key window.
            let other = NSWindow(contentRect: NSRect(x: 400, y: 0, width: 200, height: 100), styleMask: [.titled], backing: .buffered, defer: false)
            other.makeKeyAndOrderFront(nil)
            XCTAssertFalse(child.isKeyWindow)
            XCTAssertFalse(parent._appearsActive, "a key window elsewhere greys the parent")

            child.makeKey()
            XCTAssertTrue(parent._appearsActive)
            child.close()
            XCTAssertEqual(parent._appearsActive, parent.isKeyWindow, "with the child gone the parent's own key state decides")
            other.close()
            parent.close()
        }
    }

    /// A popover-like child of `parent` (not yet key) and another top-level window.
    @MainActor private func childAndOther(of parent: NSWindow) -> (child: NSWindow, other: NSWindow) {
        let child = PopoverLikeWindow(contentRect: NSRect(x: 20, y: 20, width: 100, height: 80), styleMask: [.borderless], backing: .buffered, defer: false)
        parent.addChildWindow(child, ordered: .above)
        let other = NSWindow(contentRect: NSRect(x: 700, y: 0, width: 200, height: 100), styleMask: [.titled], backing: .buffered, defer: false)
        return (child, other)
    }

    /// The package-drawn menu row (a unified caption on Windows) keeps its active titles
    /// while a child window is key, and greys when a window elsewhere is.
    func testTheMenuRowFollowsAKeyChildWindow() throws {
        try requireHostBackend()
        try MainActor.assumeIsolated {
            let host = Platform.backend as! HostBackend
            let savedSwitch = Platform.unifiedCaptionSwitchOverride, savedDraw = host.drawsUnifiedCaption, savedMenu = NSApplication.shared.mainMenu
            host.drawsUnifiedCaption = true
            Platform.unifiedCaptionSwitchOverride = .unset
            let main = NSMenu(title: "")
            for title in ["Sibyl", "File", "Edit", "View"] {
                let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
                let sub = NSMenu(title: title)
                sub.addItem(NSMenuItem(title: "Item", action: nil, keyEquivalent: ""))
                item.submenu = sub
                main.addItem(item)
            }
            NSApplication.shared.mainMenu = main
            defer {
                NSApplication.shared.mainMenu = savedMenu
                Platform.unifiedCaptionSwitchOverride = savedSwitch
                host.drawsUnifiedCaption = savedDraw
            }
            try withWindowButtonStyle(.caption) {
                let parent = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 600, height: 300),
                                      styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
                parent.title = "Parent"
                parent.titlebarAppearsTransparent = true
                parent.makeKeyAndOrderFront(nil)
                host.drain()
                let row = try XCTUnwrap(parent._menuBarRow, "a unified caption carries the menu row")
                XCTAssertFalse(row.isHidden)
                let active = pixels(row)

                let (child, other) = childAndOther(of: parent)
                child.makeKeyAndOrderFront(nil)
                XCTAssertFalse(parent.isKeyWindow)
                XCTAssertTrue(row.needsDisplay, "the row repaints when the child takes the keyboard")
                XCTAssertEqual(pixels(row), active, "the menu row keeps its active titles under a key child")

                other.makeKeyAndOrderFront(nil)
                XCTAssertFalse(parent._appearsActive)
                XCTAssertNotEqual(pixels(row), active, "a key window elsewhere greys the titles")

                child.makeKey()
                XCTAssertTrue(row.needsDisplay)
                XCTAssertEqual(pixels(row), active)
                child.close()
                other.close()
                parent.close()
            }
        }
    }

    /// A hosting view in the parent reports `controlActiveState == .key` while a child is
    /// key (selection colours stay accented), `.active` while a window elsewhere is.
    func testTheHostingEnvironmentFollowsAKeyChildWindow() {
        MainActor.assumeIsolated {
            let parent = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 300, height: 200), styleMask: [.titled, .closable], backing: .buffered, defer: false)
            let h = NSHostingView(rootView: Text("Hello"))
            h.frame = NSRect(x: 0, y: 0, width: 300, height: 200)
            parent.contentView!.addSubview(h)
            parent.makeKeyAndOrderFront(nil)
            XCTAssertEqual(h.environment.controlActiveState, .key)

            let (child, other) = childAndOther(of: parent)
            child.makeKeyAndOrderFront(nil)
            XCTAssertTrue(child.isKeyWindow)
            XCTAssertFalse(h.environment.isKeyWindow, "the popover has the keyboard")
            XCTAssertEqual(h.environment.controlActiveState, .key, "the parent of a key popover keeps its key look")

            other.makeKeyAndOrderFront(nil)
            XCTAssertEqual(h.environment.controlActiveState, .active, "a key window elsewhere")
            child.makeKey()
            XCTAssertEqual(h.environment.controlActiveState, .key, "re-evaluated when the child takes the keyboard back")
            child.close()
            XCTAssertEqual(h.environment.controlActiveState, .active, "the child closed: the parent is not key")
            parent.makeKey()
            XCTAssertEqual(h.environment.controlActiveState, .key)
            other.close()
            parent.close()
        }
    }

    /// A sidebar `List(selection:)` keeps the accent selection (and white text) while a
    /// child window of its window is key, as under a popover on macOS; a window elsewhere
    /// greys it.
    func testASidebarSelectionStaysEmphasizedUnderAKeyChildWindow() {
        MainActor.assumeIsolated {
            let box = SelectionBox()
            let binding = Binding<Int?>(get: { box.value }, set: { box.value = $0 })
            let parent = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 320, height: 260), styleMask: [.titled], backing: .buffered, defer: false)
            let h = NSHostingView(rootView: List(selection: binding) {
                Text("One").tag(1)
                Text("Two").tag(2)
                Text("Three").tag(3)
            })
            h.frame = NSRect(x: 0, y: 0, width: 320, height: 260)
            parent.contentView!.addSubview(h)
            parent.makeKeyAndOrderFront(nil)
            h.layoutSubtreeIfNeeded()
            guard let list = allViews(h).compactMap({ $0 as? _ListView }).first,
                  let two = allViews(h).compactMap({ $0 as? _TextView }).first(where: { $0.storage.string == "Two" }) else { return XCTFail("no list") }
            XCTAssertEqual(list.selectedRows, [1])
            XCTAssertTrue(list.emphasized)
            XCTAssertTrue(two.isInSelectedRow)
            let accented = pixels(h)

            let (child, other) = childAndOther(of: parent)
            child.makeKeyAndOrderFront(nil)
            XCTAssertTrue(child.isKeyWindow)
            XCTAssertFalse(parent.isKeyWindow)
            h.layoutSubtreeIfNeeded()
            XCTAssertTrue(list.emphasized, "the selection stays accented under a key child window")
            XCTAssertTrue(two.isInSelectedRow, "and its text white")
            XCTAssertEqual(pixels(h), accented, "the list draws as in the key window")

            other.makeKeyAndOrderFront(nil)
            h.layoutSubtreeIfNeeded()
            XCTAssertFalse(list.emphasized, "a key window elsewhere: the grey selection")
            XCTAssertFalse(two.isInSelectedRow)

            child.makeKey()
            h.layoutSubtreeIfNeeded()
            XCTAssertTrue(list.emphasized, "the child took the keyboard back")
            XCTAssertTrue(two.isInSelectedRow)
            child.close()
            other.close()
            parent.close()
        }
    }
}
