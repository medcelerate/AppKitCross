// NSView (hand-written; seeded from the generated stub, see tools/apigen)
// Members still marked unimplemented() are stubs awaiting implementation.
//
// Every member is either implemented (hand-written types only), stubbed with
// unimplemented(), or listed as SKIPPED with the reason it cannot compile on Windows yet.

import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif
#if canImport(QuartzCore)
import QuartzCore
#endif
#if canImport(CoreText)
import CoreText
#endif
/// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview
@MainActor open class NSView: NSResponder, NSAnimatablePropertyContainer, NSUserInterfaceItemIdentification, NSDraggingDestination, NSAppearanceCustomization, NSAccessibilityElementProtocol, NSAccessibilityProtocol {
    // MARK: Bindings (ADR-0032; overridden by controls, see NSKeyValueBinding+Views.swift)

    internal class var _definedViewBindings: [NSBindingName] { [.hidden, .toolTip] }
    internal func _applyViewBinding(_ b: _NSBinding) -> Bool { _applyBaseViewBinding(b) }
    internal func _viewBindingDidAttach(_ b: _NSBinding) { }
    internal func _viewBindingDidDetach(_ b: _NSBinding) { }

    // MARK: Storage
    private var _frame: NSRect
    private var _boundsOrigin = NSPoint.zero
    private var _boundsSize: NSSize? = nil          // nil: bounds track the frame size
    private weak var _superview: NSView?
    private var _subviews: [NSView] = []
    /// Whether the view draws nothing into its backing layer: a plain `NSView` that only
    /// holds subviews (its `draw(_:)` is empty and it has no `updateLayer`). A native host
    /// then gives the layer no surface. Not part of Apple's API; subclasses that are pure
    /// containers may override it.
    @MainActor open var _drawsNoLayerContent: Bool { type(of: self) == NSView.self && !wantsUpdateLayer }
    private weak var _window: NSWindow?
    private var _isHidden = false
    private var _needsDisplay = false
    private var _dirtyRect: NSRect? = nil
    private var _autoresizingMask: NSView.AutoresizingMask = []
    private var _autoresizesSubviews = true
    private var _wantsLayer = false
    private var _layer: CALayer? = nil
    private var _layerIsHosted = false          // set through `layer =`: the view hosts a foreign layer tree
    private var _layerContentsPlacement: NSView.LayerContentsPlacement = .scaleAxesIndependently
    private var _canDrawSubviewsIntoLayer = false
    private var _animatorPending = false
    /// `animator()` was asked for, layer or not: a view that animates something other than
    /// its own geometry (a collection view's batch updates) takes this.
    private var _animatorRequested = false
    private var _appearance: NSAppearance? = nil
    private var _registeredDraggedTypes: [NSPasteboard.PasteboardType] = []
    /// What `draggingEntered` returned, for the default `draggingUpdated` (AppKit's rule).
    internal var _lastDraggingEnteredOperation: NSDragOperation = []
    private var _constraints: [NSLayoutConstraint] = []
    private var _layoutGuides: [NSLayoutGuide] = []
    private var _anchors: [NSLayoutConstraint.Attribute: AnyObject] = [:]
    private var _huggingPriority: [NSLayoutConstraint.Orientation: NSLayoutConstraint.Priority] = [:]
    private var _compressionPriority: [NSLayoutConstraint.Orientation: NSLayoutConstraint.Priority] = [:]
    private var _needsUpdateConstraints = true
    private var _constraintsDirty = false       // on a layout root: the engine must run
    private var _applyingLayout = false
    private var _engine: LayoutEngine? = nil
    private var _marginsGuide: NSLayoutGuide? = nil
    private var _safeAreaGuide: NSLayoutGuide? = nil
    /// The controller whose view this is (set by NSViewController).
    internal weak var _viewController: NSViewController? = nil
    private var _alphaValue: CGFloat = 1
    private var _needsLayout = true          // AppKit lays a view out at least once
    private var _translatesAutoresizingMaskIntoConstraints = true
    private var _identifier: NSUserInterfaceItemIdentifier? = nil
    private var _toolTip: String? = nil
    private var _gestureRecognizers: [NSGestureRecognizer] = []
    private var _accessibilityOverrides = _NSAccessibilityOverrides()
    private var _accessibilityID = 0
    private var _clipsToBounds = false
    private var _postsFrameChangedNotifications = false
    private var _postsBoundsChangedNotifications = false
    private var _focusRingType: NSFocusRingType = .default
    /// AppKit's default for a layer-backed view: its content redraws when it is resized.
    private var _layerContentsRedrawPolicy: NSView.LayerContentsRedrawPolicy = .duringViewResize
    private var _userInterfaceLayoutDirection: NSUserInterfaceLayoutDirection?   // nil: inherited
    private var _frameRotation: CGFloat = 0
    private var _boundsRotation: CGFloat = 0
    private var _preparedContentRect: NSRect? = nil
    internal var _cursorRects: [(NSRect, NSCursor)] = []
    internal var _cursorRectsValid = false
    internal var _trackingAreas: [NSTrackingArea] = []
    /// Set when the geometry changed since `updateTrackingAreas()` last ran; the window
    /// calls it before the next evaluation of its tracking areas.
    internal var _needsUpdateTrackingAreas = true
    // MARK: Core depth (ADR-0036)
    private var _allowedTouchTypes: NSTouch.TouchTypeMask = .direct
    /// Tool tip rectangles (`addToolTip`): shown by `_NSToolTipManager` like `toolTip`.
    internal var _toolTipRects: [(tag: NSView.ToolTipTag, rect: NSRect, owner: AnyObject, userData: UnsafeMutableRawPointer?)] = []
    /// Legacy tracking rectangles (`addTrackingRect`) by tag.
    private var _trackingRectAreas: [NSView.TrackingRectTag: NSTrackingArea] = [:]
    @MainActor internal static var _nextTag = 1
    private var _additionalSafeAreaInsets = NSEdgeInsets()
    private var _canDrawConcurrently = false
    private var _layerUsesCoreImageFilters = false
    private weak var _nextKeyView: NSView?
    private weak var _previousKeyView: NSView?
    private var _prefersCompactControlSizeMetrics = false
    private var _pressureConfiguration: NSPressureConfiguration? = nil
    private var _shadow: NSShadow? = nil
    private var _wantsBestResolutionOpenGLSurface = true
    private var _wantsExtendedDynamicRangeOpenGLSurface = false
    private var _wantsRestingTouches = false
    private var _writingToolsCoordinator: AnyObject? = nil   // NSWritingToolsCoordinator (macOS 15.2)
    private var _isHorizontalContentSizeConstraintActive = true
    private var _isVerticalContentSizeConstraintActive = true
    /// The menu item hosting this view (`NSMenuItem.view`).
    internal weak var _enclosingMenuItem: NSMenuItem?
    /// `enterFullScreenMode`: where the view came from.
    private var _fullScreenState: (window: NSWindow, superview: NSView?, frame: NSRect, index: Int, oldWindow: NSWindow?)? = nil
    /// What `lockFocus` drew outside a draw pass, shown over the view until it next draws.
    private var _focusOverlay: CGImage? = nil
    /// The rect handed to `getRectsBeingDrawn` (kept alive for the pointer it returns).
    private var _rectsBeingDrawn = UnsafeMutablePointer<NSRect>.allocate(capacity: 1)
    /// The view whose `draw(_:)` is running.
    @MainActor internal static weak var _drawingView: NSView?
    /// `lockFocus` nesting: each entry restores the context it replaced.
    @MainActor private static var _focusStack: [_NSFocusEntry] = []

    /// Geometry, visibility or membership changed: the window re-evaluates its tracking
    /// areas (after giving this view a chance to update them).
    @MainActor public func _setNeedsUpdateTrackingAreas() {
        _needsUpdateTrackingAreas = true
        _window?._trackingAreasDidChange()
    }

    /// Cursor for a point in this view's bounds, consulting (and lazily rebuilding) cursor rects.
    @MainActor internal func _cursor(at point: NSPoint) -> NSCursor? {
        if !_cursorRectsValid {
            _cursorRects.removeAll()
            resetCursorRects()
            _cursorRectsValid = true
        }
        for (rect, cursor) in _cursorRects.reversed() where rect.contains(point) { return cursor }
        return nil
    }

    open override var description: String { MainActor.assumeIsolated { "<\(type(of: self)) frame=\(_frame)>" } }

    // MARK: Auto Layout plumbing

    /// The view whose engine solves this view's constraints: the topmost ancestor.
    internal var _layoutRoot: NSView {
        var v = self
        while let s = v._superview { v = s }
        return v
    }

    /// Marks the engine root dirty; the next layout pass re-solves.
    /// Marks the layout root for another constraint pass. A plain frame change
    /// (`force` false) only does so once an engine exists: re-laying out the whole root
    /// for every frame set would turn any two disagreeing sizes into an endless loop.
    internal func _setNeedsConstraintLayout(force: Bool = true) {
        // Whatever changed here changes the fitting size of this view and its ancestors;
        // siblings' subtrees keep theirs (a stepper's repeat re-lays its window ten times
        // a second, and solving every row's fitting size again each pass was the cost).
        let root = _layoutRoot
        if !root._applyingLayout {       // frames the engine applies do not change what fits
            var v: NSView? = self
            while let cur = v { cur._fittingSizeCache = nil; v = cur._superview }
        }
        guard force || root._engine != nil else { return }
        root._constraintsDirty = true
        root._needsLayout = true
        if let w = root._window, root === w.contentView { w._viewNeedsDisplay(root, rect: root.bounds) }
    }

    /// Whether any view in the subtree has constraints, layout guides or opts out of
    /// autoresizing translation (the engine is only built when it has work).
    internal var _subtreeUsesConstraints: Bool {
        if !_constraints.isEmpty || !_layoutGuides.isEmpty || !_translatesAutoresizingMaskIntoConstraints { return true }
        return _subviews.contains { $0._subtreeUsesConstraints }
    }

    /// Runs the engine for this root if anything changed.
    private func _solveConstraintsIfNeeded() {
        guard _constraintsDirty else { return }
        _constraintsDirty = false
        updateConstraintsForSubtreeIfNeeded()
        guard _subtreeUsesConstraints else { return }
        if _engine == nil { _engine = LayoutEngine(root: self) }
        _applyingLayout = true
        _engine!.solve(root: self)
        _applyingLayout = false
    }

    /// Sets a frame computed by the engine without re-dirtying the engine.
    internal func _applyLayoutFrame(_ f: NSRect) {
        guard f != _frame else { return }
        let root = _layoutRoot
        let wasDirty = root._constraintsDirty
        let old = _frame
        setFrameOrigin(f.origin)
        setFrameSize(f.size)
        root._constraintsDirty = wasDirty
        if old.size != f.size { _needsLayout = true }
    }

    private func anchorX(_ a: NSLayoutConstraint.Attribute) -> NSLayoutXAxisAnchor {
        if let x = _anchors[a] as? NSLayoutXAxisAnchor { return x }
        let x = NSLayoutXAxisAnchor(item: self, attribute: a)
        _anchors[a] = x
        return x
    }
    private func anchorY(_ a: NSLayoutConstraint.Attribute) -> NSLayoutYAxisAnchor {
        if let y = _anchors[a] as? NSLayoutYAxisAnchor { return y }
        let y = NSLayoutYAxisAnchor(item: self, attribute: a)
        _anchors[a] = y
        return y
    }
    private func anchorDimension(_ a: NSLayoutConstraint.Attribute) -> NSLayoutDimension {
        if let d = _anchors[a] as? NSLayoutDimension { return d }
        let d = NSLayoutDimension(item: self, attribute: a)
        _anchors[a] = d
        return d
    }

    /// A guide pinned to the view's edges (layout margins and safe area are the bounds here).
    private func _edgeGuide(_ slot: inout NSLayoutGuide?, name: String) -> NSLayoutGuide {
        if let g = slot { return g }
        let g = NSLayoutGuide()
        g.identifier = NSUserInterfaceItemIdentifier(name)
        addLayoutGuide(g)
        NSLayoutConstraint.activate([
            g.leadingAnchor.constraint(equalTo: leadingAnchor), g.trailingAnchor.constraint(equalTo: trailingAnchor),
            g.topAnchor.constraint(equalTo: topAnchor), g.bottomAnchor.constraint(equalTo: bottomAnchor),
        ])
        slot = g
        return g
    }

    // MARK: Layer backing

    /// Gives the view a backing layer (AppKit makes the whole subtree layer-backed).
    internal func _becomeLayerBacked() {
        _CoreAnimationHost.installIfNeeded()
        _wantsLayer = true
        if _layer == nil {
            let l = makeBackingLayer()
            _layer = l
            _configureBackingLayer(l)
        }
        _attachLayerToSuperview()
        for s in _subviews { s._becomeLayerBacked() }
        if let w = _window, w.contentView === self { w._updateLayerHosting() }
    }

