// A List followed at its live edge (Sibyl's transcript, PC round 3 of ADR-0058): the rows
// that scroll far above the visible ones give their bodies up again, so a transcript of a
// thousand lines costs what a screenful does, the rows above the live edge never move
// when a line lands, and scrolling back realizes the rows again at their measured heights.
// On the PC the UI thread saturated past a few hundred lines (p95 695 ms a frame at 1,054)
// and memory grew 2 MB a line: every appended row stayed realized for good, and every
// animation frame walked and re-synced them all.

import XCTest
import Observation
@testable import AppKit
@testable import SwiftUI

@Observable @MainActor private final class _LiveModel {
    var lines: [String]
    init(_ n: Int) { lines = (0..<n).map { _LiveModel.line($0) } }
    static func line(_ i: Int) -> String { "Transcript line \(i): the speaker said something worth keeping in the log" }
}
private struct _LiveRow: View {
    let line: String
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text("00:12:34").font(.system(size: 11, design: .monospaced)).foregroundStyle(.tertiary)
            Text(line).frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 1)
    }
}
/// Sibyl's `LiveTranscriptList`: sentinels, a ScrollViewReader, a spring to the bottom.
private struct _LiveList: View {
    let model: _LiveModel
    var body: some View {
        ScrollViewReader { proxy in
            List {
                Color.clear.frame(height: 0).listRowInsets(EdgeInsets()).listRowSeparator(.hidden).id("top")
                ForEach(model.lines, id: \.self) { _LiveRow(line: $0).id($0) }
                Color.clear.frame(height: 0).listRowInsets(EdgeInsets()).listRowSeparator(.hidden).id("bottom")
            }
            .listStyle(.inset)
            .onChange(of: model.lines.count) { withAnimation(.spring) { proxy.scrollTo("bottom") } }
        }
    }
}
@MainActor private func _views(_ v: NSView) -> [NSView] { [v] + v.subviews.flatMap(_views) }

/// A bounded timeline: the front is trimmed as each line lands, under an animation scope
/// on the List (Sibyl's `.motion(..., value: trigger)`), so every landed line is an
/// animated pass that moves every row up by one.
@Observable @MainActor private final class _TrimmedModel {
    var lines: [String]
    var next: Int
    init(_ n: Int) { lines = (0..<n).map { "Timeline row \($0)" }; next = n }
    func land() { lines.removeFirst(); lines.append("Timeline row \(next)"); next += 1 }
    /// Two lines in one change (Sibyl's transcript when two segments arrive together):
    /// two trimmed from the front, two appended, one animated pass.
    func landPair() {
        lines.removeFirst(2)
        lines.append(contentsOf: ["Timeline row \(next)", "Timeline row \(next + 1)"])
        next += 2
    }
    /// One line landing in its own change (Sibyl's two channels deliver independently),
    /// under `withAnimation` when `animated`. `aboveLast`: the line arrived late (an
    /// earlier session offset) and is inserted above the line that landed before it.
    func landOne(animated: Bool, aboveLast: Bool = false) {
        let apply = {
            self.lines.removeFirst()
            let line = "Timeline row \(self.next)"
            if aboveLast { self.lines.insert(line, at: self.lines.count - 1) } else { self.lines.append(line) }
            self.next += 1
        }
        if animated { withAnimation(.linear(duration: 1)) { apply() } } else { apply() }
    }
}
private struct _TrimmedList: View {
    let model: _TrimmedModel
    /// Off: the changes carry their own transactions (`withAnimation`), as Sibyl's do.
    var implicit = true
    var body: some View {
        List { ForEach(model.lines, id: \.self) { Text($0) } }
            .animation(implicit ? .linear(duration: 1) : nil, value: model.lines)
    }
}

