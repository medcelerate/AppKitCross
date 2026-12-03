// What one line appended to a long transcript costs (Sibyl's live transcript on the PC,
// ADR-0058 round 8): a List of rows of three texts, followed at its live edge by a spring,
// rows far above the visible ones de-realized. The realized rows are bounded by the band,
// so the work of an append (its pass and the spring's frames) must not grow with the
// number of lines above it. On the PC one line cost a frame tick of 100–170 ms at 80
// lines and two paint gaps at 450.

import XCTest
import Observation
@testable import AppKit
@testable import SwiftUI

@Observable @MainActor private final class _CostModel {
    struct Line: Identifiable, Hashable { let id: Int; let speaker: String; let text: String }
    var lines: [Line]
    init(_ n: Int) { lines = (0..<n).map(_CostModel.line) }
    static func line(_ i: Int) -> Line {
        Line(id: i, speaker: i % 2 == 0 ? "Host" : "Guest", text: "Transcript line \(i): the speaker said something worth keeping in the log")
    }
}
private struct _CostRow: View {
    let line: _CostModel.Line
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text("00:12:\(line.id % 60)").font(.system(size: 11, design: .monospaced)).foregroundStyle(.tertiary)
            Text(line.speaker).bold()
            Text(line.text).frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
private struct _CostList: View {
    let model: _CostModel
    var body: some View {
        ScrollViewReader { proxy in
            List {
                ForEach(model.lines) { _CostRow(line: $0).id($0.id) }
                Color.clear.frame(height: 0).listRowInsets(EdgeInsets()).listRowSeparator(.hidden).id("bottom")
            }
            .listStyle(.inset)
            .onChange(of: model.lines.count) { withAnimation(.spring) { proxy.scrollTo("bottom") } }
        }
    }
}

final class ListAppendCostTests: XCTestCase, @unchecked Sendable {
    struct Cost: CustomStringConvertible {
        var layouts = 0, measures = 0, places = 0, nodes = 0, views = 0, seconds = 0.0
        var description: String { "\(layouts) root layouts, \(measures) measures, \(places) places, \(nodes) nodes made, \(views) views made, \(String(format: "%.1f", seconds * 1000)) ms" }
    }

    /// Hosts `n` lines at the live edge, appends `warm` lines, then measures `count` more
    /// appends (each with `frames` spring frames) and returns the cost per append.
    @MainActor private func appendCost(lines n: Int, warm: Int = 5, count: Int = 10, frames: Int = 20) -> Cost {
        var clock: CFTimeInterval = 1000
        let saved = CARuntime.now
        CARuntime.now = { clock }
        defer { CARuntime.now = saved }
        let model = _CostModel(n)
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 900, height: 600), styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false)
        window.contentView = NSHostingView(rootView: _CostList(model: model))
        window.makeKeyAndOrderFront(nil)
        defer { window.close() }
        let host = window._platformWindow as! HostWindow
        func settle() { var k = 0; while host._needsPaint, k < 10 { host.displayIfNeeded(); k += 1 } }
        settle()
        func append() {
            withAnimation(.spring) { model.lines.append(_CostModel.line(model.lines.count)) }
            settle()
            for _ in 0..<frames { clock += 1.0 / 60; CARuntime.tick(); settle() }
        }
        for _ in 0..<warm { append() }
        var cost = Cost()
        var measures = 0, places = 0
        _ViewNode._measureObserver = { _, _ in measures += 1 }
        _ViewNode._placeObserver = { _ in places += 1 }
        defer { _ViewNode._measureObserver = nil; _ViewNode._placeObserver = nil }
        let layouts0 = _ViewRoot._layoutPassCount, nodes0 = _ViewNode._made, views0 = NSView._createdCount
        let t0 = Date()
        for _ in 0..<count { append() }
        cost.seconds = Date().timeIntervalSince(t0) / Double(count)
        cost.layouts = (_ViewRoot._layoutPassCount - layouts0) / count
        cost.measures = measures / count
        cost.places = places / count
        cost.nodes = (_ViewNode._made - nodes0) / count
        cost.views = (NSView._createdCount - views0) / count
        return cost
    }

    func testAnAppendCostsTheSameAtSixHundredLinesAsAtOneHundred() throws {
        try requireHostBackend()
        MainActor.assumeIsolated {
            let small = appendCost(lines: 100)
            let large = appendCost(lines: 600)
            print("ListAppendCostTests per append: 100 lines: \(small); 600 lines: \(large)")
            // The new row and the list around it, not the realized rows: every one of them
            // (a hundred at 100 lines, seventy at the live edge of 600) re-ran its body and
            // its stack and frames were measured again: 1,932 and 1,365 measurements and
            // 663 and 474 placements an append. And each re-run of the List's body (two an
            // append: the line, then `scrollTo`) made and dropped a scroll view, clip view,
            // scroller, document and list view: 15 views made an append for the row's 3.
            for c in [small, large] {
                XCTAssertLessThan(c.measures, 100, "an append measures the new row, not the realized ones: \(c)")
                XCTAssertLessThan(c.places, 80, "an append places the new row, not the realized ones: \(c)")
                XCTAssertLessThanOrEqual(c.views, 4, "an append makes the new row's views only: \(c)")
            }
            XCTAssertLessThanOrEqual(large.measures, small.measures + 10, "measurements per append grew with the log: \(small) vs \(large)")
            XCTAssertLessThanOrEqual(large.places, small.places + 10, "placements per append grew with the log: \(small) vs \(large)")
            XCTAssertLessThanOrEqual(large.nodes, small.nodes + 2, "nodes made per append grew with the log: \(small) vs \(large)")
            XCTAssertLessThanOrEqual(large.views, small.views + 2, "views made per append grew with the log: \(small) vs \(large)")
            XCTAssertLessThanOrEqual(large.layouts, small.layouts + 1, "layout passes per append grew with the log: \(small) vs \(large)")
        }
    }

    /// A kept row whose value changed still runs its body: only equal rows are skipped.
    func testARowWhoseLineChangedShowsTheNewText() throws {
        try requireHostBackend()
        MainActor.assumeIsolated {
            let model = _CostModel(30)
            let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 900, height: 600), styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false)
            window.contentView = NSHostingView(rootView: _CostList(model: model))
            window.makeKeyAndOrderFront(nil)
            defer { window.close() }
            let host = window._platformWindow as! HostWindow
            @MainActor func settle() { var k = 0; while host._needsPaint, k < 10 { host.displayIfNeeded(); k += 1 } }
            @MainActor func texts(_ v: NSView) -> [String] { ((v as? _TextView).map { [$0.storage.string] } ?? []) + v.subviews.flatMap(texts) }
            settle()
            let last = model.lines.count - 1
            model.lines[last] = _CostModel.Line(id: last, speaker: "Editor", text: "Corrected line")
            settle()
            let shown = texts(window.contentView!)
            XCTAssertTrue(shown.contains("Corrected line") && shown.contains("Editor"), "the changed row ran its body again: \(shown.suffix(6))")
            XCTAssertFalse(shown.contains(_CostModel.line(last).text), "its old text is gone")
        }
    }
}