    private func _configureBackingLayer(_ l: CALayer) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        l.delegate = self
        l.anchorPoint = .zero
        l.isGeometryFlipped = isFlipped
        _syncLayerGeometry()
        l.isHidden = _isHidden
        l.opacity = Float(_alphaValue)
        l.masksToBounds = _clipsToBounds
        l.contentsScale = _window?.backingScaleFactor ?? 1
        CATransaction.commit()
    }

    /// Mirrors frame/bounds into the backing layer without animating.
    private func _syncLayerGeometry() {
        guard let l = _layer, !_layerIsHosted else { return }
        let marks = _beginViewMarkedLayerChange()
        defer { NSView._viewMarksLayerChange = marks }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        l.bounds = bounds
        l.position = _frame.origin
        // The layer's anchor is the frame origin, so frame rotation is a turn about it.
        let turn = CGAffineTransform(rotationAngle: _frameRotation * .pi / 180)
        if _frameRotation != 0 || l.affineTransform() != .identity { l.setAffineTransform(_frameRotation == 0 ? .identity : turn) }
        CATransaction.commit()
    }

    /// While true, a backing-layer change comes from the view itself (its frame, alpha or
    /// hidden state), which marks what it covers in its superview already: the layer tree
    /// does not repaint its root host as well (software compositing; a native host still
    /// recommits). Only for an untransformed layer, whose frame is what it covers.
    internal static var _viewMarksLayerChange: Bool {
        get { CALayer._hostMarksChange }
        set { CALayer._hostMarksChange = newValue }
    }
    /// Starts such a change; returns the previous state to restore.
    private func _beginViewMarkedLayerChange() -> Bool {
        let previous = NSView._viewMarksLayerChange
        if _frameRotation == 0, _layer?.transform.isIdentity ?? false { NSView._viewMarksLayerChange = true }
        return previous
    }

    /// A rect in this view's bounds as the window shows it. A layer `transform` set
    /// directly (SwiftUI's offset, scale and rotation effects) moves what an ancestor
    /// draws without moving its frame: under one, the rect goes through the layer tree.
    internal func _dirtyRectInWindow(_ rect: NSRect) -> NSRect {
        var v: NSView? = self
        var transformed = false
        while let cur = v, let l = cur._layer, !cur._layerIsHosted {
            if cur._frameRotation == 0, !l.transform.isIdentity { transformed = true }
            if cur._isLayerRoot { break }
            v = cur._superview
        }
        guard transformed, let root = v, let l = _layer, root._isLayerRoot,
              let inRoot = l._rectInRootBounds(rect) else { return convert(rect, to: nil) }
        return root.convert(inRoot, to: nil)
    }

    /// Puts the backing layer into the superview's layer (or makes it a root this view hosts).
    private func _attachLayerToSuperview() {
        guard let l = _layer else { return }
        if let sup = _superview, let sl = sup._layer, !sup._layerIsHosted {
            if l.superlayer !== sl {
                var i = 0
                for v in sup._subviews {
                    if v === self { break }
                    if let vl = v._layer, vl.superlayer === sl { i += 1 }
                }
                sl.insertSublayer(l, at: UInt32(min(i, sl.sublayers?.count ?? 0)))
            }
            l.host = nil
        } else {
            if l.superlayer != nil { l.removeFromSuperlayer() }
            l.host = self
        }
    }

    /// True when this view's layer is the root of a layer tree (its superview is not layer-backed).
    private var _isLayerRoot: Bool { _layer != nil && (_superview?._layer == nil || _superview?._layerIsHosted == true) }

    /// Foreign layer trees hosted by subviews (`view.layer = tree`): they sit outside this
    /// view's layer, so the scene builder is told about them here.
    internal var _hostedChildLayers: [CALayer] { _subviews.compactMap { $0._layerIsHosted ? $0._layer : nil } }

    /// Takes the one-shot `animator()` flag.
    private func _takeAnimator() -> Bool {
        let a = _animatorPending
        _animatorPending = false
        _animatorRequested = false
        return a
    }
    /// Takes the one-shot `animator()` request whether or not the view has a layer yet.
    internal func _takeAnimatorRequest() -> Bool {
        let a = _animatorRequested
        _animatorPending = false
        _animatorRequested = false
        return a
    }

    /// Runs an explicit animation on the backing layer for a change made through `animator()`.
    private func _animateLayer(_ key: String, from: Any?, to: Any?) {
        guard let l = _layer, !_layerIsHosted else { return }
        let a = CABasicAnimation(keyPath: key)
        a.fromValue = from
        a.toValue = to
        a.duration = NSAnimationContext.current.duration
        a.timingFunction = NSAnimationContext.current.timingFunction
        l.add(a, forKey: key)
    }

    // MARK: Window propagation

    internal func _setWindow(_ window: NSWindow?) {
        guard _window !== window else { return }
        let old = _window
        // Appearance callbacks follow on-screen visibility, as in AppKit.
        let appearing = window?.isVisible == true, disappearing = old?.isVisible == true && window == nil
        if appearing { _viewController?.viewWillAppear() } else if disappearing { _viewController?.viewWillDisappear() }
        viewWillMove(toWindow: window)
        for s in _subviews { s._setWindow(window) }
        old?._trackingAreasDidChange()
        _window = window
        _needsUpdateTrackingAreas = true
        window?._trackingAreasDidChange()
        if let l = _layer, let w = window { l.contentsScale = w.backingScaleFactor }
        // Off-window invalidations only mark the layer quietly (no window to repaint), so a
        // view changed while detached (a reused table cell or collection item) would keep the
        // raster the native compositor cached for it. Version it now that it is back.
        if let l = _layer, !_layerIsHosted, window?._hostsLayersNatively == true, l.needsDisplay() { l.setNeedsDisplay() }
        viewDidMoveToWindow()
        if appearing { _viewController?.viewDidAppear() } else if disappearing { _viewController?.viewDidDisappear() }
    }

    /// The window is about to be shown or hidden: view controllers in the tree hear about it.
    internal func _windowVisibilityWillChange(_ visible: Bool) {
        if visible { _viewController?.viewWillAppear() } else { _viewController?.viewWillDisappear() }
        for s in _subviews { s._windowVisibilityWillChange(visible) }
    }

    internal func _windowVisibilityDidChange(_ visible: Bool) {
        if visible { _viewController?.viewDidAppear() } else { _viewController?.viewDidDisappear() }
        if visible, let l = _layer, _isLayerRoot { CARuntime.resumeAnimations(of: l) }
        for s in _subviews { s._windowVisibilityDidChange(visible) }
    }

    /// Called on the superview when a subview's `isHidden` changes (stack views re-layout).
    internal func _subviewDidChangeHidden(_ subview: NSView) { }

    // MARK: Coordinate math (own bounds <-> superview coordinates)

    /// Whether this view's orientation differs from its superview's (the window's content
    /// space is y-up). Only then does the frame mapping flip.
    internal var _flipsRelativeToSuperview: Bool { isFlipped != (_superview?.isFlipped ?? false) }

    // The bounds-to-superview mapping is AppKit's (checked against macOS): a point p in
    // the bounds is first turned by `boundsRotation` about the coordinate origin, moved by
    // the bounds origin and scaled by frame size / bounds size into "frame space" (the
    // frame's own rectangle, in this view's orientation): F = D·(R(θb)·p − o). Frame space
    // flips if the view's orientation differs from its superview's, is turned by
    // `frameRotation` about the frame origin and lands at the frame origin.

    /// Frame size / bounds size per axis (1 when the bounds track the frame).
    internal var _boundsScale: (x: CGFloat, y: CGFloat) {
        guard let bs = _boundsSize else { return (1, 1) }
        return (bs.width == 0 ? 1 : _frame.width / bs.width, bs.height == 0 ? 1 : _frame.height / bs.height)
    }

    internal static func _rotate(_ p: NSPoint, degrees: CGFloat) -> NSPoint {
        guard degrees != 0 else { return p }
        let r = degrees * .pi / 180, c = cos(r), s = sin(r)
        return NSPoint(x: p.x * c - p.y * s, y: p.x * s + p.y * c)
    }

    /// Bounds coordinates to frame space (see above).
    internal func _toFrameSpace(_ p: NSPoint) -> NSPoint {
        let q = NSView._rotate(p, degrees: _boundsRotation)
        let d = _boundsScale
        return NSPoint(x: (q.x - _boundsOrigin.x) * d.x, y: (q.y - _boundsOrigin.y) * d.y)
    }

    internal func _fromFrameSpace(_ f: NSPoint) -> NSPoint {
        let d = _boundsScale
        return NSView._rotate(NSPoint(x: f.x / d.x + _boundsOrigin.x, y: f.y / d.y + _boundsOrigin.y), degrees: -_boundsRotation)
    }

    internal func _toSuperview(_ p: NSPoint) -> NSPoint {
        var f = _toFrameSpace(p)
        if _flipsRelativeToSuperview { f.y = _frame.height - f.y }
        f = NSView._rotate(f, degrees: _frameRotation)
        return NSPoint(x: f.x + _frame.minX, y: f.y + _frame.minY)
    }

    internal func _fromSuperview(_ p: NSPoint) -> NSPoint {
        var f = NSView._rotate(NSPoint(x: p.x - _frame.minX, y: p.y - _frame.minY), degrees: -_frameRotation)
        if _flipsRelativeToSuperview { f.y = _frame.height - f.y }
        return _fromFrameSpace(f)
    }

    /// Whether a bounds point lies inside the frame rectangle (for a turned view the
    /// bounds are only the bounding box of the frame).
    internal func _frameSpaceContains(_ p: NSPoint) -> Bool {
        if _boundsRotation == 0 { return bounds.contains(p) }
        let f = _toFrameSpace(p)
        return f.x >= 0 && f.y >= 0 && f.x < _frame.width && f.y < _frame.height
    }

    internal func _toWindow(_ p: NSPoint) -> NSPoint {
        var pt = p
        var v: NSView? = self
        while let cur = v { pt = cur._toSuperview(pt); v = cur._superview }
        return pt
    }

    internal func _fromWindow(_ p: NSPoint) -> NSPoint {
        var chain: [NSView] = []
        var v: NSView? = self
        while let cur = v { chain.append(cur); v = cur._superview }
        var pt = p
        for cur in chain.reversed() { pt = cur._fromSuperview(pt) }
        return pt
    }

    /// The bounding box of the converted corners (all four: a turned view's rect is no
    /// longer axis-aligned, and AppKit answers its bounding box).
    private func _convertRect(_ rect: NSRect, _ convert: (NSPoint) -> NSPoint) -> NSRect {
        NSView._boundingBox([convert(NSPoint(x: rect.minX, y: rect.minY)), convert(NSPoint(x: rect.maxX, y: rect.minY)),
                             convert(NSPoint(x: rect.minX, y: rect.maxY)), convert(NSPoint(x: rect.maxX, y: rect.maxY))])
    }

    internal static func _boundingBox(_ pts: [NSPoint]) -> NSRect {
        let xs = pts.map(\.x), ys = pts.map(\.y)
        let minX = xs.min()!, minY = ys.min()!
        return NSRect(x: minX, y: minY, width: xs.max()! - minX, height: ys.max()! - minY)
    }

    /// Sizes convert as vectors and come back positive, as AppKit's do.
    private func _convertSize(_ size: NSSize, _ convert: (NSPoint) -> NSPoint) -> NSSize {
        let o = convert(.zero), p = convert(NSPoint(x: size.width, y: size.height))
        return NSSize(width: abs(p.x - o.x), height: abs(p.y - o.y))
    }

    // MARK: Drawing

    /// The appearance dynamic colours resolve under while this view draws: its effective
    /// appearance on screen, aqua while `NSPrintOperation` draws a page or preview (AppKit
    /// prints light whatever the window shows, so a dark text view prints on white; ADR-0022).
    internal var _drawingAppearance: NSAppearance { effectiveAppearance }

    /// Draws this view and its subviews into `ctx`, which is in the superview's coordinate
    /// system. `dirtyRect` is in superview coordinates too.
    internal func _displayHierarchy(in ctx: CGContext, dirtyRect: NSRect) {
        guard !_isHidden, _alphaValue > 0 else { return }
        guard _frame.intersects(dirtyRect) else { return }
        NSView._paintViewsVisited &+= 1
        // A glass pass samples what lies beneath its surface: the paint stops there (ADR-0052).
        if NSView._glassStop != nil { if CALayer._composeStopped { return }; if _stopsGlassSample { CALayer._composeStopped = true; return } }
        if let l = _layer, _isLayerRoot {
            if let w = _window, w._hostsLayersNatively, w.contentView === self, !NSView._cachingDisplay {
                // The platform composites the tree from the committed scene (an offscreen
                // `cacheDisplay` still composes it here: screenshots on DirectComposition).
                _clearNeedsDisplay()
                return
            }
            // Layer-backed subtree: Core Animation composites it (each view draws through
            // its layer's delegate callback).
            layoutSubtreeIfNeeded()
            ctx.saveGState()
            ctx.clip(to: dirtyRect)
            l._compose(into: ctx, parentFlipped: _superview?.isFlipped ?? false, alpha: 1, time: CARuntime.now(), dirty: dirtyRect)
            ctx.restoreGState()
            _clearNeedsDisplay()
            return
        }
        ctx.saveGState()
        _concatToSuperview(ctx)
        let b = bounds
        let localDirty = _convertRect(dirtyRect, _fromSuperview).intersection(b)
        // Drawing is confined to the dirty region, as in AppKit: siblings outside it keep
        // their pixels.
        ctx.clip(to: wantsDefaultClipping ? localDirty : _convertRect(dirtyRect, _fromSuperview))
        if _alphaValue < 1 { ctx.setAlpha(_alphaValue) }
        let gc = NSGraphicsContext(cgContext: ctx, flipped: isFlipped)
        let previous = NSGraphicsContext.current
        NSGraphicsContext.current = gc
        let previousAppearance = NSAppearance.current
        NSAppearance.current = _drawingAppearance
        viewWillDraw()
        _dirtyRect = localDirty
        let previousDrawing = NSView._drawingView
        NSView._drawingView = self
        NSView._drawObserver?(self)
        NSView._paintViewsDrawn &+= 1
        draw(localDirty)
        NSView._drawingView = previousDrawing
        _dirtyRect = nil
        for sub in _subviews { sub._displayHierarchy(in: ctx, dirtyRect: localDirty) }
        if let overlay = _focusOverlay {
            // Drawn once over the view: the next display paints the view's own content
            // (a glass sample passing by leaves it for the real paint).
            if NSView._glassStop == nil { _focusOverlay = nil }
            ctx.saveGState()
            ctx.concatenate(_localToFocusSurface.inverted())
            ctx.draw(overlay, in: NSRect(origin: .zero, size: _frame.size))
            ctx.restoreGState()
        }
        NSAppearance.current = previousAppearance
        NSGraphicsContext.current = previous
        ctx.restoreGState()
        _needsDisplay = false
    }

    /// Concatenates the bounds-to-superview mapping onto `ctx` (see `_toSuperview`).
    internal func _concatToSuperview(_ ctx: CGContext) {
        ctx.translateBy(x: _frame.minX, y: _frame.minY)
        if _frameRotation != 0 { ctx.rotate(by: _frameRotation * .pi / 180) }
        if _flipsRelativeToSuperview {
            ctx.translateBy(x: 0, y: _frame.height)
            ctx.scaleBy(x: 1, y: -1)
        }
        let d = _boundsScale
        if d.x != 1 || d.y != 1 { ctx.scaleBy(x: d.x, y: d.y) }
        ctx.translateBy(x: -_boundsOrigin.x, y: -_boundsOrigin.y)
        if _boundsRotation != 0 { ctx.rotate(by: _boundsRotation * .pi / 180) }
    }

    private func _clearNeedsDisplay() {
        _needsDisplay = false
        for s in _subviews { s._clearNeedsDisplay() }
    }

    /// `APPKITWIN_TRACE=1` logs every view invalidation (view class and rect), for finding
    /// what keeps a window repainting on a platform without usable backtraces.
    /// A variable so a test can turn tracing on around one update and read `_traceSink`.
    nonisolated(unsafe) public static var _traceInvalidation = ProcessInfo.processInfo.environment["APPKITWIN_TRACE"] != nil
    /// Unbuffered, so a killed process keeps the tail of the trace.
    public static func _trace(_ message: String) {
        if let sink = _traceSink { sink(message) }
        fputs("[trace] \(message)\n", stderr)
    }
    /// Tests collect trace lines here (with `_traceInvalidation` set true around the update);
    /// the test that set it clears it.
    nonisolated(unsafe) public static var _traceSink: ((String) -> Void)?
    /// `APPKITWIN_TRACE_FRAMES=1` logs what each frame costs (the constraint solve, the
    /// layout and draw of each window, the frame tick), for finding what holds the frame
    /// clock up on a platform without a profiler to hand. One line per pass, in ms.
    nonisolated(unsafe) public static let _traceFrames = ProcessInfo.processInfo.environment["APPKITWIN_TRACE_FRAMES"] != nil
    /// Milliseconds on a monotonic clock, for `_traceFrames` lines.
    public static func _traceClock() -> Double { Double(DispatchTime.now().uptimeNanoseconds) / 1_000_000 }

    /// `APPKITWIN_TRACE_VIEWS=1`: every click logs the view tree under the clicked view's
    /// grandparent (class, frame, frame in the window, hidden) and the ancestors up to the
    /// window, each text with its measured width, the width it is laid out at, its line
    /// count and the width of the ink it draws (rendered offscreen). For frames a UI
    /// Automation tree does not show (the PC round of ADR-0058: a label clipped and chips
    /// wrapping at widths the host lays out cleanly), and for telling a measurement that is
    /// short of the ink from a layout that is short of the measurement.
    nonisolated(unsafe) public static let _traceViews = ProcessInfo.processInfo.environment["APPKITWIN_TRACE_VIEWS"] != nil

    /// What a view adds to its `_traceViews` line (texts: measurement against ink).
    @MainActor open var _traceDetails: String { "" }

    /// Logs the click's view tree (`_traceViews`): the hit view's ancestors, then the subtree
    /// under its grandparent (or the content view when nothing was hit).
    @MainActor public static func _traceViewTree(hit: NSView?, in window: NSWindow) {
        func f(_ r: NSRect) -> String { "(\(r.minX), \(r.minY), \(r.width), \(r.height))" }
        var ancestors: [NSView] = []
        var v = hit?.superview
        while let c = v { ancestors.append(c); v = c.superview }
        _trace("views '\(window.title)' click hit \(hit.map { String(describing: type(of: $0)) } ?? "nothing") under: "
               + ancestors.map { "\(type(of: $0)) \(f($0.convert($0.bounds, to: nil)))" }.joined(separator: " < "))
        guard let start = hit?.superview?.superview ?? hit ?? window.contentView else { return }
        func dump(_ view: NSView, depth: Int) {
            guard depth < 12 else { return }
            var line = String(repeating: "  ", count: depth) + "\(type(of: view)) frame \(f(view.frame)) window \(f(view.convert(view.bounds, to: nil)))"
            if view.isHidden { line += " hidden" }
            let details = view._traceDetails
            if !details.isEmpty { line += " " + details }
            _trace("views " + line)
            for s in view.subviews { dump(s, depth: depth + 1) }
        }
        dump(start, depth: 0)
    }

    /// The width of the ink `draw` leaves in a transparent bitmap of `width` × `height`
    /// points (a flipped, y-down graphics context is current while it runs): the right edge
    /// of the rightmost pixel column with any alpha, in points. Nil without an offscreen
    /// surface. Compares what a text measures with what it draws.
    @MainActor public static func _inkWidth(width: CGFloat, height: CGFloat, draw: () -> Void) -> CGFloat? {
        let w = max(1, width.rounded(.up)), h = max(1, height.rounded(.up))
        guard let surface = Platform.backend.image.makeOffscreen(size: CGSize(width: w, height: h), scale: 1) else { return nil }
        let ctx = surface.context
        ctx.saveGState()
        ctx.translateBy(x: 0, y: h)
        ctx.scaleBy(x: 1, y: -1)
        let previous = NSGraphicsContext.current
        NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: true)
        draw()
        NSGraphicsContext.current = previous
        ctx.restoreGState()
        guard let image = surface.makeImage() else { return nil }
        let px = NSBitmapImageRep._rgbaPixels(of: image)
        var right = -1
        for y in 0..<px.height {
            var x = px.width - 1
            while x > right {
                if px.bytes[(y * px.width + x) * 4 + 3] > 8 { right = x; break }
                x -= 1
            }
        }
        return CGFloat(right + 1)
    }

    /// Views the display entered (their frame meets the dirty area) and views whose
    /// `draw(_:)` it ran, since launch: the frame trace and tests read them per tree walk
    /// (ADR-0054).
    nonisolated(unsafe) internal static var _paintViewsVisited = 0
    nonisolated(unsafe) internal static var _paintViewsDrawn = 0
    /// Every invalidation since launch (tests measure what an update costs).
    nonisolated(unsafe) public static var _invalidationCount = 0
    /// Sees every invalidation (tests count them per view type and collect the dirty area).
    nonisolated(unsafe) public static var _invalidationObserver: ((NSView, NSRect) -> Void)?
    /// Sees every `draw(_:)` the display runs, directly or through the backing layer (tests
    /// count which views a frame re-renders).
    nonisolated(unsafe) public static var _drawObserver: ((NSView) -> Void)?
    /// The view draws one solid colour over its whole bounds (a SwiftUI colour background):
    /// a transparent clip view scrolling by copy over it may move its pixels, which are the
    /// same everywhere (`NSWindow._scrollBacking`).
    public var _drawsUniformFill = false
    private func _invalidate(_ rect: NSRect) {
        NSView._invalidationCount &+= 1
        NSView._invalidationObserver?(self, rect)
        if NSView._traceInvalidation { NSView._trace("setNeedsDisplay \(type(of: self)) \(rect)") }
        _needsDisplay = true
        if let l = _layer, !_layerIsHosted {
            // Under native hosting the layer's raster must be versioned and recommitted;
            // in software the window repaint below redraws it anyway.
            if _window?._hostsLayersNatively == true { l.setNeedsDisplay() } else { l._markNeedsDisplayQuietly() }
        }
        if let w = _window {
            w._viewNeedsDisplay(self, rect: rect)
        }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/appearance
    @MainActor public var appearance: NSAppearance? {
        get { _appearance }
        set { _appearance = newValue; _effectiveAppearanceDidChange(); setNeedsDisplay(bounds) }
    }

    /// Inherited from the superview, then the window, then the application.
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/effectiveappearance
    /// While `NSPrintOperation` draws a page or preview every view answers aqua (AppKit
    /// prints light whatever the window shows), so the text system lays its colours out
    /// again for the page and dynamic colours resolve light (ADR-0022).
    @MainActor public var effectiveAppearance: NSAppearance {
        if NSGraphicsContext._printing { return NSAppearance._printing }
        return _appearance ?? _superview?.effectiveAppearance ?? _window?.effectiveAppearance ?? NSApplication.shared.effectiveAppearance
    }

    internal func _effectiveAppearanceDidChange() {
        if NSView._traceInvalidation { NSView._trace("effectiveAppearanceDidChange \(type(of: self))") }
        viewDidChangeEffectiveAppearance()
        for s in _subviews where s._appearance == nil { s._effectiveAppearanceDidChange() }
    }

    /// The animator proxy. The next `frame`/`alphaValue` change on a layer-backed view
    /// animates over `NSAnimationContext.current.duration`; other views change at once.
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsanimatablepropertycontainer/animator()
    @MainActor public func animator() -> Self {
        _animatorPending = _layer != nil
        _animatorRequested = true
        return self
    }

    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/identifier
    @MainActor open var identifier: NSUserInterfaceItemIdentifier? {
        get { _identifier }
        set { _identifier = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/init(coder:)
    public required init?(coder: NSCoder) {
        _frame = .zero
        super.init(coder: coder)
    }
    /// AppKit inherits `init()` from NSObject; it is a zero frame.
    @MainActor public convenience override init() { self.init(frame: .zero) }

    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/init(frame:)
    @MainActor public init(frame frameRect: NSRect) {
        _frame = frameRect
        super.init()
        NSView._liveCount += 1
        NSView._createdCount &+= 1
    }
    /// Live views (a trace counter: `APPKITWIN_TRACE_FRAMES` prints it once a second).
    nonisolated(unsafe) public static var _liveCount = 0
    /// Views made since launch (cost tests diff it around an operation: `_liveCount` nets
    /// creations against deinits and hides churn).
    nonisolated(unsafe) public static var _createdCount = 0
    /// What another module adds to the once-a-second live objects line (SwiftUI's node
    /// count), as "N view nodes, ".
    nonisolated(unsafe) public static var _liveTraceExtra: (() -> String)?
    deinit { NSView._liveCount -= 1 }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/acceptsfirstmouse(for:)
    @MainActor open func acceptsFirstMouse(for event: NSEvent?) -> Bool { false }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/acceptstouchevents
    /// Deprecated: true when indirect (trackpad) touches are allowed.
    @MainActor open var acceptsTouchEvents: Bool {
        get { _allowedTouchTypes.contains(.indirect) }
        set { if newValue { _allowedTouchTypes.insert(.indirect) } else { _allowedTouchTypes.remove(.indirect) } }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/addconstraint(_:)
    @MainActor open func addConstraint(_ constraint: NSLayoutConstraint) {
        if let h = constraint._holder, h !== self { h.removeConstraint(constraint) }
        guard !_constraints.contains(where: { $0 === constraint }) else { return }
        _constraints.append(constraint)
        constraint._setActiveFlag(true, holder: self)
        _setNeedsConstraintLayout()
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/addconstraints(_:)
    @MainActor open func addConstraints(_ constraints: [NSLayoutConstraint]) { for c in constraints { addConstraint(c) } }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/addcursorrect(_:cursor:)
    @MainActor open func addCursorRect(_ rect: NSRect, cursor object: NSCursor) { _cursorRects.append((rect, object)) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/addgesturerecognizer(_:)
    @available(macOS 10.10, *)
    @MainActor open func addGestureRecognizer(_ gestureRecognizer: NSGestureRecognizer) {
        if let old = gestureRecognizer.view, old !== self { old.removeGestureRecognizer(gestureRecognizer) }
        guard !_gestureRecognizers.contains(where: { $0 === gestureRecognizer }) else { return }
        _gestureRecognizers.append(gestureRecognizer)
        gestureRecognizer._setView(self)
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/addlayoutguide(_:)
    @available(macOS 10.11, *)
    @MainActor open func addLayoutGuide(_ guide: NSLayoutGuide) {
        guide.owningView?.removeLayoutGuide(guide)
        _layoutGuides.append(guide)
        guide.owningView = self
        _setNeedsConstraintLayout()
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/addsubview(_:)
    @MainActor open func addSubview(_ view: NSView) {
        addSubview(view, positioned: .above, relativeTo: nil)
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/addsubview(_:positioned:relativeto:)
    @MainActor open func addSubview(_ view: NSView, positioned place: NSWindow.OrderingMode, relativeTo otherView: NSView?) {
        precondition(view !== self, "NSView: cannot add a view as a subview of itself")
        if NSView._traceInvalidation { NSView._trace("addSubview \(type(of: view)) to \(type(of: self))\(view._superview === self ? " (re-add)" : "")") }
        if view._superview === self {
            _subviews.removeAll { $0 === view }
            // Re-adding moves the view in the stacking order: its layer must move with it
            // (the attach below only inserts a layer that is not in the superlayer yet).
            if let l = view._layer, let sl = _layer, l.superlayer === sl { l.removeFromSuperlayer() }
        } else {
            view.removeFromSuperviewWithoutNeedingDisplay()
        }
        view.viewWillMove(toSuperview: self)
        var index = _subviews.count
        if let other = otherView, let i = _subviews.firstIndex(where: { $0 === other }) {
            index = place == .below ? i : i + 1
        } else if place == .below {
            index = 0
        }
        _subviews.insert(view, at: index)
        view._superview = self
        if let vc = view._viewController { view.nextResponder = vc; vc.nextResponder = self } else { view.nextResponder = self }
        view._setWindow(_window)
        if _layer != nil && !_layerIsHosted { view._becomeLayerBacked() } else if view._layer != nil { view._attachLayerToSuperview() }
        // A new constraint participant needs a root pass; a plain view (re)added does not,
        // or every backing-view reorder would schedule another full layout.
        _setNeedsConstraintLayout(force: view._subtreeUsesConstraints)
        if view._appearance == nil { view._effectiveAppearanceDidChange() }
        view.viewDidMoveToSuperview()
        didAddSubview(view)
        setNeedsDisplay(view._frame)
        if _window != nil { view._accessibilityStructureChanged(.added) }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/addtooltip(_:owner:userdata:)
    /// The owner answers through `NSViewToolTipOwner`, or its description is the text.
    @MainActor open func addToolTip(_ rect: NSRect, owner: Any, userData data: UnsafeMutableRawPointer?) -> NSView.ToolTipTag {
        let tag = NSView._nextTag; NSView._nextTag += 1
        _toolTipRects.append((tag, rect, owner as AnyObject, data))
        return tag
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/addtrackingarea(_:)
    @MainActor open func addTrackingArea(_ trackingArea: NSTrackingArea) {
        precondition(trackingArea._view == nil || trackingArea._view === self, "NSTrackingArea: the area is already in another view")
        guard !_trackingAreas.contains(where: { $0 === trackingArea }) else { return }
        trackingArea._view = self
        trackingArea._isInside = trackingArea.options.contains(.assumeInside)
        _trackingAreas.append(trackingArea)
        _window?._trackingAreasDidChange()
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/addtrackingrect(_:owner:userdata:assumeinside:)
    /// A tracking area sending `mouseEntered`/`mouseExited` to `owner` while the app is
    /// active; the events carry the tag as `trackingNumber` and `data` as `userData`.
    @MainActor open func addTrackingRect(_ rect: NSRect, owner: Any, userData data: UnsafeMutableRawPointer?, assumeInside flag: Bool) -> NSView.TrackingRectTag {
        let tag = NSView._nextTag; NSView._nextTag += 1
        var options: NSTrackingArea.Options = [.mouseEnteredAndExited, .activeInActiveApp]
        if flag { options.insert(.assumeInside) }
        let area = NSTrackingArea(rect: rect, options: options, owner: owner, userInfo: nil)
        area._legacyTag = tag
        area._legacyUserData = data
        _trackingRectAreas[tag] = area
        addTrackingArea(area)
        return tag
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/additionalsafeareainsets
    @available(macOS 11.0, *)
    @MainActor open var additionalSafeAreaInsets: NSEdgeInsets {
        get { _additionalSafeAreaInsets }
        set { _additionalSafeAreaInsets = newValue; _setNeedsConstraintLayout(); needsLayout = true }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/adjustpageheightnew(_:top:bottom:limit:)
    /// Moves a page break so that no subview is cut in two: a subview straddling the
    /// proposed bottom pushes the break up to its top edge, as far as `limit` allows;
    /// subviews get the same question in their own coordinates.
    @MainActor open func adjustPageHeightNew(_ newBottom: UnsafeMutablePointer<CGFloat>, top oldTop: CGFloat, bottom oldBottom: CGFloat, limit bottomLimit: CGFloat) {
        // "Down" is towards the bottom of the page: +y in a flipped view, -y otherwise.
        let down: CGFloat = isFlipped ? 1 : -1
        var best = oldBottom
        for sub in _subviews where !sub.isHidden {
            let f = sub.frame
            let near = isFlipped ? f.minY : f.maxY      // the edge nearer the top of the page
            let far = isFlipped ? f.maxY : f.minY
            let straddles = (near - oldBottom) * down < 0 && (far - oldBottom) * down > 0
            guard straddles else { continue }
            var candidate = near
            if (candidate - bottomLimit) * down < 0 { candidate = bottomLimit }   // too tall: cut it at the limit
            // Let the subview refine the break inside itself.
            var inner = sub._fromSuperview(NSPoint(x: 0, y: oldBottom)).y
            let innerTop = sub._fromSuperview(NSPoint(x: 0, y: oldTop)).y
            let innerLimit = sub._fromSuperview(NSPoint(x: 0, y: bottomLimit)).y
            sub.adjustPageHeightNew(&inner, top: innerTop, bottom: inner, limit: innerLimit)
            let refined = sub._toSuperview(NSPoint(x: 0, y: inner)).y
            if abs(refined - oldBottom) > 0.5, (refined - oldBottom) * down < 0, (refined - bottomLimit) * down >= 0 { candidate = refined }
            if (candidate - best) * down < 0 { best = candidate }
        }
        newBottom.pointee = best
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/adjustpagewidthnew(_:left:right:limit:)
    @MainActor open func adjustPageWidthNew(_ newRight: UnsafeMutablePointer<CGFloat>, left oldLeft: CGFloat, right oldRight: CGFloat, limit rightLimit: CGFloat) {
        var best = oldRight
        for sub in _subviews where !sub.isHidden {
            let f = sub.frame
            guard f.minX < oldRight, f.maxX > oldRight else { continue }
            let candidate = max(f.minX, rightLimit)
            if candidate < best { best = candidate }
        }
        newRight.pointee = best
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/adjustscroll(_:)
    /// The proposed rect unchanged: subclasses snap it (to rows, say).
    @MainActor open func adjustScroll(_ newVisible: NSRect) -> NSRect { newVisible }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/alignmentrect(forframe:)
    @MainActor open func alignmentRect(forFrame frame: NSRect) -> NSRect { frame }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/alignmentrectinsets
    @MainActor open var alignmentRectInsets: NSEdgeInsets { NSEdgeInsets(top: 0, left: 0, bottom: 0, right: 0) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/allocategstate()
    /// Deprecated; AppKit no longer keeps per-view graphics states and does nothing.
    @MainActor open func allocateGState() { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/allowedtouchtypes
    @available(macOS 10.12, *)
    @MainActor open var allowedTouchTypes: NSTouch.TouchTypeMask {
        get { _allowedTouchTypes }
        set { _allowedTouchTypes = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/allowsvibrancy
    @available(macOS 10.10, *)
    @MainActor open var allowsVibrancy: Bool { false }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/alphavalue
    @MainActor open var alphaValue: CGFloat {
        get { _alphaValue }
        set {
            let animate = _takeAnimator()
            let old = _alphaValue
            guard newValue != old || animate else { return }
            _alphaValue = newValue
            if let l = _layer, !_layerIsHosted {
                let marks = _beginViewMarkedLayerChange()
                CATransaction.begin(); CATransaction.setDisableActions(true)
                l.opacity = Float(newValue)
                CATransaction.commit()
                NSView._viewMarksLayerChange = marks
                if animate { _animateLayer("opacity", from: CGFloat(old), to: newValue) }
            }
            setNeedsDisplay(bounds)
        }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/ancestorshared(with:)
    @MainActor open func ancestorShared(with view: NSView) -> NSView? {
        var v: NSView? = self
        while let cur = v { if view.isDescendant(of: cur) { return cur }; v = cur._superview }
        return nil
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/autoresizessubviews
    @MainActor open var autoresizesSubviews: Bool {
        get { _autoresizesSubviews }
        set { _autoresizesSubviews = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/autoresizingmask
    @MainActor open var autoresizingMask: NSView.AutoresizingMask {
        get { _autoresizingMask }
        set { _autoresizingMask = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/autoscroll(with:)
    /// Passed up to the superview; `NSClipView` scrolls.
    @MainActor open func autoscroll(with event: NSEvent) -> Bool { _superview?.autoscroll(with: event) ?? false }
    // SKIPPED (unknown module (CoreImage CIFilter)): @MainActor var backgroundFilters: [CIFilter] { get set }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/backingalignedrect(_:options:)
    @MainActor open func backingAlignedRect(_ rect: NSRect, options: AlignmentOptions = []) -> NSRect { centerScanRect(rect) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/baselineoffsetfrombottom
    @MainActor open var baselineOffsetFromBottom: CGFloat { 0 }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/begindocument()
    /// Called by `NSPrintOperation` before the first page; the default does nothing.
    @MainActor open func beginDocument() { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/begindraggingsession(with:event:source:)
    /// Starts a drag. Unlike AppKit this returns at once: the session tracks through the
    /// application's event stream and reports to `source` as it goes.
    @MainActor open func beginDraggingSession(with items: [NSDraggingItem], event: NSEvent, source: any NSDraggingSource) -> NSDraggingSession {
        _NSDragTracker.begin(items: items, event: event, source: source, view: self)
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/beginpage(in:atplacement:)
    /// Sets the current (printing) context up so that `rect` of this view lands with its
    /// bottom-left corner at `location` on the paper, scaled by the print operation's
    /// scale; `endPage` restores it. The context is left in the superview's coordinate
    /// system, which is what the hierarchy drawing expects.
    @MainActor open func beginPage(in rect: NSRect, atPlacement location: NSPoint) {
        guard let cg = NSGraphicsContext.current?.cgContext else { return }
        let scale = NSPrintOperation.current?._pageScale ?? NSPrintInfo.shared.scalingFactor
        cg.saveGState()
        cg.translateBy(x: location.x, y: location.y)
        cg.scaleBy(x: scale, y: scale)
        let sr = _rectInSuperviewSpace(rect)
        if _superview?.isFlipped ?? false {
            cg.translateBy(x: 0, y: sr.height)
            cg.scaleBy(x: 1, y: -1)
        }
        cg.translateBy(x: -sr.minX, y: -sr.minY)
        cg.clip(to: sr)
    }
    /// `rect` (bounds coordinates) in the superview's coordinate system (the window's
    /// content space for a view without one).
    internal func _rectInSuperviewSpace(_ rect: NSRect) -> NSRect { _convertRect(rect, _toSuperview) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/bitmapimagerepforcachingdisplay(in:)
    @MainActor open func bitmapImageRepForCachingDisplay(in rect: NSRect) -> NSBitmapImageRep? {
        let scale = window?.backingScaleFactor ?? 1
        guard let surface = Platform.backend.image.makeOffscreen(size: rect.size, scale: scale), let blank = surface.makeImage() else { return nil }
        let rep = NSBitmapImageRep(cgImage: blank)
        rep.size = rect.size
        return rep
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/bottomanchor
    @available(macOS 10.11, *)
    @MainActor open var bottomAnchor: NSLayoutYAxisAnchor { anchorY(.bottom) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/bounds
    @MainActor open var bounds: NSRect {
        get {
            let r = NSRect(origin: _boundsOrigin, size: _boundsSize ?? _frame.size)
            guard _boundsRotation != 0 else { return r }
            // Turned: the bounding box of the frame rectangle in bounds coordinates (AppKit).
            let w = _frame.width, h = _frame.height
            return NSView._boundingBox([_fromFrameSpace(.zero), _fromFrameSpace(NSPoint(x: w, y: 0)), _fromFrameSpace(NSPoint(x: 0, y: h)), _fromFrameSpace(NSPoint(x: w, y: h))])
        }
        set {
            setBoundsOrigin(newValue.origin)
            setBoundsSize(newValue.size)
        }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/boundsdidchangenotification
    static public var boundsDidChangeNotification: NSNotification.Name { NSNotification.Name(rawValue: "NSViewBoundsDidChangeNotification") }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/boundsrotation
    @MainActor open var boundsRotation: CGFloat {
        get { _boundsRotation }
        set {
            guard newValue != _boundsRotation else { return }
            _boundsRotation = newValue
            _geometryTransformDidChange()
        }
    }
    /// A rotation or scale changed how bounds map to the window.
    private func _geometryTransformDidChange() {
        _setNeedsUpdateTrackingAreas()
        _superview?.setNeedsDisplay(_superview?.bounds ?? .zero)
        setNeedsDisplay(bounds)
        if _postsBoundsChangedNotifications {
            NotificationCenter.default.post(name: NSView.boundsDidChangeNotification, object: self)
        }
    }
    /// True while `cacheDisplay(in:to:)` renders: a natively hosted layer tree is then
    /// composed in software into the bitmap instead of being left to the platform.
    @MainActor static var _cachingDisplay = false
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/cachedisplay(in:to:)
    /// Renders the view and its subviews (what the window would draw) into `bitmapImageRep`.
    @MainActor open func cacheDisplay(in rect: NSRect, to bitmapImageRep: NSBitmapImageRep) {
        let scale = CGFloat(bitmapImageRep.pixelsWide) / max(1, rect.width)
        guard let surface = Platform.backend.image.makeOffscreen(size: rect.size, scale: scale) else { return }
        let ctx = surface.context
        layoutSubtreeIfNeeded()
        ctx.saveGState()
        // `_displayHierarchy` expects the superview's space: move `rect` (taken into that
        // space) to the bitmap's origin, turning a flipped superview's y-down space the
        // bitmap's way up (else every snapshot of an item in a collection view or a clip
        // view came out upside down).
        let sr = _rectInSuperviewSpace(rect)
        if _superview?.isFlipped == true {
            ctx.translateBy(x: 0, y: rect.height)
            ctx.scaleBy(x: 1, y: -1)
        }
        ctx.translateBy(x: -sr.minX, y: -sr.minY)
        let previous = NSGraphicsContext.current
        let wasCaching = NSView._cachingDisplay
        NSView._cachingDisplay = true
        // Layer contents redrawn during the capture resolve dynamic colours under the
        // view's appearance (a dark window stays dark in the bitmap).
        let previousAppearance = NSAppearance.current
        NSAppearance.current = _drawingAppearance
        _displayHierarchy(in: ctx, dirtyRect: sr)
        NSAppearance.current = previousAppearance
        NSView._cachingDisplay = wasCaching
        NSGraphicsContext.current = previous
        ctx.restoreGState()
        if let image = surface.makeImage() { bitmapImageRep._setImage(image) }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/canbecomekeyview
    @MainActor open var canBecomeKeyView: Bool { acceptsFirstResponder && !isHiddenOrHasHiddenAncestor }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/candraw
    @MainActor open var canDraw: Bool { _window != nil && !isHiddenOrHasHiddenAncestor }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/candrawconcurrently
    /// Recorded; the port draws every view on the main thread.
    @MainActor open var canDrawConcurrently: Bool {
        get { _canDrawConcurrently }
        set { _canDrawConcurrently = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/candrawsubviewsintolayer
    @MainActor open var canDrawSubviewsIntoLayer: Bool {
        get { _canDrawSubviewsIntoLayer }
        set { _canDrawSubviewsIntoLayer = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/candidatelisttouchbaritem
    @available(macOS 10.12, *)
    /// Nil: a plain view offers no candidate list (text views override).
    @MainActor open var candidateListTouchBarItem: NSCandidateListTouchBarItem<AnyObject>? { nil }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/centerscanrect(_:)
    @MainActor open func centerScanRect(_ rect: NSRect) -> NSRect {
        let s = _window?.backingScaleFactor ?? 1
        return NSRect(x: (rect.minX * s).rounded() / s, y: (rect.minY * s).rounded() / s,
                      width: (rect.width * s).rounded() / s, height: (rect.height * s).rounded() / s)
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/centerxanchor
    @available(macOS 10.11, *)
    @MainActor open var centerXAnchor: NSLayoutXAxisAnchor { anchorX(.centerX) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/centeryanchor
    @available(macOS 10.11, *)
    @MainActor open var centerYAnchor: NSLayoutYAxisAnchor { anchorY(.centerY) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/clipstobounds
    @MainActor open var clipsToBounds: Bool {
        get { _clipsToBounds }
        set {
            _clipsToBounds = newValue
            if let l = _layer, !_layerIsHosted { l.masksToBounds = newValue }
        }
    }
    // SKIPPED (unknown module (CoreImage CIFilter)): @MainActor var compositingFilter: CIFilter? { get set }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/constraints
    @MainActor open var constraints: [NSLayoutConstraint] { _constraints.filter { !$0._isInternal } }
    /// Every active constraint held here, including engine-internal ones.
    internal var _allConstraints: [NSLayoutConstraint] { _constraints }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/constraintsaffectinglayout(for:)
    @MainActor open func constraintsAffectingLayout(for orientation: NSLayoutConstraint.Orientation) -> [NSLayoutConstraint] {
        let horizontal: Set<NSLayoutConstraint.Attribute> = [.left, .right, .leading, .trailing, .width, .centerX]
        let attrs = orientation == .horizontal ? horizontal : Set([.top, .bottom, .height, .centerY, .firstBaseline, .lastBaseline])
        var out: [NSLayoutConstraint] = []
        var v: NSView? = self
        while let cur = v {
            out += cur._constraints.filter { ($0.firstItem === self && attrs.contains($0.firstAttribute)) || ($0.secondItem === self && attrs.contains($0.secondAttribute)) }
            v = cur._superview
        }
        return out
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/contentcompressionresistancepriority(for:)
    @MainActor open func contentCompressionResistancePriority(for orientation: NSLayoutConstraint.Orientation) -> NSLayoutConstraint.Priority { _compressionPriority[orientation] ?? .defaultHigh }
    // SKIPPED (unknown module (CoreImage CIFilter)): @MainActor var contentFilters: [CIFilter] { get set }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/contenthuggingpriority(for:)
    @MainActor open func contentHuggingPriority(for orientation: NSLayoutConstraint.Orientation) -> NSLayoutConstraint.Priority { _huggingPriority[orientation] ?? .defaultLow }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/convert(_:from:)
    @MainActor open func convert(_ point: NSPoint, from view: NSView?) -> NSPoint { _fromWindow(view?._toWindow(point) ?? point) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/convert(_:from:)
    @MainActor open func convert(_ size: NSSize, from view: NSView?) -> NSSize { _convertSize(size) { convert($0, from: view) } }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/convert(_:from:)
    @MainActor open func convert(_ rect: NSRect, from view: NSView?) -> NSRect { _convertRect(rect) { convert($0, from: view) } }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/convert(_:to:)
    @MainActor open func convert(_ point: NSPoint, to view: NSView?) -> NSPoint { let w = _toWindow(point); return view?._fromWindow(w) ?? w }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/convert(_:to:)
    @MainActor open func convert(_ size: NSSize, to view: NSView?) -> NSSize { _convertSize(size) { convert($0, to: view) } }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/convert(_:to:)
    @MainActor open func convert(_ rect: NSRect, to view: NSView?) -> NSRect { _convertRect(rect) { convert($0, to: view) } }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/convertfrombacking(_:)
    @MainActor open func convertFromBacking(_ point: NSPoint) -> NSPoint { let s = _window?.backingScaleFactor ?? 1; return NSPoint(x: point.x / s, y: point.y / s) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/convertfrombacking(_:)
    @MainActor open func convertFromBacking(_ size: NSSize) -> NSSize { let s = _window?.backingScaleFactor ?? 1; return NSSize(width: size.width / s, height: size.height / s) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/convertfrombacking(_:)
    @MainActor open func convertFromBacking(_ rect: NSRect) -> NSRect { NSRect(origin: convertFromBacking(rect.origin), size: convertFromBacking(rect.size)) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/convertfromlayer(_:)
    /// The backing layer's bounds are the view's bounds, so layer space is the view's
    /// own (AppKit answers the identity, flipped or scaled views included).
    @MainActor open func convertFromLayer(_ point: NSPoint) -> NSPoint { point }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/convertfromlayer(_:)
    @MainActor open func convertFromLayer(_ size: NSSize) -> NSSize { size }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/convertfromlayer(_:)
    @MainActor open func convertFromLayer(_ rect: NSRect) -> NSRect { rect }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/converttobacking(_:)
    @MainActor open func convertToBacking(_ point: NSPoint) -> NSPoint { let s = _window?.backingScaleFactor ?? 1; return NSPoint(x: point.x * s, y: point.y * s) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/converttobacking(_:)
    @MainActor open func convertToBacking(_ size: NSSize) -> NSSize { let s = _window?.backingScaleFactor ?? 1; return NSSize(width: size.width * s, height: size.height * s) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/converttobacking(_:)
    @MainActor open func convertToBacking(_ rect: NSRect) -> NSRect { NSRect(origin: convertToBacking(rect.origin), size: convertToBacking(rect.size)) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/converttolayer(_:)
    @MainActor open func convertToLayer(_ point: NSPoint) -> NSPoint { point }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/converttolayer(_:)
    @MainActor open func convertToLayer(_ size: NSSize) -> NSSize { size }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/converttolayer(_:)
    @MainActor open func convertToLayer(_ rect: NSRect) -> NSRect { rect }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/datawitheps(inside:)
    /// Out of scope (ADR-0036): the port has no PostScript writer; PDF is `dataWithPDF`.
    @MainActor open func dataWithEPS(inside rect: NSRect) -> Data { unimplemented("NSView.dataWithEPS(inside:) — no PostScript writer; use dataWithPDF(inside:)") }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/datawithpdf(inside:)
    /// A one-page PDF of `rect`, through `NSPrintOperation.pdfOperation`.
    @MainActor open func dataWithPDF(inside rect: NSRect) -> Data {
        let data = NSMutableData()
        _ = NSPrintOperation.pdfOperation(with: self, inside: rect, to: data).run()
        return data as Data
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/defaultfocusringtype
    @MainActor class public var defaultFocusRingType: NSFocusRingType { NSFocusRingType(rawValue: 2)! }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/defaultmenu
    /// Nil: a plain view class has no default contextual menu.
    @MainActor class public var defaultMenu: NSMenu? { nil }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/didaddsubview(_:)
    @MainActor open func didAddSubview(_ subview: NSView) { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/didclosemenu(_:with:)
    @available(macOS 10.11, *)
    /// Called after the view's contextual menu closes; the default does nothing.
    @MainActor open func didCloseMenu(_ menu: NSMenu, with event: NSEvent?) { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/didupdatetrackingareasnotification
    static public var didUpdateTrackingAreasNotification: NSNotification.Name { NSNotification.Name(rawValue: "NSViewDidUpdateTrackingAreasNotification") }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/discardcursorrects()
    @MainActor open func discardCursorRects() { _cursorRects.removeAll(); _cursorRectsValid = false }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/display()
    @MainActor open func display() { display(bounds) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/display(_:)
    @MainActor open func display(_ rect: NSRect) {
        setNeedsDisplay(rect)
        _window?.displayIfNeeded()
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/displayifneeded()
    @MainActor open func displayIfNeeded() { if _needsDisplay { _window?.displayIfNeeded() } }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/displayifneeded(_:)
    @MainActor open func displayIfNeeded(_ rect: NSRect) { if _needsDisplay { _window?.displayIfNeeded() } }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/displayifneededignoringopacity()
    @MainActor open func displayIfNeededIgnoringOpacity() { displayIfNeeded() }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/displayifneededignoringopacity(_:)
    @MainActor open func displayIfNeededIgnoringOpacity(_ rect: NSRect) { displayIfNeeded(rect) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/displayignoringopacity(_:)
    @MainActor open func displayIgnoringOpacity(_ rect: NSRect) { display(rect) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/displayignoringopacity(_:in:)
    @MainActor open func displayIgnoringOpacity(_ rect: NSRect, in context: NSGraphicsContext) {
        let r = convert(rect, to: _superview)
        _displayHierarchy(in: context.cgContext, dirtyRect: _superview == nil ? rect : r)
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/displaylink(target:selector:)
    @available(macOS 14.0, *)
    @MainActor open func displayLink(target: Any, selector: Selector) -> CADisplayLink {
        _CoreAnimationHost.installIfNeeded()
        let t = target as AnyObject
        return CADisplayLink { link in _ = ActionRegistry.perform(selector, on: t, with: link) }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/dragfile(_:from:slideback:event:)
    /// Deprecated: drags the file's URL (with its icon-sized image of `rect`).
    @MainActor open func dragFile(_ filename: String, from rect: NSRect, slideBack flag: Bool, event: NSEvent) -> Bool {
        guard FileManager.default.fileExists(atPath: filename) else { return false }
        let writer = NSPasteboardItem()
        _ = writer.setString(URL(fileURLWithPath: filename).absoluteString, forType: .fileURL)
        let item = NSDraggingItem(pasteboardWriter: writer)
        item.draggingFrame = rect
        _ = beginDraggingSession(with: [item], event: event, source: _NSFileDragSource.shared)
        return true
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/dragpromisedfiles(oftypes:from:source:slideback:event:)
    /// Out of scope (ADR-0036): deprecated promise drags; use `NSFilePromiseProvider`.
    @MainActor open func dragPromisedFiles(ofTypes typeArray: [String], from rect: NSRect, source sourceObject: Any, slideBack flag: Bool, event: NSEvent) -> Bool { unimplemented("NSView.dragPromisedFiles — deprecated; use NSFilePromiseProvider") }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/draw(_:)
    @MainActor open func draw(_ dirtyRect: NSRect) { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/drawfocusringmask()
    /// Draws nothing: a view with a custom focus ring shape fills it here.
    @MainActor open func drawFocusRingMask() { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/drawpageborder(with:)
    /// Draws `pageHeader` at the top margin and `pageFooter` at the bottom margin of a
    /// page of `borderSize` (the current context is in paper coordinates).
    @MainActor open func drawPageBorder(with borderSize: NSSize) {
        let info = NSPrintOperation.current?.printInfo ?? NSPrintInfo.shared
        let header = pageHeader, footer = pageFooter
        let headerSize = header.size(), footerSize = footer.size()
        if header.length > 0 {
            header.draw(at: NSPoint(x: info.leftMargin, y: borderSize.height - info.topMargin + 6))
        }
        if footer.length > 0 {
            footer.draw(at: NSPoint(x: (borderSize.width - footerSize.width) / 2, y: max(0, info.bottomMargin - footerSize.height - 6)))
        }
        _ = headerSize
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/drawsheetborder(with:)
    /// Deprecated; AppKit draws sheets itself and this does nothing.
    @MainActor open func drawSheetBorder(with borderSize: NSSize) { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/edgeinsets(for:)
    @available(macOS 26.0, *)
    /// The safe area answers `safeAreaInsets`; the port's layout margins are zero (the margins
    /// guide covers the bounds). Corner adaptation has no effect (ADR-0037).
    @MainActor open func edgeInsets(for region: NSView.LayoutRegion) -> NSEdgeInsets {
        switch region._kind {
        case .safeArea: return safeAreaInsets
        case .margins: return NSEdgeInsets()
        }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/enclosingmenuitem
    @MainActor open var enclosingMenuItem: NSMenuItem? {
        var v: NSView? = self
        while let cur = v { if let item = cur._enclosingMenuItem { return item }; v = cur._superview }
        return nil
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/enclosingscrollview
    @MainActor open var enclosingScrollView: NSScrollView? {
        var v = _superview
        while let cur = v { if let sv = cur as? NSScrollView { return sv }; v = cur._superview }
        return nil
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/enddocument()
    /// Called by `NSPrintOperation` after the last page; the default does nothing.
    @MainActor open func endDocument() { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/endpage()
    /// Undoes `beginPage(in:atPlacement:)`.
    @MainActor open func endPage() { NSGraphicsContext.current?.cgContext.restoreGState() }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/enterfullscreenmode(_:withoptions:)
    /// Moves the view into a borderless window covering `screen` (its level from
    /// `fullScreenModeWindowLevel`, else above the menu bar); `exitFullScreenMode` puts it back.
    @MainActor open func enterFullScreenMode(_ screen: NSScreen, withOptions options: [NSView.FullScreenModeOptionKey : Any]? = nil) -> Bool {
        guard _fullScreenState == nil else { return false }
        let window = NSWindow(contentRect: screen.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        if let level = options?[.fullScreenModeWindowLevel] as? Int { window.level = NSWindow.Level(rawValue: level) }
        else if let level = (options?[.fullScreenModeWindowLevel] as? NSNumber)?.intValue { window.level = NSWindow.Level(rawValue: level) }
        else { window.level = NSWindow.Level(rawValue: NSWindow.Level.mainMenu.rawValue + 1) }
        let sup = _superview
        let index = sup?._subviews.firstIndex { $0 === self } ?? 0
        _fullScreenState = (window, sup, _frame, index, _window)
        removeFromSuperview()
        window.contentView = self
        window.makeKeyAndOrderFront(nil)
        _ = window.makeFirstResponder(self)
        return true
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/exerciseambiguityinlayout()
    @MainActor open func exerciseAmbiguityInLayout() { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/exitfullscreenmode(options:)
    @MainActor open func exitFullScreenMode(options: [NSView.FullScreenModeOptionKey : Any]? = nil) {
        guard let state = _fullScreenState else { return }
        _fullScreenState = nil
        let placeholder = NSView(frame: .zero)
        state.window.contentView = placeholder
        state.window.orderOut(nil)
        state.window.close()
        if let sup = state.superview {
            let others = sup._subviews
            if state.index < others.count { sup.addSubview(self, positioned: .below, relativeTo: others[state.index]) } else { sup.addSubview(self) }
        }
        frame = state.frame
        state.oldWindow?.makeKeyAndOrderFront(nil)
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/firstbaselineanchor
    @available(macOS 10.11, *)
    @MainActor open var firstBaselineAnchor: NSLayoutYAxisAnchor { anchorY(.firstBaseline) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/firstbaselineoffsetfromtop
    @available(macOS 10.11, *)
    @MainActor open var firstBaselineOffsetFromTop: CGFloat { 0 }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/fittingsize
    @MainActor open var fittingSize: NSSize {
        if let cached = _fittingSizeCache { return cached }
        let result: NSSize
        if _subtreeUsesConstraints {
            updateConstraintsForSubtreeIfNeeded()
            let engine = LayoutEngine(root: self)
            let s = engine.solve(root: self, fittingRoot: true, apply: false)
            result = NSSize(width: s.width.rounded(), height: s.height.rounded())
        } else {
            let s = intrinsicContentSize
            result = NSSize(width: max(0, s.width), height: max(0, s.height))
        }
        _fittingSizeCache = result
        return result
    }
    /// The last `fittingSize`, until something in this subtree changes (`_setNeedsConstraintLayout`).
    internal var _fittingSizeCache: NSSize?
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/focusringmaskbounds
    /// Empty: the default focus ring has no custom mask.
    @MainActor open var focusRingMaskBounds: NSRect { .zero }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/focusringtype
    @MainActor open var focusRingType: NSFocusRingType {
        get { _focusRingType }
        set { _focusRingType = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/focusview
    /// The view `lockFocus` focused last, else the view drawing now.
    @MainActor class public var focusView: NSView? { _focusStack.last?.view ?? _drawingView }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/frame
    @MainActor open var frame: NSRect {
        get { _frame }
        set {
            setFrameOrigin(newValue.origin)
            setFrameSize(newValue.size)
        }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/frame(foralignmentrect:)
    @MainActor open func frame(forAlignmentRect alignmentRect: NSRect) -> NSRect { alignmentRect }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/framecenterrotation
    /// The frame rotation about the frame's centre: the rotation is the frame's, the
    /// origin moves so the centre stays put (AppKit).
    @MainActor open var frameCenterRotation: CGFloat {
        get { _frameRotation }
        set {
            let c = NSPoint(x: _frame.width / 2, y: _frame.height / 2)
            let before = NSView._rotate(c, degrees: _frameRotation)
            let after = NSView._rotate(c, degrees: newValue)
            frameRotation = newValue
            setFrameOrigin(NSPoint(x: _frame.minX + before.x - after.x, y: _frame.minY + before.y - after.y))
        }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/framedidchangenotification
    static public var frameDidChangeNotification: NSNotification.Name { NSNotification.Name(rawValue: "NSViewFrameDidChangeNotification") }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/framerotation
    @MainActor open var frameRotation: CGFloat {
        get { _frameRotation }
        set {
            guard newValue != _frameRotation else { return }
            _frameRotation = newValue
            _syncLayerGeometry()
            _setNeedsUpdateTrackingAreas()
            _superview?.setNeedsDisplay(_superview?.bounds ?? .zero)
            if _postsFrameChangedNotifications {
                NotificationCenter.default.post(name: NSView.frameDidChangeNotification, object: self)
            }
        }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/gstate()
    /// Deprecated: 0, as AppKit answers (no per-view graphics states).
    @MainActor open func gState() -> Int { 0 }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/gesturerecognizers
    @available(macOS 10.10, *)
    @MainActor open var gestureRecognizers: [NSGestureRecognizer] {
        get { _gestureRecognizers }
        set {
            for r in _gestureRecognizers where !newValue.contains(where: { $0 === r }) { r._setView(nil) }
            _gestureRecognizers = []
            for r in newValue { addGestureRecognizer(r) }
        }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/getrectsbeingdrawn(_:count:)
    /// One rect, the dirty rect of the current `draw(_:)` (the port tracks no region).
    @MainActor open func getRectsBeingDrawn(_ rects: UnsafeMutablePointer<UnsafePointer<NSRect>?>?, count: UnsafeMutablePointer<Int>?) {
        _rectsBeingDrawn.pointee = _dirtyRect ?? visibleRect
        rects?.pointee = UnsafePointer(_rectsBeingDrawn)
        count?.pointee = 1
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/getrectsexposedduringliveresize(_:count:)
    /// The whole bounds: nothing is preserved during live resize.
    @MainActor open func getRectsExposedDuringLiveResize(_ exposedRects: UnsafeMutablePointer<NSRect>, count: UnsafeMutablePointer<Int>) {
        exposedRects.pointee = bounds
        count.pointee = 1
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/globalframedidchangenotification
    static public var globalFrameDidChangeNotification: NSNotification.Name { NSNotification.Name(rawValue: "NSViewGlobalFrameDidChangeNotification") }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/hasambiguouslayout
    @MainActor open var hasAmbiguousLayout: Bool { false }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/heightadjustlimit
    /// How far up a page break may move to keep a subview whole: a fraction of the page.
    @MainActor open var heightAdjustLimit: CGFloat { 0.2 }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/heightanchor
    @available(macOS 10.11, *)
    @MainActor open var heightAnchor: NSLayoutDimension { anchorDimension(.height) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/hittest(_:)
    @MainActor open func hitTest(_ point: NSPoint) -> NSView? {
        guard !_isHidden else { return nil }
        let p = _fromSuperview(point)
        guard _frameSpaceContains(p) else { return nil }
        for s in _subviews.reversed() { if let hit = s.hitTest(p) { return hit } }
        return self
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/inliveresize
    @MainActor open var inLiveResize: Bool { _window?.inLiveResize ?? false }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/inputcontext
    /// Nil for a view that is not an `NSTextInputClient`; a client view makes its context on
    /// first use and keeps it (ADR-0047).
    @MainActor open var inputContext: NSTextInputContext? {
        guard let client = self as? NSTextInputClient else { return nil }
        if let c = _inputContextStorage { return c }
        let c = NSTextInputContext(client: client)
        _inputContextStorage = c
        return c
    }
    /// The context `inputContext` made, if any (not created by reading this).
    internal var _inputContextStorage: NSTextInputContext?
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/intrinsiccontentsize
    @MainActor open var intrinsicContentSize: NSSize { NSSize(width: NSView.noIntrinsicMetric, height: NSView.noIntrinsicMetric) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/invalidateintrinsiccontentsize()
    @MainActor open func invalidateIntrinsicContentSize() { _superview?.needsLayout = true; _setNeedsConstraintLayout() }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/iscompatiblewithresponsivescrolling
    @MainActor class public var isCompatibleWithResponsiveScrolling: Bool { true }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/isdescendant(of:)
    @MainActor open func isDescendant(of view: NSView) -> Bool {
        var v: NSView? = self
        while let cur = v { if cur === view { return true }; v = cur._superview }
        return false
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/isdrawingfindindicator
    /// False: the find bar (ADR-0030) highlights in the text view, not through a
    /// find-indicator snapshot of this view.
    @MainActor open var isDrawingFindIndicator: Bool { false }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/isflipped
    @MainActor open var isFlipped: Bool { false }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/ishidden
    @MainActor open var isHidden: Bool {
        get { _isHidden }
        set {
            guard newValue != _isHidden else { return }
            _isHidden = newValue
            _superview?._subviewDidChangeHidden(self)
            _window?._trackingAreasDidChange()
            if let l = _layer, !_layerIsHosted {
                let marks = _beginViewMarkedLayerChange()
                CATransaction.begin(); CATransaction.setDisableActions(true)
                l.isHidden = newValue
                CATransaction.commit()
                NSView._viewMarksLayerChange = marks
            }
            _superview?.setNeedsDisplay(_frame)
            if newValue { viewDidHide() } else { viewDidUnhide() }
            // As on macOS, descendants that are not hidden themselves hear about it too,
            // when the change is visible (no hidden ancestor above this view).
            if !(_superview?.isHiddenOrHasHiddenAncestor ?? false) {
                for s in _subviews { s._ancestorHiddenDidChange(newValue) }
            }
            // A hidden effect view no longer asks for the system backdrop (nor do those
            // under a hidden ancestor).
            if let w = _window, w._hasEffectViews { w._updateBackdrop() }
            if _window != nil { _accessibilityStructureChanged(newValue ? .removed : .added) }
        }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/ishiddenorhashiddenancestor
    @MainActor open var isHiddenOrHasHiddenAncestor: Bool { _isHidden || (_superview?.isHiddenOrHasHiddenAncestor ?? false) }

    /// `viewDidHide`/`viewDidUnhide` for a view whose ancestor was hidden or shown ("either
    /// directly, or in response to an ancestor being hidden"); a hidden view's own subtree
    /// does not change visibility, so it stops there.
    @MainActor private func _ancestorHiddenDidChange(_ hidden: Bool) {
        guard !_isHidden else { return }
        if hidden { viewDidHide() } else { viewDidUnhide() }
        for s in _subviews { s._ancestorHiddenDidChange(hidden) }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/ishorizontalcontentsizeconstraintactive
    @available(macOS 10.15, *)
    /// When false the layout engine ignores the horizontal intrinsic size.
    @MainActor open var isHorizontalContentSizeConstraintActive: Bool {
        get { _isHorizontalContentSizeConstraintActive }
        set { _isHorizontalContentSizeConstraintActive = newValue; _setNeedsConstraintLayout() }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/isinfullscreenmode
    @MainActor open var isInFullScreenMode: Bool { _fullScreenState != nil }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/ismousepoint(_:in:)
    /// `NSMouseInRect`: the edge towards the top of the view belongs to the rect.
    @MainActor open func isMousePoint(_ point: NSPoint, in rect: NSRect) -> Bool {
        guard point.x >= rect.minX, point.x < rect.maxX else { return false }
        return isFlipped ? (point.y >= rect.minY && point.y < rect.maxY) : (point.y > rect.minY && point.y <= rect.maxY)
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/isopaque
    @MainActor open var isOpaque: Bool { false }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/isrotatedfrombase
    @MainActor open var isRotatedFromBase: Bool { _frameRotation != 0 || _boundsRotation != 0 || (_superview?.isRotatedFromBase ?? false) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/isrotatedorscaledfrombase
    @MainActor open var isRotatedOrScaledFromBase: Bool { isRotatedFromBase || _boundsSize != nil || (_superview?.isRotatedOrScaledFromBase ?? false) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/isverticalcontentsizeconstraintactive
    @available(macOS 10.15, *)
    @MainActor open var isVerticalContentSizeConstraintActive: Bool {
        get { _isVerticalContentSizeConstraintActive }
        set { _isVerticalContentSizeConstraintActive = newValue; _setNeedsConstraintLayout() }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/knowspagerange(_:)
    /// False: the print operation paginates the bounds itself. A view that lays its own
    /// pages out returns true with the range and answers `rectForPage(_:)`.
    @MainActor open func knowsPageRange(_ range: NSRangePointer) -> Bool { false }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/lastbaselineanchor
    @available(macOS 10.11, *)
    @MainActor open var lastBaselineAnchor: NSLayoutYAxisAnchor { anchorY(.lastBaseline) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/lastbaselineoffsetfrombottom
    @available(macOS 10.11, *)
    @MainActor open var lastBaselineOffsetFromBottom: CGFloat { baselineOffsetFromBottom }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/layer
    @MainActor open var layer: CALayer? {
        get { _layer }
        set {
            // Layer-hosting: the view shows `newValue`'s tree and does not draw itself.
            if let old = _layer, old !== newValue {
                old.delegate = nil
                old.removeFromSuperlayer()
                old.host = nil
            }
            _layer = newValue
            _layerIsHosted = newValue != nil
            if let l = newValue {
                _CoreAnimationHost.installIfNeeded()
                CATransaction.begin(); CATransaction.setDisableActions(true)
                l.contentsScale = _window?.backingScaleFactor ?? 1
                CATransaction.commit()
                l.removeFromSuperlayer()
                l.host = self
            }
            setNeedsDisplay(bounds)
        }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/layercontentsplacement
    @MainActor open var layerContentsPlacement: NSView.LayerContentsPlacement {
        get { _layerContentsPlacement }
        set { _layerContentsPlacement = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/layercontentsredrawpolicy
    @MainActor open var layerContentsRedrawPolicy: NSView.LayerContentsRedrawPolicy {
        get { _layerContentsRedrawPolicy }
        set { _layerContentsRedrawPolicy = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/layerusescoreimagefilters
    /// Recorded; Core Image filters are not available on this port.
    @MainActor open var layerUsesCoreImageFilters: Bool {
        get { _layerUsesCoreImageFilters }
        set { _layerUsesCoreImageFilters = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/layout()
    @MainActor open func layout() { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/layoutguide(for:)
    @available(macOS 26.0, *)
    @MainActor open func layoutGuide(for region: NSView.LayoutRegion) -> NSLayoutGuide {
        switch region._kind {
        case .safeArea: return safeAreaLayoutGuide
        case .margins: return layoutMarginsGuide
        }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/layoutguides
    @available(macOS 10.11, *)
    @MainActor open var layoutGuides: [NSLayoutGuide] { _layoutGuides }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/layoutmarginsguide
    @available(macOS 11.0, *)
    @MainActor open var layoutMarginsGuide: NSLayoutGuide { _edgeGuide(&_marginsGuide, name: "layoutMargins") }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/layoutsubtreeifneeded()
    @MainActor open func layoutSubtreeIfNeeded() {
        if _superview == nil { _solveConstraintsIfNeeded() }
        if _needsLayout {
            _needsLayout = false
            _viewController?.viewWillLayout()
            layout()
            _viewController?.viewDidLayout()
        }
        for s in _subviews { s.layoutSubtreeIfNeeded() }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/leadinganchor
    @available(macOS 10.11, *)
    @MainActor open var leadingAnchor: NSLayoutXAxisAnchor { anchorX(.leading) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/leftanchor
    @available(macOS 10.11, *)
    @MainActor open var leftAnchor: NSLayoutXAxisAnchor { anchorX(.left) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/locationofprintrect(_:)
    /// Where a page rect lands on the paper: centred in the printable area when the print
    /// info centres, else at its top-left.
    @MainActor open func locationOfPrintRect(_ rect: NSRect) -> NSPoint {
        let info = NSPrintOperation.current?.printInfo ?? NSPrintInfo.shared
        let printable = _NSPrintPagination.printableRect(for: info)
        let scale = NSPrintOperation.current?._pageScale ?? info.scalingFactor
        let w = rect.width * scale, h = rect.height * scale
        let x = info.isHorizontallyCentered ? printable.minX + (printable.width - w) / 2 : printable.minX
        let y = info.isVerticallyCentered ? printable.minY + (printable.height - h) / 2 : printable.maxY - h
        return NSPoint(x: x, y: y)
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/lockfocus()
    /// Makes drawing go to this view. Inside a draw pass of its window the current context
    /// takes the view's coordinates; otherwise the view draws into an offscreen copy of
    /// itself that `unlockFocus` shows over the view until it next draws (what drawing
    /// straight into the window's backing store does in AppKit).
    @MainActor open func lockFocus() {
        if let current = NSGraphicsContext.current, let drawing = NSView._drawingView, drawing._window === _window, _window != nil {
            let ctx = current.cgContext
            ctx.saveGState()
            ctx.concatenate(_localToWindowTransform.concatenating(drawing._localToWindowTransform.inverted()))
            NSView._focusStack.append(_NSFocusEntry(view: self, previous: current, context: ctx, surface: nil))
            NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: isFlipped)
            return
        }
        let scale = _window?.backingScaleFactor ?? 1
        guard let surface = Platform.backend.image.makeOffscreen(size: _frame.size, scale: scale) else { return }
        let ctx = surface.context
        if _window != nil, let rep = bitmapImageRepForCachingDisplay(in: bounds) {
            cacheDisplay(in: bounds, to: rep)
            if let image = rep.cgImage { ctx.draw(image, in: NSRect(origin: .zero, size: _frame.size)) }
        }
        ctx.saveGState()
        ctx.concatenate(_localToFocusSurface)
        NSView._focusStack.append(_NSFocusEntry(view: self, previous: NSGraphicsContext.current, context: ctx, surface: surface))
        NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: isFlipped)
    }
    /// Bounds coordinates to an unrotated y-up surface the size of the frame.
    internal var _localToFocusSurface: CGAffineTransform {
        var t = CGAffineTransform(rotationAngle: _boundsRotation * .pi / 180)
        t = t.concatenating(CGAffineTransform(translationX: -_boundsOrigin.x, y: -_boundsOrigin.y))
        let d = _boundsScale
        t = t.concatenating(CGAffineTransform(scaleX: d.x, y: d.y))
        if isFlipped { t = t.concatenating(CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: _frame.height)) }
        return t
    }
    /// Bounds coordinates to this view's superview's (the mapping `_toSuperview` applies).
    internal var _localToSuperviewTransform: CGAffineTransform {
        var t = CGAffineTransform(rotationAngle: _boundsRotation * .pi / 180)
        t = t.concatenating(CGAffineTransform(translationX: -_boundsOrigin.x, y: -_boundsOrigin.y))
        let d = _boundsScale
        t = t.concatenating(CGAffineTransform(scaleX: d.x, y: d.y))
        if _flipsRelativeToSuperview { t = t.concatenating(CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: _frame.height)) }
        t = t.concatenating(CGAffineTransform(rotationAngle: _frameRotation * .pi / 180))
        return t.concatenating(CGAffineTransform(translationX: _frame.minX, y: _frame.minY))
    }
    internal var _localToWindowTransform: CGAffineTransform {
        var t = CGAffineTransform.identity
        var v: NSView? = self
        while let cur = v { t = t.concatenating(cur._localToSuperviewTransform); v = cur._superview }
        return t
    }
    /// The pixels the innermost offscreen `lockFocus` of this view has (for
    /// `NSBitmapImageRep(focusedViewRect:)`).
    internal var _focusSurfaceImage: CGImage? {
        guard let e = NSView._focusStack.last, e.view === self, let s = e.surface else { return nil }
        return s.makeImage()
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/lockfocusifcandraw()
    @MainActor open func lockFocusIfCanDraw() -> Bool {
        guard canDraw else { return false }
        lockFocus()
        return NSView._focusStack.last?.view === self
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/lockfocusifcandraw(in:)
    /// Focuses into `context`, taken to be in the window's base coordinates.
    @MainActor open func lockFocusIfCanDraw(in context: NSGraphicsContext) -> Bool {
        guard canDraw else { return false }
        let ctx = context.cgContext
        ctx.saveGState()
        ctx.concatenate(_localToWindowTransform)
        NSView._focusStack.append(_NSFocusEntry(view: self, previous: NSGraphicsContext.current, context: ctx, surface: nil))
        NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: isFlipped)
        return true
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/makebackinglayer()
    @MainActor open func makeBackingLayer() -> CALayer { CALayer() }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/menu(for:)
    @MainActor open func menu(for event: NSEvent) -> NSMenu? { menu }
    /// A right click opens the view's contextual menu (`menu(for:)`), as in AppKit.
    @MainActor open override func rightMouseDown(with event: NSEvent) {
        if let m = menu(for: event) { NSMenu.popUpContextMenu(m, with: event, for: self) } else { super.rightMouseDown(with: event) }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/mousedowncanmovewindow
    @MainActor open var mouseDownCanMoveWindow: Bool { !isOpaque }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/needsdisplay
    @MainActor open var needsDisplay: Bool {
        get { _needsDisplay }
        set { if newValue { setNeedsDisplay(bounds) } else { _needsDisplay = false } }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/needslayout
    /// Setting it asks the window for a frame: layout runs at the start of the next paint,
    /// and what it moves or redraws marks itself from there. Without the request nothing
    /// would paint (a model change that touches no view's frame marks only `needsLayout`;
    /// the Sibyl run on Windows saw its status bar stay stale until a rebuild).
    @MainActor open var needsLayout: Bool {
        get { _needsLayout }
        set {
            let request = newValue && !_needsLayout
            _needsLayout = newValue
            if request { _window?._viewNeedsLayout() }
        }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/needspaneltobecomekey
    @MainActor open var needsPanelToBecomeKey: Bool { false }
    /// Whether a mouse down on the view makes it the first responder. Views that take the
    /// keyboard (text, tables, lists) do; buttons, sliders, segmented controls and colour
    /// wells act on the click without taking focus, as on macOS without Full Keyboard
    /// Access, so the document's text view keeps the keyboard and the responder chain the
    /// panels send through (`changeFont:`, `changeColor:`) still starts at it.
    @MainActor internal var _takesFirstResponderOnMouseDown: Bool { acceptsFirstResponder }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/needstodraw(_:)
    @MainActor open func needsToDraw(_ rect: NSRect) -> Bool { (_dirtyRect ?? bounds).intersects(rect) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/needsupdateconstraints
    @MainActor open var needsUpdateConstraints: Bool {
        get { _needsUpdateConstraints }
        set { _needsUpdateConstraints = newValue; if newValue { _setNeedsConstraintLayout() } }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/nextkeyview
    /// Setting it makes this view the other's `previousKeyView` (AppKit keeps that link
    /// when the chain is rewired elsewhere).
    @MainActor open var nextKeyView: NSView? {
        get { _nextKeyView }
        set {
            _nextKeyView = newValue
            newValue?._previousKeyView = self
        }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/nextvalidkeyview
    /// The first view along the `nextKeyView` chain that can become key, nil if none.
    @MainActor open var nextValidKeyView: NSView? {
        var seen: Set<ObjectIdentifier> = [ObjectIdentifier(self)]
        var v = _nextKeyView
        while let cur = v, seen.insert(ObjectIdentifier(cur)).inserted {
            if cur.canBecomeKeyView { return cur }
            v = cur._nextKeyView
        }
        return nil
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/nointrinsicmetric
    @available(macOS 10.11, *)
    static public var noIntrinsicMetric: CGFloat { -1 }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/notefocusringmaskchanged()
    @MainActor open func noteFocusRingMaskChanged() { setKeyboardFocusRingNeedsDisplay(bounds) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/opaqueancestor
    @MainActor open var opaqueAncestor: NSView? {
        var v: NSView? = self
        while let cur = v { if cur.isOpaque { return cur }; v = cur._superview }
        return nil
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/pagefooter
    /// "Page n of m" (drawn when the print info's `NSPrintHeaderAndFooter` is set).
    @MainActor open var pageFooter: NSAttributedString {
        let op = NSPrintOperation.current
        let text = op.map { "Page \($0.currentPage) of \($0.pageRange.length)" } ?? ""
        return NSAttributedString(string: text, attributes: [.font: NSFont.systemFont(ofSize: 10), .foregroundColor: NSColor.black])
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/pageheader
    /// The job title and the date.
    @MainActor open var pageHeader: NSAttributedString {
        let title = NSPrintOperation.current?.jobTitle ?? printJobTitle
        let date = DateFormatter.localizedString(from: Date(), dateStyle: .short, timeStyle: .short)
        return NSAttributedString(string: "\(title)    \(date)", attributes: [.font: NSFont.systemFont(ofSize: 10), .foregroundColor: NSColor.black])
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/performkeyequivalent(with:)
    @MainActor open override func performKeyEquivalent(with event: NSEvent) -> Bool {
        for s in _subviews where !s._isHidden { if s.performKeyEquivalent(with: event) { return true } }
        return false
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/postsboundschangednotifications
    @MainActor open var postsBoundsChangedNotifications: Bool {
        get { _postsBoundsChangedNotifications }
        set { _postsBoundsChangedNotifications = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/postsframechangednotifications
    @MainActor open var postsFrameChangedNotifications: Bool {
        get { _postsFrameChangedNotifications }
        set { _postsFrameChangedNotifications = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/preferscompactcontrolsizemetrics
    @available(macOS 26.0, *)
    @MainActor open var prefersCompactControlSizeMetrics: Bool {
        get { _prefersCompactControlSizeMetrics }
        set { _prefersCompactControlSizeMetrics = newValue; invalidateIntrinsicContentSize() }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/preparecontent(in:)
    /// Records `rect` as the prepared content (subclasses draw ahead of scrolling here).
    @MainActor open func prepareContent(in rect: NSRect) { preparedContentRect = rect }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/prepareforreuse()
    @MainActor open func prepareForReuse() { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/preparedcontentrect
    @MainActor open var preparedContentRect: NSRect {
        get { _preparedContentRect ?? visibleRect }
        set { _preparedContentRect = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/preservescontentduringliveresize
    @MainActor open var preservesContentDuringLiveResize: Bool { false }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/pressureconfiguration
    @available(macOS 10.11, *)
    @MainActor open var pressureConfiguration: NSPressureConfiguration? {
        get { _pressureConfiguration }
        set { _pressureConfiguration = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/previouskeyview
    @MainActor open var previousKeyView: NSView? { _previousKeyView }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/previousvalidkeyview
    @MainActor open var previousValidKeyView: NSView? {
        var seen: Set<ObjectIdentifier> = [ObjectIdentifier(self)]
        var v = _previousKeyView
        while let cur = v, seen.insert(ObjectIdentifier(cur)).inserted {
            if cur.canBecomeKeyView { return cur }
            v = cur._previousKeyView
        }
        return nil
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/printjobtitle
    /// The window's title, else "Untitled".
    @MainActor open var printJobTitle: String {
        if let t = _window?.title, !t.isEmpty { return t }
        return "Untitled"
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/printview(_:)
    /// Prints the view with the print panel (File > Print… lands here through the responder chain).
    @MainActor open func printView(_ sender: Any?) {
        let op = NSPrintOperation(view: self)
        if let w = _window, w.isVisible {
            op._runModal(for: w) { _ in }
        } else {
            _ = op.run()
        }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/rect(for:)
    @available(macOS 26.0, *)
    @MainActor open func rect(for region: NSView.LayoutRegion) -> NSRect {
        let b = bounds, i = edgeInsets(for: region)
        return NSRect(x: b.minX + i.left, y: b.minY + (isFlipped ? i.top : i.bottom),
                      width: max(0, b.width - i.left - i.right), height: max(0, b.height - i.top - i.bottom))
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/rectforpage(_:)
    /// The rect of page `page` for a view that `knowsPageRange`; the default answers the
    /// print operation's own pagination.
    @MainActor open func rectForPage(_ page: Int) -> NSRect {
        NSPrintOperation.current?._paginate().rect(forPage: page) ?? bounds
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/rectforsmartmagnification(at:in:)
    /// Empty: no smart-magnification target (subclasses return the block to zoom to).
    @MainActor open func rectForSmartMagnification(at location: NSPoint, in visibleRect: NSRect) -> NSRect { .zero }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/rectpreservedduringliveresize
    @MainActor open var rectPreservedDuringLiveResize: NSRect { .zero }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/reflectscrolledclipview(_:)
    /// Does nothing; `NSScrollView` updates its scrollers here.
    @MainActor open func reflectScrolledClipView(_ clipView: NSClipView) { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/registerfordraggedtypes(_:)
    @MainActor open func registerForDraggedTypes(_ newTypes: [NSPasteboard.PasteboardType]) { for t in newTypes where !_registeredDraggedTypes.contains(t) { _registeredDraggedTypes.append(t) } }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/registereddraggedtypes
    @MainActor open var registeredDraggedTypes: [NSPasteboard.PasteboardType] { _registeredDraggedTypes }
    /// Whether a drag carrying `types` may land here: a registered type matches exactly or
    /// as a UTType the dragged type conforms to (a registered "public.text" takes UTF-8 text).
    @MainActor internal func _acceptsDraggedTypes(_ types: [NSPasteboard.PasteboardType]) -> Bool {
        guard !_registeredDraggedTypes.isEmpty else { return false }
        for t in types {
            for r in _registeredDraggedTypes where r == t || _NSPasteboardTypeConformance.conforms(t.rawValue, to: r.rawValue) { return true }
        }
        return false
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsdraggingdestination/draggingentered(_:)
    @MainActor open func draggingEntered(_ sender: any NSDraggingInfo) -> NSDragOperation { [] }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsdraggingdestination/draggingupdated(_:)
    @MainActor open func draggingUpdated(_ sender: any NSDraggingInfo) -> NSDragOperation { _lastDraggingEnteredOperation }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsdraggingdestination/draggingexited(_:)
    @MainActor open func draggingExited(_ sender: (any NSDraggingInfo)?) { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsdraggingdestination/draggingended(_:)
    @MainActor open func draggingEnded(_ sender: any NSDraggingInfo) { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsdraggingdestination/preparefordragoperation(_:)
    @MainActor open func prepareForDragOperation(_ sender: any NSDraggingInfo) -> Bool { true }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsdraggingdestination/performdragoperation(_:)
    @MainActor open func performDragOperation(_ sender: any NSDraggingInfo) -> Bool { false }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsdraggingdestination/concludedragoperation(_:)
    @MainActor open func concludeDragOperation(_ sender: (any NSDraggingInfo)?) { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsdraggingdestination/updatedraggingitemsfordrag(_:)
    @MainActor open func updateDraggingItemsForDrag(_ sender: (any NSDraggingInfo)?) { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsdraggingdestination/wantsperiodicdraggingupdates()
    @MainActor open func wantsPeriodicDraggingUpdates() -> Bool { false }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/releasegstate()
    @MainActor open func releaseGState() { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/removealltooltips()
    @MainActor open func removeAllToolTips() { _toolTipRects.removeAll(); _NSToolTipManager.shared.viewChanged(self) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/removeconstraint(_:)
    @MainActor open func removeConstraint(_ constraint: NSLayoutConstraint) {
        guard let i = _constraints.firstIndex(where: { $0 === constraint }) else { return }
        _constraints.remove(at: i)
        constraint._setActiveFlag(false, holder: nil)
        _setNeedsConstraintLayout()
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/removeconstraints(_:)
    @MainActor open func removeConstraints(_ constraints: [NSLayoutConstraint]) { for c in constraints { removeConstraint(c) } }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/removecursorrect(_:cursor:)
    @MainActor open func removeCursorRect(_ rect: NSRect, cursor object: NSCursor) { _cursorRects.removeAll { $0.0 == rect && $0.1 === object } }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/removefromsuperview()
    @MainActor open func removeFromSuperview() {
        let f = _frame
        let sup = _superview
        removeFromSuperviewWithoutNeedingDisplay()
        sup?.setNeedsDisplay(f)
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/removefromsuperviewwithoutneedingdisplay()
    @MainActor open func removeFromSuperviewWithoutNeedingDisplay() {
        guard let sup = _superview else { return }
        sup.willRemoveSubview(self)
        sup._subviews.removeAll { $0 === self }
        // Constraints held by ancestors that mention this view go away with it.
        var a: NSView? = sup
        while let cur = a {
            for c in cur._constraints where c.firstItem === self || c.secondItem === self { c._setActiveFlag(false, holder: nil) }
            cur._constraints.removeAll { $0.firstItem === self || $0.secondItem === self }
            a = cur._superview
        }
        sup._setNeedsConstraintLayout(force: sup._engine != nil)
        viewWillMove(toSuperview: nil)
        if _window != nil { _accessibilityStructureChanged(isHidden ? nil : .removed) }
        _superview = nil
        nextResponder = nil
        if let w = _window, w.firstResponder === self { _ = w.makeFirstResponder(nil) }
        _setWindow(nil)
        if let l = _layer { l.removeFromSuperlayer(); l.host = self }
        viewDidMoveToSuperview()
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/removegesturerecognizer(_:)
    @available(macOS 10.10, *)
    @MainActor open func removeGestureRecognizer(_ gestureRecognizer: NSGestureRecognizer) {
        guard let i = _gestureRecognizers.firstIndex(where: { $0 === gestureRecognizer }) else { return }
        _gestureRecognizers.remove(at: i)
        gestureRecognizer._setView(nil)
        if gestureRecognizer.state == .began || gestureRecognizer.state == .changed { gestureRecognizer.state = .cancelled }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/removelayoutguide(_:)
    @available(macOS 10.11, *)
    @MainActor open func removeLayoutGuide(_ guide: NSLayoutGuide) {
        _layoutGuides.removeAll { $0 === guide }
        guide.owningView = nil
        _constraints.removeAll { $0.firstItem === guide || $0.secondItem === guide }
        _setNeedsConstraintLayout()
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/removetooltip(_:)
    @MainActor open func removeToolTip(_ tag: NSView.ToolTipTag) { _toolTipRects.removeAll { $0.tag == tag }; _NSToolTipManager.shared.viewChanged(self) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/removetrackingarea(_:)
    @MainActor open func removeTrackingArea(_ trackingArea: NSTrackingArea) {
        guard let i = _trackingAreas.firstIndex(where: { $0 === trackingArea }) else { return }
        _trackingAreas.remove(at: i)
        trackingArea._view = nil
        trackingArea._isInside = false
        _window?._trackingAreasDidChange()
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/removetrackingrect(_:)
    @MainActor open func removeTrackingRect(_ tag: NSView.TrackingRectTag) {
        guard let area = _trackingRectAreas.removeValue(forKey: tag) else { return }
        removeTrackingArea(area)
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/renewgstate()
    @MainActor open func renewGState() { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/replacesubview(_:with:)
    @MainActor open func replaceSubview(_ oldView: NSView, with newView: NSView) {
        guard let i = _subviews.firstIndex(where: { $0 === oldView }) else { return }
        let below = i < _subviews.count - 1 ? _subviews[i + 1] : nil
        oldView.removeFromSuperview()
        if let below { addSubview(newView, positioned: .below, relativeTo: below) } else { addSubview(newView) }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/requiresconstraintbasedlayout
    @MainActor class public var requiresConstraintBasedLayout: Bool { false }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/resetcursorrects()
    @MainActor open func resetCursorRects() { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/resize(witholdsuperviewsize:)
    @MainActor open func resize(withOldSuperviewSize oldSize: NSSize) {
        guard let sup = _superview, !_autoresizingMask.isEmpty else { return }
        let newSize = sup.bounds.size
        let mask = _autoresizingMask
        var f = _frame

        func distribute(_ parts: [CGFloat], _ flexible: [Bool], _ delta: CGFloat) -> [CGFloat] {
            let flexTotal = zip(parts, flexible).filter { $0.1 }.map { $0.0 }.reduce(0, +)
            let flexCount = flexible.filter { $0 }.count
            guard flexCount > 0 else { return parts }
            return zip(parts, flexible).map { part, flex in
                guard flex else { return part }
                return flexTotal > 0 ? part + delta * part / flexTotal : part + delta / CGFloat(flexCount)
            }
        }
        let h = distribute([f.minX, f.width, oldSize.width - f.maxX],
                           [mask.contains(.minXMargin), mask.contains(.width), mask.contains(.maxXMargin)],
                           newSize.width - oldSize.width)
        let v = distribute([f.minY, f.height, oldSize.height - f.maxY],
                           [mask.contains(.minYMargin), mask.contains(.height), mask.contains(.maxYMargin)],
                           newSize.height - oldSize.height)
        f = NSRect(x: h[0], y: v[0], width: max(0, h[1]), height: max(0, v[1]))
        frame = f
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/resizesubviews(witholdsize:)
    @MainActor open func resizeSubviews(withOldSize oldSize: NSSize) {
        for s in _subviews { s.resize(withOldSuperviewSize: oldSize) }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/rightanchor
    @available(macOS 10.11, *)
    @MainActor open var rightAnchor: NSLayoutXAxisAnchor { anchorX(.right) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/rotate(bydegrees:)
    /// Turns the bounds about the coordinate origin (adds to `boundsRotation`).
    @MainActor open func rotate(byDegrees angle: CGFloat) { boundsRotation = _boundsRotation + angle }
    // The ruler client methods (AppKit's informal protocol, ADR-0034): a view that does not
    // override them lets markers be added, moved and removed where they are dragged, and
    // maps locations to its own x (horizontal ruler) or y (vertical ruler).
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/rulerview(_:didadd:)
    @MainActor open func rulerView(_ ruler: NSRulerView, didAdd marker: NSRulerMarker) { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/rulerview(_:didmove:)
    @MainActor open func rulerView(_ ruler: NSRulerView, didMove marker: NSRulerMarker) { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/rulerview(_:didremove:)
    @MainActor open func rulerView(_ ruler: NSRulerView, didRemove marker: NSRulerMarker) { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/rulerview(_:handlemousedownwith:)
    @MainActor open func rulerView(_ ruler: NSRulerView, handleMouseDownWith event: NSEvent) { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/rulerview(_:locationfor:)
    @MainActor open func rulerView(_ ruler: NSRulerView, locationFor point: NSPoint) -> CGFloat { ruler.orientation == .horizontalRuler ? point.x : point.y }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/rulerview(_:pointforlocation:)
    @MainActor open func rulerView(_ ruler: NSRulerView, pointForLocation point: CGFloat) -> NSPoint { ruler.orientation == .horizontalRuler ? NSPoint(x: point, y: 0) : NSPoint(x: 0, y: point) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/rulerview(_:shouldadd:)
    @MainActor open func rulerView(_ ruler: NSRulerView, shouldAdd marker: NSRulerMarker) -> Bool { true }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/rulerview(_:shouldmove:)
    @MainActor open func rulerView(_ ruler: NSRulerView, shouldMove marker: NSRulerMarker) -> Bool { true }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/rulerview(_:shouldremove:)
    @MainActor open func rulerView(_ ruler: NSRulerView, shouldRemove marker: NSRulerMarker) -> Bool { true }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/rulerview(_:willadd:atlocation:)
    @MainActor open func rulerView(_ ruler: NSRulerView, willAdd marker: NSRulerMarker, atLocation location: CGFloat) -> CGFloat { location }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/rulerview(_:willmove:tolocation:)
    @MainActor open func rulerView(_ ruler: NSRulerView, willMove marker: NSRulerMarker, toLocation location: CGFloat) -> CGFloat { location }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/rulerview(_:willsetclientview:)
    @MainActor open func rulerView(_ ruler: NSRulerView, willSetClientView newClient: NSView) { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/safeareainsets
    @available(macOS 11.0, *)
    @MainActor open var safeAreaInsets: NSEdgeInsets { NSEdgeInsets() }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/safearealayoutguide
    @available(macOS 11.0, *)
    @MainActor open var safeAreaLayoutGuide: NSLayoutGuide { _edgeGuide(&_safeAreaGuide, name: "safeArea") }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/safearearect
    @available(macOS 11.0, *)
    @MainActor open var safeAreaRect: NSRect {
        let b = bounds, i = safeAreaInsets
        return NSRect(x: b.minX + i.left, y: b.minY + (isFlipped ? i.top : i.bottom),
                      width: max(0, b.width - i.left - i.right), height: max(0, b.height - i.top - i.bottom))
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/scaleunitsquare(to:)
    /// Scales the coordinate system: one unit becomes `newUnitSize` of the old units.
    @MainActor open func scaleUnitSquare(to newUnitSize: NSSize) {
        guard newUnitSize.width != 0, newUnitSize.height != 0 else { return }
        let b = NSRect(origin: _boundsOrigin, size: _boundsSize ?? _frame.size)
        _boundsOrigin = NSPoint(x: b.minX / newUnitSize.width, y: b.minY / newUnitSize.height)
        setBoundsSize(NSSize(width: b.width / newUnitSize.width, height: b.height / newUnitSize.height))
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/scroll(_:)
    /// Scrolls the enclosing clip view so `point` is at its bounds origin.
    @MainActor open func scroll(_ point: NSPoint) {
        guard let clip = _enclosingClipView else { return }
        let p = clip.constrainScroll(convert(point, to: clip))
        clip.scroll(to: p)
        (clip.superview as? NSScrollView)?.reflectScrolledClipView(clip)
    }
    internal var _enclosingClipView: NSClipView? {
        var v = _superview
        while let cur = v { if let c = cur as? NSClipView { return c }; v = cur._superview }
        return nil
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/scroll(_:by:)
    /// Deprecated bit-copy scroll: the port repaints instead, so the source and
    /// destination are marked for display.
    @MainActor open func scroll(_ rect: NSRect, by delta: NSSize) {
        setNeedsDisplay(rect)
        setNeedsDisplay(rect.offsetBy(dx: delta.width, dy: delta.height))
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/scroll(_:to:)
    @MainActor open func scroll(_ clipView: NSClipView, to point: NSPoint) { clipView.scroll(to: point) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/scrolltovisible(_:)
    @MainActor open func scrollToVisible(_ rect: NSRect) -> Bool {
        var v: NSView? = _superview
        while let cur = v, !(cur is NSClipView) { v = cur._superview }
        guard let clip = v as? NSClipView else { return false }
        let target = convert(rect, to: clip)
        var origin = clip.bounds.origin
        let visible = clip.bounds
        if target.minX < visible.minX { origin.x = target.minX } else if target.maxX > visible.maxX { origin.x += target.maxX - visible.maxX }
        if target.minY < visible.minY { origin.y = target.minY } else if target.maxY > visible.maxY { origin.y += target.maxY - visible.maxY }
        guard origin != clip.bounds.origin else { return false }
        clip.scroll(to: origin)
        (clip.superview as? NSScrollView)?.reflectScrolledClipView(clip)
        return true
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/setboundsorigin(_:)
    @MainActor open func setBoundsOrigin(_ newOrigin: NSPoint) { _setBoundsOrigin(newOrigin, display: nil) }
    /// The bounds origin change. `display`, when given, replaces marking the whole bounds
    /// and runs before the bounds notification (a clip view that moved its pixels in the
    /// backing store marks only the band the scroll uncovered).
    internal func _setBoundsOrigin(_ newOrigin: NSPoint, display: (() -> Void)?) {
        guard newOrigin != _boundsOrigin else { return }
        _boundsOrigin = newOrigin
        _syncLayerGeometry()
        _setNeedsUpdateTrackingAreas()
        if let display { display() } else { setNeedsDisplay(bounds) }
        if _postsBoundsChangedNotifications {
            NotificationCenter.default.post(name: NSView.boundsDidChangeNotification, object: self)
        }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/setboundssize(_:)
    @MainActor open func setBoundsSize(_ newSize: NSSize) {
        // Bounds scaling (bounds.size != frame.size) scales drawing and conversions.
        _boundsSize = newSize == _frame.size ? nil : newSize
        _setNeedsUpdateTrackingAreas()
        _superview?.setNeedsDisplay(_frame)
        _syncLayerGeometry()
        setNeedsDisplay(bounds)
        if _postsBoundsChangedNotifications {
            NotificationCenter.default.post(name: NSView.boundsDidChangeNotification, object: self)
        }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/setcontentcompressionresistancepriority(_:for:)
    @MainActor open func setContentCompressionResistancePriority(_ priority: NSLayoutConstraint.Priority, for orientation: NSLayoutConstraint.Orientation) { _compressionPriority[orientation] = priority; _setNeedsConstraintLayout() }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/setcontenthuggingpriority(_:for:)
    @MainActor open func setContentHuggingPriority(_ priority: NSLayoutConstraint.Priority, for orientation: NSLayoutConstraint.Orientation) { _huggingPriority[orientation] = priority; _setNeedsConstraintLayout() }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/setframeorigin(_:)
    @MainActor open func setFrameOrigin(_ newOrigin: NSPoint) {
        let animate = _takeAnimator()
        guard newOrigin.x.isFinite, newOrigin.y.isFinite else { return }   // never adopt NaN/inf geometry
        guard newOrigin != _frame.origin else { return }
        let old = _frame
        _frame.origin = newOrigin
        _syncLayerGeometry()
        _setNeedsUpdateTrackingAreas()
        if animate { _animateLayer("position", from: old.origin, to: newOrigin) }
        // Where it was and where it is: one area when they overlap, else each on its own
        // (a new list row placed from the origin to the end of a list marked the strip between).
        if let sup = _superview {
            if old.intersects(_frame) || _frameRotation != 0 || _layer.map({ !$0.transform.isIdentity || $0.shadowOpacity > 0 }) == true {
                sup.setNeedsDisplay(old.union(_frame))
            } else {
                sup.setNeedsDisplay(old)
                sup.setNeedsDisplay(_frame)
            }
        }
        if _postsFrameChangedNotifications {
            NotificationCenter.default.post(name: NSView.frameDidChangeNotification, object: self)
        }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/setframesize(_:)
    @MainActor open func setFrameSize(_ newSize: NSSize) {
        if NSView._traceInvalidation { NSView._trace("setFrameSize \(type(of: self)) \(newSize)") }
        let animate = _takeAnimator()
        guard newSize.width.isFinite, newSize.height.isFinite else { return }
        let newSize = NSSize(width: max(0, newSize.width), height: max(0, newSize.height))
        guard newSize != _frame.size else { return }
        let old = _frame
        let oldBounds = bounds
        // A scaled bounds keeps its scale: the bounds size grows with the frame (AppKit).
        if let bs = _boundsSize, old.width > 0, old.height > 0 {
            let scaled = NSSize(width: bs.width * newSize.width / old.width, height: bs.height * newSize.height / old.height)
            _boundsSize = scaled == newSize ? nil : scaled
        }
        _frame.size = newSize
        _cursorRectsValid = false
        _setNeedsUpdateTrackingAreas()
        _syncLayerGeometry()
        if animate { _animateLayer("bounds", from: oldBounds, to: bounds) }
        if _autoresizesSubviews { resizeSubviews(withOldSize: old.size) }
        if !_applyingLayout { _needsLayout = true; _setNeedsConstraintLayout(force: false) }
        // As a layer-backed view in AppKit: content redraws on a resize unless the redraw
        // policy says it redraws only when asked (`.onSetNeedsDisplay`, `.never`).
        let redraws: Bool
        switch layerContentsRedrawPolicy {
        case .never, .onSetNeedsDisplay: redraws = false
        default: redraws = true
        }
        if let sup = _superview {
            // The superview repaints where the view's coverage changed: what it uncovered,
            // and what it newly covers unless the view redraws that itself. Inside both
            // frames the content is the view's to mark. A list's document growing by one
            // row repainted the whole document (Sibyl's transcript: 1100x1349 a line), and a
            // growing meter marked its row. A rotated, transformed or shadowed view covers
            // more than its frame, so it keeps the union.
            if _frameRotation != 0 || _layer.map({ !$0.transform.isIdentity || $0.shadowOpacity > 0 }) == true || old.width <= 0 || old.height <= 0 {
                sup.setNeedsDisplay(old.union(_frame))
            } else {
                for r in NSView._difference(old, _frame) { sup.setNeedsDisplay(r) }
                if !redraws { for r in NSView._difference(_frame, old) { sup.setNeedsDisplay(r) } }
            }
        }
        if redraws { setNeedsDisplay(bounds) }
        if _postsFrameChangedNotifications {
            NotificationCenter.default.post(name: NSView.frameDidChangeNotification, object: self)
        }
    }
    /// `a` minus `b`: up to four rects (bands above and below, then the sides between).
    internal static func _difference(_ a: NSRect, _ b: NSRect) -> [NSRect] {
        guard !a.isEmpty else { return [] }
        let i = a.intersection(b)
        guard !i.isNull, !i.isEmpty else { return [a] }
        var out: [NSRect] = []
        if i.minY > a.minY { out.append(NSRect(x: a.minX, y: a.minY, width: a.width, height: i.minY - a.minY)) }
        if a.maxY > i.maxY { out.append(NSRect(x: a.minX, y: i.maxY, width: a.width, height: a.maxY - i.maxY)) }
        if i.minX > a.minX { out.append(NSRect(x: a.minX, y: i.minY, width: i.minX - a.minX, height: i.height)) }
        if a.maxX > i.maxX { out.append(NSRect(x: i.maxX, y: i.minY, width: a.maxX - i.maxX, height: i.height)) }
        return out
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/setkeyboardfocusringneedsdisplay(_:)
    /// Marks `rect` plus the focus ring's outset for display.
    @MainActor open func setKeyboardFocusRingNeedsDisplay(_ rect: NSRect) { setNeedsDisplay(rect.insetBy(dx: -4, dy: -4)) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/setneedsdisplay(_:)
    @MainActor open func setNeedsDisplay(_ invalidRect: NSRect) { _invalidate(invalidRect) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/setupgstate()
    @MainActor open func setUpGState() { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/shadow
    /// Drawn as the backing layer's shadow (AppKit only shows it for layer-backed views).
    @MainActor open var shadow: NSShadow? {
        get { _shadow }
        set {
            _shadow = newValue
            if let l = _layer, !_layerIsHosted {
                l.shadowOpacity = newValue == nil ? 0 : 1
                l.shadowOffset = newValue?.shadowOffset ?? NSSize(width: 0, height: -3)
                l.shadowRadius = newValue?.shadowBlurRadius ?? 3
                l.shadowColor = newValue?.shadowColor?.cgColor
            }
            setNeedsDisplay(bounds)
        }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/shoulddelaywindowordering(for:)
    @MainActor open func shouldDelayWindowOrdering(for event: NSEvent) -> Bool { false }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/shoulddrawcolor()
    @MainActor open func shouldDrawColor() -> Bool { true }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/showdefinition(for:at:)
    /// Out of scope (ADR-0036): the Dictionary lookup panel is a macOS service.
    @MainActor open func showDefinition(for attrString: NSAttributedString?, at textBaselineOrigin: NSPoint) { appleOnlyUnavailable("NSView.showDefinition — no dictionary service on this platform") }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/showdefinition(for:range:options:baselineoriginprovider:)
    @MainActor open func showDefinition(for attrString: NSAttributedString?, range targetRange: NSRange, options: [NSView.DefinitionOptionKey : Any]? = nil, baselineOriginProvider originProvider: ((NSRange) -> NSPoint)? = nil) { appleOnlyUnavailable("NSView.showDefinition — no dictionary service on this platform") }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/sortsubviews(_:context:)
    /// Reorders the subviews (and their drawing order) by `compare`; stable for ties.
    @MainActor open func sortSubviews(_ compare: (NSView, NSView, UnsafeMutableRawPointer?) -> ComparisonResult, context: UnsafeMutableRawPointer?) {
        let sorted = _subviews.enumerated().sorted { a, b in
            let r = compare(a.element, b.element, context)
            return r == .orderedAscending || (r == .orderedSame && a.offset < b.offset)
        }.map(\.element)
        guard !zip(sorted, _subviews).allSatisfy({ $0 === $1 }) else { return }
        for v in sorted { addSubview(v) }   // re-adding moves each to the top in turn
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/subviews
    @MainActor open var subviews: [NSView] {
        get { _subviews }
        set {
            for s in _subviews where !newValue.contains(where: { $0 === s }) { s.removeFromSuperview() }
            for s in newValue { if s._superview !== self { addSubview(s) } }
            _subviews = newValue
        }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/superview
    @MainActor open var superview: NSView? { _superview }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/tag
    @MainActor open var tag: Int { -1 }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/tooltip
    @MainActor open var toolTip: String? {
        get { _toolTip }
        set { _toolTip = newValue; _NSToolTipManager.shared.viewChanged(self) }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/topanchor
    @available(macOS 10.11, *)
    @MainActor open var topAnchor: NSLayoutYAxisAnchor { anchorY(.top) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/trackingareas
    @MainActor open var trackingAreas: [NSTrackingArea] { _trackingAreas }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/trailinganchor
    @available(macOS 10.11, *)
    @MainActor open var trailingAnchor: NSLayoutXAxisAnchor { anchorX(.trailing) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/translateorigin(to:)
    @MainActor open func translateOrigin(to translation: NSPoint) { setBoundsOrigin(NSPoint(x: _boundsOrigin.x - translation.x, y: _boundsOrigin.y - translation.y)) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/translaterectsneedingdisplay(in:by:)
    /// Moves the pending dirty region inside `clipRect` by `delta` (the port keeps one
    /// dirty rect per view, so both the old and the moved area stay marked).
    @MainActor open func translateRectsNeedingDisplay(in clipRect: NSRect, by delta: NSSize) {
        guard _needsDisplay else { return }
        setNeedsDisplay(clipRect.offsetBy(dx: delta.width, dy: delta.height).intersection(clipRect))
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/translatesautoresizingmaskintoconstraints
    @MainActor open var translatesAutoresizingMaskIntoConstraints: Bool {
        get { _translatesAutoresizingMaskIntoConstraints }
        set { _translatesAutoresizingMaskIntoConstraints = newValue; _setNeedsConstraintLayout() }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/unlockfocus()
    @MainActor open func unlockFocus() {
        guard let i = NSView._focusStack.lastIndex(where: { $0.view === self }) else { return }
        let e = NSView._focusStack.remove(at: i)
        e.context.restoreGState()
        NSGraphicsContext.current = e.previous
        if let surface = e.surface, _window != nil, let image = surface.makeImage() {
            _focusOverlay = image
            setNeedsDisplay(bounds)
        }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/unregisterdraggedtypes()
    @MainActor open func unregisterDraggedTypes() { _registeredDraggedTypes = [] }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/updateconstraints()
    @MainActor open func updateConstraints() { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/updateconstraintsforsubtreeifneeded()
    @MainActor open func updateConstraintsForSubtreeIfNeeded() {
        for s in _subviews { s.updateConstraintsForSubtreeIfNeeded() }
        if _needsUpdateConstraints {
            _needsUpdateConstraints = false
            updateConstraints()
            _viewController?.updateViewConstraints()
        }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/updatelayer()
    @MainActor open func updateLayer() { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/updatetrackingareas()
    /// Called by the window when this view's geometry changed before it evaluates the
    /// tracking areas; subclasses rebuild their areas here and call super, which posts
    /// `didUpdateTrackingAreasNotification`.
    @MainActor open func updateTrackingAreas() {
        NotificationCenter.default.post(name: NSView.didUpdateTrackingAreasNotification, object: self)
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/userinterfacelayoutdirection
    @MainActor open var userInterfaceLayoutDirection: NSUserInterfaceLayoutDirection {
        get { _userInterfaceLayoutDirection ?? superview?.userInterfaceLayoutDirection ?? NSApplication._resolvedLayoutDirection }
        set {
            guard newValue != _userInterfaceLayoutDirection else { return }
            _userInterfaceLayoutDirection = newValue
            // Leading and trailing edges swap sides: constraints and layout run again.
            _setNeedsConstraintLayout()
            needsLayout = true
            needsDisplay = true
        }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/viewdidchangebackingproperties()
    @MainActor open func viewDidChangeBackingProperties() { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/viewdidchangeeffectiveappearance()
    @available(macOS 10.14, *)
    @MainActor open func viewDidChangeEffectiveAppearance() { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/viewdidendliveresize()
    @MainActor open func viewDidEndLiveResize() { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/viewdidhide()
    @MainActor open func viewDidHide() { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/viewdidmovetosuperview()
    @MainActor open func viewDidMoveToSuperview() { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/viewdidmovetowindow()
    @MainActor open func viewDidMoveToWindow() { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/viewdidunhide()
    @MainActor open func viewDidUnhide() { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/viewwilldraw()
    @MainActor open func viewWillDraw() { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/viewwillmove(tosuperview:)
    @MainActor open func viewWillMove(toSuperview newSuperview: NSView?) { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/viewwillmove(towindow:)
    @MainActor open func viewWillMove(toWindow newWindow: NSWindow?) { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/viewwillstartliveresize()
    @MainActor open func viewWillStartLiveResize() { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/viewwithtag(_:)
    @MainActor open func viewWithTag(_ tag: Int) -> NSView? {
        if self.tag == tag { return self }
        for s in _subviews { if let v = s.viewWithTag(tag) { return v } }
        return nil
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/visiblerect
    @MainActor open var visibleRect: NSRect {
        guard _window != nil, !isHiddenOrHasHiddenAncestor else { return .zero }
        guard let sup = _superview else { return bounds }
        return bounds.intersection(convert(sup.visibleRect, from: sup))
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/wantsbestresolutionopenglsurface
    /// Recorded for OpenGL views (there is no OpenGL surface on this port).
    @MainActor open var wantsBestResolutionOpenGLSurface: Bool {
        get { _wantsBestResolutionOpenGLSurface }
        set { _wantsBestResolutionOpenGLSurface = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/wantsdefaultclipping
    @MainActor open var wantsDefaultClipping: Bool { true }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/wantsextendeddynamicrangeopenglsurface
    @available(macOS 10.11, *)
    @MainActor open var wantsExtendedDynamicRangeOpenGLSurface: Bool {
        get { _wantsExtendedDynamicRangeOpenGLSurface }
        set { _wantsExtendedDynamicRangeOpenGLSurface = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/wantslayer
    @MainActor open var wantsLayer: Bool {
        get { _wantsLayer }
        set {
            if newValue && _layer == nil && !_layerIsHosted {
                _becomeLayerBacked()
                setNeedsDisplay(bounds)
            } else {
                _wantsLayer = newValue   // AppKit keeps the layer once created; turning this off is a no-op.
            }
        }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/wantsrestingtouches
    @MainActor open var wantsRestingTouches: Bool {
        get { _wantsRestingTouches }
        set { _wantsRestingTouches = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/wantsupdatelayer
    @MainActor open var wantsUpdateLayer: Bool { false }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/widthadjustlimit
    /// How far left a page break may move to keep a subview whole: a fraction of the page.
    @MainActor open var widthAdjustLimit: CGFloat { 0.2 }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/widthanchor
    @available(macOS 10.11, *)
    @MainActor open var widthAnchor: NSLayoutDimension { anchorDimension(.width) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/willopenmenu(_:with:)
    @available(macOS 10.11, *)
    /// Called before the view's contextual menu opens; the default does nothing.
    @MainActor open func willOpenMenu(_ menu: NSMenu, with event: NSEvent) { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/willremovesubview(_:)
    @MainActor open func willRemoveSubview(_ subview: NSView) { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/window
    @MainActor open var window: NSWindow? { _window }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/writeeps(inside:to:)
    @MainActor open func writeEPS(inside rect: NSRect, to pasteboard: NSPasteboard) { unimplemented("NSView.writeEPS(inside:to:) — no PostScript writer; use writePDF(inside:to:)") }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/writepdf(inside:to:)
    @MainActor open func writePDF(inside rect: NSRect, to pasteboard: NSPasteboard) {
        let data = dataWithPDF(inside: rect)
        _ = pasteboard.declareTypes([.pdf], owner: nil)
        _ = pasteboard.setData(data, forType: .pdf)
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsview/writingtoolscoordinator
    @available(macOS 15.2, *)
    /// Stored: Writing Tools are a macOS service, so nothing drives the coordinator.
    @MainActor open var writingToolsCoordinator: NSWritingToolsCoordinator? {
        get { _writingToolsCoordinator as? NSWritingToolsCoordinator }
        set { _writingToolsCoordinator = newValue }
    }
    // MARK: Accessibility (ADR-0013)
    //
    // Every answer is derived from the view's state unless one of the
    // `setAccessibility...` methods stored an override. Subclasses override the getters
    // for their roles and values; `NSAccessibility.swift` turns the answers into the
    // snapshot the platform seam hands to assistive technology.

    /// Values stored through the `setAccessibility...` methods.
    internal var _a11y: _NSAccessibilityOverrides {
        get { _accessibilityOverrides }
        set { _accessibilityOverrides = newValue }
    }
    /// Stable identity of the view in the platform accessibility tree.
    public var _accessibilityElementID: Int {
        if _accessibilityID == 0 { _accessibilityID = _NSAccessibilityIDs.next() }
        return _accessibilityID
    }
    /// Whether the value can be set by assistive technology (editable text, sliders, ...).
    @MainActor internal func _accessibilityValueIsSettable() -> Bool { false }
    /// Assistive technology sets a new value; the control applies it and sends its action.
    @MainActor internal func _accessibilitySetValue(_ value: PlatformAccessibilityValue) -> Bool { false }
    @MainActor internal func _accessibilityIsMultiline() -> Bool { false }
    @MainActor internal func _accessibilityAllowsMultipleSelection() -> Bool { false }
    /// Whether assistive technology may select this element (a table row, a collection
    /// view item): the nearest container that owns it answers.
    @MainActor internal func _accessibilityIsSelectable() -> Bool {
        var v = superview
        while let cur = v {
            if cur._accessibilityChildIsSelectable(self) { return true }
            v = cur.superview
        }
        return false
    }
    /// Container hooks: a view that owns selectable children (a collection view) says
    /// so, selects one when assistive technology presses it, and sets its selection.
    @MainActor internal func _accessibilityChildIsSelectable(_ view: NSView) -> Bool { false }
    @MainActor internal func _accessibilityChildPressed(_ view: NSView) -> Bool { false }
    @MainActor internal func _accessibilityChild(_ view: NSView, setSelected selected: Bool, extending: Bool) -> Bool? { nil }
    /// A press that the view itself does not answer goes to the container that owns it.
    @MainActor internal func _accessibilityPressThroughContainer() -> Bool {
        var v = superview
        while let cur = v {
            if cur._accessibilityChildPressed(self) { return true }
            v = cur.superview
        }
        return false
    }
    /// Assistive technology selects or deselects the element: the owning container
    /// runs its selection; otherwise the override is stored.
    @MainActor internal func _accessibilitySetSelected(_ selected: Bool, extending: Bool) -> Bool {
        var v = superview
        while let cur = v {
            if let handled = cur._accessibilityChild(self, setSelected: selected, extending: extending) { return handled }
            v = cur.superview
        }
        setAccessibilitySelected(selected)
        return true
    }
    /// The enclosing scroll view's clip view changed size (NSScrollView.tile).
    @MainActor internal func _clipViewDidResize() { }
    /// Expanded or collapsed (outline rows, disclosure triangles); nil when the element
    /// cannot expand.
    @MainActor internal func _accessibilityExpandedState() -> Bool? { nil }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsaccessibilityprotocol/isaccessibilityexpanded()
    open func isAccessibilityExpanded() -> Bool { MainActor.assumeIsolated { _accessibilityExpandedState() ?? false } }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsaccessibilityprotocol/setaccessibilityexpanded(_:)
    open func setAccessibilityExpanded(_ accessibilityExpanded: Bool) { }
    @MainActor internal func _accessibilityIsFocusable() -> Bool { acceptsFirstResponder && isAccessibilityEnabled() && !isHiddenOrHasHiddenAncestor }

    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsaccessibilityprotocol/isaccessibilityelement()
    ///
    /// A plain view is ignored (its subviews stand in for it); controls and views with a
    /// role are elements.
    open func isAccessibilityElement() -> Bool { _a11y.isElement ?? (_a11y.role != nil) }
    open func setAccessibilityElement(_ accessibilityElement: Bool) { _a11y.isElement = accessibilityElement; _accessibilityStructureChanged() }
    open func accessibilityRole() -> NSAccessibility.Role? { _a11y.role }
    open func setAccessibilityRole(_ accessibilityRole: NSAccessibility.Role?) { _a11y.role = accessibilityRole; _accessibilityStructureChanged() }
    open func accessibilitySubrole() -> NSAccessibility.Subrole? { _a11y.subrole }
    open func setAccessibilitySubrole(_ accessibilitySubrole: NSAccessibility.Subrole?) { _a11y.subrole = accessibilitySubrole }
    open func accessibilityRoleDescription() -> String? { _a11y.roleDescription }
    open func setAccessibilityRoleDescription(_ accessibilityRoleDescription: String?) { _a11y.roleDescription = accessibilityRoleDescription }
    open func accessibilityLabel() -> String? { _a11y.label }
    open func setAccessibilityLabel(_ accessibilityLabel: String?) { _a11y.label = accessibilityLabel; _accessibilityNameChanged() }
    open func accessibilityTitle() -> String? { _a11y.title }
    open func setAccessibilityTitle(_ accessibilityTitle: String?) { _a11y.title = accessibilityTitle; _accessibilityNameChanged() }
    open func accessibilityValue() -> Any? { _a11y.value }
    open func setAccessibilityValue(_ accessibilityValue: Any?) { _a11y.value = accessibilityValue; _a11y.hasValue = true; _accessibilityValueChanged() }
    open func accessibilityHelp() -> String? { _a11y.help ?? toolTip }
    open func setAccessibilityHelp(_ accessibilityHelp: String?) { _a11y.help = accessibilityHelp }
    open func accessibilityPlaceholderValue() -> String? { _a11y.placeholder }
    open func setAccessibilityPlaceholderValue(_ accessibilityPlaceholderValue: String?) { _a11y.placeholder = accessibilityPlaceholderValue }
    open func isAccessibilityEnabled() -> Bool { _a11y.isEnabled ?? true }
    open func setAccessibilityEnabled(_ accessibilityEnabled: Bool) { _a11y.isEnabled = accessibilityEnabled }
    /// `accessibilityHidden` views and their subtrees leave the tree, as hidden views do.
    open func isAccessibilityHidden() -> Bool { _a11y.isHidden }
    open func setAccessibilityHidden(_ accessibilityHidden: Bool) { _a11y.isHidden = accessibilityHidden; _accessibilityStructureChanged() }
    open func isAccessibilitySelected() -> Bool { _a11y.isSelected ?? false }
    open func setAccessibilitySelected(_ accessibilitySelected: Bool) { _a11y.isSelected = accessibilitySelected }
    /// The frame in screen coordinates (window content coordinates before the view is
    /// in a window).
    open func accessibilityFrame() -> NSRect {
        if let f = _a11y.frame { return f }
        let inWindow = convert(bounds, to: nil)
        return window?.convertToScreen(inWindow) ?? inWindow
    }
    open func setAccessibilityFrame(_ accessibilityFrame: NSRect) { _a11y.frame = accessibilityFrame }
    /// The nearest ancestor that is an element, else the window.
    open func accessibilityParent() -> Any? {
        if let p = _a11y.parent { return p }
        var v = superview
        while let cur = v { if cur.isAccessibilityElement() { return cur }; v = cur.superview }
        return window
    }
    open func setAccessibilityParent(_ accessibilityParent: Any?) { _a11y.parent = accessibilityParent }
    /// The subviews that are elements, with ignored subviews replaced by their own
    /// children, in subview order. Hidden subviews are left out.
    open func accessibilityChildren() -> [Any]? {
        if let c = _a11y.children { return c }
        var out: [Any] = []
        for s in subviews where !s.isHidden && !s.isAccessibilityHidden() {
            if s.isAccessibilityElement() { out.append(s) } else if let c = s.accessibilityChildren() { out.append(contentsOf: c) }
        }
        return out
    }
    open func setAccessibilityChildren(_ accessibilityChildren: [Any]?) { _a11y.children = accessibilityChildren; _accessibilityStructureChanged() }
    open func accessibilityVisibleChildren() -> [Any]? { accessibilityChildren() }
    open func accessibilityChildrenInNavigationOrder() -> [any NSAccessibilityElementProtocol]? { accessibilityChildren()?.compactMap { $0 as? any NSAccessibilityElementProtocol } }
    open func accessibilityWindow() -> Any? { window }
    open func accessibilityTopLevelUIElement() -> Any? { window }
    /// Keyboard focus: the view is the window's first responder (or its field editor is).
    open func isAccessibilityFocused() -> Bool {
        guard let w = window, let r = w.firstResponder as? NSView else { return false }
        return r === self || r._accessibilityFocusTarget === self
    }
    /// Moves keyboard focus to the view (`true`) or away from it.
    open func setAccessibilityFocused(_ accessibilityFocused: Bool) {
        guard let w = window else { return }
        if accessibilityFocused { _ = w.makeFirstResponder(self) } else if isAccessibilityFocused() { _ = w.makeFirstResponder(nil) }
    }
    // Requirement of NSAccessibilityElementProtocol
    open func accessibilityIdentifier() -> String { _a11y.identifier ?? identifier?.rawValue ?? "" }
    open func setAccessibilityIdentifier(_ accessibilityIdentifier: String?) { _a11y.identifier = accessibilityIdentifier }
    open func accessibilityMinValue() -> Any? { _a11y.minValue }
    open func setAccessibilityMinValue(_ accessibilityMinValue: Any?) { _a11y.minValue = accessibilityMinValue }
    open func accessibilityMaxValue() -> Any? { _a11y.maxValue }
    open func setAccessibilityMaxValue(_ accessibilityMaxValue: Any?) { _a11y.maxValue = accessibilityMaxValue }
    /// The index among the siblings of the same kind (rows in a table); -1 when the view
    /// has none.
    open func accessibilityIndex() -> Int { _a11y.index ?? -1 }
    open func setAccessibilityIndex(_ accessibilityIndex: Int) { _a11y.index = accessibilityIndex }
    open func accessibilitySelectedTextRange() -> NSRange { NSRange(location: NSNotFound, length: 0) }
    open func accessibilityActivationPoint() -> NSPoint { let f = accessibilityFrame(); return NSPoint(x: f.midX, y: f.midY) }
    open func accessibilityPerformPress() -> Bool { false }
    open func accessibilityPerformIncrement() -> Bool { false }
    open func accessibilityPerformDecrement() -> Bool { false }
    open func accessibilityPerformShowMenu() -> Bool { false }
    open func accessibilityPerformConfirm() -> Bool { false }
    open func accessibilityPerformCancel() -> Bool { false }
    open func accessibilityPerformPick() -> Bool { false }
    open func accessibilityPerformRaise() -> Bool { false }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsaccessibilityprotocol/accessibilitycustomactions()
    open func accessibilityCustomActions() -> [NSAccessibilityCustomAction]? { _a11y.customActions }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsaccessibilityprotocol/setaccessibilitycustomactions(_:)
    open func setAccessibilityCustomActions(_ accessibilityCustomActions: [NSAccessibilityCustomAction]?) {
        _a11y.customActions = accessibilityCustomActions
        // UI Automation shows them as child buttons: the element's children changed.
        if window != nil { _accessibilityNotify(.structure(_accessibilityElementID)) }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsaccessibilityprotocol/accessibilitycustomrotors()
    /// Stored for assistive technology; UI Automation and AT-SPI do not navigate rotors yet
    /// (ADR-0037, ROADMAP accessibility follow-ups).
    open func accessibilityCustomRotors() -> [NSAccessibilityCustomRotor] { _a11y.customRotors }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsaccessibilityprotocol/setaccessibilitycustomrotors(_:)
    open func setAccessibilityCustomRotors(_ accessibilityCustomRotors: [NSAccessibilityCustomRotor]) { _a11y.customRotors = accessibilityCustomRotors }
}


// MARK: - Core Animation delegate and host

extension NSView: CALayerDelegate, CALayerHost, _CALayerContentHinting {
    public var _layerDrawsNoContent: Bool { _drawsNoLayerContent }

    /// The backing layer asks the view to draw; `ctx` is in the view's bounds space.
    public func draw(_ layer: CALayer, in ctx: CGContext) {
        guard layer === _layer, !_layerIsHosted else { return }
        let gc = NSGraphicsContext(cgContext: ctx, flipped: isFlipped)
        let previous = NSGraphicsContext.current
        NSGraphicsContext.current = gc
        let previousAppearance = NSAppearance.current
        NSAppearance.current = _drawingAppearance
        viewWillDraw()
        let b = bounds
        if wantsDefaultClipping { ctx.clip(to: b) }
        // The dirty rect is what the context lets through, as AppKit's: a host rasterising
        // only the visible part of a tall document hands that part, not the whole.
        let clipBox = ctx.boundingBoxOfClipPath.intersection(b)
        let dirty = clipBox.isNull || clipBox.isEmpty || clipBox.width > 1e9 ? b : clipBox
        _dirtyRect = dirty
        NSView._drawObserver?(self)
        // A layer-backed view is entered through its layer, not `_displayHierarchy`: count it
        // entered too, so a walk never reports more views drawn than entered.
        NSView._paintViewsVisited &+= 1
        NSView._paintViewsDrawn &+= 1
        if wantsUpdateLayer { updateLayer() } else { draw(dirty) }
        _dirtyRect = nil
        NSAppearance.current = previousAppearance
        NSGraphicsContext.current = previous
        _needsDisplay = false
    }

    public func display(_ layer: CALayer) {
        layer._displayDefault()
    }

    public func layoutSublayers(of layer: CALayer) {
        if layer === _layer { layoutSubtreeIfNeeded() }
    }

    /// AppKit suppresses implicit animations on backing layers unless the current
    /// NSAnimationContext allows them.
    public func action(for layer: CALayer, forKey event: String) -> (any CAAction)? {
        NSAnimationContext.current.allowsImplicitAnimation ? nil : NSNull()
    }

    public func layerHostIsOnScreen(_ root: CALayer) -> Bool { _window?.isVisible == true && !isHiddenOrHasHiddenAncestor }
    public var _layerHostDescription: String {
        "\(type(of: self)) in \(_window.map { "'\($0.title)' visible \($0.isVisible)" } ?? "no window")\(isHiddenOrHasHiddenAncestor ? " hidden" : "")"
    }

    public func layerNeedsDisplay(_ root: CALayer, in rect: CGRect?) {
        guard root === _layer else { return }
        if let w = _window, w._hostsLayersNatively {
            w._setLayerSceneNeedsCommit()
            return
        }
        if NSView._viewMarksLayerChange { return }
        if let r = rect, let sup = _superview {
            sup.setNeedsDisplay(r.intersection(_frame))
        } else {
            setNeedsDisplay(bounds)
        }
    }

    /// A layer inside this view's tree changed what it covers: only that area repaints
    /// (before, any sublayer's geometry change repainted the whole root host in software).
    public func layerNeedsDisplay(_ root: CALayer, inRootBounds rect: CGRect) {
        guard root === _layer else { return }
        if let w = _window, w._hostsLayersNatively {
            w._setLayerSceneNeedsCommit()
            return
        }
        if NSView._viewMarksLayerChange { return }
        setNeedsDisplay(rect)
    }
}

/// One `lockFocus`: the view, the context it replaced, the context drawn into and, for
/// focus outside a draw pass, the offscreen surface.
@MainActor
internal struct _NSFocusEntry {
    let view: NSView
    let previous: NSGraphicsContext?
    let context: CGContext
    let surface: PlatformOffscreenSurface?
}

/// The dragging source of `NSView.dragFile`: files copy anywhere.
@MainActor
internal final class _NSFileDragSource: NSObject, NSDraggingSource {
    static let shared = _NSFileDragSource()
    func draggingSession(_ session: NSDraggingSession, sourceOperationMaskFor context: NSDraggingContext) -> NSDragOperation { [.copy, .link, .generic] }
}
