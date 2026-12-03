// A key child window (a popover) or sheet leaves its parent's chrome drawing active, as
// on macOS, where the parent stays main (ADR-0056 round 4: the Sibyl main window's title
// row greyed while a popover was up on Windows).
import XCTest
@testable import AppKit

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
}
