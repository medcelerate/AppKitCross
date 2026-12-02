// Scrolling a lazy List (Sibyl PC round, 2026-12-02): a wheel notch must not cost a full
// layout pass, Page Down and End must move a selection-less list, and the view-tree trace
// must report a text's measurement against its ink.

import XCTest
import Observation
@testable import AppKit
@testable import SwiftUI

@Observable @MainActor private final class _ScrollModel {
    var lines: [String]
    init(_ n: Int) { lines = (0..<n).map { i in i % 3 == 0 ? "Line \(i): a longer message that wraps onto a second line when the column is narrow enough for it to do so" : "Line \(i): short" } }
}
private struct _ScrollList: View {
    let model: _ScrollModel
    var body: some View {
        List(model.lines, id: \.self) { line in
            Text(line).frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 2)
        }
        .listStyle(.inset)
    }
}
@MainActor private func _views(_ v: NSView) -> [NSView] { [v] + v.subviews.flatMap(_views) }

final class SwiftUIListLazyScrollTests: XCTestCase, @unchecked Sendable {
    @MainActor private func host(_ model: _ScrollModel) -> (NSWindow, NSHostingView<_ScrollList>, HostWindow) {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 500, height: 600), styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false)
        let hosting = NSHostingView(rootView: _ScrollList(model: model))
        window.contentView = hosting
        window.makeKeyAndOrderFront(nil)
        let host = window._platformWindow as! HostWindow
        settle(host)
        return (window, hosting, host)
    }
    @MainActor private func settle(_ host: HostWindow) { var n = 0; while host._needsPaint, n < 10 { host.displayIfNeeded(); n += 1 } }
    @MainActor private func scrollView(_ h: NSView) -> NSScrollView { _views(h).compactMap { $0 as? NSScrollView }.first! }
    @MainActor private func list(_ h: NSHostingView<_ScrollList>) -> _ListRowsPrimitive {
        (h.hostingRoot as! _ViewRoot).firstNode { $0.primitive is _ListRowsPrimitive }!.primitive as! _ListRowsPrimitive
    }

    func testWheelNotchesKeepTheirScrollAndRarelyLayOut() throws {
        try requireHostBackend()
        MainActor.assumeIsolated {
            let model = _ScrollModel(3000)
            let (w, h, host) = host(model)
            let sv = scrollView(h)
            let clip = sv.contentView
            let passesBefore = list(h).layoutPasses
            var log: [String] = []
            for step in 0..<40 {
                let o = NSPoint(x: 0, y: clip.bounds.origin.y + 57)   // three wheel lines of 19 pt
                clip.scroll(to: o)
                sv.reflectScrolledClipView(clip)
                settle(host)
                log.append("step \(step): asked \(o.y) got \(clip.bounds.origin.y)")
                XCTAssertEqual(clip.bounds.origin.y, o.y, accuracy: 0.5, "the scroll stays where the wheel put it\n" + log.joined(separator: "\n"))
            }
            // 40 notches (2,280 pt) realize rows in a few sweeps, not one per notch: the band
            // is two screens (1,200 pt at least) and a pass runs when deferred rows come
            // within half of it.
            let passes = list(h).layoutPasses - passesBefore
            XCTAssertLessThanOrEqual(passes, 6, "\(passes) layout passes for 40 wheel notches")
            XCTAssertGreaterThanOrEqual(passes, 1, "scrolling 2,280 pt into 3,000 rows realizes more rows")
            w.close()
        }
    }

    func testPageDownAndEndMoveASelectionlessList() throws {
        try requireHostBackend()
        MainActor.assumeIsolated {
            let model = _ScrollModel(3000)
            let (w, h, host) = host(model)
            let sv = scrollView(h)
            let clip = sv.contentView
            let listView = _views(h).compactMap { $0 as? _ListView }.first!
            XCTAssertTrue(listView.acceptsFirstResponder, "a list takes the keys without a selection, as NSTableView does")
            XCTAssertTrue(w.makeFirstResponder(listView))
            @MainActor func key(_ scalar: UInt32) -> NSEvent {
                let s = String(UnicodeScalar(scalar)!)
                return NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: w.windowNumber, context: nil, characters: s, charactersIgnoringModifiers: s, isARepeat: false, keyCode: 0)!
            }
            listView.keyDown(with: key(0xF72D))   // Page Down
            settle(host)
            let page = clip.bounds.height - sv.verticalPageScroll
            XCTAssertEqual(clip.bounds.origin.y, page, accuracy: 1, "a page down scrolls a screen less the page overlap")
            listView.keyDown(with: key(0xF72B))   // End
            settle(host)
            // The rows End exposes realize in the pass it triggers, and their real heights move
            // the document's end by the estimate's error: the view lands within a row of it.
            XCTAssertEqual(clip.bounds.maxY, clip.documentRect.maxY, accuracy: list(h).estimatedRowHeight + 1, "End scrolls to the document's end")
            XCTAssertGreaterThan(clip.bounds.origin.y, 10_000, "the end of 3,000 rows is far down")
            listView.keyDown(with: key(0xF72C))   // Page Up
            settle(host)
            XCTAssertLessThan(clip.bounds.maxY, clip.documentRect.maxY - page + 1)
            listView.keyDown(with: key(0xF729))   // Home
            settle(host)
            XCTAssertEqual(clip.bounds.origin.y, 0, accuracy: 0.5)
            w.close()
        }
    }

    func testViewTraceReportsTextMeasurementAgainstInk() throws {
        try requireHostBackend()
        MainActor.assumeIsolated {
            let model = _ScrollModel(12)
            let (w, h, _) = host(model)
            var lines: [String] = []
            NSView._traceSink = { lines.append($0) }
            defer { NSView._traceSink = nil }
            let text = _views(h).compactMap { $0 as? _TextView }.first { $0.storage.string == "Line 1: short" }!
            NSView._traceViewTree(hit: text, in: w)
            let own = lines.first { $0.contains("text 'Line 1: short'") }
            XCTAssertNotNil(own, lines.joined(separator: "\n"))
            guard let own else { return }
            XCTAssertTrue(own.contains("_TextView frame"), own)
            XCTAssertTrue(own.contains("1 line(s)"), own)
            // The host measures what it draws: the ink ends within the measured width.
            let ink = own.components(separatedBy: " ink ").last.flatMap { Double($0.split(separator: " ").first ?? "") }
            let ideal = own.components(separatedBy: " ideal ").last.flatMap { Double($0.split(separator: "x").first ?? "") }
            XCTAssertNotNil(ink, own); XCTAssertNotNil(ideal, own)
            if let ink, let ideal {
                XCTAssertGreaterThan(ink, ideal * 0.8, "the probe saw the glyphs: \(own)")
                XCTAssertLessThanOrEqual(ink, ideal + 1, "the ink stays inside the measurement: \(own)")
            }
            XCTAssertTrue(lines.first?.contains("click hit _TextView under: ") ?? false, lines.first ?? "no header line")
            w.close()
        }
    }
}
