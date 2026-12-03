// Sibyl's Matrix view appearing with a long log already present (PC round 8 of ADR-0058):
// switching from the combined log to the matrix builds two columns at once, each a header
// over a lazy transcript list of wrapping lines, scrolled to the live edge in the same
// turn. On the PC both columns showed a band of blank slots above the live edge and two
// lines drawn over each other in the bottom slots, for good. The realized rows must sit in
// document order, one slot after another, with the document as tall as its slots.

import XCTest
import Observation
@testable import AppKit
@testable import SwiftUI

@Observable @MainActor private final class _MatrixModel {
    var matrix = false
    var lines: [[String]]
    init(columns: Int, count: Int) {
        lines = (0..<columns).map { c in (0..<count).map { _MatrixModel.line(c, $0) } }
    }
    /// Lines of uneven length, so rows wrap to one, two or three lines in a narrow column.
    static func line(_ c: Int, _ i: Int) -> String {
        let words = ["the speaker said something", "worth keeping in the log", "and then went on at some length about it",
                     "before the next cue", "while the band played on"]
        return "C\(c) line \(i): " + (0...(i * 7 % 5)).map { words[($0 + i) % words.count] }.joined(separator: " ")
    }
}

private struct _MatrixRow: View {
    let line: String
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(line).frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 1)
    }
}

/// Sibyl's `LiveTranscriptList`: sentinels, a bottom anchor, an animation on the trigger,
/// a forced scroll to the bottom sentinel a turn after it appears.
private struct _MatrixLiveList<Content: View>: View {
    let trigger: Int
    @ViewBuilder var content: () -> Content
    var body: some View {
        ScrollViewReader { proxy in
            List {
                Color.clear.frame(height: 0).listRowInsets(EdgeInsets()).listRowSeparator(.hidden).id("top")
                content()
                Color.clear.frame(height: 0).listRowInsets(EdgeInsets()).listRowSeparator(.hidden).id("bottom")
            }
            .defaultScrollAnchor(.bottom, for: .initialOffset)
            .defaultScrollAnchor(.bottom, for: .sizeChanges)
            .animation(.easeOut(duration: 0.15), value: trigger)
            .onChange(of: trigger) { Task { @MainActor in withAnimation(.easeOut(duration: 0.15)) { proxy.scrollTo("bottom", anchor: .bottom) } } }
            .onAppear { Task { @MainActor in proxy.scrollTo("bottom", anchor: .bottom) } }
        }
    }
}

private struct _MatrixColumn: View {
    let model: _MatrixModel
    let column: Int
    var body: some View {
        let segments = Array(model.lines[column].suffix(120))
        VStack(spacing: 0) {
            HStack { Text("Channel \(column)").fontWeight(.semibold); Spacer() }.padding(6)
            _MatrixLiveList(trigger: segments.count) {
                ForEach(segments, id: \.self) { _MatrixRow(line: $0).id($0) }
            }
            .listStyle(.plain)
            .frame(maxHeight: .infinity)
        }
    }
}

private struct _MatrixRoot: View {
    let model: _MatrixModel
    var body: some View {
        if model.matrix {
            GeometryReader { geometry in
                ScrollView(.horizontal) {
                    HStack(alignment: .top, spacing: 0) {
                        ForEach(0..<model.lines.count, id: \.self) { c in
                            _MatrixColumn(model: model, column: c)
                                .frame(width: 320, height: max(120, geometry.size.height))
                            Rectangle().fill(Color.gray).frame(width: 1, height: geometry.size.height)
                        }
                    }
                }
            }
        } else {
            _MatrixLiveList(trigger: model.lines.joined().count) {
                ForEach(model.lines.joined().map { $0 }, id: \.self) { _MatrixRow(line: $0).id($0) }
            }
        }
    }
}

@MainActor private func _views(_ v: NSView) -> [NSView] { [v] + v.subviews.flatMap(_views) }

/// The image's pixels as premultiplied BGRA rows, top row first.
private func _matrixPixels(_ image: CGImage) -> (bytes: [UInt8], width: Int, height: Int) {
    let w = image.width, h = image.height
    var bytes = [UInt8](repeating: 0, count: w * h * 4)
    bytes.withUnsafeMutableBytes { buf in
        let ctx = CGContext(data: buf.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!,
                            bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)!
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
    }
    return (bytes, w, h)
}

