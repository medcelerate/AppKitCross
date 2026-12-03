// CGContext over a Direct2D render target, reached through the CD2D shim.
//
// The context mirrors CoreGraphics' state model (CTM, colors, line state, clip, alpha,
// current path) and translates each drawing call into Direct2D geometry and brush calls.
// Coordinates handed to Direct2D are in DIPs; the window sets the render target's DPI so
// one DIP equals one AppKit point.

import Foundation
#if os(Windows)
import CD2D

/// Receives what a context is asked to draw, in user space, so a PDF can be written
/// from the same calls that paint the Direct2D target (ADR-0022). Text reaches a recorder
/// as glyph outlines (CoreText) or rasterised layouts (`drawTextLayout`).
public protocol CGContextRecorder: AnyObject {
    func recordSave()
    func recordRestore()
    func recordConcatenate(_ t: CGAffineTransform)
    func recordFill(_ path: CGPath, rule: CGPathFillRule, color: CGColor, alpha: CGFloat)
    func recordStroke(_ path: CGPath, color: CGColor, alpha: CGFloat, width: CGFloat, cap: CGLineCap, join: CGLineJoin, miterLimit: CGFloat, dashPhase: CGFloat, dashLengths: [CGFloat])
    func recordClip(_ path: CGPath, rule: CGPathFillRule)
    func recordClip(rect: CGRect)
    /// `flippedRows`: the image's first row belongs at the rect's minimum y (a y-down space).
    func recordImage(_ image: CGImage, in rect: CGRect, alpha: CGFloat, flippedRows: Bool)
}

public final class CGContext {
    /// When set, every drawing call is also reported here (see CGContextRecorder).
    public weak var _recorder: CGContextRecorder? = nil
    /// Whether text should be drawn as outlines so a recorder sees it (DirectWrite's
    /// glyph runs bypass the context otherwise).
    public var _recordsVectorOutput: Bool { _recorder != nil }

    // MARK: Graphics state
    private struct State {
        var ctm = CGAffineTransform.identity
        var fill: CGColor = .black
        var stroke: CGColor = .black
        var lineWidth: CGFloat = 1
        var lineCap: CGLineCap = .butt
        var lineJoin: CGLineJoin = .miter
        var miterLimit: CGFloat = 10
        var dashPhase: CGFloat = 0
        var dashLengths: [CGFloat] = []
        var alpha: CGFloat = 1
        var antialias = true
        var blend: CGBlendMode = .normal
        var interpolation: CGInterpolationQuality = .default
        var clipPushes = 0         // clips pushed while this state was current
        var clipBox = CGRect.infinite
    }
    private enum ClipKind { case rect, path }

    private var state = State()
    private var stack: [State] = []
    private var clipKinds: [ClipKind] = []
    private var currentPath = CGMutablePath()

    private let target: OpaquePointer          // CD2DTarget*
    private let factory: OpaquePointer         // CD2DFactory*
    private let fillBrush: OpaquePointer?
    private let strokeBrush: OpaquePointer?
    /// Applied after the CTM; typically the y flip that makes the context bottom-left based.
    private let baseTransform: CGAffineTransform
    /// The WIC bitmap behind a bitmap context (`init(data:...)`), nil for window targets.
    private let offscreen: OpaquePointer?      // CD2DOffscreen*

    public private(set) var width: Int
    public private(set) var height: Int

    /// Wraps a CD2D render target that is between begin_draw and end_draw for the
    /// lifetime of the context.
    public init(target: OpaquePointer, factory: OpaquePointer, baseTransform: CGAffineTransform, width: Int, height: Int) {
        self.target = target
        self.factory = factory
        self.baseTransform = baseTransform
        self.offscreen = nil
        self.width = width
        self.height = height
        fillBrush = cd2d_brush_create(target, 0, 0, 0, 1)
        strokeBrush = cd2d_brush_create(target, 0, 0, 0, 1)
        applyTransform()
    }