final class SwiftUIListLiveEdgeTests: XCTestCase, @unchecked Sendable {
    @MainActor private func host(_ model: _LiveModel) -> (NSWindow, NSHostingView<_LiveList>, HostWindow) {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1100, height: 700), styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false)
        let hosting = NSHostingView(rootView: _LiveList(model: model))
        window.contentView = hosting
        window.makeKeyAndOrderFront(nil)
        let host = window._platformWindow as! HostWindow
        settle(host)
        return (window, hosting, host)
    }
    @MainActor private func settle(_ host: HostWindow) { var n = 0; while host._needsPaint, n < 10 { host.displayIfNeeded(); n += 1 } }
    /// Appends a line and lets the spring run a few frames.
    @MainActor private func append(_ model: _LiveModel, host: HostWindow, frames: Int = 3) {
        model.lines.append(_LiveModel.line(model.lines.count))
        settle(host)
        for _ in 0..<frames { CARuntime.tick(); settle(host) }
    }
    @MainActor private func rowTexts(_ h: NSView) -> [_TextView] {
        _views(h).compactMap { $0 as? _TextView }.filter { $0.storage.string.hasPrefix("Transcript line") }
    }
    @MainActor private func lineNumbers(_ h: NSView) -> [Int] {
        rowTexts(h).compactMap { Int($0.storage.string.dropFirst("Transcript line ".count).prefix { $0.isNumber }) }
    }
    @MainActor private func list(_ h: NSHostingView<_LiveList>) -> _ListRowsPrimitive {
        (h.hostingRoot as! _ViewRoot).firstNode { $0.primitive is _ListRowsPrimitive }!.primitive as! _ListRowsPrimitive
    }
    @MainActor private func scrollView(_ h: NSView) -> NSScrollView { _views(h).compactMap { $0 as? NSScrollView }.first! }
    /// Document-coordinate frames of the realized rows' texts, by line number.
    @MainActor private func documentFrames(_ h: NSView) -> [Int: CGRect] {
        let doc = scrollView(h).documentView!
        var out: [Int: CGRect] = [:]
        for t in rowTexts(h) {
            guard let n = Int(t.storage.string.dropFirst("Transcript line ".count).prefix { $0.isNumber }) else { continue }
            out[n] = t.convert(t.bounds, to: doc)
        }
        return out
    }

    func testFollowingTheLiveEdgeKeepsTheRealizedRowsBounded() throws {
        try requireHostBackend()
        MainActor.assumeIsolated {
            let model = _LiveModel(100)
            let (w, h, host) = host(model)
            let sv = scrollView(h)
            var first: TimeInterval = 0, last: TimeInterval = 0
            for i in 0..<300 {
                let t0 = Date()
                append(model, host: host)
                let dt = Date().timeIntervalSince(t0)
                if i < 50 { first += dt } else if i >= 250 { last += dt }
            }
            let shown = lineNumbers(h)
            XCTAssertTrue(shown.contains(399), "the live edge is realized")
            XCTAssertFalse(shown.contains(50), "rows far above it gave their bodies up")
            XCTAssertLessThan(shown.count, 250, "a screenful and its margins, not the whole log: \(shown.count) rows realized")
            XCTAssertGreaterThan(list(h).derealizedCount, 200)
            XCTAssertEqual(sv.contentView.bounds.maxY, sv.documentView!.frame.height, accuracy: 2, "still at the live edge")
            // Per-append cost does not grow with the log (it grew tenfold over 1,000 lines).
            XCTAssertLessThan(last, first * 3 + 0.2, "the last 50 appends took \(last)s, the first 50 \(first)s")
            w.close()
        }
    }

    func testAnAppendedLineLeavesTheRowsAboveItInPlace() throws {
        try requireHostBackend()
        MainActor.assumeIsolated {
            let model = _LiveModel(100)
            let (w, h, host) = host(model)
            for _ in 0..<200 { append(model, host: host) }
            let before = documentFrames(h)
            let lastLine = model.lines.count - 1
            XCTAssertNotNil(before[lastLine])
            // The line lands; the spring to the bottom is mid-flight after one frame and over
            // after many. The rows already there never move: only the scroll does.
            model.lines.append(_LiveModel.line(model.lines.count))
            settle(host)
            for pass in 0..<12 {
                let now = documentFrames(h)
                for (n, f) in before where now[n] != nil {
                    XCTAssertEqual(now[n]!.minY, f.minY, accuracy: 0.5, "row \(n) moved on frame \(pass) of the append")
                }
                XCTAssertGreaterThanOrEqual(now[lastLine + 1]?.minY ?? -1, before[lastLine]!.maxY - 0.5, "the new row sits below the previous last one on frame \(pass)")
                if now[lastLine + 1] == nil, pass < 2 {
                    // The macOS release CI run lost the landed line (ADR-0058 round 11); no local
                    // build reproduced it, so the failure explains itself in the log.
                    let sv = scrollView(h)
                    print("[live-edge] frame \(pass): lines \(model.lines.count), realized \(lineNumbers(h).sorted().suffix(4)), clip \(sv.contentView.bounds) document \(sv.documentView!.frame) scale \(w.backingScaleFactor) screen \(NSScreen.main?.frame ?? .null) now \(CARuntime.now())")
                    print(list(h)._liveEdgeReport(last: 4))
                    for line in list(h).slotMismatches() { print("[live-edge] slot check: \(line)") }
                }
                CARuntime.tick(); settle(host)
            }
            w.close()
        }
    }

    func testScrollingBackRealizesTheRowsAgainAtTheirHeights() throws {
        try requireHostBackend()
        MainActor.assumeIsolated {
            let model = _LiveModel(100)
            let (w, h, host) = host(model)
            for _ in 0..<200 { append(model, host: host) }
            let sv = scrollView(h)
            let height = sv.documentView!.frame.height
            XCTAssertFalse(lineNumbers(h).contains(0))
            let realized = list(h).realizedCount
            sv.contentView.scroll(to: NSPoint(x: 0, y: 0))
            sv.reflectScrolledClipView(sv.contentView)
            settle(host)
            let shown = Set(lineNumbers(h))
            XCTAssertTrue(shown.contains(0) && shown.contains(10), "the first rows run their bodies again: \(shown.sorted().prefix(5))")
            XCTAssertFalse(shown.contains(299), "the live edge gave its rows up in turn")
            XCTAssertGreaterThan(list(h).realizedCount, realized)
            XCTAssertEqual(sv.documentView!.frame.height, height, accuracy: 2, "the slots of de-realized rows were their measured heights")
            XCTAssertEqual(sv.contentView.bounds.origin.y, 0, accuracy: 0.5, "the scroll stays where it was put")
            w.close()
        }
    }

    func testARowLandingDuringAnAnimatedPassSlidesInWithTheRows() throws {
        try requireHostBackend()
        MainActor.assumeIsolated {
            var clock: CFTimeInterval = 100
            let saved = CARuntime.now
            CARuntime.now = { clock }
            defer { CARuntime.now = saved }
            let model = _TrimmedModel(12)
            let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 600, height: 700), styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false)
            let h = NSHostingView(rootView: _TrimmedList(model: model))
            window.contentView = h
            window.makeKeyAndOrderFront(nil)
            let host = window._platformWindow as! HostWindow
            settle(host)
            /// Presented frames of the rows' texts in the document view, by text.
            @MainActor func frames() -> [String: CGRect] {
                let doc = scrollView(h).documentView!
                var out: [String: CGRect] = [:]
                for t in _views(h).compactMap({ $0 as? _TextView }) where t.storage.string.hasPrefix("Timeline row") {
                    out[t.storage.string] = t.convert(t.bounds, to: doc)
                }
                return out
            }
            @MainActor func assertNoOverlap(_ when: String) {
                let live = Set(model.lines)
                let f = frames().filter { live.contains($0.key) }
                XCTAssertEqual(f.count, model.lines.count, "every row is shown \(when)")
                let keys = f.keys.sorted()
                for (i, a) in keys.enumerated() {
                    for b in keys[(i + 1)...] {
                        let x = f[a]!.intersection(f[b]!)
                        XCTAssertTrue(x.isNull || x.height <= 0.5 || x.width <= 0.5, "\(a) \(f[a]!) overlaps \(b) \(f[b]!) \(when)")
                    }
                }
            }
            let before = frames()
            let lastBefore = before[model.lines.last!]!
            model.land()
            settle(host)
            let landed = model.lines.last!
            let start = frames()[landed]
            XCTAssertNotNil(start)
            assertNoOverlap("as the line lands")
            var mid: CGRect?
            for step in 1...5 {
                clock += 0.2
                CARuntime.tick(); settle(host)
                assertNoOverlap("at \(Double(step) * 0.2)s")
                if step == 2 { mid = frames()[landed] }
            }
            clock += 0.5
            CARuntime.tick(); settle(host)
            assertNoOverlap("after the animation")
            let end = frames()[landed]!
            XCTAssertEqual(end.minY, lastBefore.minY, accuracy: 0.5, "the landed row ends in the slot the last row had")
            XCTAssertGreaterThan(abs(start!.minY - end.minY), 4, "the landed row starts below its slot, with the pack")
            XCTAssertGreaterThan(abs(mid!.minY - end.minY), 0.5, "mid-animation it is still on its way")
            XCTAssertGreaterThan(abs(mid!.minY - start!.minY), 0.5, "mid-animation it has moved")
            window.close()
        }
    }
    // MARK: Two lines landing in one change (PC round 4 of ADR-0058)

    /// Hosts a 12-row trimmed timeline and runs `script` with a clock the caller steps.
    @MainActor private func withTrimmedList(implicit: Bool = true, _ script: (_TrimmedModel, NSHostingView<_TrimmedList>, HostWindow, _ advance: (CFTimeInterval) -> Void) -> Void) {
        var clock: CFTimeInterval = 100
        let saved = CARuntime.now
        CARuntime.now = { clock }
        defer { CARuntime.now = saved }
        let model = _TrimmedModel(12)
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 600, height: 700), styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false)
        let h = NSHostingView(rootView: _TrimmedList(model: model, implicit: implicit))
        window.contentView = h
        window.makeKeyAndOrderFront(nil)
        let host = window._platformWindow as! HostWindow
        settle(host)
        script(model, h, host) { dt in clock += dt; CARuntime.tick(); self.settle(host) }
        window.close()
    }
    /// Presented frames of the timeline rows' texts in the document view, by text.
    @MainActor private func timelineFrames(_ h: NSView) -> [String: CGRect] {
        let doc = scrollView(h).documentView!
        var out: [String: CGRect] = [:]
        for t in _views(h).compactMap({ $0 as? _TextView }) where t.storage.string.hasPrefix("Timeline row") {
            out[t.storage.string] = t.convert(t.bounds, to: doc)
        }
        return out
    }
    /// Every live row is shown, no two overlap, and consecutive rows sit one pitch apart
    /// (the pack moves as one: a new row neither covers the row above nor trails it).
    @MainActor private func assertPack(_ model: _TrimmedModel, _ h: NSView, pitch: CGFloat, _ when: String,
                                       file: StaticString = #filePath, line: UInt = #line) {
        let f = timelineFrames(h)
        let live = model.lines.compactMap { f[$0] }
        XCTAssertEqual(live.count, model.lines.count, "every row is shown \(when)", file: file, line: line)
        guard live.count == model.lines.count else { return }
        for (i, a) in live.enumerated() {
            for b in live[(i + 1)...] {
                let x = a.intersection(b)
                XCTAssertTrue(x.isNull || x.height <= 0.5 || x.width <= 0.5,
                              "\(model.lines[i]) \(a) overlaps \(b) \(when)", file: file, line: line)
            }
        }
        for i in 1..<live.count {
            XCTAssertEqual(abs(live[i].minY - live[i - 1].minY), pitch, accuracy: 0.5,
                           "\(model.lines[i]) is \(abs(live[i].minY - live[i - 1].minY)) pt from \(model.lines[i - 1]), not the pitch \(pitch), \(when)",
                           file: file, line: line)
        }
    }

    func testTwoRowsLandingInOneAnimatedPassSlideInWithTheRows() throws {
        try requireHostBackend()
        MainActor.assumeIsolated {
            withTrimmedList { model, h, host, advance in
                let before = timelineFrames(h)
                let slots = model.lines.map { before[$0]! }
                let pitch = abs(slots[1].minY - slots[0].minY)
                XCTAssertGreaterThan(pitch, 4)
                model.landPair()
                settle(host)
                let landed = Array(model.lines.suffix(2))
                let start = timelineFrames(h)
                assertPack(model, h, pitch: pitch, "as the pair lands")
                var mid: [String: CGRect] = [:]
                for step in 1...5 {
                    advance(0.2)
                    assertPack(model, h, pitch: pitch, "at \(Double(step) * 0.2)s")
                    if step == 2 { mid = timelineFrames(h) }
                }
                advance(0.5)
                assertPack(model, h, pitch: pitch, "after the animation")
                let end = timelineFrames(h)
                for (k, line) in landed.enumerated() {
                    let slot = slots[slots.count - 2 + k]
                    XCTAssertEqual(end[line]!.minY, slot.minY, accuracy: 0.5, "\(line) ends in the slot row \(10 + k) had")
                    XCTAssertEqual(abs(start[line]!.minY - end[line]!.minY), 2 * pitch, accuracy: 0.5,
                                   "\(line) starts two rows below its slot, with the pack")
                    XCTAssertGreaterThan(abs(mid[line]!.minY - end[line]!.minY), 0.5, "\(line) is still on its way mid-animation")
                    XCTAssertGreaterThan(abs(mid[line]!.minY - start[line]!.minY), 0.5, "\(line) has moved mid-animation")
                }
            }
        }
    }

    func testAPairLandingWhileAnotherPairSlidesKeepsThePack() throws {
        try requireHostBackend()
        MainActor.assumeIsolated {
            withTrimmedList { model, h, host, advance in
                let before = timelineFrames(h)
                let slots = model.lines.map { before[$0]! }
                let pitch = abs(slots[1].minY - slots[0].minY)
                model.landPair()
                settle(host)
                assertPack(model, h, pitch: pitch, "as the first pair lands")
                advance(0.1)
                assertPack(model, h, pitch: pitch, "at 0.1s")
                advance(0.2)
                assertPack(model, h, pitch: pitch, "at 0.3s")
                // The second pair lands while the first is a third of the way in.
                model.landPair()
                settle(host)
                let landed = Array(model.lines.suffix(4))
                assertPack(model, h, pitch: pitch, "as the second pair lands")
                for step in 1...6 {
                    advance(0.2)
                    assertPack(model, h, pitch: pitch, "\(Double(step) * 0.2)s after the second pair")
                }
                advance(1)
                assertPack(model, h, pitch: pitch, "after the animations")
                let end = timelineFrames(h)
                for (k, line) in landed.enumerated() {
                    XCTAssertEqual(end[line]!.minY, slots[slots.count - 4 + k].minY, accuracy: 0.5, "\(line) ends in the slot row \(8 + k) had")
                }
            }
        }
    }

    // MARK: Two lines landing in two changes (PC round 5 of ADR-0058)

    /// Runs two single-line landings as two root updates, `gap` seconds apart (0: the same
    /// frame, no clock tick between them), and checks the pack on every frame after the
    /// second, then that every row ends in its slot.
    @MainActor private func landTwo(secondAboveFirst: Bool, secondAnimated: Bool = true, gap: Int = 0) {
        withTrimmedList(implicit: false) { model, h, host, advance in
            let before = timelineFrames(h)
            let slots = model.lines.map { before[$0]! }
            let pitch = abs(slots[1].minY - slots[0].minY)
            XCTAssertGreaterThan(pitch, 4)
            model.landOne(animated: true)
            settle(host)
            assertPack(model, h, pitch: pitch, "as the first line lands")
            for step in 0..<gap {
                advance(1.0 / 20)
                assertPack(model, h, pitch: pitch, "\(step + 1) frames after the first line")
            }
            model.landOne(animated: secondAnimated, aboveLast: secondAboveFirst)
            settle(host)
            assertPack(model, h, pitch: pitch, "as the second line lands")
            for step in 1...12 {
                advance(1.0 / 20)
                assertPack(model, h, pitch: pitch, "\(step) frames after the second line")
            }
            advance(1.5)
            assertPack(model, h, pitch: pitch, "after the animations")
            let end = timelineFrames(h)
            for (k, line) in model.lines.enumerated() {
                XCTAssertEqual(end[line]?.minY ?? -1, slots[k].minY, accuracy: 0.5, "\(line) ends in slot \(k)")
            }
        }
    }

    func testTwoLinesLandingInTwoChangesInOneFrameKeepThePack() throws {
        try requireHostBackend()
        MainActor.assumeIsolated { landTwo(secondAboveFirst: false) }
    }
    func testTwoLinesLandingInTwoChangesAFewFramesApartKeepThePack() throws {
        try requireHostBackend()
        MainActor.assumeIsolated { landTwo(secondAboveFirst: false, gap: 3) }
    }
    func testALateLineInsertedAboveTheLineJustLandedKeepsThePack() throws {
        try requireHostBackend()
        MainActor.assumeIsolated { landTwo(secondAboveFirst: true) }
    }
    func testALateLineInsertedAboveARidingLineKeepsThePack() throws {
        try requireHostBackend()
        MainActor.assumeIsolated { landTwo(secondAboveFirst: true, gap: 3) }
    }
    /// A line landing under an animation fades in (SwiftUI's default insertion): its first
    /// frame otherwise shares the y of a row still sliding and the two read as one line
    /// drawn over another (the PC's round 6). A plain landing shows at once.
    func testALineLandingUnderAnAnimationFadesIn() throws {
        try requireHostBackend()
        MainActor.assumeIsolated {
            withTrimmedList(implicit: false) { model, h, host, advance in
                let root = h.hostingRoot as! _ViewRoot
                model.landOne(animated: true)
                settle(host)
                let line = model.lines.last!
                guard let node = root.firstNode(where: { $0.box.id == AnyHashable(line) }) else { return XCTFail("no node for \(line)") }
                XCTAssertLessThan(node.presentation.transition, 0.5, "the new line starts faded")
                // The fade has to reach the row's views before anything paints: the element
                // node has no view of its own, and the PC's first frame of a landing showed
                // the new line opaque over the line it displaced (round 7).
                var views: [NSView] = []
                node.collectBackingViews(into: &views)
                XCTAssertFalse(views.isEmpty, "the row has backing views")
                for v in views { XCTAssertLessThan(v.alphaValue, 0.5, "\(type(of: v)) starts faded before the first tick") }
                advance(1.0 / 20)
                XCTAssertGreaterThan(node.presentation.transition, 0)
                advance(1.5)
                XCTAssertEqual(node.presentation.transition, 1, accuracy: 0.001, "and is fully shown when the animation ends")
                for v in views { XCTAssertEqual(v.alphaValue, 1, accuracy: 0.001, "\(type(of: v)) is opaque when the fade ends") }
                model.landOne(animated: false)
                settle(host)
                guard let plain = root.firstNode(where: { $0.box.id == AnyHashable(model.lines.last!) }) else { return XCTFail("no node") }
                XCTAssertEqual(plain.presentation.transition, 1, accuracy: 0.001, "a plain landing shows at once")
            }
        }
    }
    func testAnUnanimatedLineLandingWhileTheRowsSlideEndsInItsSlot() throws {
        try requireHostBackend()
        MainActor.assumeIsolated {
            landTwo(secondAboveFirst: false, secondAnimated: false, gap: 3)
            landTwo(secondAboveFirst: true, secondAnimated: false, gap: 3)
        }
    }
}