final class SwiftUIListMatrixSwitchTests: XCTestCase, @unchecked Sendable {
    @MainActor private func settle(_ host: HostWindow) { var n = 0; while host._needsPaint, n < 10 { host.displayIfNeeded(); n += 1 } }
    /// Settles, runs the turn's deferred tasks (the `onAppear` scroll), settles again.
    @MainActor private func turn(_ host: HostWindow) {
        settle(host)
        RunLoop.main.run(until: Date().addingTimeInterval(0.02))
        settle(host)
        CARuntime.tick(); settle(host)
    }

    /// The column's realized row texts in its document view, by line number, and the list.
    @MainActor private func columns(_ h: NSView) -> [(list: _ListView, scroll: NSScrollView, rows: [Int: CGRect], primitive: _ListRowsPrimitive?)] {
        let lists = _views(h).compactMap { $0 as? _ListView }
        var primitives: [_ListRowsPrimitive] = []
        func visit(_ n: _ViewNode) {
            if let p = n.primitive as? _ListRowsPrimitive { primitives.append(p) }
            n.children.forEach(visit)
        }
        if let root = ((h as? NSHostingView<_MatrixRoot>)?.hostingRoot as? _ViewRoot)?.rootNode { visit(root) }
        let texts = _views(h).compactMap { $0 as? _TextView }
        return lists.map { list in
            let scroll = list.enclosingScrollView!
            let doc = scroll.documentView!
            var rows: [Int: CGRect] = [:]
            for t in texts where t.isDescendant(of: list) {
                let s = t.storage.string
                guard s.hasPrefix("C"), let r = s.range(of: " line ") else { continue }
                guard let n = Int(s[r.upperBound...].prefix { $0.isNumber }) else { continue }
                XCTAssertNil(rows[n], "line \(n) is realized twice in one column")
                rows[n] = t.convert(t.bounds, to: doc)
            }
            return (list, scroll, rows, primitives.first { $0.view === list })
        }
    }

    /// What the window shows after its incremental paints (scroll copies included) is what
    /// a full repaint draws: no stale row pixels left behind.
    @MainActor private func assertPixelsMatchFullRepaint(_ window: NSWindow, _ host: HostWindow, _ when: String, file: StaticString = #filePath, line: UInt = #line) {
        settle(host)
        guard let shown = host.lastImage.map(_matrixPixels) else { return XCTFail("no image", file: file, line: line) }
        window._setNeedsDisplayWhole()
        host.displayIfNeeded()
        guard let full = host.lastImage.map(_matrixPixels) else { return XCTFail("no image", file: file, line: line) }
        guard shown.width == full.width, shown.height == full.height else { return XCTFail("image sizes differ \(when)", file: file, line: line) }
        var box = (x0: Int.max, y0: Int.max, x1: -1, y1: -1), count = 0
        for y in 0..<full.height {
            let row = y * full.width * 4
            if shown.bytes[row..<(row + full.width * 4)].elementsEqual(full.bytes[row..<(row + full.width * 4)]) { continue }
            for x in 0..<full.width {
                let i = (y * full.width + x) * 4
                var worst = 0
                for k in 0..<4 {
                    let a = Int(shown.bytes[i + k]), b = Int(full.bytes[i + k])
                    worst = max(worst, abs(a - b))
                }
                if worst > 8 { count += 1; box = (min(box.x0, x), min(box.y0, y), max(box.x1, x), max(box.y1, y)) }
            }
        }
        XCTAssertLessThan(count, 50, "the window's pixels differ from a full repaint \(when): \(count) px in \(box) (top-left px, scale \(full.width / Int(window.frame.width)))", file: file, line: line)
    }