    /// A Direct2D factory for bitmap contexts made outside a window backend.
    nonisolated(unsafe) private static let sharedFactory: OpaquePointer? = cd2d_factory_create()

    /// A bitmap context, bottom-left origin as CoreGraphics' (`data` is ignored; the
    /// pixels come back through `makeImage()`). Premultiplied BGRA at 96 DPI.
    public convenience init?(data: UnsafeMutableRawPointer?, width: Int, height: Int, bitsPerComponent: Int, bytesPerRow: Int,
                             space: CGColorSpace, bitmapInfo: UInt32) {
        guard width > 0, height > 0, let factory = CGContext.sharedFactory,
              let offscreen = cd2d_offscreen_create(factory, UInt32(width), UInt32(height), 96),
              let target = cd2d_offscreen_target(offscreen) else { return nil }
        cd2d_target_begin_draw(target)
        cd2d_target_clear(target, 0, 0, 0, 0)
        let flip = CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: CGFloat(height))
        self.init(target: target, factory: factory, offscreen: offscreen, baseTransform: flip, width: width, height: height)
    }

    private init(target: OpaquePointer, factory: OpaquePointer, offscreen: OpaquePointer, baseTransform: CGAffineTransform, width: Int, height: Int) {
        self.target = target
        self.factory = factory
        self.baseTransform = baseTransform
        self.offscreen = offscreen
        self.width = width
        self.height = height
        fillBrush = cd2d_brush_create(target, 0, 0, 0, 1)
        strokeBrush = cd2d_brush_create(target, 0, 0, 0, 1)
        applyTransform()
    }

    deinit {
        while !stack.isEmpty { restoreGState() }
        popClips(state.clipPushes)
        for (_, (_, bm)) in bitmapCache { cd2d_bitmap_release(bm) }
        cd2d_brush_release(fillBrush)
        cd2d_brush_release(strokeBrush)
        if let offscreen {
            _ = cd2d_target_end_draw(target)
            cd2d_offscreen_release(offscreen)
        }
    }

    /// The pixels of a bitmap context (premultiplied BGRA, top row first); nil for a
    /// window target. The context stays drawable afterwards.
    public func makeImage() -> CGImage? {
        guard let offscreen else { return nil }
        releaseImageCache()
        _ = cd2d_target_end_draw(target)
        var data = Data(count: width * height * 4)
        let stride = data.withUnsafeMutableBytes { buf -> UInt32 in
            cd2d_offscreen_read(offscreen, buf.baseAddress?.assumingMemoryBound(to: UInt8.self), UInt32(buf.count))
        }
        cd2d_target_begin_draw(target)
        applyTransform()
        guard stride > 0 else { return nil }
        return CGImage.fromBGRA(width: width, height: height, stride: Int(stride), data: data)
    }

    // MARK: State

    public func saveGState() {
        stack.append(state)
        state.clipPushes = 0
        _recorder?.recordSave()
    }

    public func restoreGState() {
        guard let saved = stack.popLast() else { return }
        popClips(state.clipPushes)
        state = saved
        applyTransform()
        cd2d_target_set_antialias(target, state.antialias)
        _recorder?.recordRestore()
    }

    public var ctm: CGAffineTransform { state.ctm }
    /// - SeeAlso: https://developer.apple.com/documentation/coregraphics/cgcontext/userspacetodevicespacetransform
    /// User space to the target's pixels: the CTM, the base flip (in DIPs) and the target's
    /// DPI. The CTM alone is in points here, since the window sets the DPI on the target, so
    /// anything rasterising for this context (images, symbols) reads its pixel scale here.
    public var userSpaceToDeviceSpaceTransform: CGAffineTransform {
        let s = CGFloat(cd2d_target_get_dpi(target)) / 96
        return state.ctm.concatenating(baseTransform).concatenating(CGAffineTransform(scaleX: s, y: s))
    }
    /// - SeeAlso: https://developer.apple.com/documentation/coregraphics/cgcontext/converttodevicespace(_:)-1lb4e
    public func convertToDeviceSpace(_ point: CGPoint) -> CGPoint { point.applying(userSpaceToDeviceSpaceTransform) }
    /// - SeeAlso: https://developer.apple.com/documentation/coregraphics/cgcontext/converttouserspace(_:)-6ihnw
    public func convertToUserSpace(_ point: CGPoint) -> CGPoint { point.applying(userSpaceToDeviceSpaceTransform.inverted()) }
    public func translateBy(x: CGFloat, y: CGFloat) { concatenate(CGAffineTransform(translationX: x, y: y)) }
    public func scaleBy(x: CGFloat, y: CGFloat) { concatenate(CGAffineTransform(scaleX: x, y: y)) }
    public func rotate(by angle: CGFloat) { concatenate(CGAffineTransform(rotationAngle: angle)) }
    public func concatenate(_ t: CGAffineTransform) { state.ctm = t.concatenating(state.ctm); applyTransform(); _recorder?.recordConcatenate(t) }

    private func applyTransform() {
        let t = state.ctm.concatenating(baseTransform)
        var m = CD2DMatrix(m11: Float(t.a), m12: Float(t.b), m21: Float(t.c), m22: Float(t.d), dx: Float(t.tx), dy: Float(t.ty))
        cd2d_target_set_transform(target, &m)
    }

    public func setFillColor(_ color: CGColor) { state.fill = color }
    /// The current fill colour (CoreText draws glyphs with it when a run carries no colour).
    public var _fillColor: CGColor { state.fill }
    /// The current global alpha (setAlpha), applied by CoreText's DirectWrite glyph drawing.
    public var _alpha: CGFloat { state.alpha }
    /// The CD2DTarget* this context draws into, with the CTM already applied to it, for
    /// DirectWrite's DrawGlyphRun in the CoreText engine.
    public var _d2dTarget: OpaquePointer { target }
    /// The CD2DFactory* the context makes its geometry with, for a context drawing into a
    /// resource of the same device (the Liquid Glass frame, ADR-0052).
    public var _d2dFactory: OpaquePointer { factory }
    /// Text drawing state (CoreText's CTLineDraw/CTRunDraw read and advance these).
    public var textPosition: CGPoint = .zero
    public var textMatrix: CGAffineTransform = .identity
    public func setFillColor(red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) { state.fill = CGColor(srgbRed: red, green: green, blue: blue, alpha: alpha) }
    public func setFillColor(gray: CGFloat, alpha: CGFloat) { state.fill = CGColor(gray: gray, alpha: alpha) }
    public func setStrokeColor(_ color: CGColor) { state.stroke = color }
    public func setStrokeColor(red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) { state.stroke = CGColor(srgbRed: red, green: green, blue: blue, alpha: alpha) }
    public func setStrokeColor(gray: CGFloat, alpha: CGFloat) { state.stroke = CGColor(gray: gray, alpha: alpha) }
    public func setLineWidth(_ width: CGFloat) { state.lineWidth = width }
    public func setLineCap(_ cap: CGLineCap) { state.lineCap = cap }
    public func setLineJoin(_ join: CGLineJoin) { state.lineJoin = join }
    public func setMiterLimit(_ limit: CGFloat) { state.miterLimit = limit }
    public func setFlatness(_ flatness: CGFloat) { }
    public func setLineDash(phase: CGFloat, lengths: [CGFloat]) { state.dashPhase = phase; state.dashLengths = lengths }
    public func setAlpha(_ alpha: CGFloat) { state.alpha = alpha }
    public func setBlendMode(_ mode: CGBlendMode) { state.blend = mode }   // Needs ID2D1DeviceContext (Milestone 3).
    public func setPatternPhase(_ phase: CGSize) { }
    public var interpolationQuality: CGInterpolationQuality {
        get { state.interpolation }
        set { state.interpolation = newValue }
    }
    public func setShouldAntialias(_ on: Bool) {
        state.antialias = on
        cd2d_target_set_antialias(target, on)
    }
    public func setShouldSmoothFonts(_ on: Bool) { }
    public func setAllowsAntialiasing(_ on: Bool) { }

    // MARK: Path construction

    public func beginPath() { currentPath = CGMutablePath() }
    public func move(to p: CGPoint) { currentPath.move(to: p) }
    public func addLine(to p: CGPoint) { currentPath.addLine(to: p) }
    public func addLines(between points: [CGPoint]) { currentPath.addLines(between: points) }
    public func addCurve(to end: CGPoint, control1: CGPoint, control2: CGPoint) { currentPath.addCurve(to: end, control1: control1, control2: control2) }
    public func addQuadCurve(to end: CGPoint, control: CGPoint) { currentPath.addQuadCurve(to: end, control: control) }
    public func addRect(_ rect: CGRect) { currentPath.addRect(rect) }
    public func addRects(_ rects: [CGRect]) { currentPath.addRects(rects) }
    public func addEllipse(in rect: CGRect) { currentPath.addEllipse(in: rect) }
    public func addArc(center: CGPoint, radius: CGFloat, startAngle: CGFloat, endAngle: CGFloat, clockwise: Bool) {
        currentPath.addArc(center: center, radius: radius, startAngle: startAngle, endAngle: endAngle, clockwise: clockwise)
    }
    public func addPath(_ p: CGPath) { currentPath.addPath(p) }
    public func closePath() { currentPath.closeSubpath() }
    public var isPathEmpty: Bool { currentPath.isEmpty }
    public var currentPointOfPath: CGPoint { currentPath.currentPoint }
    public var boundingBoxOfPath: CGRect { currentPath.boundingBoxOfPath }
    public var path: CGPath? { currentPath.copy() }

    // MARK: Painting

    public func fillPath(using rule: CGPathFillRule = .winding) {
        defer { currentPath = CGMutablePath() }
        _recorder?.recordFill(currentPath, rule: rule, color: state.fill, alpha: state.alpha)
        guard let geometry = makeGeometry(currentPath, rule: rule) else { return }
        defer { cd2d_path_release(geometry) }
        cd2d_target_fill_path(target, geometry, configure(fillBrush, color: state.fill))
    }

    public func strokePath() {
        defer { currentPath = CGMutablePath() }
        _recorder?.recordStroke(currentPath, color: state.stroke, alpha: state.alpha, width: state.lineWidth, cap: state.lineCap, join: state.lineJoin,
                                miterLimit: state.miterLimit, dashPhase: state.dashPhase, dashLengths: state.dashLengths)
        guard let geometry = makeGeometry(currentPath, rule: .winding) else { return }
        defer { cd2d_path_release(geometry) }
        let style = makeStrokeStyle()
        defer { cd2d_stroke_style_release(style) }
        cd2d_target_stroke_path(target, geometry, configure(strokeBrush, color: state.stroke), Float(state.lineWidth), style)
    }

    public func drawPath(using mode: CGPathDrawingMode) {
        let saved = currentPath.mutableCopy() ?? CGMutablePath()
        switch mode {
        case .fill: fillPath(using: .winding)
        case .eoFill: fillPath(using: .evenOdd)
        case .stroke: strokePath()
        case .fillStroke, .eoFillStroke:
            fillPath(using: mode == .eoFillStroke ? .evenOdd : .winding)
            currentPath = saved
            strokePath()
        }
    }

    public func fill(_ rect: CGRect) {
        let r = rect.standardized
        if let rec = _recorder { let p = CGMutablePath(); p.addRect(r); rec.recordFill(p, rule: .winding, color: state.fill, alpha: state.alpha) }
        cd2d_target_fill_rect(target, Float(r.minX), Float(r.minY), Float(r.maxX), Float(r.maxY), configure(fillBrush, color: state.fill))
    }
    public func fill(_ rects: [CGRect]) { for r in rects { fill(r) } }

    public func stroke(_ rect: CGRect) {
        let r = rect.standardized
        if let rec = _recorder {
            let p = CGMutablePath(); p.addRect(r)
            rec.recordStroke(p, color: state.stroke, alpha: state.alpha, width: state.lineWidth, cap: state.lineCap, join: state.lineJoin,
                             miterLimit: state.miterLimit, dashPhase: state.dashPhase, dashLengths: state.dashLengths)
        }
        let style = makeStrokeStyle()
        defer { cd2d_stroke_style_release(style) }
        cd2d_target_stroke_rect(target, Float(r.minX), Float(r.minY), Float(r.maxX), Float(r.maxY),
                                configure(strokeBrush, color: state.stroke), Float(state.lineWidth), style)
    }
    public func stroke(_ rect: CGRect, width: CGFloat) {
        let w = state.lineWidth
        state.lineWidth = width
        stroke(rect)
        state.lineWidth = w
    }

    public func fillEllipse(in rect: CGRect) { beginPath(); addEllipse(in: rect); fillPath() }
    public func strokeEllipse(in rect: CGRect) { beginPath(); addEllipse(in: rect); strokePath() }
    public func strokeLineSegments(between points: [CGPoint]) {
        beginPath()
        var i = 0
        while i + 1 < points.count { move(to: points[i]); addLine(to: points[i + 1]); i += 2 }
        strokePath()
    }

    /// Sets the rect to transparent black (CGContextClearRect), whatever was there: a
    /// Direct2D `Clear` inside an axis-aligned clip for the rect (in the current
    /// transform; outer clips still apply). Filling with a clear colour blends source-over
    /// and leaves the pixels unchanged.
    public func clear(_ rect: CGRect) {
        let r = rect.standardized
        if let rec = _recorder { let p = CGMutablePath(); p.addRect(r); rec.recordFill(p, rule: .winding, color: .clear, alpha: state.alpha) }
        cd2d_target_push_clip_rect(target, Float(r.minX), Float(r.minY), Float(r.maxX), Float(r.maxY), false)
        cd2d_target_clear(target, 0, 0, 0, 0)
        cd2d_target_pop_clip_rect(target)
    }

    // MARK: Clipping

    public func clip(to rect: CGRect) {
        let r = rect.standardized
        _recorder?.recordClip(rect: r)
        cd2d_target_push_clip_rect(target, Float(r.minX), Float(r.minY), Float(r.maxX), Float(r.maxY), state.antialias)
        clipKinds.append(.rect)
        state.clipPushes += 1
        state.clipBox = state.clipBox.intersection(r)
    }
    public func clip(to rects: [CGRect]) {
        guard let first = rects.first else { return }
        clip(to: rects.dropFirst().reduce(first) { $0.union($1) })
    }

    /// - SeeAlso: https://developer.apple.com/documentation/coregraphics/cgcontext/drawlineargradient(_:start:end:options:)
    /// One Direct2D linear-gradient brush over the clip (a SwiftUI gradient used to cost up
    /// to 256 band fills a paint: the Sibyl level meters, ADR-0056 round 5). Without the
    /// extend options the fill stops at the start and end lines, as CoreGraphics' does.
    public func drawLinearGradient(_ gradient: CGGradient, start: CGPoint, end: CGPoint, options: CGGradientDrawingOptions) {
        let dx = end.x - start.x, dy = end.y - start.y
        let len = (dx * dx + dy * dy).squareRoot()
        // The gradient's own space: the start at the origin, the end at (len, 0).
        saveGState()
        defer { restoreGState() }
        translateBy(x: start.x, y: start.y)
        if len > 1e-6 { rotate(by: atan2(dy, dx)) }
        let box = state.clipBox
        let reach: CGFloat = box.isNull || box.isEmpty || box.width > 1e9 || box.height > 1e9 ? 1e5 : (box.width + box.height) * 2 + len + 1
        let stops = gradient._flatStops
        guard let brush = stops.withUnsafeBufferPointer({ cd2d_brush_create_linear_gradient(target, $0.baseAddress, Int32(gradient.colors.count),
                                                                                              0, 0, Float(max(len, 1e-6)), 0, Float(state.alpha)) }) else { return }
        defer { cd2d_brush_release(brush) }
        let x0 = options.contains(.drawsBeforeStartLocation) ? -reach : 0
        let x1 = options.contains(.drawsAfterEndLocation) ? len + reach : len
        guard x1 > x0 else { return }
        cd2d_target_fill_rect(target, Float(x0), Float(-reach), Float(x1), Float(reach), brush)
    }

    public func clip(using rule: CGPathFillRule = .winding) {
        defer { currentPath = CGMutablePath() }
        _recorder?.recordClip(currentPath, rule: rule)
        guard let geometry = makeGeometry(currentPath, rule: rule) else {
            // An empty path clips everything, as CoreGraphics does (a shape mask at level
            // zero): an empty rect clip, not no clip (ADR-0056 round 5: the meters drew
            // their whole gradient with no signal).
            clip(to: .zero)
            return
        }
        cd2d_target_push_clip_path(target, geometry)
        cd2d_path_release(geometry)      // the layer keeps the geometry alive
        clipKinds.append(.path)
        state.clipPushes += 1
        state.clipBox = state.clipBox.intersection(currentPath.boundingBoxOfPath)
    }

    /// CoreGraphics' name for the clip's bounding box in user space.
    public var boundingBoxOfClipPath: CGRect { clipBoundingBox }
    public var clipBoundingBox: CGRect { state.clipBox }

    private func popClips(_ n: Int) {
        for _ in 0..<n {
            guard let kind = clipKinds.popLast() else { break }
            switch kind {
            case .rect: cd2d_target_pop_clip_rect(target)
            case .path: cd2d_target_pop_clip_path(target)
            }
        }
    }

    // MARK: Images

    private var bitmapCache: [ObjectIdentifier: (CGImage, OpaquePointer)] = [:]

    private func bitmap(for image: CGImage) -> OpaquePointer? {
        let key = ObjectIdentifier(image)
        if let (cached, bm) = bitmapCache[key], cached === image { return bm }
        let bm = image.data.withUnsafeBytes { buf -> OpaquePointer? in
            cd2d_bitmap_create(target, UInt32(image.width), UInt32(image.height), UInt32(image.bytesPerRow), buf.baseAddress?.assumingMemoryBound(to: UInt8.self))
        }
        if let bm { bitmapCache[key] = (image, bm) }
        return bm
    }

    /// Draws `image` scaled into `rect`, first pixel row at the rect's maximum y, as CoreGraphics does.
    public func draw(_ image: CGImage, in rect: CGRect, byTiling: Bool = false) {
        guard let bm = bitmap(for: image) else { return }
        let r = rect.standardized
        _recorder?.recordImage(image, in: r, alpha: state.alpha, flippedRows: false)
        saveGState()
        translateBy(x: r.minX, y: r.maxY)
        scaleBy(x: 1, y: -1)
        cd2d_target_draw_bitmap(target, bm, 0, 0, Float(r.width), Float(r.height), Float(state.alpha),
                                state.interpolation != .none, 0, 0, Float(image.width), Float(image.height))
        restoreGState()
    }

    public func releaseImageCache() {
        for (_, (_, bm)) in bitmapCache { cd2d_bitmap_release(bm) }
        bitmapCache.removeAll()
    }

    // MARK: Text (DirectWrite layouts created by the AppKit text backend)

    /// Draws a CD2D text layout with its top-left corner at `topLeft` in user space.
    /// DirectWrite lays text out y-down; in a y-up (non-flipped) user space the local axis
    /// is flipped around the origin so glyphs render upright.
    public func drawTextLayout(_ layout: OpaquePointer, topLeft: CGPoint, flipped: Bool, color: CGColor) {
        saveGState()
        translateBy(x: topLeft.x, y: topLeft.y)
        if !flipped { scaleBy(x: 1, y: -1) }
        cd2d_target_draw_text_layout(target, layout, 0, 0, configure(fillBrush, color: color))
        if let rec = _recorder {
            // A recorder cannot see DirectWrite's glyph run: hand it the layout rasterised
            // at 4x (the local space here is y-down with the layout's top-left at the origin).
            var w: Float = 0, h: Float = 0, baseline: Float = 0
            cd2d_text_layout_metrics(layout, &w, &h, &baseline)
            let scale: CGFloat = 4
            let pw = max(1, Int((CGFloat(w) * scale).rounded(.up))), ph = max(1, Int((CGFloat(h) * scale).rounded(.up)))
            if let off = CGContext(data: nil, width: pw, height: ph, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: 0) {
                off.translateBy(x: 0, y: CGFloat(ph))
                off.scaleBy(x: scale, y: -scale)
                cd2d_target_draw_text_layout(off.target, layout, 0, 0, off.configure(off.fillBrush, color: color))
                if let image = off.makeImage() {
                    rec.recordImage(image, in: CGRect(x: 0, y: 0, width: CGFloat(w), height: CGFloat(h)), alpha: state.alpha, flippedRows: true)
                }
            }
        }
        restoreGState()
    }

    // MARK: Flush

    public func flush() { }
    public func synchronize() { }

    // MARK: Direct2D plumbing

    private func configure(_ brush: OpaquePointer?, color: CGColor) -> OpaquePointer? {
        let (r, g, b, a) = color.rgba
        cd2d_brush_set_color(brush, Float(r), Float(g), Float(b), Float(a * state.alpha))
        return brush
    }

    private func makeStrokeStyle() -> OpaquePointer? {
        let cap: Int32 = state.lineCap == .round ? Int32(CD2D_CAP_ROUND) : state.lineCap == .square ? Int32(CD2D_CAP_SQUARE) : Int32(CD2D_CAP_FLAT)
        let join: Int32 = state.lineJoin == .round ? Int32(CD2D_JOIN_ROUND) : state.lineJoin == .bevel ? Int32(CD2D_JOIN_BEVEL) : Int32(CD2D_JOIN_MITER)
        // Direct2D dash lengths are multiples of the stroke width.
        let w = max(state.lineWidth, 0.0001)
        let dashes = state.dashLengths.map { Float($0 / w) }
        return dashes.withUnsafeBufferPointer { buf in
            cd2d_stroke_style_create(factory, cap, join, Float(state.miterLimit), buf.baseAddress, UInt32(buf.count), Float(state.dashPhase / w))
        }
    }

    private func makeGeometry(_ p: CGPath, rule: CGPathFillRule) -> OpaquePointer? {
        guard !p.isEmpty, let geometry = cd2d_path_create(factory, rule == .evenOdd) else { return nil }
        var figureOpen = false
        var figureStart = CGPoint.zero
        var last = CGPoint.zero
        func ensureFigure() {
            if !figureOpen {
                cd2d_path_begin_figure(geometry, Float(last.x), Float(last.y))
                figureOpen = true
                figureStart = last
            }
        }
        for e in p.elements {
            switch e {
            case let .move(pt):
                if figureOpen { cd2d_path_end_figure(geometry, false) }
                cd2d_path_begin_figure(geometry, Float(pt.x), Float(pt.y))
                figureOpen = true
                figureStart = pt
                last = pt
            case let .line(pt):
                ensureFigure()
                cd2d_path_add_line(geometry, Float(pt.x), Float(pt.y))
                last = pt
            case let .quad(c, pt):
                ensureFigure()
                cd2d_path_add_quad(geometry, Float(c.x), Float(c.y), Float(pt.x), Float(pt.y))
                last = pt
            case let .curve(c1, c2, pt):
                ensureFigure()
                cd2d_path_add_bezier(geometry, Float(c1.x), Float(c1.y), Float(c2.x), Float(c2.y), Float(pt.x), Float(pt.y))
                last = pt
            case .close:
                if figureOpen { cd2d_path_end_figure(geometry, true); figureOpen = false }
                last = figureStart
            }
        }
        if figureOpen { cd2d_path_end_figure(geometry, false) }
        cd2d_path_close(geometry)
        return geometry
    }
}
#endif
