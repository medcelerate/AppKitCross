// NSScrollView (hand-written; seeded from the generated stub, see tools/apigen)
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
/// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview
@MainActor open class NSScrollView: NSView, NSTextFinderBarContainer {
    // MARK: Storage
    private var _contentView: NSClipView
    private var _verticalScroller: NSScroller? = nil
    private var _horizontalScroller: NSScroller? = nil
    private var _hasVerticalScroller = false
    private var _hasHorizontalScroller = false
    private var _autohidesScrollers = true
    private var _borderType: NSBorderType = .noBorder
    private var _drawsBackground = true
    private var _backgroundColor: NSColor = .controlBackgroundColor
    private var _verticalLineScroll: CGFloat = 10
    private var _horizontalLineScroll: CGFloat = 10
    private var _verticalPageScroll: CGFloat = 10
    private var _horizontalPageScroll: CGFloat = 10
    private var _scrollerStyle: NSScroller.Style = .legacy
    /// The app set `scrollerStyle`; otherwise the style follows the content (below).
    private var _scrollerStyleIsSet = false
    /// Overlay scrollers are on screen (scrolling just happened); they fade out after.
    private var _overlayRevealed = false
    private var _overlayFadeGeneration = 0
    /// The scrollers the content needs, from the last tile (overlay scrollers may be
    /// hidden while needed).
    private var _scrollersNeeded = (vertical: false, horizontal: false)
    private var _lastReflectedOrigin: NSPoint?
    private var _scrollerKnobStyle: NSScroller.KnobStyle = .default
    private var _contentInsets = NSEdgeInsets()
    private var _scrollerInsets = NSEdgeInsets()
    private var _automaticallyAdjustsContentInsets = true
    private var _scrollsDynamically = true
    private var _usesPredominantAxisScrolling = true
    private var _verticalScrollElasticity: NSScrollView.Elasticity = .automatic
    private var _horizontalScrollElasticity: NSScrollView.Elasticity = .automatic
    private var _magnification: CGFloat = 1
    private var _allowsMagnification = false
    private var _minMagnification: CGFloat = 0.25
    private var _maxMagnification: CGFloat = 4
    private var _rulersVisible = false
    private var _hasVerticalRuler = false
    private var _hasHorizontalRuler = false
    private var _findBarPosition: NSScrollView.FindBarPosition = .aboveContent
    private var _findBarView: NSView? = nil
    private var _documentCursor: NSCursor? = nil
    private var _tiling = false

    private static let scrollerAction = Selector(("_scrollerChanged:"))

    @MainActor open override var isOpaque: Bool { _drawsBackground }
    /// Without a background or a border the scroll view draws nothing: no layer content.
    @MainActor open override var _drawsNoLayerContent: Bool { !_drawsBackground && _borderType == .noBorder }

    private var _borderInset: CGFloat {
        switch _borderType {
        case .noBorder: return 0
        case .lineBorder: return 1
        default: return 2
        }
    }

    @MainActor private func _makeScroller(horizontal: Bool) -> NSScroller {
        let style = _effectiveScrollerStyle
        let w = NSScroller.scrollerWidth(for: .regular, scrollerStyle: style)
        let s = NSScroller(frame: horizontal ? NSRect(x: 0, y: 0, width: 100, height: w) : NSRect(x: 0, y: 0, width: w, height: 100))
        s.scrollerStyle = style
        s.target = self
        s.action = NSScrollView.scrollerAction
        addSubview(s)
        return s
    }

    @MainActor private func _scrollerChanged(_ scroller: NSScroller) {
        let clip = _contentView
        let doc = clip.documentRect
        var origin = clip.bounds.origin
        let v = CGFloat(min(max(scroller.doubleValue, 0), 1))
        if scroller === _horizontalScroller {
            origin.x = doc.minX + v * max(0, doc.width - clip.bounds.width)
        } else {
            let range = max(0, doc.height - clip.bounds.height)
            origin.y = clip.isFlipped ? doc.minY + v * range : doc.maxY - clip.bounds.height - v * range
        }
        clip.scroll(to: origin)
    }

    @MainActor open override func draw(_ dirtyRect: NSRect) {
        if _drawsBackground {
            _backgroundColor.setFill()
            NSBezierPath.fill(dirtyRect)
        }
        switch _borderType {
        case .lineBorder, .bezelBorder, .grooveBorder:
            NSColor.separatorColor.setStroke()
            NSBezierPath.stroke(bounds.insetBy(dx: 0.5, dy: 0.5))
        default: break
        }
    }