    @MainActor private func assertColumnsConsistent(_ h: NSView, _ when: String, file: StaticString = #filePath, line: UInt = #line) {
        let cols = columns(h)
        XCTAssertEqual(cols.count, 2, "two column lists \(when)", file: file, line: line)
        for (c, col) in cols.enumerated() {
            let numbers = col.rows.keys.sorted()
            XCTAssertFalse(numbers.isEmpty, "column \(c) shows rows \(when)", file: file, line: line)
            // Document order, no two rows over each other, no hole between neighbours.
            for (a, b) in zip(numbers, numbers.dropFirst()) {
                let fa = col.rows[a]!, fb = col.rows[b]!
                XCTAssertGreaterThanOrEqual(fb.minY, fa.maxY - 0.5, "column \(c): line \(b) \(fb) overlaps line \(a) \(fa) \(when)", file: file, line: line)
                if b == a + 1 {
                    XCTAssertLessThanOrEqual(fb.minY - fa.maxY, 20, "column \(c): a hole between line \(a) \(fa) and line \(b) \(fb) \(when)", file: file, line: line)
                }
            }
            // Every row in the visible rect is realized, from the top edge to the bottom.
            let visible = col.scroll.contentView.bounds
            let shown = numbers.filter { col.rows[$0]!.intersects(visible) }
            if let first = shown.first, let last = shown.last {
                XCTAssertEqual(shown.count, last - first + 1, "column \(c): visible lines \(shown) have gaps \(when)", file: file, line: line)
                XCTAssertLessThanOrEqual(col.rows[first]!.minY - visible.minY, 20, "column \(c): blank above line \(first) \(when)", file: file, line: line)
            } else {
                XCTFail("column \(c): nothing in the visible rect \(visible) \(when)", file: file, line: line)
            }
            // At the live edge: the last line shows, and the document is as tall as its slots.
            XCTAssertTrue(numbers.last.flatMap { col.rows[$0] }?.intersects(visible) ?? false, "column \(c): the last realized line is visible \(when)", file: file, line: line)
            let slotsEnd = col.list.rowFrames.last?.maxY ?? 0
            XCTAssertEqual(col.list.frame.height, slotsEnd, accuracy: 1, "column \(c): list height vs its slots \(when)", file: file, line: line)
            XCTAssertEqual(visible.maxY, col.scroll.documentView!.frame.height, accuracy: 2, "column \(c): at the live edge \(when)", file: file, line: line)
            XCTAssertEqual(col.primitive?.slotMismatches() ?? ["no list primitive"], [], "column \(c): the views disagree with the layout \(when)", file: file, line: line)
            // The realized rows' views sit in their slots.
            for n in numbers {
                let f = col.rows[n]!
                let inSlot = col.list.rowFrames.contains { $0.minY - 0.5 <= f.minY && f.maxY <= $0.maxY + 0.5 }
                XCTAssertTrue(inSlot, "column \(c): line \(n) \(f) sits in no slot \(when)", file: file, line: line)
            }
        }
    }

    /// Hosts the combined log, switches to the matrix (`switchTurn` runs the turn the switch
    /// lands in), checks the columns, then appends a few lines and checks again.
    @MainActor private func runSwitch(count: Int = 200, size: NSSize = NSSize(width: 1100, height: 700),
                                      switchTurn: ((_MatrixModel, NSWindow, HostWindow) -> Void)? = nil) {
        let holdBefore = NSScrollView._overlayHoldInterval
        NSScrollView._overlayHoldInterval = 3600
        defer { NSScrollView._overlayHoldInterval = holdBefore }
        let model = _MatrixModel(columns: 2, count: count)
        let window = NSWindow(contentRect: NSRect(origin: .zero, size: size), styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false)
        let h = NSHostingView(rootView: _MatrixRoot(model: model))
        window.contentView = h
        window.makeKeyAndOrderFront(nil)
        let host = window._platformWindow as! HostWindow
        turn(host)
        model.matrix = true
        if let switchTurn { switchTurn(model, window, host) }
        turn(host)
        assertColumnsConsistent(h, "after the switch")
        assertPixelsMatchFullRepaint(window, host, "after the switch")
        for _ in 0..<5 { turn(host) }
        assertColumnsConsistent(h, "a few frames later")
        for i in 0..<4 {
            model.lines[i % 2].append(_MatrixModel.line(i % 2, model.lines[i % 2].count))
            turn(host)
            for _ in 0..<12 { CARuntime.tick(); settle(host) }
            RunLoop.main.run(until: Date().addingTimeInterval(0.2)); turn(host)
            assertColumnsConsistent(h, "after append \(i)")
            if i == 3 { assertPixelsMatchFullRepaint(window, host, "after the appends") }
        }
        window.close()
    }
    func testSwitchingToTheMatrixWithALongLogPlacesEveryRowInItsSlot() throws {
        try requireHostBackend()
        MainActor.assumeIsolated { runSwitch() }
    }
    /// The `onAppear` scroll runs before the matrix's first layout pass.
    func testSwitchingWithTheScrollTaskBeforeTheFirstPass() throws {
        try requireHostBackend()
        MainActor.assumeIsolated {
            runSwitch { _, _, _ in RunLoop.main.run(until: Date().addingTimeInterval(0.02)) }
        }
    }
    /// The window (and the columns' height) changes size in the turn the switch lands in.
    func testSwitchingWhileTheWindowResizes() throws {
        try requireHostBackend()
        MainActor.assumeIsolated {
            runSwitch(size: NSSize(width: 1100, height: 300)) { _, w, host in
                self.settle(host)
                w.setFrame(NSRect(x: 0, y: 0, width: 1100, height: 760), display: false)
            }
        }
    }
    /// A short log: every row realized at once, the live edge within the first band.
    func testSwitchingWithAShortLog() throws {
        try requireHostBackend()
        MainActor.assumeIsolated { runSwitch(count: 60) }
    }
}

