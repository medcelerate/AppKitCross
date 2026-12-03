// What a native host is asked to rasterise (ADR-0058, round 4): a container view that draws
// nothing gets no surface, a document far taller than its clip view is rastered only around
// the visible part, and a simple-shape `.mask` is a clip path rather than an alpha image.

import XCTest
@testable import AppKit
@testable import SwiftUI
#if canImport(QuartzCore)
import QuartzCore
#endif

/// Fills every 20-point row with a colour that names the row, so a raster of the wrong
/// part of the document shows.
@MainActor
private final class StripesView: NSView {
    override var isFlipped: Bool { true }
    override func draw(_ dirtyRect: NSRect) {
        let first = Int(dirtyRect.minY / 20), last = Int((dirtyRect.maxY - 0.01) / 20)
        for row in first...last {
            NSColor(red: CGFloat(row % 7) / 7, green: CGFloat(row % 5) / 5, blue: CGFloat(row % 3) / 3, alpha: 1).setFill()
            NSBezierPath(rect: NSRect(x: 0, y: CGFloat(row) * 20, width: bounds.width, height: 20)).fill()
        }
    }
}

@MainActor
private final class BoxView: NSView {
    override var isFlipped: Bool { true }
    override func draw(_ dirtyRect: NSRect) {
        NSColor(red: 0.2, green: 0.4, blue: 0.9, alpha: 1).setFill()
        NSBezierPath(rect: NSRect(x: 4, y: 4, width: 30, height: 12)).fill()
    }
}

final class LayerSceneSurfaceTests: XCTestCase, @unchecked Sendable {
    @MainActor private func hostWindow(_ w: NSWindow) -> HostWindow {
        Mirror(reflecting: w).descendant("_platform") as! HostWindow
    }

    private func assertSimilar(_ a: Data, _ b: Data, _ message: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(a.count, b.count, message, file: file, line: line)
        guard a.count == b.count else { return }
        var far = 0
        for i in stride(from: 0, to: a.count, by: 4) where (0..<4).contains(where: { abs(Int(a[i + $0]) - Int(b[i + $0])) > 48 }) { far += 1 }
        XCTAssertLessThan(far, a.count / 4 / 200, "\(message): \(far) pixels differ strongly", file: file, line: line)
    }