    @MainActor open override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        tile()
    }

    /// Joining SwiftUI content (or leaving it) can change the scroller style in force.
    @MainActor open override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if !_scrollerStyleIsSet, (_verticalScroller ?? _horizontalScroller)?.scrollerStyle != _effectiveScrollerStyle { tile() }
    }

    /// Scrolls so that `rect` (in document coordinates) is visible.
    @MainActor internal func _scrollToVisible(_ rect: NSRect) {
        let clip = _contentView
        let visible = clip.documentVisibleRect
        var o = clip.bounds.origin
        if rect.minX < visible.minX { o.x -= visible.minX - rect.minX } else if rect.maxX > visible.maxX { o.x += rect.maxX - visible.maxX }
        if rect.minY < visible.minY { o.y -= visible.minY - rect.minY } else if rect.maxY > visible.maxY { o.y += rect.maxY - visible.maxY }
        clip.scroll(to: o)
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/init(coder:)
    public required init?(coder: NSCoder) {
        _contentView = NSClipView(frame: .zero)
        super.init(coder: coder)
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/init(frame:)
    @MainActor public override init(frame frameRect: NSRect) {
        _contentView = NSClipView(frame: NSRect(origin: .zero, size: frameRect.size))
        super.init(frame: frameRect)
        addSubview(_contentView)
        setActionHandler(for: NSScrollView.scrollerAction) { [weak self] sender in
            if let s = sender as? NSScroller { self?._scrollerChanged(s) }
        }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/addfloatingsubview(_:for:)
    @MainActor open func addFloatingSubview(_ view: NSView, for axis: NSEvent.GestureAxis) { addSubview(view) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/allowsmagnification
    @MainActor open var allowsMagnification: Bool {
        get { _allowsMagnification }
        set { _allowsMagnification = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/autohidesscrollers
    @MainActor open var autohidesScrollers: Bool {
        get { _autohidesScrollers }
        set { _autohidesScrollers = newValue; tile() }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/automaticallyadjustscontentinsets
    @available(macOS 10.10, *)
    @MainActor open var automaticallyAdjustsContentInsets: Bool {
        get { _automaticallyAdjustsContentInsets }
        set { _automaticallyAdjustsContentInsets = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/backgroundcolor
    @MainActor open var backgroundColor: NSColor {
        get { _backgroundColor }
        set { _backgroundColor = newValue; _contentView.backgroundColor = newValue; needsDisplay = true }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/bordertype
    @MainActor open var borderType: NSBorderType {
        get { _borderType }
        set { _borderType = newValue; tile() }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/contentinsets
    @available(macOS 10.10, *)
    @MainActor open var contentInsets: NSEdgeInsets {
        get { _contentInsets }
        set { _contentInsets = newValue; tile() }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/contentsize
    @MainActor open var contentSize: NSSize { _contentView.bounds.size }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/contentsize(forframesize:horizontalscrollerclass:verticalscrollerclass:bordertype:controlsize:scrollerstyle:)
    @MainActor public class func contentSize(forFrameSize fSize: NSSize, horizontalScrollerClass: AnyClass?, verticalScrollerClass: AnyClass?, borderType type: NSBorderType, controlSize: NSControl.ControlSize, scrollerStyle: NSScroller.Style) -> NSSize {
        let inset: CGFloat = type == .noBorder ? 0 : (type == .lineBorder ? 1 : 2)
        let w = NSScroller.scrollerWidth(for: controlSize, scrollerStyle: scrollerStyle)
        return NSSize(width: fSize.width - 2 * inset - (verticalScrollerClass != nil ? w : 0), height: fSize.height - 2 * inset - (horizontalScrollerClass != nil ? w : 0))
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/contentview
    @MainActor open var contentView: NSClipView {
        get { _contentView }
        set {
            let doc = _contentView.documentView
            _contentView.removeFromSuperview()
            _contentView = newValue
            addSubview(newValue)
            if newValue.documentView == nil { newValue.documentView = doc }
            tile()
        }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/didendlivemagnifynotification
    static public var didEndLiveMagnifyNotification: NSNotification.Name { NSNotification.Name(rawValue: "NSScrollViewDidEndLiveMagnifyNotification") }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/didendlivescrollnotification
    static public var didEndLiveScrollNotification: NSNotification.Name { NSNotification.Name(rawValue: "NSScrollViewDidEndLiveScrollNotification") }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/didlivescrollnotification
    static public var didLiveScrollNotification: NSNotification.Name { NSNotification.Name(rawValue: "NSScrollViewDidLiveScrollNotification") }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/documentcursor
    @MainActor open var documentCursor: NSCursor? {
        get { _documentCursor }
        set { _documentCursor = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/documentview
    @MainActor open var documentView: NSView? {
        get { _contentView.documentView }
        set { _contentView.documentView = newValue; tile() }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/documentvisiblerect
    @MainActor open var documentVisibleRect: NSRect { _contentView.documentVisibleRect }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/drawsbackground
    /// The clip view follows, as AppKit's does: a scroll view that draws no background is
    /// transparent all the way down to its document (a SwiftUI ScrollView over a page
    /// colour; the clip view's own white hid every grouped Form card).
    @MainActor open var drawsBackground: Bool {
        get { _drawsBackground }
        set { _drawsBackground = newValue; _contentView.drawsBackground = newValue; needsDisplay = true }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/findbarposition
    @MainActor open var findBarPosition: NSScrollView.FindBarPosition {
        get { _findBarPosition }
        set { _findBarPosition = newValue; tile() }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/flashscrollers()
    /// Overlay scrollers appear and fade out again; legacy scrollers are always shown.
    @MainActor open func flashScrollers() { _revealOverlayScrollers() }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/framesize(forcontentsize:horizontalscrollerclass:verticalscrollerclass:bordertype:controlsize:scrollerstyle:)
    @MainActor public class func frameSize(forContentSize cSize: NSSize, horizontalScrollerClass: AnyClass?, verticalScrollerClass: AnyClass?, borderType type: NSBorderType, controlSize: NSControl.ControlSize, scrollerStyle: NSScroller.Style) -> NSSize {
        let inset: CGFloat = type == .noBorder ? 0 : (type == .lineBorder ? 1 : 2)
        let w = NSScroller.scrollerWidth(for: controlSize, scrollerStyle: scrollerStyle)
        return NSSize(width: cSize.width + 2 * inset + (verticalScrollerClass != nil ? w : 0), height: cSize.height + 2 * inset + (horizontalScrollerClass != nil ? w : 0))
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/hashorizontalruler
    @MainActor open var hasHorizontalRuler: Bool {
        get { _hasHorizontalRuler }
        set {
            _hasHorizontalRuler = newValue
            if newValue, _horizontalRuler == nil { _horizontalRuler = _makeRuler(.horizontalRuler) }
            _installRulers()
        }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/hashorizontalscroller
    @MainActor open var hasHorizontalScroller: Bool {
        get { _hasHorizontalScroller }
        set {
            _hasHorizontalScroller = newValue
            if newValue, _horizontalScroller == nil { _horizontalScroller = _makeScroller(horizontal: true) }
            tile()
        }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/hasverticalruler
    @MainActor open var hasVerticalRuler: Bool {
        get { _hasVerticalRuler }
        set {
            _hasVerticalRuler = newValue
            if newValue, _verticalRuler == nil { _verticalRuler = _makeRuler(.verticalRuler) }
            _installRulers()
        }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/hasverticalscroller
    @MainActor open var hasVerticalScroller: Bool {
        get { _hasVerticalScroller }
        set {
            _hasVerticalScroller = newValue
            if newValue, _verticalScroller == nil { _verticalScroller = _makeScroller(horizontal: false) }
            tile()
        }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/horizontallinescroll
    @MainActor open var horizontalLineScroll: CGFloat {
        get { _horizontalLineScroll }
        set { _horizontalLineScroll = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/horizontalpagescroll
    @MainActor open var horizontalPageScroll: CGFloat {
        get { _horizontalPageScroll }
        set { _horizontalPageScroll = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/horizontalrulerview
    @MainActor open var horizontalRulerView: NSRulerView? {
        get {
            if _hasHorizontalRuler, _horizontalRuler == nil { _horizontalRuler = _makeRuler(.horizontalRuler) }
            return _horizontalRuler
        }
        set {
            if _horizontalRuler !== newValue { _horizontalRuler?.removeFromSuperview() }
            _horizontalRuler = newValue
            newValue?.scrollView = self
            _installRulers()
        }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/horizontalscrollelasticity
    @MainActor open var horizontalScrollElasticity: NSScrollView.Elasticity {
        get { _horizontalScrollElasticity }
        set { _horizontalScrollElasticity = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/horizontalscroller
    @MainActor open var horizontalScroller: NSScroller? {
        get { _horizontalScroller }
        set { _horizontalScroller?.removeFromSuperview(); _horizontalScroller = newValue; if let s = newValue { s.target = self; s.action = NSScrollView.scrollerAction; addSubview(s) }; tile() }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/linescroll
    @MainActor open var lineScroll: CGFloat {
        get { _verticalLineScroll }
        set { _verticalLineScroll = newValue; _horizontalLineScroll = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/magnification
    @MainActor open var magnification: CGFloat {
        get { _magnification }
        set { _magnification = min(max(newValue, _minMagnification), _maxMagnification) }   // Applied in Milestone 4 with layer transforms.
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/magnify(tofit:)
    @MainActor open func magnify(toFit rect: NSRect) { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/maxmagnification
    @MainActor open var maxMagnification: CGFloat {
        get { _maxMagnification }
        set { _maxMagnification = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/minmagnification
    @MainActor open var minMagnification: CGFloat {
        get { _minMagnification }
        set { _minMagnification = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/pagescroll
    @MainActor open var pageScroll: CGFloat {
        get { _verticalPageScroll }
        set { _verticalPageScroll = newValue; _horizontalPageScroll = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/reflectscrolledclipview(_:)
    @MainActor open override func reflectScrolledClipView(_ cView: NSClipView) {
        guard cView === _contentView else { return }
        if let header = _headerView, header.bounds.minX != cView.bounds.minX {
            header.setBoundsOrigin(NSPoint(x: cView.bounds.minX, y: 0))
            header.needsDisplay = true
        }
        let doc = cView.documentRect
        let b = cView.bounds
        if _rulersVisible {
            if _hasHorizontalRuler { _horizontalRuler?.needsDisplay = true }
            if _hasVerticalRuler { _verticalRuler?.needsDisplay = true }
        }
        // The scrollers repaint only when their knob moved or resized (each layout pass
        // reflects the clip view, usually with nothing changed).
        if let v = _verticalScroller {
            let range = max(0, doc.height - b.height)
            let proportion = doc.height > 0 ? min(1, b.height / doc.height) : 1
            if v.knobProportion != proportion { v.knobProportion = proportion }
            let fromTop = cView.isFlipped ? b.minY - doc.minY : doc.maxY - b.maxY
            let value = range > 0 ? Double(min(max(fromTop / range, 0), 1)) : 0
            if v.doubleValue != value { v.doubleValue = value }
        }
        if let h = _horizontalScroller {
            let range = max(0, doc.width - b.width)
            let proportion = doc.width > 0 ? min(1, b.width / doc.width) : 1
            if h.knobProportion != proportion { h.knobProportion = proportion }
            let value = range > 0 ? Double(min(max((b.minX - doc.minX) / range, 0), 1)) : 0
            if h.doubleValue != value { h.doubleValue = value }
        }
        let style = _effectiveScrollerStyle
        if _autohidesScrollers && !_tiling {
            let w = style == .overlay ? 0 : NSScroller.scrollerWidth(for: .regular, scrollerStyle: style)
            let needV = _hasVerticalScroller && doc.height > bounds.height - 2 * _borderInset
            let needH = _hasHorizontalScroller && doc.width > bounds.width - 2 * _borderInset - (needV ? w : 0)
            if style == .overlay {
                if needV != _scrollersNeeded.vertical || needH != _scrollersNeeded.horizontal { tile() }
            } else if needV != !(_verticalScroller?.isHidden ?? true) || needH != !(_horizontalScroller?.isHidden ?? true) { tile() }
        }
        // Overlay scrollers appear while the content scrolls (the first reflection only
        // records where it starts).
        if let last = _lastReflectedOrigin, last != b.origin, style == .overlay { _revealOverlayScrollers() }
        _lastReflectedOrigin = b.origin
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/rulerviewclass
    @MainActor class public var rulerViewClass: AnyClass! {
        get { _rulerViewClass }
        set { _rulerViewClass = newValue ?? NSRulerView.self }
    }
    private static var _rulerViewClass: AnyClass = NSRulerView.self
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/rulersvisible
    @MainActor open var rulersVisible: Bool {
        get { _rulersVisible }
        set { _rulersVisible = newValue; _installRulers() }
    }

    // MARK: Rulers (ADR-0034)

    private var _horizontalRuler: NSRulerView? = nil
    private var _verticalRuler: NSRulerView? = nil

    /// A ruler of `rulerViewClass`. Swift cannot call a non-required initialiser through a
    /// metatype, so a subclass set there cannot be instantiated by the scroll view; set the
    /// ruler with `horizontalRulerView`/`verticalRulerView` instead.
    private func _makeRuler(_ orientation: NSRulerView.Orientation) -> NSRulerView {
        guard NSScrollView._rulerViewClass == NSRulerView.self else {
            unimplemented("NSScrollView.rulerViewClass set to a subclass of NSRulerView")
        }
        return NSRulerView(scrollView: self, orientation: orientation)
    }

    /// The rulers shown are subviews; hidden ones are not.
    private func _installRulers() {
        for (ruler, has) in [(_horizontalRuler, _hasHorizontalRuler), (_verticalRuler, _hasVerticalRuler)] {
            guard let ruler else { continue }
            let shown = _rulersVisible && has
            if shown, ruler.superview !== self { addSubview(ruler) }
            if !shown, ruler.superview === self { ruler.removeFromSuperview() }
        }
        tile()
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/scrollwheel(with:)
    @MainActor open override func scrollWheel(with event: NSEvent) {
        let clip = _contentView
        var dx = event.scrollingDeltaX, dy = event.scrollingDeltaY
        if event._scrollsByPage {
            // Windows' "one screen at a time" wheel setting: a notch is a page, the visible
            // size less the page scroll (a line of context stays), as Page Down moves.
            dx *= max(1, clip.bounds.width - _horizontalPageScroll)
            dy *= max(1, clip.bounds.height - _verticalPageScroll)
        } else if !event.hasPreciseScrollingDeltas { dx *= _horizontalLineScroll; dy *= _verticalLineScroll }
        if _usesPredominantAxisScrolling { if abs(dx) > abs(dy) { dy = 0 } else { dx = 0 } }
        var o = clip.bounds.origin
        o.x -= dx
        o.y += clip.isFlipped ? -dy : dy
        let before = clip.bounds.origin
        clip.scroll(to: o)
        if clip.bounds.origin == before { super.scrollWheel(with: event) }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/scrollerinsets
    @available(macOS 10.10, *)
    @MainActor open var scrollerInsets: NSEdgeInsets {
        get { _scrollerInsets }
        set { _scrollerInsets = newValue; tile() }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/scrollerknobstyle
    @MainActor open var scrollerKnobStyle: NSScroller.KnobStyle {
        get { _scrollerKnobStyle }
        set { _scrollerKnobStyle = newValue; _verticalScroller?.knobStyle = newValue; _horizontalScroller?.knobStyle = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/scrollerstyle
    /// Unless the app sets it, a scroll view showing SwiftUI content (inside an
    /// NSHostingView: a List, Table or ScrollView) takes `NSScroller.preferredScrollerStyle`,
    /// overlay scrollers hidden until the content scrolls, as on a Mac with a trackpad; an
    /// AppKit scroll view keeps legacy scrollers. Setting `.legacy` (or `.overlay`) wins.
    @MainActor open var scrollerStyle: NSScroller.Style {
        get { _effectiveScrollerStyle }
        set { _scrollerStyle = newValue; _scrollerStyleIsSet = true; tile() }
    }

    /// The style in force: the app's, else overlay for SwiftUI-hosted content.
    @MainActor internal var _effectiveScrollerStyle: NSScroller.Style {
        if _scrollerStyleIsSet { return _scrollerStyle }
        // The macOS control look (ADR-0051): every scroll view's scrollers overlay the content.
        if _NSControlStyle.macControls { return .overlay }
        var v = superview
        while let s = v {
            if s is NSHostingRootHost { return NSScroller.preferredScrollerStyle }
            v = s.superview
        }
        return _scrollerStyle
    }

    /// How long overlay scrollers stay after the last scroll before fading (tests shorten it).
    internal static var _overlayHoldInterval: TimeInterval = 0.8
    /// The fade: this many steps, this far apart.
    private static let _overlayFadeSteps = 6
    private static let _overlayFadeStepInterval: TimeInterval = 1.0 / 30

    /// `APPKITWIN_TRACE_SCROLLERS=1` logs each overlay step (a pill that never shows, or
    /// never goes, on a platform without a debugger to hand).
    nonisolated(unsafe) private static let _traceScrollers: Bool = {
        guard let v = ProcessInfo.processInfo.environment["APPKITWIN_TRACE_SCROLLERS"], !v.isEmpty, v != "0" else { return false }
        return true
    }()
    @MainActor private func _traceOverlay(_ what: String) {
        guard NSScrollView._traceScrollers else { return }
        let doc = _contentView.documentView.map { String(describing: type(of: $0)) } ?? "no document"
        let v = _verticalScroller.map { "v \($0.isHidden ? "hidden" : "shown") alpha \(String(format: "%.2f", $0.alphaValue)) \($0.frame)" } ?? "no v"
        let h = _horizontalScroller.map { "h \($0.isHidden ? "hidden" : "shown") alpha \(String(format: "%.2f", $0.alphaValue)) \($0.frame)" } ?? "no h"
        fputs("[scrollers] overlay \(what) \(doc) origin \(_contentView.bounds.origin) \(v) \(h)\n", stderr)
    }

    /// Shows the overlay scrollers the content needs and starts their fade-out clock again.
    @MainActor private func _revealOverlayScrollers() {
        guard _effectiveScrollerStyle == .overlay else { return }
        _overlayRevealed = true
        _overlayFadeGeneration += 1
        _applyOverlayVisibility(alpha: 1)
        _traceOverlay("shown")
        let generation = _overlayFadeGeneration
        Timer.scheduledTimer(withTimeInterval: NSScrollView._overlayHoldInterval, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?._fadeOverlayScrollers(generation: generation, step: 1) }
        }
    }

    @MainActor private func _fadeOverlayScrollers(generation: Int, step: Int) {
        guard generation == _overlayFadeGeneration, _overlayRevealed else { return }
        // A knob being dragged stays.
        if [_verticalScroller, _horizontalScroller].contains(where: { $0?.hitPart == .knob }) {
            Timer.scheduledTimer(withTimeInterval: NSScrollView._overlayHoldInterval, repeats: false) { [weak self] _ in
                MainActor.assumeIsolated { self?._fadeOverlayScrollers(generation: generation, step: 1) }
            }
            return
        }
        let steps = NSScrollView._overlayFadeSteps
        if step >= steps {
            _overlayRevealed = false
            _applyOverlayVisibility(alpha: 1)
            _traceOverlay("hidden")
            return
        }
        _applyOverlayVisibility(alpha: 1 - CGFloat(step) / CGFloat(steps))
        if step == 1 { _traceOverlay("fading") }
        Timer.scheduledTimer(withTimeInterval: NSScrollView._overlayFadeStepInterval, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?._fadeOverlayScrollers(generation: generation, step: step + 1) }
        }
    }

    /// Overlay scrollers are shown while revealed and needed, at `alpha`.
    @MainActor private func _applyOverlayVisibility(alpha: CGFloat) {
        guard _effectiveScrollerStyle == .overlay else { return }
        for (scroller, needed) in [(_verticalScroller, _scrollersNeeded.vertical), (_horizontalScroller, _scrollersNeeded.horizontal)] {
            guard let scroller else { continue }
            let shown = needed && _overlayRevealed
            if scroller.isHidden != !shown { scroller.isHidden = !shown }
            // A hidden scroller is made whole again for the next reveal.
            let a = shown ? alpha : 1
            if scroller.alphaValue != a { scroller.alphaValue = a; if shown { scroller.needsDisplay = true } }
        }
    }

    /// The overlay scrollers are on screen (tests).
    internal var _overlayScrollersRevealed: Bool { _overlayRevealed }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/scrollsdynamically
    @MainActor open var scrollsDynamically: Bool {
        get { _scrollsDynamically }
        set { _scrollsDynamically = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/setmagnification(_:centeredat:)
    @MainActor open func setMagnification(_ magnification: CGFloat, centeredAt point: NSPoint) { self.magnification = magnification }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/tile()
    @MainActor open func tile() {
        guard !_tiling else { return }
        _tiling = true
        defer { _tiling = false }
        let inset = _borderInset
        var content = bounds.insetBy(dx: inset, dy: inset)
        // A scroll view smaller than its border (a collapsed or minimised window) must not
        // produce the null rect's infinities.
        if content.isNull || content.width < 0 || content.height < 0 {
            content = NSRect(x: bounds.minX + min(inset, bounds.width / 2), y: bounds.minY + min(inset, bounds.height / 2), width: 0, height: 0)
        }
        // The horizontal ruler takes the top strip across the whole width (over the vertical
        // ruler's corner); the vertical ruler the left strip below it.
        if _rulersVisible, _hasHorizontalRuler, let ruler = _horizontalRuler {
            let h = ruler.requiredThickness
            ruler.frame = NSRect(x: content.minX, y: isFlipped ? content.minY : content.maxY - h, width: content.width, height: h)
            content.size.height = max(0, content.height - h)
            if isFlipped { content.origin.y += h }
        }
        if _rulersVisible, _hasVerticalRuler, let ruler = _verticalRuler {
            let w = ruler.requiredThickness
            ruler.frame = NSRect(x: content.minX, y: content.minY, width: w, height: content.height)
            content.origin.x += w
            content.size.width = max(0, content.width - w)
        }
        // The find bar takes a strip above (or below) the content.
        if _isFindBarVisible, let bar = _findBarView {
            let h = max(0, bar.intrinsicContentSize.height > 0 ? bar.intrinsicContentSize.height : bar.frame.height)
            let below = _findBarPosition == .belowContent
            let barAtMinY = below ? !isFlipped : isFlipped
            bar.frame = NSRect(x: content.minX, y: barAtMinY ? content.minY : content.maxY - h, width: content.width, height: h)
            content.size.height = max(0, content.height - h)
            if barAtMinY { content.origin.y += h }
        }
        // A table's header sits above the content, scrolling horizontally with it.
        let header = (_contentView.documentView as? NSTableView)?.headerView
        if let stale = _headerView, stale !== header { stale.removeFromSuperview() }
        _headerView = header
        if let header {
            if header.superview !== self { addSubview(header) }
            let h = header.intrinsicContentSize.height
            header.frame = NSRect(x: content.minX, y: isFlipped ? content.minY : content.maxY - h, width: content.width, height: h)
            content.size.height = max(0, content.height - h)
            if isFlipped { content.origin.y += h }
        }
        let doc = _contentView.documentRect
        let style = _effectiveScrollerStyle
        let overlay = style == .overlay
        let w = NSScroller.scrollerWidth(for: .regular, scrollerStyle: style)
        // Overlay scrollers float over the content and take none of its room.
        let room = overlay ? 0 : w
        var showV = _hasVerticalScroller, showH = _hasHorizontalScroller
        if _autohidesScrollers {
            // Two passes: showing one scroller can make the other necessary.
            showV = _hasVerticalScroller && doc.height > content.height
            showH = _hasHorizontalScroller && doc.width > content.width - (showV ? room : 0)
            showV = _hasVerticalScroller && doc.height > content.height - (showH ? room : 0)
        }
        _scrollersNeeded = (showV, showH)
        for s in [_verticalScroller, _horizontalScroller] { if let s, s.scrollerStyle != style { s.scrollerStyle = style } }
        if overlay {
            // Over the content's trailing and bottom edges; the vertical one stops short of
            // the horizontal one.
            if let v = _verticalScroller {
                let height = max(0, content.height - (showH ? w : 0))
                let f = NSRect(x: content.maxX - w, y: isFlipped || !showH ? content.minY : content.minY + w, width: w, height: height)
                if v.frame != f { v.frame = f }
            }
            if let h = _horizontalScroller {
                let f = NSRect(x: content.minX, y: isFlipped ? content.maxY - w : content.minY, width: max(0, content.width - (showV ? w : 0)), height: w)
                if h.frame != f { h.frame = f }
            }
            // Above the clip view, which a document view may have been put in after them.
            for s in [_verticalScroller, _horizontalScroller] {
                guard let s, s.superview === self, let si = subviews.firstIndex(where: { $0 === s }),
                      let ci = subviews.firstIndex(where: { $0 === _contentView }), si < ci else { continue }
                addSubview(s, positioned: .above, relativeTo: _contentView)
            }
            _applyOverlayVisibility(alpha: _verticalScroller?.alphaValue ?? _horizontalScroller?.alphaValue ?? 1)
        } else {
            if showV { content.size.width = max(0, content.size.width - w) }
            if showH {
                content.size.height = max(0, content.size.height - w)
                if !isFlipped { content.origin.y += w }
            }
            // Frames and visibility are set only when they change (the setters mark what they
            // move), so a tile that changes nothing repaints nothing.
            if let v = _verticalScroller {
                if v.isHidden != !showV { v.isHidden = !showV }
                if v.alphaValue != 1 { v.alphaValue = 1 }
                let f = NSRect(x: content.maxX, y: content.minY, width: w, height: content.height)
                if v.frame != f { v.frame = f }
            }
            if let h = _horizontalScroller {
                if h.isHidden != !showH { h.isHidden = !showH }
                if h.alphaValue != 1 { h.alphaValue = 1 }
                let f = NSRect(x: content.minX, y: isFlipped ? content.maxY : bounds.minY + inset, width: content.width, height: w)
                if h.frame != f { h.frame = f }
            }
        }
        if _contentView.frame != content {
            _contentView.frame = content
            _contentView.documentView?._clipViewDidResize()
            needsDisplay = true
        }
        reflectScrolledClipView(_contentView)
    }
    private var _headerView: NSTableHeaderView?
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/usespredominantaxisscrolling
    @MainActor open var usesPredominantAxisScrolling: Bool {
        get { _usesPredominantAxisScrolling }
        set { _usesPredominantAxisScrolling = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/verticallinescroll
    @MainActor open var verticalLineScroll: CGFloat {
        get { _verticalLineScroll }
        set { _verticalLineScroll = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/verticalpagescroll
    @MainActor open var verticalPageScroll: CGFloat {
        get { _verticalPageScroll }
        set { _verticalPageScroll = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/verticalrulerview
    @MainActor open var verticalRulerView: NSRulerView? {
        get {
            if _hasVerticalRuler, _verticalRuler == nil { _verticalRuler = _makeRuler(.verticalRuler) }
            return _verticalRuler
        }
        set {
            if _verticalRuler !== newValue { _verticalRuler?.removeFromSuperview() }
            _verticalRuler = newValue
            newValue?.scrollView = self
            _installRulers()
        }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/verticalscrollelasticity
    @MainActor open var verticalScrollElasticity: NSScrollView.Elasticity {
        get { _verticalScrollElasticity }
        set { _verticalScrollElasticity = newValue }
    }
    // MARK: Accessibility (ADR-0013)
    // AXScrollArea: the clip view is ignored, so the document view's elements and the
    // scrollers are the children.
    @MainActor open override func isAccessibilityElement() -> Bool { _a11y.isElement ?? true }
    @MainActor open override func accessibilityRole() -> NSAccessibility.Role? { _a11y.role ?? .scrollArea }
    @MainActor open func accessibilityContents() -> [Any]? { documentView.map { [$0] } }
    @MainActor open func accessibilityVerticalScrollBar() -> Any? { hasVerticalScroller ? verticalScroller : nil }
    @MainActor open func accessibilityHorizontalScrollBar() -> Any? { hasHorizontalScroller ? horizontalScroller : nil }
    @MainActor override func _accessibilityIsFocusable() -> Bool { false }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/verticalscroller
    @MainActor open var verticalScroller: NSScroller? {
        get { _verticalScroller }
        set { _verticalScroller?.removeFromSuperview(); _verticalScroller = newValue; if let s = newValue { s.target = self; s.action = NSScrollView.scrollerAction; addSubview(s) }; tile() }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/willstartlivemagnifynotification
    static public var willStartLiveMagnifyNotification: NSNotification.Name { NSNotification.Name(rawValue: "NSScrollViewWillStartLiveMagnifyNotification") }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nsscrollview/willstartlivescrollnotification
    static public var willStartLiveScrollNotification: NSNotification.Name { NSNotification.Name(rawValue: "NSScrollViewWillStartLiveScrollNotification") }
    // Requirement of NSTextFinderBarContainer
    /// The find bar; it is a subview only while visible (ADR-0030).
    open var findBarView: NSView? {
        get { MainActor.assumeIsolated { _findBarView } }
        set {
            MainActor.assumeIsolated {
                if _findBarView !== newValue { _findBarView?.removeFromSuperview() }
                _findBarView = newValue
                if _isFindBarVisible, let v = newValue, v.superview !== self { addSubview(v) }
                tile()
            }
        }
    }
    // Requirement of NSTextFinderBarContainer
    open var isFindBarVisible: Bool {
        get { MainActor.assumeIsolated { _isFindBarVisible } }
        set {
            MainActor.assumeIsolated {
                _isFindBarVisible = newValue
                if newValue, let v = _findBarView, v.superview !== self { addSubview(v) }
                if !newValue { _findBarView?.removeFromSuperview() }
                tile()
                // Shown from a menu or key equivalent: redraw now, not at the next event.
                needsDisplay = true
                _findBarView?.needsDisplay = true
            }
        }
    }
    // Requirement of NSTextFinderBarContainer
    open func findBarViewDidChangeHeight() { MainActor.assumeIsolated { tile() } }
    private var _isFindBarVisible = false
}

// MARK: - Paging keys

/// Page Up/Down, Home/End and the document-movement commands reach the scroll view through
/// the responder chain from a focused view inside it (a list without a selection, a form
/// control), as AppKit's scroll view answers `pageDown:`, `scrollPageDown:` and
/// `scrollToEndOfDocument:` (the PC round of ADR-0056: End and Page Down did nothing in a
/// 2,800-row log). A text view handles these itself and never forwards them.
extension NSScrollView: NSSelectorHandling {
    private static let pageDownSelectors = [Selector(("pageDown:")), Selector(("scrollPageDown:"))]
    private static let pageUpSelectors = [Selector(("pageUp:")), Selector(("scrollPageUp:"))]
    private static let beginningSelectors = [Selector(("scrollToBeginningOfDocument:")), Selector(("moveToBeginningOfDocument:")), Selector(("moveToBeginningOfLine:"))]
    private static let endSelectors = [Selector(("scrollToEndOfDocument:")), Selector(("moveToEndOfDocument:")), Selector(("moveToEndOfLine:"))]

    /// Whether the document is taller than the clip view along y: only then are the keys the
    /// scroll view's (a short document leaves them to the rest of the chain).
    @MainActor private var _scrollsVertically: Bool {
        let clip = contentView
        return clip.documentRect.height > clip.bounds.height + 0.5
    }

    public func respondsToSelectorAction(_ action: Selector) -> Bool {
        guard _scrollsVertically else { return false }
        return (Self.pageDownSelectors + Self.pageUpSelectors + Self.beginningSelectors + Self.endSelectors).contains(action)
    }

    public func performSelectorAction(_ action: Selector, with sender: Any?) -> Bool {
        guard _scrollsVertically else { return false }
        let clip = contentView
        var o = clip.bounds.origin
        // A page is the visible height less `verticalPageScroll`, so a line of context stays.
        let page = max(1, clip.bounds.height - verticalPageScroll)
        let toBeginning = Self.beginningSelectors.contains(action), toEnd = Self.endSelectors.contains(action)
        if Self.pageDownSelectors.contains(action) { o.y += clip.isFlipped ? page : -page }
        else if Self.pageUpSelectors.contains(action) { o.y += clip.isFlipped ? -page : page }
        else if !toBeginning && !toEnd { return false }
        /// The document edge the key goes to, as the document is now.
        func edge() -> CGFloat {
            let doc = clip.documentRect
            return toBeginning == clip.isFlipped ? doc.minY : doc.maxY
        }
        if toBeginning || toEnd { o.y = edge() }
        clip.scroll(to: o)
        // A lazy document (a SwiftUI List realizing the rows near the visible ones, NSTableView
        // with estimated row heights) lays out the rows the scroll exposed, their real heights
        // replace the estimates and the document grows or shrinks: End then stopped rows short
        // of the end (the PC round of ADR-0056, round 4: 20 rows, a second press reached it).
        // The layout runs now and the scroll re-pins to the edge while the document changes,
        // a few rounds at most (each realizes the rows the previous one exposed).
        for _ in 0..<4 {
            if let window { window.layoutIfNeeded() } else { _layoutRoot.layoutSubtreeIfNeeded() }
            guard toBeginning || toEnd else { break }
            let before = clip.bounds.origin
            o.y = edge()
            clip.scroll(to: o)
            if abs(clip.bounds.origin.y - before.y) < 0.5 { break }
        }
        reflectScrolledClipView(clip)
        return true
    }
}