// MARK: Landings after the switch (Sibyl's exact structure)

// The PC's release build traced `list slot check:` lines a few landings after the switch:
// the last kept rows' texts one row pitch below their slots, parked there for many landings
// while their slots moved, the newest row correct and so drawn over the stale one above it.
// `APPKITWIN_FULL_LAYOUT=1` made it go away: a skipped placement or sync.

private struct _Segment: Identifiable, Equatable { let id: Int; let text: String }

@Observable @MainActor private final class _LandingModel {
    var matrix = false
    var segments: [[_Segment]]
    var volatile: [String]
    var nextID = 0
    init(columns: Int, count: Int) {
        segments = Array(repeating: [], count: columns)
        volatile = Array(repeating: "", count: columns)
        for i in 0..<count { land(i % columns, partials: false) }
    }
    func text(_ c: Int, _ id: Int) -> String { "C\(c) line \(id): cue \(id % 7) standby" }
    /// One line lands: its in-flight text grows, then commits as a segment.
    func land(_ c: Int, partials: Bool = true) {
        nextID += 1
        segments[c].append(_Segment(id: nextID, text: text(c, nextID)))
        volatile[c] = ""
    }
}

private struct _LandingRow: View {
    let segment: _Segment
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(segment.text)
                .font(.system(size: 15))
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 1)
    }
}

private struct _LandingVolatileRow: View {
    let text: String
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(text).font(.system(size: 15)).foregroundColor(.secondary).italic()
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 1)
    }
}

private struct _LandingLiveList<Content: View>: View {
    let trigger: String
    let animation: Animation?
    @ViewBuilder var content: () -> Content
    private func sentinel(_ id: String) -> some View {
        Color.clear.frame(height: 0).listRowInsets(EdgeInsets()).listRowSeparator(.hidden).id(id)
    }
    var body: some View {
        ScrollViewReader { proxy in
            List {
                sentinel("top")
                content()
                sentinel("bottom")
            }
            .defaultScrollAnchor(.bottom, for: .initialOffset)
            .defaultScrollAnchor(.bottom, for: .sizeChanges)
            .animation(animation, value: trigger)
            .onChange(of: trigger) { Task { @MainActor in withAnimation(animation) { proxy.scrollTo("bottom", anchor: .bottom) } } }
            .onAppear { Task { @MainActor in proxy.scrollTo("bottom", anchor: .bottom) } }
        }
    }
}

private struct _LandingColumn: View {
    let model: _LandingModel
    let column: Int
    let animation: Animation?
    var expanded: some View {
        let segments = Array(model.segments[column].suffix(120))
        let volatile = model.volatile[column]
        return VStack(spacing: 0) {
            HStack { Text("Channel \(column)").fontWeight(.semibold); Spacer() }.padding(6)
            _LandingLiveList(trigger: "\(segments.count)|\(volatile)", animation: animation) {
                ForEach(segments) { segment in
                    _LandingRow(segment: segment).id(segment.id)
                }
                if !volatile.isEmpty { _LandingVolatileRow(text: volatile) }
            }
            .listStyle(.plain)
            .frame(maxHeight: .infinity)
        }
    }
    var body: some View {
        Group { expanded }
            .overlay(alignment: .top) { Rectangle().fill(Color.blue).frame(height: 3) }
            .background(Color.clear)
    }
}

private struct _LandingRoot: View {
    let model: _LandingModel
    let animation: Animation?
    var body: some View {
        if model.matrix {
            GeometryReader { geometry in
                ScrollView(.horizontal) {
                    HStack(alignment: .top, spacing: 0) {
                        ForEach(0..<model.segments.count, id: \.self) { c in
                            _LandingColumn(model: model, column: c, animation: animation)
                                .frame(width: 320, height: max(120, geometry.size.height))
                            Rectangle().fill(Color.gray).frame(width: 6, height: max(120, geometry.size.height))
                        }
                    }
                }
            }
        } else {
            let all = model.segments.joined().sorted { $0.id < $1.id }
            _LandingLiveList(trigger: "\(all.count)", animation: animation) {
                ForEach(all) { _LandingRow(segment: $0).id($0.id) }
            }
        }
    }
}