    /// A plain `NSView` holding subviews, and a SwiftUI container, draw nothing: their nodes
    /// carry no content, so the host makes no surface for them.
    func testContainerViewsGetNoSurface() throws {
        try requireHostBackend()
        MainActor.assumeIsolated {
            let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 200, height: 150), styleMask: [.titled], backing: .buffered, defer: false)
            w.backgroundColor = .white
            let container = NSView(frame: NSRect(x: 10, y: 10, width: 180, height: 130))
            container.addSubview(BoxView(frame: NSRect(x: 20, y: 20, width: 60, height: 40)))
            w.contentView!.addSubview(container)
            w.contentView!.wantsLayer = true
            w.makeKeyAndOrderFront(nil)
            let host = hostWindow(w)
            w.display()
            let software = _pixels(host.lastImage!)
            host.layerHostingEnabled = true
            w._updateLayerHosting()
            w.display()
            let scene = host.hostedScene!
            let withContent = scene.nodes.filter { $0.content != nil }
            XCTAssertEqual(withContent.count, 1, "only the box draws: \(scene.nodes.map { "\($0.size) content \($0.content != nil)" })")
            XCTAssertEqual(withContent.first?.size, CGSize(width: 60, height: 40))
            XCTAssertEqual(host.rasterCount, 1)
            assertSimilar(_pixels(host.lastImage!), software, "hosted composite matches software")
            w.close()
        }
    }

    /// A SwiftUI stack's container views draw nothing either; the text and shape leaves do.
    func testSwiftUIContainersGetNoSurface() throws {
        try requireHostBackend()
        MainActor.assumeIsolated {
            let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 200, height: 100), styleMask: [.titled], backing: .buffered, defer: false)
            let h = NSHostingView(rootView: VStack { HStack { Rectangle().fill(Color.red).frame(width: 20, height: 20); Spacer() }; Spacer() }.padding())
            h.frame = NSRect(x: 0, y: 0, width: 200, height: 100)
            w.contentView!.addSubview(h)
            w.contentView!.wantsLayer = true
            w.makeKeyAndOrderFront(nil)
            let host = hostWindow(w)
            host.layerHostingEnabled = true
            w._updateLayerHosting()
            w.display()
            let scene = host.hostedScene!
            let withContent = scene.nodes.filter { $0.content != nil }
            XCTAssertEqual(withContent.map(\.size), [CGSize(width: 20, height: 20)], "only the rectangle draws: \(scene.nodes.map { "\($0.size) content \($0.content != nil)" })")
            w.close()
        }
    }

    /// A document 3,000 points tall in a 100-point clip view: the host rasterises a child
    /// node around the visible part (clip grown by half its size each way), keeps it while
    /// small scrolls stay inside it, and re-rasterises once for a large scroll.
    func testTallDocumentRastersOnlyAroundTheVisiblePart() throws {
        try requireHostBackend()
        MainActor.assumeIsolated {
            let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 200, height: 200), styleMask: [.titled], backing: .buffered, defer: false)
            w.backgroundColor = .white
            let scroll = NSScrollView(frame: NSRect(x: 50, y: 50, width: 100, height: 100))
            scroll.hasVerticalScroller = false
            scroll.drawsBackground = false
            let doc = StripesView(frame: NSRect(x: 0, y: 0, width: 300, height: 3000))
            scroll.documentView = doc
            w.contentView!.addSubview(scroll)
            w.contentView!.wantsLayer = true
            w.makeKeyAndOrderFront(nil)
            let host = hostWindow(w)
            w.display()
            let software = _pixels(host.lastImage!)
            scroll.contentView.scroll(to: NSPoint(x: 0, y: 1500))
            scroll.reflectScrolledClipView(scroll.contentView)
            w.display()
            let softwareScrolled = _pixels(host.lastImage!)
            XCTAssertNotEqual(softwareScrolled, software)
            scroll.contentView.scroll(to: NSPoint(x: 0, y: 0))
            scroll.reflectScrolledClipView(scroll.contentView)
            w.display()

            host.layerHostingEnabled = true
            w._updateLayerHosting()
            w.display()
            var scene = host.hostedScene!
            XCTAssertFalse(scene.nodes.contains { $0.content != nil && $0.size.height > 300 }, "no surface the size of the document: \(scene.nodes.map { "\($0.size) content \($0.content != nil)" })")
            guard let partial = scene.nodes.first(where: { $0.content != nil && $0.size.height > 100 && $0.size.height <= 200 }) else {
                return XCTFail("a raster around the visible part: \(scene.nodes.map { "\($0.size) content \($0.content != nil)" })")
            }
            XCTAssertEqual(partial.size, CGSize(width: 150, height: 150), "clip 100x100 grown by half each way, cut to the document's edges")
            XCTAssertEqual(partial.transform.tx, 0); XCTAssertEqual(partial.transform.ty, 0)
            assertSimilar(_pixels(host.lastImage!), software, "hosted composite at the top")
            let rasters = host.rasterCount

            // A small scroll stays inside the rastered part: nothing redraws.
            scroll.contentView.scroll(to: NSPoint(x: 0, y: 30))
            scroll.reflectScrolledClipView(scroll.contentView)
            w.displayIfNeeded()
            XCTAssertEqual(host.rasterCount, rasters, "a scroll inside the rastered part redraws nothing")

            // A large one moves the rastered part: one raster, and the pixels still match software.
            scroll.contentView.scroll(to: NSPoint(x: 0, y: 1500))
            scroll.reflectScrolledClipView(scroll.contentView)
            w.displayIfNeeded()
            XCTAssertEqual(host.rasterCount, rasters + 1, "one raster for the moved part")
            scene = host.hostedScene!
            let moved = scene.nodes.filter { $0.content != nil && $0.size.height > 100 && $0.size.height <= 200 }
            XCTAssertEqual(moved.count, 1)
            XCTAssertEqual(moved.first?.size, CGSize(width: 150, height: 200), "a full slack band mid-document")
            XCTAssertEqual(moved.first?.transform.ty ?? 0, 1450, accuracy: 0.01, "placed where the band starts (visible 1500 less half a clip)")
            assertSimilar(_pixels(host.lastImage!), softwareScrolled, "hosted composite mid-document")
            w.close()
        }
    }

    /// `.mask` with one solid shape installs a clip path, no rasterised mask image, and the
    /// clip follows the shape's size. The shape's default fill is `Color.primary`, the label
    /// colour at 85 % on macOS, so the clipped content shows at 85 %, as a rasterised mask
    /// of it would.
    func testSimpleShapeMaskIsAClipPath() {
        MainActor.assumeIsolated {
            // Sibyl drives its meters through state, not by re-setting the host's root
            // view (which always marks the whole host for display); so does the test.
            final class Level: ObservableObject { @Published var value: CGFloat = 0.5 }
            struct Meter: View {
                @ObservedObject var level: Level
                var body: some View {
                    Color.red.mask(alignment: .leading) { Capsule().frame(width: 100 * level.value) }
                }
            }
            let level = Level()
            let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 100, height: 40), styleMask: [.titled], backing: .buffered, defer: false)
            let h = NSHostingView(rootView: Meter(level: level))
            h.frame = NSRect(x: 0, y: 0, width: 100, height: 40)
            w.contentView!.addSubview(h)
            w.makeKeyAndOrderFront(nil)
            h.layoutSubtreeIfNeeded()
            @MainActor func masked() -> CALayer? {
                @MainActor func find(_ v: NSView) -> CALayer? {
                    if let l = v.layer, l.mask != nil { return l }
                    for s in v.subviews { if let l = find(s) { return l } }
                    return nil
                }
                return find(h)
            }
            @MainActor func render() -> NSBitmapImageRep? {
                guard let rep = h.bitmapImageRepForCachingDisplay(in: h.bounds) else { return nil }
                h.cacheDisplay(in: h.bounds, to: rep)
                return rep
            }
            func alpha(_ rep: NSBitmapImageRep, _ x: Int, _ y: Int) -> CGFloat {
                let scale = max(1, rep.pixelsWide / max(1, Int(rep.size.width)))
                return rep.colorAt(x: x * scale, y: y * scale)?.alphaComponent ?? 0
            }
            guard let rep = render() else { return XCTFail("no render") }
            let layer = masked()
            XCTAssertTrue(layer?.mask is CAShapeLayer, "a capsule mask is a clip path: \(String(describing: layer?.mask))")
            XCTAssertEqual((layer?.mask as? CAShapeLayer)?.path?.boundingBoxOfPath.width ?? 0, 50, accuracy: 0.5)
            XCTAssertEqual(alpha(rep, 25, 20), 0.85, accuracy: 0.03, "inside the capsule the red shows at the primary fill's alpha")
            XCTAssertLessThan(alpha(rep, 75, 20), 0.1, "beyond the level nothing shows")
            XCTAssertLessThan(alpha(rep, 2, 2), 0.3, "the capsule's rounded end leaves the corner clear")

            level.value = 0.8
            h.layoutSubtreeIfNeeded()
            guard let rep2 = render() else { return XCTFail("no render") }
            XCTAssertEqual((masked()?.mask as? CAShapeLayer)?.path?.boundingBoxOfPath.width ?? 0, 80, accuracy: 0.5, "the clip follows the level")
            XCTAssertEqual(alpha(rep2, 75, 20), 0.85, accuracy: 0.03)
            XCTAssertLessThan(alpha(rep2, 95, 20), 0.1)

            // The same level again (the body re-runs on a reading that rounds to the same
            // level): the clip layer is kept, not rebuilt or rasterised. (The host still
            // draws the hierarchy once for that pass; see ADR-0058 round 5.)
            let before = masked()?.mask
            level.value = 0.8
            h.layoutSubtreeIfNeeded()
            w.displayIfNeeded()
            XCTAssertTrue(before === masked()?.mask, "the clip layer stays")

            // Level zero: an empty path clips everything (the PC's meters drew their whole
            // gradient with no signal when an empty path clipped nothing).
            level.value = 0
            h.layoutSubtreeIfNeeded()
            guard let rep0 = render() else { return XCTFail("no render") }
            XCTAssertTrue(masked()?.mask is CAShapeLayer)
            for x in [2, 25, 50, 75, 98] { XCTAssertLessThan(alpha(rep0, x, 20), 0.05, "level 0 shows nothing at x \(x)") }
            w.close()
        }
    }

    func testAnimatedShapeMaskStaysAClipPath() {
        MainActor.assumeIsolated {
            // A `withAnimation` in the same pass (Sibyl's transcript spring) reaches the
            // capsule's frame through the root transaction. The mask stays a clip path at
            // every frame of that animation, following the presented frame; rasterising it
            // on each tick through a software offscreen was a quarter of the PC's UI thread.
            final class Level: ObservableObject { @Published var value: CGFloat = 0.2 }
            struct Meter: View {
                @ObservedObject var level: Level
                var body: some View {
                    Color.red.mask(alignment: .leading) { Capsule().frame(width: 100 * level.value) }
                }
            }
            var clock: CFTimeInterval = 100
            let saved = CARuntime.now
            CARuntime.now = { clock }
            defer { CARuntime.now = saved }
            let level = Level()
            let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 100, height: 40), styleMask: [.titled], backing: .buffered, defer: false)
            let h = NSHostingView(rootView: Meter(level: level))
            h.frame = NSRect(x: 0, y: 0, width: 100, height: 40)
            w.contentView!.addSubview(h)
            w.makeKeyAndOrderFront(nil)
            h.layoutSubtreeIfNeeded()
            @MainActor func maskLayer() -> CALayer? {
                @MainActor func find(_ v: NSView) -> CALayer? {
                    if let l = v.layer, let m = l.mask { return m }
                    for s in v.subviews { if let l = find(s) { return l } }
                    return nil
                }
                return find(h)
            }
            XCTAssertEqual((maskLayer() as? CAShapeLayer)?.path?.boundingBoxOfPath.width ?? 0, 20, accuracy: 0.5)

            withAnimation(.linear(duration: 1)) { level.value = 1 }
            h.layoutSubtreeIfNeeded()
            var widths: [CGFloat] = []
            for _ in 0..<4 {
                clock += 0.25
                CARuntime.tick()
                h.layoutSubtreeIfNeeded()
                w.displayIfNeeded()
                guard let shape = maskLayer() as? CAShapeLayer else {
                    return XCTFail("the mask left the clip path mid-animation: \(String(describing: maskLayer()))")
                }
                widths.append(shape.path?.boundingBoxOfPath.width ?? 0)
            }
            XCTAssertEqual(widths.last ?? 0, 100, accuracy: 0.5, "the clip ends at the new level: \(widths)")
            XCTAssertTrue(zip(widths, widths.dropFirst()).allSatisfy { $0 < $1 }, "the clip grows with the animation: \(widths)")
            XCTAssertLessThan(widths.first ?? 100, 99, "the first frame is mid-way, not the end: \(widths)")
            w.close()
        }
    }
}
