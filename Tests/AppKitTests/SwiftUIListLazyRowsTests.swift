// Lazy List rows (Sibyl PC round, 2026-12-02): a List of thousands of rows runs only the
// bodies of the rows near the visible ones. Sibyl's live transcript slowed as lines were
// logged and its post-show log took seconds to open: every row's body ran at first render
// and again for each appended line.

import XCTest
import Observation
@testable import AppKit
@testable import SwiftUI

@Observable @MainActor private final class _LazyModel {
    var lines: [String]
    init(_ n: Int) { lines = (0..<n).map { "Transcript line \($0): the speaker said something worth keeping" } }
}

private struct _LazyRow: View {
    let line: String
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text("00:12:34").font(.system(size: 11, design: .monospaced)).foregroundStyle(.tertiary)
            Text(line).frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 1)
    }
}

/// Sibyl's `LiveTranscriptList`: sentinels around the rows, in a ScrollViewReader.
private struct _LazyList: View {
    let model: _LazyModel
    let follow: Bool
    var body: some View {
        ScrollViewReader { proxy in
            List {
                Color.clear.frame(height: 0).listRowInsets(EdgeInsets()).listRowSeparator(.hidden).id("top")
                ForEach(model.lines, id: \.self) { _LazyRow(line: $0).id($0) }
                Color.clear.frame(height: 0).listRowInsets(EdgeInsets()).listRowSeparator(.hidden).id("bottom")
            }
            .listStyle(.inset)
            .onChange(of: model.lines.count) { if follow { proxy.scrollTo("bottom") } }
        }
    }
}

@MainActor private func _views(_ v: NSView) -> [NSView] { [v] + v.subviews.flatMap(_views) }

final class SwiftUIListLazyRowsTests: XCTestCase, @unchecked Sendable {
    @MainActor private func host(_ model: _LazyModel, follow: Bool = false) -> (NSWindow, NSHostingView<_LazyList>, HostWindow) {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1100, height: 700), styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false)
        let hosting = NSHostingView(rootView: _LazyList(model: model, follow: follow))
        window.contentView = hosting
        window.makeKeyAndOrderFront(nil)
        let host = window._platformWindow as! HostWindow
        settle(host)
        return (window, hosting, host)
    }
    @MainActor private func settle(_ host: HostWindow) {
        var frames = 0
        while host._needsPaint, frames < 10 { host.displayIfNeeded(); frames += 1 }
    }
    @MainActor private func rowTexts(_ h: NSView) -> [String] {
        _views(h).compactMap { $0 as? _TextView }.map(\.storage.string).filter { $0.hasPrefix("Transcript line") }
    }
    @MainActor private func lineNumbers(_ h: NSView) -> [Int] {
        rowTexts(h).compactMap { Int($0.dropFirst("Transcript line ".count).prefix { $0.isNumber }) }
    }
    @MainActor private func list(_ h: NSView) -> _ListRowsPrimitive {
        let root = (h as! NSHostingView<_LazyList>).hostingRoot as! _ViewRoot
        return root.firstNode { $0.primitive is _ListRowsPrimitive }!.primitive as! _ListRowsPrimitive
    }
    @MainActor private func scrollView(_ h: NSView) -> NSScrollView { _views(h).compactMap { $0 as? NSScrollView }.first! }

    func testOnlyRowsNearTheVisibleOnesRunAtFirstRender() throws {
        try requireHostBackend()
        MainActor.assumeIsolated {
            let model = _LazyModel(3000)
            let (w, h, _) = host(model)
            let shown = lineNumbers(h)
            XCTAssertGreaterThan(shown.count, 30, "the visible rows and a screen below them have bodies")
            XCTAssertLessThan(shown.count, 200, "the rest wait: \(shown.count) rows realized")
            XCTAssertEqual(shown.first, 0)
            XCTAssertEqual(shown, Array(0..<shown.count), "realized in order from the top")
            // The document is as tall as all the rows, the far ones at the estimate.
            let sv = scrollView(h)
            let estimate = list(h).estimatedRowHeight
            XCTAssertGreaterThan(sv.documentView!.frame.height, CGFloat(3000) * (estimate - 1), "the scroll range covers every row")
            XCTAssertGreaterThan(estimate, 10)
            w.close()
        }
    }

    func testScrollingRealizesTheRowsThatComeIntoView() throws {
        try requireHostBackend()
        MainActor.assumeIsolated {
            let model = _LazyModel(3000)
            let (w, h, hostWindow) = host(model)
            let sv = scrollView(h)
            let estimate = list(h).estimatedRowHeight
            // Scroll to the middle: the rows there run, those at the top stay as they were.
            sv.contentView.scroll(to: NSPoint(x: 0, y: 1500 * estimate))
            sv.reflectScrolledClipView(sv.contentView)
            settle(hostWindow)
            let shown = Set(lineNumbers(h))
            XCTAssertTrue(shown.contains(1500), "the row scrolled to is realized: \(shown.sorted().prefix(5))...\(shown.sorted().suffix(5))")
            XCTAssertTrue(shown.contains(1490) && shown.contains(1520), "and its neighbours")
            XCTAssertFalse(shown.contains(1000), "rows far above are not")
            XCTAssertLessThan(shown.count, 400)
            // A row's own frame is where its slot was: no jump on realization beyond the
            // estimate's error.
            let row1500 = _views(h).compactMap { $0 as? _TextView }.first { $0.storage.string.hasPrefix("Transcript line 1500:") }!
            let y = row1500.convert(row1500.bounds, to: sv.documentView).minY
            XCTAssertEqual(y, 1500 * estimate, accuracy: 60 * estimate, "near the estimated slot")
            w.close()
        }
    }

    func testAppendingWhileFollowingTheLiveEdgeRealizesTheNewRowOnly() throws {
        try requireHostBackend()
        MainActor.assumeIsolated {
            let model = _LazyModel(2000)
            let (w, h, hostWindow) = host(model, follow: true)
            let sv = scrollView(h)
            model.lines.append("Transcript line 2000: new")
            settle(hostWindow)
            // The follow scrolled to the bottom sentinel: the last rows are realized and
            // the view sits at the end of the document.
            var shown = Set(lineNumbers(h))
            XCTAssertTrue(shown.contains(2000), "the appended row is on screen")
            XCTAssertTrue(shown.contains(1999))
            XCTAssertFalse(shown.contains(500), "rows far above the live edge have no bodies")
            XCTAssertEqual(sv.contentView.bounds.maxY, sv.documentView!.frame.height, accuracy: 2, "scrolled to the live edge")
            let before = list(h).realizedCount
            let realizedBefore = shown.count
            for i in 1...5 {
                model.lines.append("Transcript line \(2000 + i): new")
                settle(hostWindow)
            }
            shown = Set(lineNumbers(h))
            XCTAssertTrue(shown.contains(2005))
            XCTAssertLessThanOrEqual(shown.count, realizedBefore + 5 + 10, "each line adds about one realized row")
            XCTAssertLessThanOrEqual(list(h).realizedCount - before, 5 + 10, "no sweep over the deferred rows")
            w.close()
        }
    }

    func testSmallListsRealizeEveryRow() throws {
        try requireHostBackend()
        MainActor.assumeIsolated {
            let model = _LazyModel(12)
            let (w, h, _) = host(model)
            XCTAssertEqual(lineNumbers(h), Array(0..<12))
            w.close()
        }
    }
}