extension SwiftUIListMatrixSwitchTests {
    /// Every column's list: its primitive, and each realized segment row's text frame in the
    /// list's coordinates by segment id, with the slot it should sit in.
    @MainActor private func landingCheck(_ h: NSView, _ model: _LandingModel, _ when: String, file: StaticString = #filePath, line: UInt = #line) {
        var primitives: [_ListRowsPrimitive] = []
        func visit(_ n: _ViewNode) {
            if let p = n.primitive as? _ListRowsPrimitive { primitives.append(p) }
            n.children.forEach(visit)
        }
        if let root = ((h as? NSHostingView<_LandingRoot>)?.hostingRoot as? _ViewRoot)?.rootNode { visit(root) }
        XCTAssertEqual(primitives.count, model.segments.count, "one list per column \(when)", file: file, line: line)
        for (c, p) in primitives.enumerated() {
            XCTAssertEqual(p.slotMismatches(), [], "column \(c): views disagree with the layout \(when)", file: file, line: line)
            let list = p.view
            let shown = Array(model.segments[c].suffix(120))
            for t in _views(list).compactMap({ $0 as? _TextView }) {
                let s = t.storage.string
                guard let r = s.range(of: " line "), let id = Int(s[r.upperBound...].prefix { $0.isNumber }),
                      let k = shown.firstIndex(where: { $0.id == id }) else { continue }
                let slots = list.rowFrames
                guard slots.indices.contains(k + 1) else { XCTFail("column \(c): no slot for line \(id) \(when)", file: file, line: line); continue }
                let f = t.convert(t.bounds, to: list)
                XCTAssertEqual(f.minY, slots[k + 1].minY + 7, accuracy: 0.5, "column \(c): line \(id) (row \(k + 1)) text at \(f) vs slot \(slots[k + 1]) \(when)", file: file, line: line)
            }
        }
    }

    @MainActor private func runLandings(animation: Animation?, count: Int = 300, landings: Int = 14, partials: Int = 2, height: CGFloat = 1000, maximizeTo: CGFloat? = nil) {
        let holdBefore = NSScrollView._overlayHoldInterval
        NSScrollView._overlayHoldInterval = 3600
        defer { NSScrollView._overlayHoldInterval = holdBefore }
        let model = _LandingModel(columns: 2, count: count)
        let window = NSWindow(contentRect: NSRect(origin: .zero, size: NSSize(width: 1200, height: height)), styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false)
        let h = NSHostingView(rootView: _LandingRoot(model: model, animation: animation))
        window.contentView = h
        window.makeKeyAndOrderFront(nil)
        let host = window._platformWindow as! HostWindow
        turn(host)
        model.matrix = true
        turn(host)
        for _ in 0..<5 { turn(host) }
        landingCheck(h, model, "after the switch")
        if let maximizeTo {
            // Maximized after the switch: the columns grow taller at the same width, so the
            // lists are placed in a taller rect without being measured again (their memo is
            // keyed by the width alone), and the band grown with the visible rows realizes
            // rows in that placement.
            window.setFrame(NSRect(x: 0, y: 0, width: 1200, height: maximizeTo), display: false)
            turn(host)
            for _ in 0..<3 { turn(host) }
            landingCheck(h, model, "maximized")
        }
        for i in 0..<landings {
            let c = i % 2
            for p in 0..<partials {
                model.volatile[c] = "partial \(p) of the next" + String(repeating: " word", count: p)
                turn(host)
            }
            model.land(c)
            turn(host)
            for _ in 0..<12 { CARuntime.tick(); settle(host) }
            RunLoop.main.run(until: Date().addingTimeInterval(0.05)); turn(host)
            landingCheck(h, model, "after landing \(i)")
        }
        window.close()
    }

    func testLandingsAfterTheSwitchKeepEveryTextInItsSlot() throws {
        try requireHostBackend()
        MainActor.assumeIsolated { runLandings(animation: nil) }
    }
    func testAnimatedLandingsAfterTheSwitchKeepEveryTextInItsSlot() throws {
        try requireHostBackend()
        MainActor.assumeIsolated { runLandings(animation: .easeOut(duration: 0.15)) }
    }
    /// The PC's case: the window maximized after the switch, then lines land. The taller
    /// placement realizes rows in `_ListRowsPrimitive.place` (no re-measure: the list's memo
    /// is keyed by width), which places their ForEach elements directly once; before the fix
    /// in `_ViewNode.place` the sync stopped at those elements from then on and their texts
    /// stayed a row pitch below their slots as each landing moved the rows up.
    func testLandingsAfterTheWindowIsMaximized() throws {
        try requireHostBackend()
        MainActor.assumeIsolated { runLandings(animation: nil, height: 500, maximizeTo: 1100) }
    }
    func testLandingsWithoutPartialsAfterTheSwitch() throws {
        try requireHostBackend()
        MainActor.assumeIsolated { runLandings(animation: nil, partials: 0) }
    }
}
