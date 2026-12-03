// NSWindow (hand-written; seeded from the generated stub, see tools/apigen)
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
/// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow
@MainActor open class NSWindow: NSResponder, NSAnimatablePropertyContainer, NSMenuItemValidation, NSUserInterfaceValidations, NSUserInterfaceItemIdentification, NSAppearanceCustomization, NSAccessibilityElementProtocol, NSAccessibilityProtocol, NSSelectorHandling {
    // MARK: Storage
    private var _platform: (any PlatformWindow)?

    // MARK: Native layer hosting

    /// True while the platform composites the content view's layer tree itself. Not part
    /// of Apple's API: MetalKit presents through a swap chain only on a hosted tree.
    public internal(set) var _hostsLayersNatively = false
    private var _layerSceneDirty = false
    private var _layerSceneFrame = 0

    /// Called when the content view becomes layer-backed, is replaced, or the window shows:
    /// offers the tree to the platform. Only a fully layer-backed window qualifies, so every
    /// view is a visual and stacking stays correct.
    internal func _updateLayerHosting() {
        let wantsHosting = _contentView?.layer != nil && _platform != nil
        if wantsHosting && !_hostsLayersNatively {
            _layerSceneFrame += 1
            if let scene = _makeLayerScene(), _platform?.hostLayerScene(scene) == true {
                _hostsLayersNatively = true
                _layerSceneDirty = false
                _setNeedsDisplayWhole()      // the backing store must stop showing the software composite
            }
        } else if !wantsHosting && _hostsLayersNatively {
            _hostsLayersNatively = false
            _ = _platform?.hostLayerScene(nil)
            _setNeedsDisplayWhole()
        }
    }

    /// A native surface within the content area for a GPU swap chain, where the platform
    /// has one (Linux: a child X window or a Wayland subsurface; ADR-0012). Not part of
    /// Apple's API: MetalKit presents through it when the window does not host its layers.
    public func _makePresentationSurface(frame: NSRect) -> (any PlatformPresentationSurface)? { _platform?.makePresentationSurface(frame: frame) }

    /// The content as the window system shows it, presentation surfaces included (tests).
    internal func _captureContent() -> CGImage? { _platform?.captureContent() }

    private func _makeLayerScene() -> PlatformLayerScene? {
        guard let cv = _contentView, let root = cv.layer else { return nil }
        cv.layoutSubtreeIfNeeded()
        // Every root is placed in the platform's content area: the content view sits at
        // its bottom, under the bands a toolbar or title bar accessories take at the top.
        let platformContent = NSRect(origin: .zero, size: _platformContentSize)
        var scene = root._buildScene(parentFlipped: false, parentBounds: platformContent, scale: backingScaleFactor, frame: _layerSceneFrame)
        // The toolbar, the accessories and the window buttons overlays are further roots above the content.
        var overlays: [NSView] = []
        if let t = _toolbarView, !t.isHidden { t.layoutSubtreeIfNeeded(); overlays.append(t) }
        if let a = _accessoryHost, !a.isHidden { a.layoutSubtreeIfNeeded(); overlays.append(a) }
        if let m = _menuBarRow, !m.isHidden { m.layoutSubtreeIfNeeded(); overlays.append(m) }
        if let buttons = _windowButtons, _showsWindowButtons { overlays.append(buttons) }
        for overlay in overlays {
            guard let layer = overlay.layer else { continue }
            let extra = layer._buildScene(parentFlipped: false, parentBounds: platformContent, scale: backingScaleFactor, frame: _layerSceneFrame)
            let offset = scene.nodes.count
            for var node in extra.nodes {
                if let p = node.parent { node.parent = p + offset }
                scene.nodes.append(node)
            }
        }
        return scene
    }

    // MARK: Standard actions (TargetAction.swift)

    /// The window-level actions menus and the standard buttons send: close, minimize, zoom.
    public func respondsToSelectorAction(_ action: Selector) -> Bool {
        switch NSStringFromSelector(action) {
        case "performClose:": return _styleMask.contains(.closable)
        case "performMiniaturize:": return _styleMask.contains(.miniaturizable)
        case "performZoom:": return _styleMask.contains(.resizable)
        case "toggleToolbarShown:": return _toolbar != nil
        case "runToolbarCustomizationPalette:": return _toolbar?.allowsUserCustomization == true
        case "print:", "printWindow:": return _contentView != nil && !_hasDocument
        case "runPageLayout:": return !_hasDocument
        // Edit > Undo/Redo go to the window's undo manager, as on macOS (ADR-0038).
        case "undo:": return undoManager?.canUndo == true
        case "redo:": return undoManager?.canRedo == true
        default: return false
        }
    }
    /// A document's window leaves `print:` and `runPageLayout:` to the document, which is
    /// next in the responder chain.
    private var _hasDocument: Bool { (windowController?.document as? NSDocument) != nil }
    public func performSelectorAction(_ action: Selector, with sender: Any?) -> Bool {
        switch NSStringFromSelector(action) {
        case "print:", "printWindow:": guard !_hasDocument else { return false }; printWindow(sender)
        case "runPageLayout:": guard !_hasDocument else { return false }; NSApplication.shared.runPageLayout(sender)
        case "performClose:": performClose(sender)
        case "performMiniaturize:": performMiniaturize(sender)
        case "performZoom:": performZoom(sender)
        case "toggleToolbarShown:": toggleToolbarShown(sender)
        case "runToolbarCustomizationPalette:": runToolbarCustomizationPalette(sender)
        case "undo:": guard let m = undoManager, m.canUndo else { return false }; m.undo()
        case "redo:": guard let m = undoManager, m.canRedo else { return false }; m.redo()
        default: return false
        }
        return true
    }

    // MARK: Window buttons (NSWindowButtons.swift)

    private var _windowButtons: _NSWindowButtonsView?
    /// Content that covers the title bar shows AppKit's own close/miniaturize/zoom buttons;
    /// so does a title bar the platform leaves to the package (Wayland client-side decorations).
    internal var _showsWindowButtons: Bool { _styleMask.contains(.titled) && (_styleMask.contains(.fullSizeContentView) || _hasClientSideTitleBar) }
    /// The platform draws no title bar: the frame has a band above the content that
    /// `platformWindowDrawTitleBar` paints (ClientSideDecoration.swift).
    internal var _hasClientSideTitleBar: Bool { _platform?.hasClientSideTitleBar ?? false }
    /// Traffic lights at the left (macOS, Linux) or Windows caption buttons at the right (ADR-0022).
    internal var _windowButtonStyle: PlatformWindowButtonStyle { Platform.windowButtonStyle }
    /// What the standard buttons occupy at each edge of the title band (plus a gap), 0 when
    /// no buttons show there: what a toolbar or a title bar accessory lays out inside.
    internal var _windowButtonsLeadingInset: CGFloat {
        guard _showsWindowButtons else { return 0 }
        return _windowButtons?.leadingInset ?? _NSWindowButtonsView.leadingInset(for: _windowButtonStyle)
    }
    internal var _windowButtonsTrailingInset: CGFloat {
        guard _showsWindowButtons else { return 0 }
        return _windowButtons?.trailingInset ?? _NSWindowButtonsView.trailingInset(for: _windowButtonStyle)
    }

    /// Creates the overlay when first needed and keeps it placed and styled.
    @discardableResult
    internal func _ensureWindowButtons(create: Bool = false) -> _NSWindowButtonsView? {
        if _windowButtons == nil, create || _showsWindowButtons {
            let v = _NSWindowButtonsView(style: _windowButtonStyle)
            v.nextResponder = self
            v._setWindow(self)
            v.close.isDocumentEdited = _isDocumentEdited
            for (kind, b) in [(NSWindow.ButtonType.closeButton, v.close), (.miniaturizeButton, v.miniaturize), (.zoomButton, v.zoom)] {
                b.target = self
                let selector = kind == .closeButton ? "performClose:" : kind == .miniaturizeButton ? "performMiniaturize:" : "performZoom:"
                b.action = Selector((selector))
            }
            _windowButtons = v
        }
        if let v = _windowButtons {
            // The row sits at the top of the content when the content covers the title bar,
            // and at the top of the frame (in the band above the content) when the package
            // draws the title bar.
            let top = _hasClientSideTitleBar && !_styleMask.contains(.fullSizeContentView) ? frame.size : _platformContentSize
            v.style = _windowButtonStyle
            v.layout(in: top, styleMask: _styleMask, isKey: _appearsActive)
            v.isHidden = !_showsWindowButtons
            // A unified caption with no toolbar to show the title shows it in the band.
            v.titleText = _usesUnifiedCaption && _toolbarMetrics == nil && _titleVisibility == .visible ? _title : nil
        }
        _layoutToolbarView()
        return _windowButtons
    }

    // MARK: Toolbar and title bar accessories (NSToolbarView.swift, NSTitlebarAccessoryViewController.swift; ADR-0018, ADR-0023)

    /// The toolbar's view, an overlay root like the buttons: above the content, below the buttons.
    internal var _toolbarView: _NSToolbarView? { _toolbar?._view }
    /// The band the toolbar and the accessories take out of the frame as reflected in the current frame.
    private var _chromeBandApplied: CGFloat = 0
    /// The content area the platform gives this window (the bands above the content view
    /// that a toolbar and the title bar accessories take are part of it).
    internal var _platformContentSize: NSSize {
        if let p = _platform { return p.contentRect(forFrameRect: frame).size }
        return NSSize(width: contentRect(forFrameRect: frame).width, height: contentRect(forFrameRect: frame).height + _chromeBandHeight)
    }
    /// How the toolbar is placed and sized for this window; nil when none is shown.
    internal var _toolbarMetrics: _NSToolbarMetrics? {
        guard let t = _toolbar, t.isVisible, _styleMask.contains(.titled) else { return nil }
        return _NSToolbarMetrics.resolve(style: _toolbarStyle, displayMode: t.displayMode, sizeMode: t.sizeMode, contentCoversTitleBar: _styleMask.contains(.fullSizeContentView),
                                         buttonStyle: _windowButtonStyle, automaticIsUnified: t._automaticStyleIsUnified)
    }
    /// The height the toolbar takes out of the content area (below the title band). Zero
    /// when the content covers the title bar: the toolbar then overlays the content.
    internal var _toolbarBandHeight: CGFloat {
        guard let m = _toolbarMetrics, m.placement == .belowTitleBar else { return 0 }
        return m.height
    }
    /// Everything the chrome takes out of the platform's content area: the toolbar band,
    /// the strip the leading and trailing accessories get under a title bar the package
    /// does not own, and the bottom accessories.
    internal var _chromeBandHeight: CGFloat { _toolbarBandHeight + _accessoryBandHeight + _menuBarRowHeight }

    // MARK: The unified caption and its menu bar row (NSMenuBarRow.swift; ADR-0053)

    /// The backend draws no caption of its own for this window: the package's title band
    /// (or unified toolbar) is the caption, with the caption buttons and the application
    /// menu in a row under it. Windows only, for `fullSizeContentView` windows with a
    /// transparent title bar (`Win32WindowPolicy.captionMode`).
    internal var _usesUnifiedCaption: Bool { _chrome.unifiedCaption }
    /// The row under the title band listing the main menu, when the window carries the
    /// application menu (as the HMENU bar would: titled, not a panel) and there is one.
    internal var _showsMenuBarRow: Bool {
        _usesUnifiedCaption && platformWantsMenuBar && !_styleMask.contains(.utilityWindow) && !_NSMenuBarRowView.menuItems().isEmpty
    }
    internal var _menuBarRowHeight: CGFloat { _showsMenuBarRow ? _NSMenuBarRowView.height : 0 }
    /// The row's view, an overlay root between the toolbar and the buttons; created when
    /// first shown and kept (hidden) afterwards.
    internal private(set) var _menuBarRow: _NSMenuBarRowView?

    private func _layoutMenuBarRow(_ l: _TitlebarLayout) {
        if let r = l.menuBar {
            let row: _NSMenuBarRowView
            if let existing = _menuBarRow { row = existing } else {
                row = _NSMenuBarRowView(frame: r)
                row.nextResponder = self
                row._setWindow(self)
                _menuBarRow = row
            }
            if row.frame != r { row.frame = r }
            row.isHidden = false
            row.reload()
            row.needsDisplay = true
        } else if let row = _menuBarRow, !row.isHidden {
            row.closeMenu()
            row.deactivateKeyboard()
            row.isHidden = true
        }
    }

    /// The application's main menu changed (NSApplication): the row re-reads it, and
    /// appears or goes when the menu does. Cheap for the item-state rebuilds the native
    /// bars run on every key press: a relayout only when the row's presence changes.
    internal func _applicationMenuDidChange() {
        guard _usesUnifiedCaption else { return }
        let shown = _menuBarRow.map { !$0.isHidden } ?? false
        if shown != _showsMenuBarRow { _toolbarGeometryDidChange() } else if shown { _menuBarRow?.reload() }
    }

    /// The title bar accessories (NSTitlebarAccessoryViewController.swift).
    private var _titlebarAccessories: [NSTitlebarAccessoryViewController] = []
    /// The overlay root that holds the accessory views: above the toolbar, below the buttons.
    internal var _accessoryHost: _NSTitlebarAccessoryHostView?
    /// Whether the package draws the title band the leading and trailing accessories go
    /// into: the content covers it (AppKit's buttons at its top), or the platform leaves
    /// the band to the package (Wayland client-side decorations).
    internal var _ownsTitleBand: Bool { _styleMask.contains(.titled) && (_styleMask.contains(.fullSizeContentView) || _hasClientSideTitleBar) }
    private var _visibleAccessories: [NSTitlebarAccessoryViewController] { _styleMask.contains(.titled) ? _titlebarAccessories.filter { !$0.isHidden } : [] }
    /// A unified toolbar under a title bar the package does not draw (the Win32 system
    /// frame, X11 server-side decorations) is the title bar as far as the window's content
    /// goes: the leading and trailing accessories share its row instead of a strip of
    /// their own, as they share the title bar with a unified toolbar on macOS.
    private var _toolbarSharesAccessoryRow: Bool {
        guard !_ownsTitleBand, let m = _toolbarMetrics else { return false }
        return m.isUnified && m.placement == .belowTitleBar
    }
    /// The strip under a server-side title bar for the leading and trailing accessories.
    private var _accessoryTopStripHeight: CGFloat {
        guard !_ownsTitleBand, !_toolbarSharesAccessoryRow else { return 0 }
        return _visibleAccessories.filter { $0.layoutAttribute != .bottom }.map { $0._measuredSize.height }.max() ?? 0
    }
    /// The bottom accessories, stacked under the toolbar.
    private var _accessoryBottomHeight: CGFloat { _visibleAccessories.filter { $0.layoutAttribute == .bottom }.reduce(0) { $0 + $1._measuredSize.height } }
    /// What the accessories take out of the frame; nothing when the content covers the
    /// title bar (they overlay it, `contentLayoutRect` excludes them).
    internal var _accessoryBandHeight: CGFloat {
        guard !_styleMask.contains(.fullSizeContentView) else { return 0 }
        return _accessoryTopStripHeight + _accessoryBottomHeight
    }

    /// The resolved placement of the toolbar and every accessory, in the coordinates of
    /// the platform's content area (the client-side title band lies above it).
    internal struct _TitlebarLayout {
        /// The row the leading and trailing accessories share with the buttons and the title.
        var titleRow = NSRect.zero
        var toolbar: NSRect?
        var accessories: [(NSTitlebarAccessoryViewController, NSRect)] = []
        /// The bands the package paints in the title-bar colour (the strip and the bottom
        /// accessories when they come out of the frame).
        var paintedBands: [NSRect] = []
        /// The top of the content area free of chrome (`contentLayoutRect`).
        var contentTop: CGFloat = 0
        /// What the side accessories take out of a toolbar row they share (unified styles).
        var toolbarInsets: (leading: CGFloat, trailing: CGFloat) = (0, 0)
        /// The menu bar row directly under the title band of a unified caption (ADR-0053).
        var menuBar: NSRect?
    }

    internal func _resolveTitlebarLayout() -> _TitlebarLayout {
        var l = _TitlebarLayout()
        let pc = _platformContentSize
        let fullSize = _styleMask.contains(.fullSizeContentView)
        let csd = _hasClientSideTitleBar && !fullSize
        var top = pc.height
        if csd {
            l.titleRow = NSRect(x: 0, y: pc.height, width: pc.width, height: max(0, frame.height - pc.height))
        } else if fullSize {
            l.titleRow = NSRect(x: 0, y: pc.height - NSWindow._titleBarBandHeight, width: pc.width, height: NSWindow._titleBarBandHeight)
        } else {
            let strip = _accessoryTopStripHeight
            l.titleRow = NSRect(x: 0, y: pc.height - strip, width: pc.width, height: strip)
            if strip > 0 { l.paintedBands.append(l.titleRow) }
            top -= strip
        }
        let sharesRow = _toolbarSharesAccessoryRow
        if let m = _toolbarMetrics {
            l.toolbar = NSRect(x: 0, y: top - m.height, width: pc.width, height: m.height)
            top -= m.height
            if sharesRow, let t = l.toolbar { l.titleRow = t }
        } else if fullSize {
            top -= NSWindow._titleBarBandHeight
        }
        if _showsMenuBarRow {
            let h = _NSMenuBarRowView.height
            l.menuBar = NSRect(x: 0, y: top - h, width: pc.width, height: h)
            top -= h
        }
        // Leading and trailing accessories stack outward from their edge of the title row;
        // the standard buttons keep their edge whatever the direction (left for the traffic
        // lights as on macOS, right for Windows caption buttons; ADR-0022), and the
        // accessories keep clear of them through the band insets.
        let rtl = windowTitlebarLayoutDirection == .rightToLeft
        let leadingInset: CGFloat = _showsWindowButtons ? max(8, _windowButtonsLeadingInset) : 8
        let trailingInset: CGFloat = _showsWindowButtons ? max(8, _windowButtonsTrailingInset) : 8
        var leftX = leadingInset, rightX = pc.width - trailingInset
        for a in _visibleAccessories where a.layoutAttribute != .bottom {
            let size = a._measuredSize
            let height = min(size.height, l.titleRow.height > 0 ? l.titleRow.height : size.height)
            let y = l.titleRow.midY - height / 2
            let onLeft: Bool
            switch a.layoutAttribute {
            case .left: onLeft = true
            case .right: onLeft = false
            case .trailing: onLeft = rtl
            default: onLeft = !rtl          // .leading and anything else
            }
            if onLeft {
                l.accessories.append((a, NSRect(x: leftX, y: y, width: size.width, height: height)))
                leftX += size.width + 8
            } else {
                l.accessories.append((a, NSRect(x: rightX - size.width, y: y, width: size.width, height: height)))
                rightX -= size.width + 8
            }
        }
        if (fullSize && l.toolbar?.maxY == pc.height && _toolbarMetrics?.topInset == 0) || sharesRow {
            // A unified toolbar shares the row: its items start after the left-hand
            // accessories and stop before the right-hand ones.
            l.toolbarInsets = (max(0, leftX - leadingInset), max(0, pc.width - trailingInset - rightX))
        }
        for a in _visibleAccessories where a.layoutAttribute == .bottom {
            let h = a._measuredSize.height
            let r = NSRect(x: 0, y: top - h, width: pc.width, height: h)
            l.accessories.append((a, r))
            if !fullSize { l.paintedBands.append(r) }
            top -= h
        }
        l.contentTop = top
        return l
    }

    /// Places the toolbar view and the accessory host across the top of the platform's content area.
    internal func _layoutToolbarView() {
        let l = _resolveTitlebarLayout()
        if let t = _toolbar, let v = t._view {
            let m = _toolbarMetrics
            v.isHidden = m == nil
            if m != nil, let f = l.toolbar {
                v.apply(style: _toolbarStyle, contentCoversTitleBar: _styleMask.contains(.fullSizeContentView), accessoryInsets: l.toolbarInsets)
                if v.frame != f { v.frame = f; v.needsLayout = true }
                v.needsDisplay = true
            }
        }
        _layoutAccessoryHost(l)
        _layoutMenuBarRow(l)
    }

    private func _layoutAccessoryHost(_ l: _TitlebarLayout) {
        guard let host = _accessoryHost else { return }
        _layingOutAccessories = true
        defer { _layingOutAccessories = false }
        let pc = _platformContentSize
        let csd = _hasClientSideTitleBar && !_styleMask.contains(.fullSizeContentView)
        let f = NSRect(x: 0, y: 0, width: pc.width, height: csd ? max(pc.height, frame.height) : pc.height)
        if host.frame != f { host.frame = f }
        host.isHidden = _visibleAccessories.isEmpty
        host.paintedBands = l.paintedBands
        for (a, r) in l.accessories {
            let v = a.view
            if v.superview !== host { host.addSubview(v) }
            v.isHidden = false
            if v.frame != r { v.frame = r }
        }
        for a in _titlebarAccessories where a.isHidden || !_styleMask.contains(.titled) { a.viewIfLoaded?.isHidden = true }
        host.needsDisplay = true
    }
    private var _layingOutAccessories = false

    /// The toolbar or the accessories appeared, disappeared or changed height: the frame
    /// grows or shrinks by the difference with the top edge fixed, so the content keeps
    /// its size, as on macOS.
    internal func _toolbarGeometryDidChange() {
        guard !_layingOutAccessories else { return }
        let band = _chromeBandHeight
        let delta = band - _chromeBandApplied
        _chromeBandApplied = band
        if delta != 0, _platform != nil {
            var f = frame
            f.origin.y -= delta
            f.size.height += delta
            setFrame(f, display: true)
            if let cv = _contentView { let cr = contentRect(forFrameRect: frame); if cv.frame.size != cr.size { cv.setFrameSize(cr.size) } }
        }
        _ensureWindowButtons()
        _contentView?.needsLayout = true     // contentLayoutRect changed with the band
        _updateChrome()        // the band drags the window (PlatformWindowChrome.hasDraggableBand)
        _toolbar?.validateVisibleItems()
        _setNeedsDisplayWhole()
    }

    /// A unified toolbar shows the title and subtitle in its row: they changed.
    private func _toolbarTitleDidChange() {
        guard let v = _toolbarView, !v.isHidden else { return }
        v.needsLayout = true
        v.needsDisplay = true
    }

    /// An accessory's attribute, visibility or view size changed.
    internal func _accessoryGeometryDidChange() { _toolbarGeometryDidChange() }

    private func _ensureAccessoryHost() -> _NSTitlebarAccessoryHostView {
        if let h = _accessoryHost { return h }
        let h = _NSTitlebarAccessoryHostView()
        h.nextResponder = self
        h._setWindow(self)
        _accessoryHost = h
        return h
    }

    private func _insertTitlebarAccessory(_ vc: NSTitlebarAccessoryViewController, at index: Int) {
        if let w = vc._window, w !== self, let i = w._titlebarAccessories.firstIndex(where: { $0 === vc }) { w.removeTitlebarAccessoryViewController(at: i) }
        if let i = _titlebarAccessories.firstIndex(where: { $0 === vc }) { _titlebarAccessories.remove(at: i) }
        _titlebarAccessories.insert(vc, at: min(max(0, index), _titlebarAccessories.count))
        vc._window = self
        let host = _ensureAccessoryHost()
        let v = vc.view
        v.postsFrameChangedNotifications = true
        vc._observeViewFrame()
        host.addSubview(v)
        _toolbarGeometryDidChange()
    }

    private func _setToolbar(_ toolbar: NSToolbar?) {
        guard toolbar !== _toolbar else { return }
        if let old = _toolbar {
            old._detach()
            _toolbar = nil
            _toolbarGeometryDidChange()
        }
        _toolbar = toolbar
        guard let toolbar else { return }
        if let previous = toolbar._window, previous !== self { previous.toolbar = nil }
        toolbar._attach(to: self)
        if let v = toolbar._view {
            v.nextResponder = self
            v._setWindow(self)
        }
        _toolbarGeometryDidChange()
    }

    /// The view under a window point: the buttons overlay first, then the content.
    internal func _hitTestForTests(_ point: NSPoint) -> NSView? { _hitTest(point) }
    internal var _windowButtonsRowForTests: _NSWindowButtonsView? { _windowButtons }
    private func _hitTest(_ point: NSPoint) -> NSView? {
        if _showsWindowButtons, let b = _windowButtons, !b.isHidden, let hit = b.hitTest(point) { return hit }
        if let a = _accessoryHost, !a.isHidden, let hit = a.hitTest(point) { return hit }
        if let m = _menuBarRow, !m.isHidden, let hit = m.hitTest(point) { return hit }
        if let t = _toolbarView, !t.isHidden, let hit = t.hitTest(point) { return hit }
        return _contentView?.hitTest(point)
    }

    /// The hosted tree changed: a commit is coalesced into the next frame (or the next display).
    internal func _setLayerSceneNeedsCommit() {
        guard _hostsLayersNatively, !_layerSceneDirty else { return }
        _layerSceneDirty = true
        CARuntime.requestFrame()
    }

    /// Sends the current tree to the platform if anything changed since the last commit.
    internal func _commitLayerSceneIfNeeded() {
        guard _hostsLayersNatively, _layerSceneDirty else { return }
        _layerSceneDirty = false
        _layerSceneFrame += 1
        if let scene = _makeLayerScene(), _platform?.hostLayerScene(scene) != true {
            _hostsLayersNatively = false            // the platform gave hosting up: back to software
            _setNeedsDisplayWhole()
        }
    }
    private(set) var _contentView: NSView?
    private var _accessibilityID = 0
    private var _a11yOverrides = _NSAccessibilityOverrides()
    private var _styleMask: NSWindow.StyleMask
    private var _title = ""
    private var _subtitle = ""
    private weak var _delegate: (any NSWindowDelegate)?
    private var _isKey = false
    private var _isMain = false
    /// Whether the chrome (title band, title, window buttons, toolbar, menu row) draws
    /// active: the window is key, or one of its child windows (a popover) or its sheet is,
    /// as on macOS, where a popover takes the keyboard while its parent stays main and
    /// keeps its active title bar. (The application's active state is not what decides it:
    /// no backend reports app activation; a window of another app in front means no window
    /// of this one is key.)
    ///
    /// Everything that draws by the window's activity reads this rather than
    /// `isKeyWindow`: the chrome, the menu row, the hosting environment's
    /// `controlActiveState`, emphasized table and SwiftUI list selections, effect views that
    /// follow the window's state and the macOS control look's accents (ADR-0056 round 5).
    public var _appearsActive: Bool {
        if _isKey { return true }
        if _childWindows.contains(where: { $0._isKey && $0.isVisible }) { return true }
        if let sheet = attachedSheet, sheet._isKey, sheet.isVisible { return true }
        return false
    }
    /// Posted (object: the window) when a child window or the attached sheet gained or lost
    /// the keyboard, so `_appearsActive` may have changed while `isKeyWindow` did not: what
    /// observes the key notifications for its look observes this too (hosting views
    /// refresh `controlActiveState`, tables re-evaluate their emphasized selection).
    internal static let _activeAppearanceDidChangeNotification = NSNotification.Name("_AppKitCrossWindowActiveAppearanceDidChange")
    /// A child window or sheet gained or lost the keyboard: everything that draws by
    /// `_appearsActive` repaints (the band above the content, the buttons, the toolbar, the
    /// title bar accessories, the menu row, effect views that follow the window's state,
    /// the macOS look's accents) and the observers of
    /// `_activeAppearanceDidChangeNotification` (hosting environments, tables) re-evaluate.
    internal func _chromeActivityDidChange() {
        _ensureWindowButtons()
        _windowButtons?.needsDisplay = true
        _toolbarView?.needsDisplay = true
        _accessoryHost?.needsDisplay = true
        _menuBarRow?.needsDisplay = true
        let content = _platformContentSize
        if frame.height > content.height {
            _platform?.setNeedsDisplay(NSRect(x: 0, y: content.height, width: frame.width, height: frame.height - content.height))
        }
        if _NSControlStyle.macControls { _redisplayControlsForKeyChange() } else if let root = _contentView {
            func mark(_ v: NSView) {
                if let e = v as? NSVisualEffectView, e.state == .followsWindowActiveState { e.needsDisplay = true }
                for s in v.subviews { mark(s) }
            }
            mark(root)
        }
        post(NSWindow._activeAppearanceDidChangeNotification)
    }
    private var _isClosing = false
    private var _windowNumber = 0
    private var _level: NSWindow.Level = .normal
    private(set) var _backgroundColor: NSColor = .windowBackgroundColor
    private var _isReleasedWhenClosed = true
    private weak var _firstResponder: NSResponder?
    private weak var _initialFirstResponder: NSView?
    private weak var _mouseDownView: NSView?
    private var _acceptsMouseMovedEvents = false
    private var _alphaValue: CGFloat = 1
    private(set) var _isOpaque = true
    private var _hasShadow = true
    private var _collectionBehavior: NSWindow.CollectionBehavior = []
    private var _identifier: NSUserInterfaceItemIdentifier? = nil
    private var _isDocumentEdited = false
    private var _ignoresMouseEvents = false
    private var _isMovable = true
    private var _isMovableByWindowBackground = false
    private var _currentEvent: NSEvent? = nil
    private var _childWindows: [NSWindow] = []
    private weak var _parent: NSWindow?
    private var _toolbar: NSToolbar? = nil
    private var _titleVisibility: NSWindow.TitleVisibility = .visible
    private var _titlebarAppearsTransparent = false
    private var _appearance: NSAppearance? = nil
    private var _fieldEditor: NSTextView? = nil
    private var _secureFieldEditor: NSTextView? = nil
    /// Backdrop requested by an NSVisualEffectView blending behind the window.
    internal var _backdrop: PlatformWindowChrome.Backdrop = .none { didSet { if _backdrop != oldValue { _updateChrome() } } }
    /// The shape of the views asking for `_backdrop` (`NSWindow._updateBackdrop`).
    internal var _backdropCoversWindow = true { didSet { if _backdropCoversWindow != oldValue { _updateChrome() } } }
    internal var _backdropCornerRadius: CGFloat = 0 { didSet { if _backdropCornerRadius != oldValue { _updateChrome() } } }
    /// An NSVisualEffectView has been in this window: hiding views re-evaluates the backdrop.
    internal var _hasEffectViews = false
    private weak var _windowController: NSWindowController?
    private var _contentViewController: NSViewController? = nil
    private var _lastFrame = NSRect.zero
    /// The screen the window was last seen on (its name), for `didChangeScreenNotification`.
    private var _lastScreenName: String?
    /// Content rect at the time of the last close (the platform window knows its real frame insets).
    private var _lastContentRect: NSRect? = nil
    private var _animationBehavior: NSWindow.AnimationBehavior = .default
    private var _tabbingMode: NSWindow.TabbingMode = .automatic
    private var _frameAutosaveName: NSWindow.FrameAutosaveName = ""
    private var _representedURL: URL? = nil
    private var _canHide = true
    private var _hidesOnDeactivate = false
    private var _isRestorable = true
    private var _isExcludedFromWindowsMenu = false
    private var _showsToolbarButton = true
    private var _allowsToolTipsWhenApplicationIsInactive = false
    private var _preservesContentDuringLiveResize = true
    private var _displaysWhenScreenProfileChanges = false
    private var _isAutodisplay = true
    private var _autorecalculatesKeyViewLoop = false
    private var _resizeIncrements = NSSize(width: 1, height: 1)
    private var _aspectRatio = NSSize.zero
    private var _toolbarStyle: NSWindow.ToolbarStyle = .automatic
    private var _cursorRectsEnabled = true
    // MARK: Core depth (ADR-0036)
    nonisolated(unsafe) private static var _allowsAutomaticWindowTabbing = true
    private var _allowsConcurrentViewDrawing = true
    private var _anchorAttributes: [NSLayoutConstraint.Orientation: NSLayoutConstraint.Attribute] = [.horizontal: .left, .vertical: .top]
    private weak var _appearanceSource: NSObject?
    private var _contentBorderThickness: [NSRectEdge: CGFloat] = [:]
    private var _autorecalculatesContentBorderThickness: [NSRectEdge: Bool] = [:]
    private var _backingType: NSWindow.BackingStoreType = .buffered
    private var _canBecomeVisibleWithoutLogin = false
    private var _colorSpace: NSColorSpace? = nil
    private var _contentAspectRatio = NSSize.zero
    private var _contentResizeIncrements = NSSize(width: 1, height: 1)
    private var _contentLayoutGuide: NSLayoutGuide? = nil
    private var _depthLimit: NSWindow.Depth? = nil
    private var _hasDynamicDepthLimit = true
    private var _flushDisabledCount = 0
    private var _snapshotRestorationDisabledCount = 0
    private var _isOneShot = false
    private var _keyViewSelectionDirection: NSWindow.SelectionDirection = .directSelection
    private var _minFullScreenContentSize = NSSize(width: 73, height: 29)
    private var _maxFullScreenContentSize = NSSize(width: 100_000, height: 100_000)
    private var _miniwindowImage: NSImage? = nil
    private var _miniwindowTitle: String? = nil
    private var _preferredBackingLocation: NSWindow.BackingLocation = .default
    private var _preventsApplicationTerminationWhenModal = true
    private var _restorationClass: (any NSWindowRestoration.Type)? = nil
    private var _sharingType: NSWindow.SharingType = .readOnly
    private var _showsResizeIndicator = false
    private var _tabbingIdentifier: NSWindow.TabbingIdentifier? = nil
    private var _titlebarSeparatorStyle: NSTitlebarSeparatorStyle = .automatic
    private var _registeredDraggedTypes: [NSPasteboard.PasteboardType] = []
    /// The button cell whose key equivalent `disableKeyEquivalentForDefaultButtonCell` cleared.
    private var _suspendedDefaultButton: (cell: NSButtonCell, key: String)? = nil
    /// Frame before `zoom(_:)` went to a delegate-supplied standard frame.
    private var _userStateFrame: NSRect? = nil
    /// Frame and style before `toggleFullScreen(_:)`.
    private var _fullScreenRestore: (frame: NSRect, style: NSWindow.StyleMask, level: NSWindow.Level)? = nil
    /// Drawers whose parent is this window (NSDrawer keeps the list).
    internal var _drawers: [_NSWeakDrawer] = []
    /// Frame autosave names in use by live windows (AppKit refuses a second owner).
    @MainActor private static var _autosaveOwners: [String: _NSWeakWindow] = [:]

    /// Chooses the cursor for the mouse position (content coordinates) from cursor rects.
    @MainActor private func _updateCursor(at location: NSPoint) {
        guard _cursorRectsEnabled else { return }
        var v = _contentView?.hitTest(location)
        while let view = v {
            if let c = view._cursor(at: view.convert(location, from: nil)) { c.set(); return }
            v = view.superview
        }
        NSCursor.arrow.set()
    }

    open override var description: String { MainActor.assumeIsolated { "<NSWindow \(_windowNumber) '\(_title)' \(frame)>" } }

    // MARK: Tracking areas (NSTrackingArea.swift)

    /// The pointer's last known location in window coordinates; nil once it left.
    private var _lastMouseLocation: NSPoint?
    /// Set when a view's geometry, visibility or tracking areas changed: the next
    /// evaluation first runs `updateTrackingAreas()` on the views that need it.
    private var _trackingAreasDirty = true
    /// A tracking area with `cursorUpdate` has the pointer: the cursor rects stand back.
    private var _cursorOwnedByTrackingArea = false

    internal func _trackingAreasDidChange() { _trackingAreasDirty = true }

    /// The key window, the active application or the first responder changed: areas
    /// scoped to that activity enter or exit without the pointer moving.
    internal func _trackingActivityDidChange() { _evaluateTrackingAreas(at: _lastMouseLocation, event: nil, dragging: false) }

    /// The view roots that may carry tracking areas: the content and the overlays.
    private var _trackingRoots: [NSView] {
        var roots: [NSView] = []
        if let cv = _contentView { roots.append(cv) }
        if let t = _toolbarView, !t.isHidden { roots.append(t) }
        if let a = _accessoryHost, !a.isHidden { roots.append(a) }
        return roots
    }

    private func _updateTrackingAreasIfNeeded() {
        guard _trackingAreasDirty else { return }
        _trackingAreasDirty = false
        func visit(_ v: NSView) {
            if v._needsUpdateTrackingAreas {
                v._needsUpdateTrackingAreas = false
                v.updateTrackingAreas()
            }
            for s in v.subviews { visit(s) }
        }
        for r in _trackingRoots { visit(r) }
    }

    private func _collectTrackingAreas() -> [NSTrackingArea] {
        var areas: [NSTrackingArea] = []
        func visit(_ v: NSView) {
            areas.append(contentsOf: v._trackingAreas)    // hidden views included: their areas exit
            for s in v.subviews { visit(s) }
        }
        for r in _trackingRoots { visit(r) }
        return areas
    }

    /// Whether the area's activity scope holds now.
    private func _trackingAreaIsActive(_ area: NSTrackingArea, view: NSView) -> Bool {
        let scope = area._activity
        if scope.contains(.activeAlways) { return true }
        if scope.contains(.activeInActiveApp) { return NSApplication.shared.isActive }
        if scope.contains(.activeInKeyWindow) { return _isKey }
        if scope.contains(.activeWhenFirstResponder) {
            guard let fr = _firstResponder else { return false }
            if fr === view { return true }
            if let v = fr as? NSView { return v.isDescendant(of: view) }
            if let vc = fr as? NSViewController { return vc.viewIfLoaded === view }
            return false
        }
        return false
    }

    /// Matches every tracking area of the view tree against `location` (nil: the pointer
    /// is outside the window). Exits are sent before entries, as AppKit does; `cursorUpdate`
    /// goes to the owner on entry; `mouseMoved` events go to the owners of the areas that
    /// asked for them and hold the pointer. During a drag only areas with
    /// `enabledDuringMouseDrag` change state. Returns true when an area with `cursorUpdate`
    /// holds the pointer, in which case the cursor rects do not set the cursor.
    @discardableResult
    private func _evaluateTrackingAreas(at location: NSPoint?, event: NSEvent?, dragging: Bool) -> Bool {
        _updateTrackingAreasIfNeeded()
        let areas = _collectTrackingAreas()
        guard !areas.isEmpty else { _cursorOwnedByTrackingArea = false; return false }
        let flags = event?.modifierFlags ?? NSEvent._currentModifierFlags
        let time = event?.timestamp ?? ProcessInfo.processInfo.systemUptime
        let point = location ?? NSPoint(x: -100_000, y: -100_000)
        var exits: [NSTrackingArea] = [], entries: [NSTrackingArea] = [], moved: [NSTrackingArea] = []
        var cursorOwned = false
        for area in areas {
            guard let view = area._view, view.window === self else { continue }
            if dragging && !area.options.contains(.enabledDuringMouseDrag) {
                if area._isInside, area.options.contains(.cursorUpdate) || area._ownerCursor != nil { cursorOwned = true }
                continue
            }
            var inside = false
            if _trackingAreaIsActive(area, view: view), let r = area._windowRect, let location {
                inside = r.contains(location)
            }
            if inside != area._isInside {
                area._isInside = inside
                if inside { entries.append(area) } else { exits.append(area) }
            } else if inside, let event, event.type == .mouseMoved, area.options.contains(.mouseMoved) {
                moved.append(area)
            }
            if inside, area.options.contains(.cursorUpdate) || area._ownerCursor != nil { cursorOwned = true }
        }
        for area in exits {
            let e = NSEvent._enterExitEvent(type: .mouseExited, location: point, modifierFlags: flags, timestamp: time, windowNumber: _windowNumber, trackingArea: area)
            if let c = area._ownerCursor { c.mouseExited(with: e); continue }
            if area.options.contains(.mouseEnteredAndExited) { area._ownerResponder?.mouseExited(with: e) }
        }
        for area in entries {
            let e = NSEvent._enterExitEvent(type: .mouseEntered, location: point, modifierFlags: flags, timestamp: time, windowNumber: _windowNumber, trackingArea: area)
            if let c = area._ownerCursor { c.mouseEntered(with: e); continue }
            if area.options.contains(.mouseEnteredAndExited) { area._ownerResponder?.mouseEntered(with: e) }
            if area.options.contains(.cursorUpdate) {
                let u = NSEvent._enterExitEvent(type: .cursorUpdate, location: point, modifierFlags: flags, timestamp: time, windowNumber: _windowNumber, trackingArea: area)
                area._ownerResponder?.cursorUpdate(with: u)
            }
        }
        if let event { for area in moved { area._ownerResponder?.mouseMoved(with: event) } }
        let wasOwned = _cursorOwnedByTrackingArea
        _cursorOwnedByTrackingArea = cursorOwned
        // Leaving every cursor-updating area hands the cursor back to the cursor rects.
        if wasOwned, !cursorOwned, let location { _updateCursor(at: location) }
        return cursorOwned
    }

    private func post(_ name: NSNotification.Name) {
        NotificationCenter.default.post(name: name, object: self)
    }

    private func _setContentView(_ view: NSView?) {
        if let old = _contentView {
            old._setWindow(nil)
            old.nextResponder = nil
        }
        _contentView = view
        guard let view else { return }
        let cr = contentRect(forFrameRect: frame)
        view.frame = NSRect(origin: .zero, size: cr.size)
        if let vc = view._viewController { view.nextResponder = vc; vc.nextResponder = self } else { view.nextResponder = self }
        view._setWindow(self)
        _setNeedsDisplayWhole()
        _ensureWindowButtons()
        _updateLayerHosting()
    }

    internal var _platformWindow: (any PlatformWindow)? { _platform }

    /// A closed window ordered front again gets a fresh platform window, as AppKit re-shows
    /// a window that was not released when closed.
    private func _reopenIfNeeded() {
        guard _platform == nil else { return }
        if NSView._traceInvalidation { NSView._trace("reopen \'\(_title)\'") }
        let content = _lastContentRect ?? Platform.backend.contentRect(forFrameRect: _lastFrame, styleMask: _styleMask)
        _platform = Platform.backend.makeWindow(owner: self, contentRect: content, styleMask: _styleMask)
        _platform?.title = _title
        _isClosing = false
        _updateChrome()
        // The frame (not just the content) is restored so per-window menu bars do not shift it.
        if _lastFrame.width > 0 { _platform?.frame = _lastFrame }
        NSApplication.shared._register(window: self)
        _contentView?.needsDisplay = true
        _setNeedsDisplayWhole()
    }

    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/appearance
    @MainActor public var appearance: NSAppearance? {
        get { _appearance }
        set { _appearance = newValue; _contentView?._effectiveAppearanceDidChange(); _setNeedsDisplayWhole() }
    }

    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/effectiveappearance
    @MainActor public var effectiveAppearance: NSAppearance { _appearance ?? NSApplication.shared.effectiveAppearance }

    /// Input methods talk to the first responder when it accepts text input.
    /// The key window's first responder owns the input method (ADR-0047): its context is
    /// activated, and the previous client of this window loses it.
    internal func _updateTextInputContext() {
        guard _isKey else { return }
        if let view = _firstResponder as? NSView, view is NSTextInputClient, let context = view.inputContext {
            context.activate()
        } else if let current = NSTextInputContext.current, (current._liveClient as? NSView)?.window === self {
            current.deactivate()
        }
    }

    public func platformWindowTextInput() -> PlatformTextInput? {
        guard let client = _firstResponder as? NSTextInputClient, let view = client as? NSView else { return nil }
        var input = PlatformTextInput(
            hasMarkedText: { client.hasMarkedText() },
            setMarkedText: { text, selected in client.setMarkedText(text, selectedRange: selected, replacementRange: NSRange(location: NSNotFound, length: 0)) },
            unmarkText: { client.unmarkText() },
            insertText: { text in client.insertText(text, replacementRange: NSRange(location: NSNotFound, length: 0)) },
            markedRect: { [weak view, weak self] in
                guard let view, let self else { return nil }
                if let tv = view as? NSTextView { return tv._inputMethodRect }
                return _TextInputSession(client: client, window: self).caretRectInWindow
            })
        // TSF, text-input-v3 and XIM read and edit the client itself (ADR-0047).
        input.session = _TextInputSession(client: client, window: self)
        return input
    }

    /// The chrome the backend should show for the current properties.
    internal var _chrome: PlatformWindowChrome {
        var c = PlatformWindowChrome()
        c.extendsContentIntoTitleBar = _styleMask.contains(.fullSizeContentView) || !_styleMask.contains(.titled)
        c.hidesTitle = _titleVisibility == .hidden || !_styleMask.contains(.titled)
        c.transparentTitleBar = _titlebarAppearsTransparent
        c.backdrop = _backdrop
        c.backdropCoversWindow = _backdropCoversWindow
        c.backdropCornerRadius = _backdropCornerRadius
        c.isTransparent = !_isOpaque
        c.hasShadow = _hasShadow && _sheetSlide == nil
        c.movableByBackground = _isMovableByWindowBackground
        c.hasDraggableBand = _toolbarView.map { !$0.isHidden } ?? false
        c.unifiedCaption = _styleMask.contains(.titled) && Platform.backend.usesUnifiedCaption(styleMask: _styleMask, chrome: c)
        return c
    }

    internal func _updateChrome() {
        _platform?.chrome = _chrome
    }

    /// Content that extends into the title bar is draggable in its top band (AppKit's
    /// title bar height) and anywhere when movable by background, unless a view that
    /// takes mouse downs is under the point.
    public func platformWindowHitTest(_ point: NSPoint) -> PlatformWindowHitRegion {
        guard let content = _contentView else { return .client }
        let hit = _hitTest(point) ?? content.hitTest(point)
        // A standard button the package draws: Windows reports it as the caption button it
        // stands for (snap layouts over maximise); a disabled one is plain content.
        if _showsWindowButtons, let b = hit as? _NSWindowButton, b.superview === _windowButtons, b.isEnabled {
            switch b.kind {
            case .closeButton: return .closeButton
            case .miniaturizeButton: return .miniaturizeButton
            default: return .zoomButton
            }
        }
        // The hit view or any ancestor that takes the click keeps it from moving the window:
        // a label inside a custom button (SwiftUI's Button with a Label body) is the button's.
        var v = hit
        while let view = v {
            if !view.mouseDownCanMoveWindow { return .client }
            if view === content || view === _toolbarView || view === _accessoryHost || view === _menuBarRow { break }
            v = view.superview
        }
        if let t = _toolbarView, !t.isHidden, let v = hit, v === t || v.isDescendant(of: t) { return .caption }
        if let a = _accessoryHost, !a.isHidden, let v = hit, v === a || v.isDescendant(of: a) { return .caption }
        if _isMovableByWindowBackground { return .caption }
        let chrome = _chrome
        if chrome.extendsContentIntoTitleBar, point.y >= content.bounds.height - NSWindow._titleBarBandHeight { return .caption }
        // The package-drawn title band above the content (its buttons were caught above).
        if _hasClientSideTitleBar, point.y >= content.bounds.height { return .caption }
        return .client
    }

    public func platformWindowTitleBarDoubleClicked() {
        guard _styleMask.contains(.resizable) else { return }
        performZoom(nil)
    }

    /// The title band of a window the platform does not decorate: a flat bar in the
    /// window's appearance with the title centred and the standard buttons at the left,
    /// as AppKit draws it (and over a transparent title bar, the window background).
    public func platformWindowDrawTitleBar(into context: CGContext, dirtyRect: NSRect) {
        guard _hasClientSideTitleBar, _styleMask.contains(.titled), !_styleMask.contains(.fullSizeContentView) else { return }
        let content = contentRect(forFrameRect: frame).size
        let band = NSRect(x: 0, y: content.height, width: frame.width, height: max(0, frame.height - content.height))
        guard band.height > 0, band.intersects(dirtyRect) else { return }
        context.saveGState()
        let previousAppearance = NSAppearance.current
        NSAppearance.current = effectiveAppearance
        let dark = effectiveAppearance.isDark
        let chrome = _chrome
        if chrome.transparentTitleBar {
            context.setFillColor(_backgroundColor.cgColor)
        } else if _appearsActive {
            context.setFillColor(dark ? CGColor(red: 0.23, green: 0.23, blue: 0.24, alpha: 1) : CGColor(red: 0.91, green: 0.91, blue: 0.91, alpha: 1))
        } else {
            context.setFillColor(dark ? CGColor(red: 0.18, green: 0.18, blue: 0.19, alpha: 1) : CGColor(red: 0.96, green: 0.96, blue: 0.96, alpha: 1))
        }
        context.fill(band)
        if !chrome.transparentTitleBar {
            context.setFillColor(dark ? CGColor(red: 0, green: 0, blue: 0, alpha: 0.5) : CGColor(red: 0, green: 0, blue: 0, alpha: 0.12))
            context.fill(NSRect(x: band.minX, y: band.minY, width: band.width, height: 1))
        }
        if !chrome.hidesTitle, !_title.isEmpty {
            let previous = NSGraphicsContext.current
            NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
            let font = NSFont.titleBarFont(ofSize: 13)
            let color = _appearsActive ? NSColor.windowFrameTextColor : NSColor.secondaryLabelColor
            let attributes: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
            let size = _title.size(withAttributes: attributes)
            // Centred in the band, kept clear of the buttons at whichever edge they sit.
            let buttonStyle = _windowButtons?.style ?? _windowButtonStyle
            let buttonsEnd = buttonStyle == .trafficLights ? _NSWindowButtonsView.width + 8 : 8
            let trailingEnd = buttonStyle == .caption ? _NSWindowButtonsView.captionWidth + 8 : 8
            let x = max(buttonsEnd, band.midX - size.width / 2)
            let width = min(size.width, band.maxX - trailingEnd - x)
            if width > 0 {
                context.saveGState()
                context.clip(to: NSRect(x: x, y: band.minY, width: width, height: band.height))
                _title.draw(at: NSPoint(x: x, y: band.midY - size.height / 2), withAttributes: attributes)
                context.restoreGState()
            }
            NSGraphicsContext.current = previous
        }
        if let a = _accessoryHost, !a.isHidden {
            a.layoutSubtreeIfNeeded()
            a._displayHierarchy(in: context, dirtyRect: dirtyRect)
        }
        if let buttons = _ensureWindowButtons() {
            buttons._displayHierarchy(in: context, dirtyRect: dirtyRect)
        }
        NSAppearance.current = previousAppearance
        NSGraphicsContext.current = nil
        context.restoreGState()
    }

    /// The draggable band at the top of windows whose content covers the title bar.
    internal static let _titleBarBandHeight: CGFloat = 28

    /// Called by views when a region in their coordinates needs repainting.
    internal func _viewNeedsDisplay(_ view: NSView, rect: NSRect) {
        var r = view._dirtyRectInWindow(rect)
        // What a scroll view's clip hides is not drawn: a row appended below the visible
        // rows marks nothing on screen. An empty area marks nothing either (a view added
        // with a zero frame grew the platform's dirty rectangle to its origin).
        var ancestor = view.superview
        while let v = ancestor, !r.isNull, !r.isEmpty {
            if v is NSClipView { r = r.intersection(v._dirtyRectInWindow(v.bounds)) }
            ancestor = v.superview
        }
        guard !r.isNull, !r.isEmpty, r.width.isFinite, r.height.isFinite else { return }
        _GlassRegistry.noteInvalidation(in: self, from: view, rect: r)
        _noteDirty(r)
        _platform?.setNeedsDisplay(r)
    }

    /// The areas views asked to repaint since the last paint (window coordinates, whole
    /// points), nil when the whole window must be. A platform keeps one dirty rectangle
    /// (the Host window, Win32's `rcPaint`), so three meters in three list rows would
    /// repaint the rows' text between them; the paint draws these areas one by one instead.
    private var _pendingDirtyRects: [NSRect]? = []
    private static let _maxPendingDirtyRects = 12

    /// The window repaints as a whole (a new appearance, background, scale or layer host).
    /// The system appearance flipped (NSApplication): the views of this window and of its
    /// overlays hear it and every one repaints (layer-hosted views keep their rasterised
    /// contents until marked, so the whole tree is marked).
    internal func _systemAppearanceDidChange() {
        guard _appearance == nil else { return }
        func mark(_ v: NSView) {
            v.needsDisplay = true
            for s in v.subviews { mark(s) }
        }
        for root in [_contentView, _toolbarView, _accessoryHost, _menuBarRow, _windowButtons] as [NSView?] {
            guard let root else { continue }
            root._effectiveAppearanceDidChange()
            mark(root)
        }
        _ensureWindowButtons()
        _setNeedsDisplayWhole()
    }

    internal func _setNeedsDisplayWhole() {
        _pendingDirtyRects = nil
        _GlassRegistry.noteInvalidation(in: self, from: nil, rect: nil)
        _scrolledAreas = []
        _platform?.setNeedsDisplay(nil)
    }

    private func _noteDirty(_ rect: NSRect) {
        guard var rects = _pendingDirtyRects else { return }
        guard !rect.isNull, !rect.isEmpty, rect.width.isFinite, rect.height.isFinite else { return }
        // Overlapping areas become one, so no pixel is drawn twice in a paint; unless their
        // union is mostly neither (a row band across a list and the scroller down its side:
        // the whole list). Then the new area loses what is already pending and the rest is
        // kept in pieces.
        var queue = [rect.integral]
        while let r0 = queue.popLast() {
            var r = r0
            var i = 0
            var split = false
            while i < rects.count {
                let e = rects[i]
                if e.contains(r) { split = true; break }
                // A positive-area overlap, not `intersects`: corelibs Foundation answers true for
                // rects that only touch, whose difference is the rect itself, over and over.
                let inter = r.intersection(e)
                let overlaps = !inter.isNull && inter.width > 0 && inter.height > 0
                if overlaps || r.contains(e) {
                    let u = r.union(e)
                    let covered = r.width * r.height + e.width * e.height - (overlaps ? inter.width * inter.height : 0)
                    if r.contains(e) || u.width * u.height <= covered * 1.25 {
                        r = u; rects.remove(at: i); i = 0; continue
                    }
                    let pieces = NSView._difference(r, e)
                    guard pieces.count != 1 || pieces[0] != r else { i += 1; continue }
                    queue.append(contentsOf: pieces)
                    split = true
                    break
                }
                i += 1
            }
            if !split { rects.append(r) }
        }
        if rects.count > NSWindow._maxPendingDirtyRects { rects = [rects.reduce(NSRect.null) { $0.union($1) }] }
        _pendingDirtyRects = rects
    }

    /// The areas this paint draws within the platform's `dirtyRect`: the views' own when
    /// they account for all of it, else the whole dirty rectangle (an expose, a resize,
    /// a repaint the platform asked for itself). A clip view's area the backing store
    /// scrolled by copy is accounted for: the platform may present it (Win32 marks it
    /// dirty so the moved pixels reach the screen) without the window drawing it.
    private func _takePaintRects(_ dirtyRect: NSRect) -> [NSRect] {
        let pending = _pendingDirtyRects
        let scrolled = _scrolledAreas
        _pendingDirtyRects = []
        _scrolledAreas = []
        guard _isOpaque, let rects = pending, rects.count > 1 || !scrolled.isEmpty else { return [dirtyRect] }
        let box = (rects + scrolled).reduce(NSRect.null) { $0.union($1) }
        guard box.insetBy(dx: -2, dy: -2).contains(dirtyRect) else { return [dirtyRect] }
        let parts = rects.map { $0.intersection(dirtyRect) }.filter { !$0.isNull && !$0.isEmpty }
        if parts.isEmpty, !scrolled.isEmpty { return [] }
        return parts.isEmpty ? [dirtyRect] : parts
    }

    // MARK: Scrolling by copy

    /// Clip-view areas (window coordinates) whose pixels the backing store moved since the
    /// last paint: they need no drawing.
    private var _scrolledAreas: [NSRect] = []
    /// A paint is drawing: the backing store is in use and the paint rects are taken.
    private var _painting = false

    /// What of `clip` the window shows (window coordinates, snapped inward to whole
    /// pixels), when its pixels can be moved by copy: an untransformed clip view in an
    /// opaque window that composites its views itself. Nil otherwise.
    internal func _scrollCopyArea(of clip: NSClipView) -> NSRect? {
        guard _isOpaque, !_hostsLayersNatively, !_painting, _pendingDirtyRects != nil, let cv = _contentView, clip.isDescendant(of: cv) else { return nil }
        var v: NSView? = clip
        while let cur = v {
            if cur.frameRotation != 0 || cur.boundsRotation != 0 || cur.isHidden { return nil }
            v = cur.superview
        }
        var r = clip.convert(clip.bounds, to: nil)
        guard clip._dirtyRectInWindow(clip.bounds) == r else { return nil }      // a layer transform above
        var ancestor = clip.superview
        while let a = ancestor, !r.isNull {
            if a is NSClipView || a.clipsToBounds || a === cv { r = r.intersection(a.convert(a.bounds, to: nil)) }
            ancestor = a.superview
        }
        let scale = max(1, backingScaleFactor)
        guard !r.isNull, r.minX.isFinite, r.minY.isFinite, r.width.isFinite, r.height.isFinite else { return nil }
        let x0 = (r.minX * scale).rounded(.up) / scale, y0 = (r.minY * scale).rounded(.up) / scale
        let x1 = (r.maxX * scale).rounded(.down) / scale, y1 = (r.maxY * scale).rounded(.down) / scale
        guard x1 > x0, y1 > y0 else { return nil }
        return NSRect(x: x0, y: y0, width: x1 - x0, height: y1 - y0)
    }

    /// Moves the pixels of `visible` (from `_scrollCopyArea`, taken before the scroll) by
    /// `delta` in the backing store and marks what the copy cannot supply: the uncovered
    /// band, the views drawn over the clip view (their pixels moved with the content), the
    /// slivers between the clip view's edge and the pixel grid, and the pending dirty areas
    /// inside the clip, moved with their content. False when the copy is not possible; the
    /// clip view then repaints what it shows.
    internal func _scrollBacking(of clip: NSClipView, visible: NSRect, by delta: NSSize) -> Bool {
        guard let platform = _platform, _pendingDirtyRects != nil, !_painting else { return false }
        guard delta.width.isFinite, delta.height.isFinite, delta != .zero,
              abs(delta.width) < visible.width, abs(delta.height) < visible.height else { return false }
        let scale = max(1, backingScaleFactor)
        func whole(_ v: CGFloat) -> Bool { abs(v * scale - (v * scale).rounded()) < 0.001 }
        guard whole(delta.width), whole(delta.height) else { return false }
        // Views over the clip view repaint where they were and where their pixels went. A
        // view under a transparent clip view would move with the content: no copy.
        var overlays: [(NSView, NSRect)] = []
        var child: NSView = clip
        while let sup = child.superview {
            let subs = sup.subviews
            if let i = subs.firstIndex(where: { $0 === child }) {
                for (j, s) in subs.enumerated() where j != i && !s.isHidden {
                    let r = s.convert(s.bounds, to: nil)
                    guard r.intersects(visible) else { continue }
                    if j < i {
                        // One colour over the whole area looks the same moved.
                        if !clip.isOpaque, !(s._drawsUniformFill && s.subviews.isEmpty && r.contains(visible)) { return false }
                    } else {
                        overlays.append((s, r.intersection(visible)))
                        let moved = r.offsetBy(dx: delta.width, dy: delta.height).intersection(visible)
                        if !moved.isNull, !moved.isEmpty { overlays.append((s, moved)) }
                    }
                }
            }
            if sup === _contentView { break }
            child = sup
        }
        // The window's own chrome drawn over the content.
        if _showsWindowButtons, let cv = _contentView,
           NSRect(x: 0, y: cv.bounds.height - NSWindow._titleBarBandHeight, width: cv.bounds.width, height: NSWindow._titleBarBandHeight).intersects(visible) { return false }
        var chrome: [NSRect] = []
        for t in [_toolbarView as NSView?, _accessoryHost as NSView?, _menuBarRow as NSView?] {
            guard let t, !t.isHidden else { continue }
            let r = t.convert(t.bounds, to: nil)
            if r.intersects(visible) { chrome.append(r.intersection(visible)); chrome.append(r.offsetBy(dx: delta.width, dy: delta.height).intersection(visible)) }
        }
        guard platform.scrollBacking(visible, by: delta) else { return false }
        if NSView._traceInvalidation { NSView._trace("scroll by copy \(type(of: clip)) \(visible) by \(delta)") }
        // What was waiting to repaint inside the clip moved with its content.
        let pending = _pendingDirtyRects ?? []
        _pendingDirtyRects = []
        for r in pending {
            for outside in NSView._difference(r, visible) { _noteDirty(outside) }
            let inside = r.intersection(visible)
            guard !inside.isNull, !inside.isEmpty else { continue }
            let moved = inside.offsetBy(dx: delta.width, dy: delta.height).intersection(visible)
            if !moved.isNull, !moved.isEmpty { _noteDirty(moved); platform.setNeedsDisplay(moved) }
        }
        _scrolledAreas.append(visible)
        // The band the scroll uncovered, and the clip view's edges off the pixel grid.
        let shown = clip.convert(clip.bounds, to: nil)
        var exposed = NSView._difference(visible, visible.offsetBy(dx: delta.width, dy: delta.height))
        exposed += NSView._difference(shown, visible)
        for e in exposed where !e.isEmpty { clip.setNeedsDisplay(clip.convert(e, from: nil)) }
        for (s, r) in overlays { s.setNeedsDisplay(s.convert(r, from: nil)) }
        for r in chrome where !r.isNull && !r.isEmpty { _noteDirty(r); platform.setNeedsDisplay(r) }
        // The content beneath any glass over the area (or mirrored from it) moved with the
        // copy: those samples go stale and their surfaces redraw (ADR-0052).
        _GlassRegistry.noteInvalidation(in: self, from: nil, rect: visible)
        return true
    }

    /// A view needs layout: the platform runs `platformWindowLayout` before its next paint,
    /// and the views layout moves or updates invalidate themselves. No pixel is dirtied for
    /// the request itself: the previous one-pixel tickle at the origin, unioned by Win32 with
    /// a meter at the top of the window, made every frame a whole-window paint.
    internal func _viewNeedsLayout() {
        _platform?.requestLayout()
    }

    /// The layout pass a `requestLayout` asked for, before the platform paints: the same
    /// views the paint lays out, so what moved marks itself before the paint area is fixed.
    public func platformWindowLayout() {
        _contentView?.layoutSubtreeIfNeeded()
        if !_hostsLayersNatively, let t = _toolbarView, !t.isHidden { t.layoutSubtreeIfNeeded() }
        if !_hostsLayersNatively, let a = _accessoryHost, !a.isHidden { a.layoutSubtreeIfNeeded() }
        if !_hostsLayersNatively, let m = _menuBarRow, !m.isHidden { m.layoutSubtreeIfNeeded() }
    }

    /// Feeds the event to the gesture recognizers of the target view and its ancestors
    /// (AppKit routes to every recognizer up the hit view's chain). Returns true when a
    /// tracking recognizer asked for the view not to see this event.
    private func _routeToGestureRecognizers(_ event: NSEvent, target: NSResponder) -> Bool {
        var view: NSView? = target as? NSView
        var delayed = false
        while let v = view {
            for r in v.gestureRecognizers {
                let tracking = r.state == .began || r.state == .changed
                r._receive(event)
                if r._delays(event, tracking: tracking) { delayed = true }
            }
            view = v.superview
        }
        return delayed
    }

    private func _dispatchMouse(_ event: NSEvent, to target: NSResponder) {
        if _routeToGestureRecognizers(event, target: target) { return }
        switch event.type {
        case .leftMouseDown: target.mouseDown(with: event)
        case .leftMouseUp: target.mouseUp(with: event)
        case .leftMouseDragged: target.mouseDragged(with: event)
        case .rightMouseDown: target.rightMouseDown(with: event)
        case .rightMouseUp: target.rightMouseUp(with: event)
        case .rightMouseDragged: target.rightMouseDragged(with: event)
        case .otherMouseDown: target.otherMouseDown(with: event)
        case .otherMouseUp: target.otherMouseUp(with: event)
        case .otherMouseDragged: target.otherMouseDragged(with: event)
        case .mouseMoved: target.mouseMoved(with: event)
        case .scrollWheel: target.scrollWheel(with: event)
        case .mouseEntered: target.mouseEntered(with: event)
        case .mouseExited: target.mouseExited(with: event)
        case .magnify: target.magnify(with: event)
        case .rotate: target.rotate(with: event)
        case .swipe: target.swipe(with: event)
        case .smartMagnify: target.smartMagnify(with: event)
        case .beginGesture: target.beginGesture(with: event)
        case .endGesture: target.endGesture(with: event)
        case .pressure: target.pressureChange(with: event)
        default: break
        }
    }

    // MARK: PlatformWindowOwner

    public func platformWindowDidChangeFrame(_ frame: NSRect) {
        if NSView._traceInvalidation { NSView._trace("frame \'\(_title)\' \(frame)") }
        let old = _lastFrame
        _lastFrame = frame
        let cr = contentRect(forFrameRect: frame)
        // A sheet mid-slide keeps its full-size content pinned to the top (ADR-0019).
        if _sheetSlide == nil, let cv = _contentView, cv.frame.size != cr.size {
            cv.setFrameSize(cr.size)
        }
        _ensureWindowButtons()
        if old.size != frame.size {
            post(NSWindow.didResizeNotification)
            delegate?.windowDidResize(Notification(name: NSWindow.didResizeNotification, object: self))
        }
        if old.origin != frame.origin {
            post(NSWindow.didMoveNotification)
            delegate?.windowDidMove(Notification(name: NSWindow.didMoveNotification, object: self))
        }
        _noteScreen()
        if !_sheets.isEmpty { _layoutSheets() }
        if !_frameAutosaveName.isEmpty, old != frame { saveFrame(usingName: _frameAutosaveName) }
    }

    /// Posts `didChangeScreenNotification` when the move or resize put the window on
    /// another screen (a monitor of another scale on Windows sends WM_DPICHANGED too).
    private func _noteScreen() {
        guard let s = screen else { return }
        let name = s.localizedName
        guard name != _lastScreenName else { return }
        let first = _lastScreenName == nil
        _lastScreenName = name
        guard !first else { return }        // the first sighting, at creation, before a title exists
        if NSView._traceInvalidation { NSView._trace("screen \'\(_title)\' \(name) scale \(s.backingScaleFactor)") }
        post(NSWindow.didChangeScreenNotification)
        delegate?.windowDidChangeScreen(Notification(name: NSWindow.didChangeScreenNotification, object: self))
    }

    public func platformWindowShouldClose() -> Bool {
        if _isBlockedBySheet { Platform.backend.beep(); return false }    // the close button is disabled under a sheet
        let should = delegate?.windowShouldClose(self) ?? true
        if NSView._traceInvalidation { NSView._trace("shouldClose \'\(_title)\' -> \(should)") }
        guard should, let wc = _windowController, let doc = wc.document as? NSDocument else { return should }
        // The native close button on a document window: the document decides, and closes
        // the window itself when it may.
        doc._shouldCloseWindowController(wc) { [weak self] shouldClose in if shouldClose { self?.close() } }
        return false
    }

    public func platformWindowWillClose() {
        if !_isClosing { close() }
    }

    public func platformWindowDidBecomeKey() { becomeKey() }
    public func platformWindowDidResignKey() { resignKey() }

    public func platformWindowDidChangeBackingScaleFactor(_ scale: CGFloat) {
        if NSView._traceInvalidation { NSView._trace("backing scale \'\(_title)\' \(scale)") }
        post(NSWindow.didChangeBackingPropertiesNotification)
        delegate?.windowDidChangeBackingProperties(Notification(name: NSWindow.didChangeBackingPropertiesNotification, object: self))
        func visit(_ v: NSView) {
            v.layer?.contentsScale = scale        // re-rasterises the layer, so a hosted scene recommits
            v.viewDidChangeBackingProperties()
            v.subviews.forEach(visit)
        }
        if let cv = _contentView { visit(cv) }
        _setLayerSceneNeedsCommit()
        // The backing store is a new pixel size: everything is drawn again at the new scale.
        _setNeedsDisplayWhole()
    }

    /// The area (points) the last paint drew, its rects one by one (tests).
    internal private(set) var _lastPaintArea: CGFloat = 0
    /// The areas the last paint drew (tests read what a scroll or an animation frame cost).
    internal private(set) var _lastPaintRects: [NSRect] = []
    /// One entry per walk of the view trees the last paint made: the views it entered and
    /// the views whose `draw(_:)` ran (the frame trace and tests, ADR-0054).
    internal private(set) var _lastPaintWalks: [(visited: Int, drawn: Int)] = []

    public func platformWindowDraw(into context: CGContext, dirtyRect: NSRect) {
        if NSView._traceInvalidation { NSView._trace("paint \'\(_title)\' \(dirtyRect)") }
        // Taken before layout: what this paint's layout moves marks the next frame.
        let paintRects = _takePaintRects(dirtyRect)
        _painting = true
        defer { _painting = false }
        _lastPaintArea = paintRects.reduce(CGFloat(0)) { $0 + $1.width * $1.height }
        _lastPaintRects = paintRects
        _commitLayerSceneIfNeeded()
        // Geometry settled for this frame: areas under a pointer that did not move still enter or exit.
        if _trackingAreasDirty { _contentView?.layoutSubtreeIfNeeded(); _evaluateTrackingAreas(at: _lastMouseLocation, event: nil, dragging: false) }
        context.saveGState()
        // The background is a dynamic colour: resolve it under the window's appearance, as the
        // views do, so a dark-themed system gets a dark window behind its light text.
        let previousAppearance = NSAppearance.current
        NSAppearance.current = effectiveAppearance
        let t0 = NSView._traceFrames ? NSView._traceClock() : 0
        _contentView?.layoutSubtreeIfNeeded()
        if !_hostsLayersNatively, let t = _toolbarView, !t.isHidden { t.layoutSubtreeIfNeeded() }
        if !_hostsLayersNatively, let a = _accessoryHost, !a.isHidden { a.layoutSubtreeIfNeeded() }
        if !_hostsLayersNatively, let m = _menuBarRow, !m.isHidden { m.layoutSubtreeIfNeeded() }
        let t1 = NSView._traceFrames ? NSView._traceClock() : 0
        var walks: [(visited: Int, drawn: Int)] = []
        var walkMilliseconds: [Double] = []
        let text0 = _NSPaintTextCounters.read()
        for rect in paintRects {
            let visited0 = NSView._paintViewsVisited, drawn0 = NSView._paintViewsDrawn
            let w0 = NSView._traceFrames ? NSView._traceClock() : 0
            defer {
                walks.append((NSView._paintViewsVisited - visited0, NSView._paintViewsDrawn - drawn0))
                if NSView._traceFrames { walkMilliseconds.append(NSView._traceClock() - w0) }
            }
            context.saveGState()
            if paintRects.count > 1 || rect != dirtyRect { context.clip(to: rect) }
            if _isOpaque {
                context.setFillColor(_backgroundColor.cgColor)
                context.fill(rect)
            }
            _contentView?._displayHierarchy(in: context, dirtyRect: rect)
            if !_hostsLayersNatively, let t = _toolbarView, !t.isHidden { t._displayHierarchy(in: context, dirtyRect: rect) }
            if !_hostsLayersNatively, let a = _accessoryHost, !a.isHidden { a._displayHierarchy(in: context, dirtyRect: rect) }
            if !_hostsLayersNatively, let m = _menuBarRow, !m.isHidden { m._displayHierarchy(in: context, dirtyRect: rect) }
            if _showsWindowButtons, !_hostsLayersNatively, let buttons = _ensureWindowButtons() {
                buttons._displayHierarchy(in: context, dirtyRect: rect)
            }
            if _dimsForSheet {
                // macOS dims the window behind a sheet; a dark window a little more.
                let dark = effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
                context.setFillColor(CGColor(gray: 0, alpha: dark ? 0.3 : 0.15))
                context.fill(rect)
            }
            context.restoreGState()
        }
        _lastPaintWalks = walks
        if NSView._traceFrames {
            let area = paintRects.reduce(CGFloat(0)) { $0 + $1.width * $1.height }
            let perWalk = zip(walks, walkMilliseconds).map { String(format: "%d/%d %.2fms", $0.0.drawn, $0.0.visited, $0.1) }.joined(separator: ", ")
            let text = _NSPaintTextCounters.read().since(text0)
            NSView._trace(String(format: "frames paint '%@' layout %.2f ms draw %.2f ms dirty %.0fx%.0f, %d rects, %.0f pt², %d walks, views drawn/entered and time per walk: %@; strings drawn %d (%.2f ms, %d laid out), fonts made %d (%.2f ms)", _title, t1 - t0, NSView._traceClock() - t1, dirtyRect.width, dirtyRect.height, paintRects.count, area, walks.count, perWalk, text.stringsDrawn, text.drawMilliseconds, text.linesLaidOut, text.fontsMade, text.fontMilliseconds))
        }
        NSAppearance.current = previousAppearance
        NSGraphicsContext.current = nil
        context.restoreGState()
    }

    public func platformDragEntered(_ drag: PlatformDragInfo) -> NSDragOperation { _NSPlatformDragDelivery.entered(drag, window: self) }
    public func platformDragUpdated(_ drag: PlatformDragInfo) -> NSDragOperation { _NSPlatformDragDelivery.updated(drag, window: self) }
    public func platformDragExited() { _NSPlatformDragDelivery.exited(window: self) }
    public func platformDrop(_ drag: PlatformDragInfo) -> NSDragOperation { _NSPlatformDragDelivery.drop(drag, window: self) }
    public func platformWindowDispatch(_ event: NSEvent) {
        NSApplication.shared.sendEvent(event)
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/init(contentrect:stylemask:backing:defer:)
    @MainActor public init(contentRect: NSRect, styleMask style: NSWindow.StyleMask, backing backingStoreType: NSWindow.BackingStoreType, defer flag: Bool) {
        _styleMask = style
        super.init()
        let app = NSApplication.shared
        _windowNumber = app._allocateWindowNumber()
        _platform = Platform.backend.makeWindow(owner: self, contentRect: contentRect, styleMask: style)
        _updateChrome()
        _lastFrame = _platform?.frame ?? contentRect
        _firstResponder = self
        let cv = NSView(frame: NSRect(origin: .zero, size: contentRect.size))
        cv.autoresizingMask = [.width, .height]
        _setContentView(cv)
        app._register(window: self)
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/init(contentrect:stylemask:backing:defer:screen:)
    @MainActor public convenience init(contentRect: NSRect, styleMask style: NSWindow.StyleMask, backing backingStoreType: NSWindow.BackingStoreType, defer flag: Bool, screen: NSScreen?) {
        var rect = contentRect
        if let screen { rect.origin.x += screen.frame.minX; rect.origin.y += screen.frame.minY }
        self.init(contentRect: rect, styleMask: style, backing: backingStoreType, defer: flag)
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/init(contentviewcontroller:)
    @available(macOS 10.10, *)
    @MainActor public convenience init(contentViewController: NSViewController) {
        let v = contentViewController.view
        var size = v.frame.size
        if size.width <= 0 || size.height <= 0 {
            let fitting = v.fittingSize
            size = NSSize(width: max(fitting.width, 100), height: max(fitting.height, 100))
        }
        self.init(contentRect: NSRect(origin: .zero, size: size), styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
        self.contentViewController = contentViewController
        if let t = contentViewController.title { title = t }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/init(windowref:)
    /// Out of scope (ADR-0036): Carbon window references exist only on macOS.
    @MainActor public convenience init?(windowRef: UnsafeMutableRawPointer) { appleOnlyUnavailable("NSWindow(windowRef:) — Carbon WindowRef is macOS-only") }
    /// The end of the `cursorUpdate(with:)` chain: nothing above set a cursor, so the arrow shows.
    @MainActor open override func cursorUpdate(with event: NSEvent) { NSCursor.arrow.set() }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/acceptsmousemovedevents
    @MainActor open var acceptsMouseMovedEvents: Bool {
        get { _acceptsMouseMovedEvents }
        set { _acceptsMouseMovedEvents = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/addchildwindow(_:ordered:)
    @MainActor open func addChildWindow(_ childWin: NSWindow, ordered place: NSWindow.OrderingMode) {
        _childWindows.append(childWin)
        childWin._parent = self
        if place == .above { childWin.orderFront(nil) } else { childWin.orderBack(nil) }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/addtabbedwindow(_:ordered:)
    @available(macOS 10.12, *)
    /// Window tabs are not modelled (ADR-0036): the window is ordered next to this one as
    /// a separate window, which is what AppKit shows with tabbing turned off.
    @MainActor open func addTabbedWindow(_ window: NSWindow, ordered: NSWindow.OrderingMode) {
        window.order(ordered == .below ? .below : .above, relativeTo: windowNumber)
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/addtitlebaraccessoryviewcontroller(_:)
    @available(macOS 10.10, *)
    @MainActor open func addTitlebarAccessoryViewController(_ childViewController: NSTitlebarAccessoryViewController) { _insertTitlebarAccessory(childViewController, at: _titlebarAccessories.count) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/allowsautomaticwindowtabbing
    @available(macOS 10.12, *)
    @MainActor class public var allowsAutomaticWindowTabbing: Bool {
        get { _allowsAutomaticWindowTabbing }
        set { _allowsAutomaticWindowTabbing = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/allowsconcurrentviewdrawing
    @MainActor open var allowsConcurrentViewDrawing: Bool {
        get { _allowsConcurrentViewDrawing }
        set { _allowsConcurrentViewDrawing = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/allowstooltipswhenapplicationisinactive
    @MainActor open var allowsToolTipsWhenApplicationIsInactive: Bool {
        get { _allowsToolTipsWhenApplicationIsInactive }
        set { _allowsToolTipsWhenApplicationIsInactive = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/alphavalue
    @MainActor open var alphaValue: CGFloat {
        get { _alphaValue }
        set { _alphaValue = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/anchorattribute(for:)
    /// Which edge stays put when constraints resize the window: left and top by default.
    @MainActor open func anchorAttribute(for orientation: NSLayoutConstraint.Orientation) -> NSLayoutConstraint.Attribute { _anchorAttributes[orientation] ?? (orientation == .horizontal ? .left : .top) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/animationbehavior
    @MainActor open var animationBehavior: NSWindow.AnimationBehavior {
        get { _animationBehavior }
        set { _animationBehavior = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/animationresizetime(_:)
    /// AppKit's curve: 0 for no change, growing with the logarithm of the farthest edge's
    /// travel d (≈0.17 s at 100 pt, ≈0.33 s at 300 pt): k·ln(1 + d/100), k scaled by
    /// the `NSWindowResizeTime` user default (0.2 s) as AppKit scales it.
    @MainActor open func animationResizeTime(_ newFrame: NSRect) -> TimeInterval {
        let f = frame
        let d = max(abs(newFrame.minX - f.minX), abs(newFrame.maxX - f.maxX), abs(newFrame.minY - f.minY), abs(newFrame.maxY - f.maxY))
        guard d > 0 else { return 0 }
        let base = UserDefaults.standard.object(forKey: "NSWindowResizeTime") as? Double ?? 0.2
        return 0.16727951957513346 / log(2) * (base / 0.2) * log(1 + Double(d) / 100)
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/appearancesource
    @available(macOS 10.14, *)
    @MainActor open var appearanceSource: (any NSAppearanceCustomization)! {
        get { _appearanceSource as? any NSAppearanceCustomization }
        set { _appearanceSource = newValue as? NSObject }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/arecursorrectsenabled
    @MainActor open var areCursorRectsEnabled: Bool { _cursorRectsEnabled }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/aspectratio
    @MainActor open var aspectRatio: NSSize {
        get { _aspectRatio }
        set { _aspectRatio = newValue; if newValue != .zero { _contentAspectRatio = .zero }; _applyResizeConstraints() }
    }
    /// Hands the aspect ratios and increments to the platform for user resizes.
    private func _applyResizeConstraints() {
        var c = PlatformResizeConstraints()
        c.aspectRatio = _aspectRatio
        c.contentAspectRatio = _contentAspectRatio
        c.resizeIncrements = _resizeIncrements
        c.contentResizeIncrements = _contentResizeIncrements
        _platform?.setResizeConstraints(c)
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/attachedsheet
    @MainActor open var attachedSheet: NSWindow? { _sheets.first { $0._sheetIsPresented } }

    // MARK: Sheets (ADR-0019)
    //
    // `_sheets` is the queue: the sheet presented now (attached to the platform window,
    // ordered in, key) and the ones waiting to be presented when it ends. A critical sheet
    // is inserted at the front and presented in front of the one already up.
    private var _sheets: [NSWindow] = []
    private var _sheetCompletions: [ObjectIdentifier: (NSApplication.ModalResponse) -> Void] = [:]
    private weak var _sheetParent: NSWindow?
    /// Presented (attached, ordered in) rather than waiting in the parent's queue.
    private var _sheetIsPresented = false
    /// The slide in or out running on this sheet.
    /// While a sheet slides it shows no shadow: on Win32 a borderless window's shadow is a
    /// WS_THICKFRAME frame (ADR-0016), and Windows never sizes such a window below its
    /// border width (about 14 px), so the slide could not start 1 point tall (the drawer
    /// hit the same, PR 68). `hasShadow` itself is unchanged; the chrome follows.
    private var _sheetSlide: _NSSheetSlide? = nil {
        didSet { if (oldValue == nil) != (_sheetSlide == nil) { _updateChrome() } }
    }
    /// Escape ends this sheet with `.cancel` when no key equivalent took it (SwiftUI's
    /// `.sheet`, as on macOS). Not part of Apple's API: SwiftUI sets it on its sheets.
    public var _cancelsSheetOnEscape = false
    /// How long the slide in takes (the slide out takes four fifths); 0 skips the
    /// animation. Off on the headless host backend (tests and the macOS host build), whose
    /// run loop nobody spins for frames; the slide test turns it on. Not part of Apple's API.
    public static var _sheetAnimationDuration: TimeInterval = Platform.backend is HostBackend ? 0 : 0.25
    /// The window is closed once its sheet session ends (after the slide out): for sheets
    /// the framework makes and nobody keeps (alert panels, SwiftUI sheets), so they do not
    /// linger hidden in the application's window list. Not part of Apple's API.
    public var _closesAfterSheetEnds = false
    /// The sheet sits centred on its parent (clamped under the title band and toolbar)
    /// rather than hanging from the top of the content: alert sheets, as on macOS 26. Not
    /// part of Apple's API: NSAlert sets it on its panel.
    public var _sheetCentresInParent = false
    /// While a sheet is up the parent's content is drawn dimmed, as macOS dims a window
    /// behind its sheet.
    internal var _dimsForSheet: Bool { attachedSheet != nil }

    /// A window with an attached sheet does not take input; the sheet does.
    private var _isBlockedBySheet: Bool { attachedSheet != nil }

    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/beginsheet(_:completionhandler:)
    @MainActor open func beginSheet(_ sheetWindow: NSWindow, completionHandler handler: ((NSApplication.ModalResponse) -> Void)? = nil) {
        _beginSheet(sheetWindow, critical: false, completionHandler: handler)
    }

    private func _beginSheet(_ sheet: NSWindow, critical: Bool, completionHandler handler: ((NSApplication.ModalResponse) -> Void)?) {
        guard sheet !== self, sheet._sheetParent == nil, !_sheets.contains(where: { $0 === sheet }) else { return }
        if NSView._traceInvalidation { NSView._trace("beginSheet '\(_title)' <- '\(sheet._title)'\(critical ? " critical" : "") queued \(_sheets.count)") }
        if let h = handler { _sheetCompletions[ObjectIdentifier(sheet)] = h }
        sheet._sheetParent = self
        sheet._sheetIsPresented = false
        if critical {
            _sheets.insert(sheet, at: 0)
            _presentSheet(sheet)
        } else {
            _sheets.append(sheet)
            if attachedSheet == nil { _presentSheet(sheet) }
        }
    }

    /// Attaches the sheet to the platform window, places it under the title band (or the
    /// toolbar), orders it front, makes it key and slides it in.
    private func _presentSheet(_ sheet: NSWindow) {
        post(NSWindow.willBeginSheetNotification)
        sheet._sheetIsPresented = true
        _setNeedsDisplayWhole()                 // the content dims behind the sheet
        sheet._sheetSlide?.finish()
        sheet._reopenIfNeeded()
        sheet._attachAsSheet(to: self)
        let target = _sheetFrame(for: sheet)
        sheet._platformWindow?.frame = target
        let appearing = !sheet.isVisible
        if appearing { sheet._contentView?._windowVisibilityWillChange(true) }
        if sheet._sheetAnimates {
            let slide = _NSSheetSlide(sheet: sheet, target: target, direction: .in, duration: NSWindow._sheetAnimationDuration) { [weak sheet] in
                sheet?._sheetSlide = nil
            }
            sheet._sheetSlide = slide
            slide.start()
        }
        sheet._platformWindow?.show()
        sheet._platformWindow?.displayIfNeeded()
        if appearing { sheet._contentView?._windowVisibilityDidChange(true) }
        sheet.makeKey()
    }

    /// Whether the slide runs for this sheet: not when the window opts out of animation or
    /// the duration is zero.
    private var _sheetAnimates: Bool { _animationBehavior != .none && NSWindow._sheetAnimationDuration > 0 }

    /// Switches the platform window into (or out of) its attached, frameless form, keeping
    /// the content size: the frame/content conversion changes with the attachment.
    private func _attachAsSheet(to parent: NSWindow?) {
        guard let p = _platform else { return }
        let content = contentRect(forFrameRect: frame)
        p.attachSheet(to: parent?._platform)
        let adjusted = frameRect(forContentRect: content)
        if adjusted != frame { p.frame = adjusted }
    }

    /// Where the sheet goes: centred on the top of `contentLayoutRect` (under the title bar
    /// and the toolbar band), unless the delegate moves the attachment rect.
    private func _sheetFrame(for sheet: NSWindow) -> NSRect {
        // The attached sheet is frameless, so its frame is its content plus its own toolbar
        // band; converting to the content rect here dropped the band from the frame on
        // every layout (a sheet with a toolbar shrank by the band each time its parent
        // reported a frame, until nothing but the toolbar was left).
        let size = sheet._sheetIsPresented ? sheet.frame.size : sheet.frameRect(forContentRect: sheet.contentRect(forFrameRect: sheet.frame)).size
        let layout = contentLayoutRect
        var top = layout.maxY
        if sheet._sheetCentresInParent {
            // Centred on the whole window, never over the title band or the toolbar.
            top = min(layout.maxY, max(size.height, ((frame.height + size.height) / 2).rounded()))
        }
        var rect = NSRect(x: ((layout.width - size.width) / 2).rounded(), y: top, width: size.width, height: 0)
        if let d = delegate { rect = d.window(self, willPositionSheet: sheet, using: rect) }
        let origin = convertPoint(toScreen: rect.origin)
        let width = rect.width > 0 ? rect.width : size.width
        return NSRect(x: origin.x, y: origin.y - size.height, width: width, height: size.height)
    }

    /// The parent moved or resized: its presented sheets follow (Win32 and X11 do not move
    /// owned or transient windows with their owner).
    private func _layoutSheets() {
        for s in _sheets where s._sheetIsPresented && s._sheetSlide == nil {
            let f = _sheetFrame(for: s)
            if f != s.frame { s._platformWindow?.frame = f }
        }
    }

    /// A slide step: the frame grows down from the attachment line by `fraction` of the
    /// target height while the content stays pinned to the top.
    fileprivate func _applySheetSlide(fraction: CGFloat, target: NSRect) {
        guard let p = _platform else { return }
        let h = max(1, (target.height * min(max(fraction, 0), 1)).rounded())
        let partial = NSRect(x: target.minX, y: target.maxY - h, width: target.width, height: h)
        if let cv = _contentView {
            // The content keeps its full size (the frame less this sheet's toolbar band),
            // pinned to the top so it emerges from under the parent's title bar.
            let full = contentRect(forFrameRect: target).size
            if cv.frame.size != full { cv.setFrameSize(full) }
            cv.setFrameOrigin(NSPoint(x: 0, y: h - target.height))
        }
        if p.frame != partial { p.frame = partial }
        p.setNeedsDisplay(nil)
    }

    /// After the slide's last step: the window's final size lands with that step, and on
    /// Windows the top rows of the sheet kept whatever the resized surface held (the
    /// parent's content showed through until the next repaint), so the whole sheet is
    /// invalidated again once the step has been processed.
    fileprivate func _repaintAfterSheetSlide() {
        Platform.backend.post { [weak self] in
            guard let self, let p = self._platform else { return }
            self._contentView?.needsDisplay = true
            p.setNeedsDisplay(nil)
        }
    }

    /// Ends the sheet session on this sheet's parent with `.cancel` (a sheet closed or
    /// ordered out by other means than `endSheet`).
    private func _cancelSheetIfAttached() {
        if let p = _sheetParent { p.endSheet(self, returnCode: .cancel) }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/autorecalculatescontentborderthickness(for:)
    @MainActor open func autorecalculatesContentBorderThickness(for edge: NSRectEdge) -> Bool { _autorecalculatesContentBorderThickness[edge] ?? true }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/autorecalculateskeyviewloop
    @MainActor open var autorecalculatesKeyViewLoop: Bool {
        get { _autorecalculatesKeyViewLoop }
        set { _autorecalculatesKeyViewLoop = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/backgroundcolor
    @MainActor open var backgroundColor: NSColor! {
        get { _backgroundColor }
        set { _backgroundColor = newValue ?? .windowBackgroundColor; _setNeedsDisplayWhole() }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/backingalignedrect(_:options:)
    /// Aligns the rect's edges to backing pixels (in window coordinates), each edge
    /// rounded as `options` asks; nearest when no option names it.
    @MainActor open func backingAlignedRect(_ rect: NSRect, options: AlignmentOptions = []) -> NSRect {
        let b = convertToBacking(rect)
        func align(_ v: CGFloat, inward: AlignmentOptions, outward: AlignmentOptions, nearest: AlignmentOptions, isMin: Bool) -> CGFloat {
            if options.contains(inward) { return isMin ? v.rounded(.up) : v.rounded(.down) }
            if options.contains(outward) { return isMin ? v.rounded(.down) : v.rounded(.up) }
            return v.rounded(.toNearestOrAwayFromZero)
        }
        let minX = align(b.minX, inward: .alignMinXInward, outward: .alignMinXOutward, nearest: .alignMinXNearest, isMin: true)
        let maxX = align(b.maxX, inward: .alignMaxXInward, outward: .alignMaxXOutward, nearest: .alignMaxXNearest, isMin: false)
        let minY = align(b.minY, inward: .alignMinYInward, outward: .alignMinYOutward, nearest: .alignMinYNearest, isMin: true)
        let maxY = align(b.maxY, inward: .alignMaxYInward, outward: .alignMaxYOutward, nearest: .alignMaxYNearest, isMin: false)
        return convertFromBacking(NSRect(x: minX, y: minY, width: max(0, maxX - minX), height: max(0, maxY - minY)))
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/backinglocation
    /// Deprecated: every window's backing lives in main memory here.
    @MainActor open var backingLocation: NSWindow.BackingLocation { .mainMemory }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/backingscalefactor
    @MainActor open var backingScaleFactor: CGFloat { _platform?.backingScaleFactor ?? 1 }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/backingtype
    @MainActor open var backingType: NSWindow.BackingStoreType {
        get { _backingType }
        set { _backingType = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/becomekey()
    @MainActor open func becomeKey() {
        defer { _ensureWindowButtons(); _windowButtons?.needsDisplay = true }
        // A window with a sheet up hands the key status to the sheet (the window system
        // activated the parent: a click on its title bar, the taskbar).
        if let sheet = attachedSheet, sheet.isVisible {
            if !sheet._isKey { sheet._platformWindow?.makeKey(); sheet.becomeKey() }
            return
        }
        guard !_isKey else { return }
        if NSView._traceInvalidation { NSView._trace("becomeKey \'\(_title)\'") }
        let app = NSApplication.shared
        if let previous = app.keyWindow, previous !== self { previous.resignKey() }
        _isKey = true
        app._keyWindow = self
        _parent?._chromeActivityDidChange()
        // The first time the window is key, `initialFirstResponder` takes focus (macOS
        // does this when the window is first shown), so typing reaches the document's view.
        if firstResponder == nil || firstResponder === self, let initial = _initialFirstResponder, initial.window === self {
            makeFirstResponder(initial)
        }
        _toolbar?.validateVisibleItems()
        _updateTextInputContext()
        _redisplayControlsForKeyChange()
        post(NSWindow.didBecomeKeyNotification)
        delegate?.windowDidBecomeKey(Notification(name: NSWindow.didBecomeKeyNotification, object: self))
        _trackingActivityDidChange()
        // A window the window system activated (a click on it) is the main window too when
        // it can be one, as on macOS; a utility panel (the Fonts or Colors panel) cannot, so
        // the document window stays main and nil-target actions sent while the panel is
        // key still reach the document's first responder.
        if canBecomeMain, !_isMain { makeMain() }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/becomemain()
    @MainActor open func becomeMain() {
        guard !_isMain else { return }
        _isMain = true
        NSApplication.shared._mainWindow = self
        post(NSWindow.didBecomeMainNotification)
        delegate?.windowDidBecomeMain(Notification(name: NSWindow.didBecomeMainNotification, object: self))
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/begincriticalsheet(_:)
    @MainActor open func beginCriticalSheet(_ sheetWindow: NSWindow) async -> NSApplication.ModalResponse {
        await withCheckedContinuation { c in _beginSheet(sheetWindow, critical: true) { c.resume(returning: $0) } }
    }
    // DUPLICATE: @MainActor open func beginCriticalSheet(_ sheetWindow: NSWindow) async -> NSApplication.ModalResponse
    /// Begins a critical sheet with a completion handler: presented at once, in front of a
    /// sheet already up (the async form above wraps it). Not part of Apple's API.
    @MainActor public func _beginCriticalSheet(_ sheetWindow: NSWindow, completionHandler handler: ((NSApplication.ModalResponse) -> Void)? = nil) {
        _beginSheet(sheetWindow, critical: true, completionHandler: handler)
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/begindraggingsession(items:event:source:)
    @available(macOS 15.0, *)
    /// Starts the drag from the content view.
    @MainActor open func beginDraggingSession(items: [NSDraggingItem], event: NSEvent, source: any NSDraggingSource) -> NSDraggingSession {
        guard let view = _contentView else { preconditionFailure("NSWindow.beginDraggingSession: the window has no content view") }
        return view.beginDraggingSession(with: items, event: event, source: source)
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/beginsheet(_:)
    @MainActor open func beginSheet(_ sheetWindow: NSWindow) async -> NSApplication.ModalResponse {
        await withCheckedContinuation { c in beginSheet(sheetWindow) { c.resume(returning: $0) } }
    }
    // DUPLICATE: @MainActor open func beginSheet(_ sheetWindow: NSWindow) async -> NSApplication.ModalResponse
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/cacheimage(in:)
    /// Deprecated; AppKit's layer-backed windows ignore it, and so does the port.
    @MainActor open func cacheImage(in rect: NSRect) { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/canbecomekey
    @MainActor open var canBecomeKey: Bool { _styleMask.contains(.titled) || _styleMask.contains(.resizable) || _sheetParent != nil }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/canbecomemain
    @MainActor open var canBecomeMain: Bool { canBecomeKey && !_styleMask.contains(.utilityWindow) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/canbecomevisiblewithoutlogin
    @MainActor open var canBecomeVisibleWithoutLogin: Bool {
        get { _canBecomeVisibleWithoutLogin }
        set { _canBecomeVisibleWithoutLogin = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/canhide
    @MainActor open var canHide: Bool {
        get { _canHide }
        set { _canHide = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/canrepresent(_:)
    @available(macOS 10.12, *)
    /// Whether the window's screen shows the gamut (sRGB everywhere; P3 where the screen says so).
    @MainActor open func canRepresent(_ displayGamut: NSDisplayGamut) -> Bool { displayGamut == .sRGB || (screen?.canRepresent(displayGamut) ?? false) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/canstorecolor()
    /// True: every backing store here is colour.
    @MainActor open func canStoreColor() -> Bool { true }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/cascadetopleft(from:)
    /// Places the window's top-left corner at `topLeftPoint` (keeping it where it is for
    /// `.zero`) and returns the point for the next window, 29 pt right and down as on
    /// macOS. A window that would leave the screen's visible area starts again at its
    /// top-left corner.
    @MainActor open func cascadeTopLeft(from topLeftPoint: NSPoint) -> NSPoint {
        var topLeft = topLeftPoint
        if topLeft != .zero {
            if let visible = (NSScreen.screens.first { $0.frame.contains(topLeft) } ?? screen ?? NSScreen.main)?.visibleFrame,
               topLeft.x + frame.width > visible.maxX || topLeft.y - frame.height < visible.minY {
                topLeft = NSPoint(x: visible.minX, y: visible.maxY)
            }
            setFrameTopLeftPoint(topLeft)
        } else {
            topLeft = NSPoint(x: frame.minX, y: frame.maxY)
        }
        return NSPoint(x: topLeft.x + 29, y: topLeft.y - 29)
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/cascadingreferenceframe
    @available(macOS 15.0, *)
    @MainActor open var cascadingReferenceFrame: NSRect { frame }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/center()
    @MainActor open func center() {
        guard let s = (screen ?? NSScreen.main)?.visibleFrame else { return }
        let f = frame
        // AppKit places the window slightly above the vertical middle.
        setFrameOrigin(NSPoint(x: s.midX - f.width / 2, y: s.minY + (s.height - f.height) * 2 / 3))
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/childwindows
    @MainActor open var childWindows: [NSWindow]? { _childWindows.isEmpty ? nil : _childWindows }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/close()
    @MainActor open func close() {
        guard !_isClosing else { return }
        if NSView._traceInvalidation { NSView._trace("close \'\(_title)\'") }
        // A sheet closed by other means ends its session; a window closing with sheets up
        // ends theirs (their completion handlers hear `.cancel`).
        _sheetSlide?.finish()
        _cancelSheetIfAttached()
        for s in _sheets { endSheet(s, returnCode: .cancel) }
        _isClosing = true
        post(NSWindow.willCloseNotification)
        delegate?.windowWillClose(Notification(name: NSWindow.willCloseNotification, object: self))
        _windowController?._windowWillClose()
        let disappearing = isVisible
        let wasKey = _isKey
        if disappearing { _contentView?._windowVisibilityWillChange(false) }
        if _isKey { resignKey() }
        if _isMain { resignMain() }
        for child in _childWindows { child.close() }
        _parent?.removeChildWindow(self)
        _lastFrame = frame
        _lastContentRect = _platform?.contentRect(forFrameRect: frame)
        _platform?.close()
        _platform = nil
        if disappearing { _contentView?._windowVisibilityDidChange(false) }
        NSApplication.shared._unregister(window: self)
        // Another visible window becomes key, as AppKit does when the key window closes.
        if wasKey, let next = NSApplication.shared.windows.last(where: { $0 !== self && $0.isVisible && $0.canBecomeKey }) {
            next.makeKeyAndOrderFront(nil)
        }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/collectionbehavior
    @MainActor open var collectionBehavior: NSWindow.CollectionBehavior {
        get { _collectionBehavior }
        set { _collectionBehavior = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/colorspace
    /// The screen's colour space unless one was set.
    @MainActor open var colorSpace: NSColorSpace? {
        get { _colorSpace ?? screen?.colorSpace ?? .sRGB }
        set { _colorSpace = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/constrainframerect(_:to:)
    @MainActor open func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect {
        guard let s = screen?.visibleFrame else { return frameRect }
        var r = frameRect
        r.size.width = min(r.width, s.width)
        r.size.height = min(r.height, s.height)
        if r.maxY > s.maxY { r.origin.y = s.maxY - r.height }
        if r.minY < s.minY { r.origin.y = s.minY }
        if r.maxX > s.maxX { r.origin.x = s.maxX - r.width }
        if r.minX < s.minX { r.origin.x = s.minX }
        return r
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/contentaspectratio
    /// Live resizes keep this content proportion; zero means none. Setting it clears
    /// `aspectRatio` (AppKit keeps one of the two).
    @MainActor open var contentAspectRatio: NSSize {
        get { _contentAspectRatio }
        set { _contentAspectRatio = newValue; if newValue != .zero { _aspectRatio = .zero }; _applyResizeConstraints() }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/contentborderthickness(for:)
    @MainActor open func contentBorderThickness(for edge: NSRectEdge) -> CGFloat { _contentBorderThickness[edge] ?? 0 }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/contentlayoutguide
    @available(macOS 10.10, *)
    /// A guide on the content view covering `contentLayoutRect`.
    @MainActor open var contentLayoutGuide: Any? {
        guard let cv = _contentView else { return nil }
        if let g = _contentLayoutGuide, g.owningView === cv { return g }
        let g = NSLayoutGuide()
        g.identifier = NSUserInterfaceItemIdentifier("NSWindow-contentLayoutGuide")
        cv.addLayoutGuide(g)
        let r = contentLayoutRect
        let flipped = cv.isFlipped
        NSLayoutConstraint.activate([
            g.leadingAnchor.constraint(equalTo: cv.leadingAnchor, constant: r.minX),
            g.trailingAnchor.constraint(equalTo: cv.trailingAnchor, constant: r.maxX - cv.bounds.width),
            g.topAnchor.constraint(equalTo: cv.topAnchor, constant: flipped ? r.minY : cv.bounds.height - r.maxY),
            g.bottomAnchor.constraint(equalTo: cv.bottomAnchor, constant: flipped ? r.maxY - cv.bounds.height : -r.minY),
        ])
        _contentLayoutGuide = g
        return g
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/contentlayoutrect
    @available(macOS 10.10, *)
    /// The content's bounds less the toolbar band and the title bar accessories that
    /// overlay it on a window whose content covers the title bar.
    @MainActor open var contentLayoutRect: NSRect {
        guard var r = _contentView?.bounds else { return .zero }
        guard _styleMask.contains(.fullSizeContentView), _styleMask.contains(.titled) else { return r }
        if _toolbarMetrics != nil || !_visibleAccessories.isEmpty {
            r.size.height = max(0, min(r.height, _resolveTitlebarLayout().contentTop))
        }
        return r
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/contentmaxsize
    @MainActor open var contentMaxSize: NSSize {
        get { contentRect(forFrameRect: NSRect(origin: .zero, size: maxSize)).size }
        set { maxSize = frameRect(forContentRect: NSRect(origin: .zero, size: newValue)).size }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/contentminsize
    @MainActor open var contentMinSize: NSSize {
        get { contentRect(forFrameRect: NSRect(origin: .zero, size: minSize)).size }
        set { minSize = frameRect(forContentRect: NSRect(origin: .zero, size: newValue)).size }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/contentrect(forframerect:)
    /// The platform's content area less the toolbar band, when a toolbar is shown below
    /// the title bar: the band is part of the frame, as on macOS.
    @MainActor open func contentRect(forFrameRect frameRect: NSRect) -> NSRect {
        var r = _platform?.contentRect(forFrameRect: frameRect) ?? frameRect
        let band = _chromeBandHeight
        if band > 0 { r.size.height = max(0, r.height - band) }
        return r
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/contentrect(forframerect:stylemask:)
    @MainActor public class func contentRect(forFrameRect fRect: NSRect, styleMask style: NSWindow.StyleMask) -> NSRect { Platform.backend.contentRect(forFrameRect: fRect, styleMask: style) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/contentresizeincrements
    @MainActor open var contentResizeIncrements: NSSize {
        get { _contentResizeIncrements }
        set { _contentResizeIncrements = newValue; _applyResizeConstraints() }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/contentview
    @MainActor open var contentView: NSView? {
        get { _contentView }
        set { _setContentView(newValue) }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/contentviewcontroller
    @available(macOS 10.10, *)
    @MainActor open var contentViewController: NSViewController? {
        get { _contentViewController }
        set {
            _contentViewController = newValue
            if let vc = newValue {
                let v = vc.view
                if v.frame.size.width > 0 && v.frame.size.height > 0 && _contentView == nil { setContentSize(v.frame.size) }
                contentView = v
            }
        }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/convertfrombacking(_:)
    @MainActor open func convertFromBacking(_ rect: NSRect) -> NSRect { let s = backingScaleFactor; return NSRect(x: rect.minX / s, y: rect.minY / s, width: rect.width / s, height: rect.height / s) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/convertfromscreen(_:)
    @MainActor open func convertFromScreen(_ rect: NSRect) -> NSRect { let c = contentRect(forFrameRect: frame); return rect.offsetBy(dx: -c.minX, dy: -c.minY) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/convertpoint(fromscreen:)
    @available(macOS 10.12, *)
    @MainActor open func convertPoint(fromScreen point: NSPoint) -> NSPoint { let c = contentRect(forFrameRect: frame); return NSPoint(x: point.x - c.minX, y: point.y - c.minY) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/convertpoint(toscreen:)
    @available(macOS 10.12, *)
    @MainActor open func convertPoint(toScreen point: NSPoint) -> NSPoint { let c = contentRect(forFrameRect: frame); return NSPoint(x: point.x + c.minX, y: point.y + c.minY) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/convertpointfrombacking(_:)
    @available(macOS 10.14, *)
    @MainActor open func convertPointFromBacking(_ point: NSPoint) -> NSPoint { let s = backingScaleFactor; return NSPoint(x: point.x / s, y: point.y / s) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/convertpointtobacking(_:)
    @available(macOS 10.14, *)
    @MainActor open func convertPointToBacking(_ point: NSPoint) -> NSPoint { let s = backingScaleFactor; return NSPoint(x: point.x * s, y: point.y * s) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/converttobacking(_:)
    @MainActor open func convertToBacking(_ rect: NSRect) -> NSRect { let s = backingScaleFactor; return NSRect(x: rect.minX * s, y: rect.minY * s, width: rect.width * s, height: rect.height * s) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/converttoscreen(_:)
    @MainActor open func convertToScreen(_ rect: NSRect) -> NSRect { let c = contentRect(forFrameRect: frame); return rect.offsetBy(dx: c.minX, dy: c.minY) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/currentevent
    @MainActor open var currentEvent: NSEvent? { _currentEvent ?? NSApplication.shared.currentEvent }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/datawitheps(inside:)
    @MainActor open func dataWithEPS(inside rect: NSRect) -> Data { unimplemented("NSWindow.dataWithEPS(inside:) — no PostScript writer; use dataWithPDF(inside:)") }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/datawithpdf(inside:)
    /// The content view's PDF of `rect` (window coordinates).
    @MainActor open func dataWithPDF(inside rect: NSRect) -> Data {
        guard let cv = _contentView else { return Data() }
        return cv.dataWithPDF(inside: cv.convert(rect, from: nil))
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/deepestscreen
    /// The deepest screen the window overlaps: the one it is on (the port's screens share a depth).
    @MainActor open var deepestScreen: NSScreen? { screen }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/defaultbuttoncell
    /// The cell of the button whose key equivalent is Return; setting another moves Return to it.
    @MainActor open var defaultButtonCell: NSButtonCell? {
        get {
            if let s = _suspendedDefaultButton { return s.cell }
            func find(_ v: NSView) -> NSButtonCell? {
                if let b = v as? NSButton, b.keyEquivalent == "\r", let c = b.cell as? NSButtonCell { return c }
                for s in v.subviews { if let c = find(s) { return c } }
                return nil
            }
            return _contentView.flatMap(find)
        }
        set {
            let old = defaultButtonCell
            guard old !== newValue else { return }
            if let old { (old.controlView as? NSButton)?.keyEquivalent = ""; old.keyEquivalent = "" }
            _suspendedDefaultButton = nil
            if let newValue { if let b = newValue.controlView as? NSButton { b.keyEquivalent = "\r" } else { newValue.keyEquivalent = "\r" } }
        }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/defaultdepthlimit
    @MainActor class public var defaultDepthLimit: NSWindow.Depth { NSWindow.Depth(rawValue: 520)! }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/delegate
    @MainActor open var delegate: (any NSWindowDelegate)? {
        get { _delegate }
        set { _delegate = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/deminiaturize(_:)
    @MainActor open func deminiaturize(_ sender: Any?) {
        _platform?.deminiaturize()
        _noteDeminiaturized()
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/depthlimit
    /// The window's depth: the default (24-bit RGB here) unless one was set.
    @MainActor open var depthLimit: NSWindow.Depth {
        get { _depthLimit ?? NSWindow.defaultDepthLimit }
        set { _depthLimit = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/devicedescription
    /// The window's screen as a device: resolution (72 dpi × backing scale), size (the
    /// window's), colour space name, a screen.
    @MainActor open var deviceDescription: [NSDeviceDescriptionKey : Any] {
        let dpi = 72 * backingScaleFactor
        return [.resolution: NSValue(size: NSSize(width: dpi, height: dpi)), .size: NSValue(size: frame.size),
                .isScreen: "YES", .colorSpaceName: NSColorSpaceName.calibratedRGB, .bitsPerSample: 8]
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/didbecomekeynotification
    static public var didBecomeKeyNotification: NSNotification.Name { NSNotification.Name(rawValue: "NSWindowDidBecomeKeyNotification") }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/didbecomemainnotification
    static public var didBecomeMainNotification: NSNotification.Name { NSNotification.Name(rawValue: "NSWindowDidBecomeMainNotification") }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/didchangebackingpropertiesnotification
    static public var didChangeBackingPropertiesNotification: NSNotification.Name { NSNotification.Name(rawValue: "NSWindowDidChangeBackingPropertiesNotification") }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/didchangeocclusionstatenotification
    static public var didChangeOcclusionStateNotification: NSNotification.Name { NSNotification.Name(rawValue: "NSWindowDidChangeOcclusionStateNotification") }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/didchangescreennotification
    static public var didChangeScreenNotification: NSNotification.Name { NSNotification.Name(rawValue: "NSWindowDidChangeScreenNotification") }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/didchangescreenprofilenotification
    static public var didChangeScreenProfileNotification: NSNotification.Name { NSNotification.Name(rawValue: "NSWindowDidChangeScreenProfileNotification") }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/diddeminiaturizenotification
    static public var didDeminiaturizeNotification: NSNotification.Name { NSNotification.Name(rawValue: "NSWindowDidDeminiaturizeNotification") }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/didendliveresizenotification
    static public var didEndLiveResizeNotification: NSNotification.Name { NSNotification.Name(rawValue: "NSWindowDidEndLiveResizeNotification") }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/didendsheetnotification
    static public var didEndSheetNotification: NSNotification.Name { NSNotification.Name(rawValue: "NSWindowDidEndSheetNotification") }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/didenterfullscreennotification
    static public var didEnterFullScreenNotification: NSNotification.Name { NSNotification.Name(rawValue: "NSWindowDidEnterFullScreenNotification") }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/didenterversionbrowsernotification
    static public var didEnterVersionBrowserNotification: NSNotification.Name { NSNotification.Name(rawValue: "NSWindowDidEnterVersionBrowserNotification") }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/didexitfullscreennotification
    static public var didExitFullScreenNotification: NSNotification.Name { NSNotification.Name(rawValue: "NSWindowDidExitFullScreenNotification") }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/didexitversionbrowsernotification
    static public var didExitVersionBrowserNotification: NSNotification.Name { NSNotification.Name(rawValue: "NSWindowDidExitVersionBrowserNotification") }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/didexposenotification
    static public var didExposeNotification: NSNotification.Name { NSNotification.Name(rawValue: "NSWindowDidExposeNotification") }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/didminiaturizenotification
    static public var didMiniaturizeNotification: NSNotification.Name { NSNotification.Name(rawValue: "NSWindowDidMiniaturizeNotification") }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/didmovenotification
    static public var didMoveNotification: NSNotification.Name { NSNotification.Name(rawValue: "NSWindowDidMoveNotification") }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/didresignkeynotification
    static public var didResignKeyNotification: NSNotification.Name { NSNotification.Name(rawValue: "NSWindowDidResignKeyNotification") }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/didresignmainnotification
    static public var didResignMainNotification: NSNotification.Name { NSNotification.Name(rawValue: "NSWindowDidResignMainNotification") }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/didresizenotification
    static public var didResizeNotification: NSNotification.Name { NSNotification.Name(rawValue: "NSWindowDidResizeNotification") }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/didupdatenotification
    static public var didUpdateNotification: NSNotification.Name { NSNotification.Name(rawValue: "NSWindowDidUpdateNotification") }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/disablecursorrects()
    @MainActor open func disableCursorRects() { _cursorRectsEnabled = false }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/disableflushing()
    /// Deprecated: flushing nests and is counted; the port presents on display anyway.
    @MainActor open func disableFlushing() { _flushDisabledCount += 1 }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/disablekeyequivalentfordefaultbuttoncell()
    /// Return stops reaching the default button until `enableKeyEquivalentForDefaultButtonCell`.
    @MainActor open func disableKeyEquivalentForDefaultButtonCell() {
        guard _suspendedDefaultButton == nil, let cell = defaultButtonCell else { return }
        _suspendedDefaultButton = (cell, "\r")
        if let b = cell.controlView as? NSButton { b.keyEquivalent = "" } else { cell.keyEquivalent = "" }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/disablescreenupdatesuntilflush()
    @MainActor open func disableScreenUpdatesUntilFlush() { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/disablesnapshotrestoration()
    /// Counted; the port restores no window snapshots at launch either way.
    @MainActor open func disableSnapshotRestoration() { _snapshotRestorationDisabledCount += 1 }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/discardcachedimage()
    @MainActor open func discardCachedImage() { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/discardcursorrects()
    @MainActor open func discardCursorRects() {
        func visit(_ v: NSView) { v.discardCursorRects(); v.subviews.forEach(visit) }
        if let cv = _contentView { visit(cv) }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/discardevents(matching:before:)
    @MainActor open func discardEvents(matching mask: NSEvent.EventTypeMask, before lastEvent: NSEvent?) { NSApplication.shared.discardEvents(matching: mask, before: lastEvent) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/display()
    @MainActor open func display() { _commitLayerSceneIfNeeded(); _platform?.display() }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/displayifneeded()
    @MainActor open func displayIfNeeded() { _commitLayerSceneIfNeeded(); _platform?.displayIfNeeded() }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/displaylink(target:selector:)
    @available(macOS 14.0, *)
    @MainActor open func displayLink(target: Any, selector: Selector) -> CADisplayLink {
        _CoreAnimationHost.installIfNeeded()
        let t = target as AnyObject
        return CADisplayLink { link in _ = ActionRegistry.perform(selector, on: t, with: link) }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/displayswhenscreenprofilechanges
    @MainActor open var displaysWhenScreenProfileChanges: Bool {
        get { _displaysWhenScreenProfileChanges }
        set { _displaysWhenScreenProfileChanges = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/docktile
    @MainActor open var dockTile: NSDockTile {
        if let t = _dockTile { return t }
        let t = NSDockTile(owner: self)
        _dockTile = t
        return t
    }
    private var _dockTile: NSDockTile? = nil
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/drag(_:at:offset:event:pasteboard:source:slideback:)
    /// Deprecated: a drag of `pboard`'s contents with `image`, from the content view.
    @MainActor open func drag(_ image: NSImage, at baseLocation: NSPoint, offset initialOffset: NSSize, event: NSEvent, pasteboard pboard: NSPasteboard, source sourceObj: Any, slideBack slideFlag: Bool) {
        guard let view = _contentView else { return }
        let writer = NSPasteboardItem()
        for type in pboard.types ?? [] { if let data = pboard.data(forType: type) { _ = writer.setData(data, forType: type) } }
        let item = NSDraggingItem(pasteboardWriter: writer)
        let at = view.convert(baseLocation, from: nil)
        item.setDraggingFrame(NSRect(origin: NSPoint(x: at.x + initialOffset.width, y: at.y + initialOffset.height), size: image.size), contents: image)
        _ = view.beginDraggingSession(with: [item], event: event, source: (sourceObj as? NSDraggingSource) ?? _NSFileDragSource.shared)
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/drawers
    @MainActor open var drawers: [NSDrawer]? {
        let list = _drawers.compactMap(\.drawer)
        return list.isEmpty ? nil : list
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/enablecursorrects()
    @MainActor open func enableCursorRects() { _cursorRectsEnabled = true }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/enableflushing()
    @MainActor open func enableFlushing() { _flushDisabledCount = max(0, _flushDisabledCount - 1) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/enablekeyequivalentfordefaultbuttoncell()
    @MainActor open func enableKeyEquivalentForDefaultButtonCell() {
        guard let s = _suspendedDefaultButton else { return }
        _suspendedDefaultButton = nil
        if let b = s.cell.controlView as? NSButton { b.keyEquivalent = s.key } else { s.cell.keyEquivalent = s.key }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/enablesnapshotrestoration()
    @MainActor open func enableSnapshotRestoration() { _snapshotRestorationDisabledCount = max(0, _snapshotRestorationDisabledCount - 1) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/endediting(for:)
    @MainActor open func endEditing(for object: Any?) {
        guard let e = firstResponder as? NSTextView, e === _fieldEditor || e === _secureFieldEditor, e.superview != nil else { return }
        _ = makeFirstResponder(nil)
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/endsheet(_:)
    @MainActor open func endSheet(_ sheetWindow: NSWindow) { endSheet(sheetWindow, returnCode: .OK) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/endsheet(_:returncode:)
    @MainActor open func endSheet(_ sheetWindow: NSWindow, returnCode: NSApplication.ModalResponse) {
        guard let i = _sheets.firstIndex(where: { $0 === sheetWindow }) else { return }
        if NSView._traceInvalidation { NSView._trace("endSheet '\(_title)' -> '\(sheetWindow._title)' code \(returnCode.rawValue)") }
        _sheets.remove(at: i)
        sheetWindow._sheetParent = nil
        let completion = _sheetCompletions.removeValue(forKey: ObjectIdentifier(sheetWindow))
        if sheetWindow._sheetIsPresented {
            sheetWindow._sheetIsPresented = false
            sheetWindow._sheetSlide?.finish()
            if sheetWindow._isKey { sheetWindow.resignKey() }
            if sheetWindow._sheetAnimates, sheetWindow.isVisible {
                let target = sheetWindow.frame
                let slide = _NSSheetSlide(sheet: sheetWindow, target: target, direction: .out, duration: NSWindow._sheetAnimationDuration * 0.8) { [weak sheetWindow] in
                    guard let s = sheetWindow else { return }
                    s._sheetSlide = nil
                    s.orderOut(nil)
                    s._applySheetSlide(fraction: 1, target: target)     // full size again, hidden
                    s._attachAsSheet(to: nil)
                    if s._closesAfterSheetEnds { s.close() }
                }
                sheetWindow._sheetSlide = slide
                slide.start()
            } else {
                sheetWindow.orderOut(nil)
                sheetWindow._attachAsSheet(to: nil)
                if sheetWindow._closesAfterSheetEnds { sheetWindow.close() }
            }
        } else if sheetWindow._closesAfterSheetEnds {
            sheetWindow.close()                         // ended while still queued
        }
        _setNeedsDisplayWhole()                 // the content is no longer dimmed
        completion?(returnCode)
        post(NSWindow.didEndSheetNotification)
        // The next queued sheet comes up; otherwise the parent takes the keyboard back.
        if attachedSheet == nil, let next = _sheets.first {
            _presentSheet(next)
        } else if attachedSheet == nil, isVisible, !_isClosing {
            makeKey()
        } else if let s = attachedSheet, s.isVisible {
            s.makeKey()
        }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/fieldeditor(_:for:)
    @MainActor open func fieldEditor(_ createFlag: Bool, for object: Any?) -> NSText? {
        // A secure field edits in its own editor, which lays out bullets for the text and
        // never writes it to a pasteboard (AppKit's secure field editor does the same).
        if let secure = object as? NSSecureTextField {
            if _secureFieldEditor == nil, createFlag {
                let e = NSTextView(usingTextLayoutManager: false)    // the mask lives in NSLayoutManager
                e.frame = NSRect(x: 0, y: 0, width: 100, height: 20)
                e.isFieldEditor = true
                e.isRichText = false
                e.isAutomaticSpellingCorrectionEnabled = false
                e.isContinuousSpellCheckingEnabled = false
                _secureFieldEditor = e
            }
            if let e = _secureFieldEditor {
                let bullets = (secure.cell as? NSSecureTextFieldCell)?.echosBullets ?? true
                e._layoutManager._secureEcho = bullets ? "\u{2022}" : ""
            }
            return _secureFieldEditor
        }
        if let e = _fieldEditor { return e }
        guard createFlag else { return nil }
        let e = NSTextView(frame: NSRect(x: 0, y: 0, width: 100, height: 20))
        e.isFieldEditor = true
        _fieldEditor = e
        return e
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/firstresponder
    @MainActor open var firstResponder: NSResponder? { _firstResponder ?? self }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/flush()
    /// Deprecated: shows what was drawn (a pending display), unless flushing is disabled.
    @MainActor open func flush() { if _flushDisabledCount == 0 { displayIfNeeded() } }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/flushifneeded()
    @MainActor open func flushIfNeeded() { flush() }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/frame
    @MainActor open var frame: NSRect { _platform?.frame ?? _lastFrame }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/frameautosavename
    @MainActor open var frameAutosaveName: NSWindow.FrameAutosaveName { _frameAutosaveName }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/framedescriptor
    /// "x y w h sx sy sw sh " (window frame, then its screen's frame), as AppKit writes it.
    @MainActor open var frameDescriptor: NSWindow.PersistableFrameDescriptor {
        let f = frame, s = (screen ?? NSScreen.main)?.frame ?? .zero
        return [f.minX, f.minY, f.width, f.height, s.minX, s.minY, s.width, s.height].map { String(Int($0.rounded())) }.joined(separator: " ") + " "
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/framerect(forcontentrect:)
    @MainActor open func frameRect(forContentRect contentRect: NSRect) -> NSRect {
        var c = contentRect
        let band = _chromeBandHeight
        if band > 0 { c.size.height += band }
        return _platform?.frameRect(forContentRect: c) ?? c
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/framerect(forcontentrect:stylemask:)
    @MainActor public class func frameRect(forContentRect cRect: NSRect, styleMask style: NSWindow.StyleMask) -> NSRect { Platform.backend.frameRect(forContentRect: cRect, styleMask: style) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/gstate()
    /// Deprecated: 0, as AppKit answers.
    @MainActor open func gState() -> Int { 0 }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/graphicscontext
    /// The context the window is drawing into now (nil between draws: the port keeps no
    /// persistent backing context).
    @MainActor open var graphicsContext: NSGraphicsContext? { NSView._drawingView?.window === self ? NSGraphicsContext.current : nil }
    // SKIPPED (Foundation.NSCloseCommand not in corelibs): @MainActor func handleClose(_ command: NSCloseCommand) -> Any?
    // SKIPPED (Foundation.NSScriptCommand not in corelibs): @MainActor func handlePrint(_ command: NSScriptCommand) -> Any?
    // SKIPPED (Foundation.NSScriptCommand not in corelibs): @MainActor func handleSave(_ command: NSScriptCommand) -> Any?
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/hasactivewindowsharingsession
    @available(macOS 13.3, *)
    /// False: window sharing sessions are a macOS service.
    @MainActor open var hasActiveWindowSharingSession: Bool { false }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/hasclosebox
    @MainActor open var hasCloseBox: Bool { _styleMask.contains(.closable) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/hasdynamicdepthlimit
    @MainActor open var hasDynamicDepthLimit: Bool { _hasDynamicDepthLimit }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/hasshadow
    @MainActor open var hasShadow: Bool {
        get { _hasShadow }
        set { _hasShadow = newValue; _updateChrome() }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/hastitlebar
    @MainActor open var hasTitleBar: Bool { _styleMask.contains(.titled) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/hidesondeactivate
    @MainActor open var hidesOnDeactivate: Bool {
        get { _hidesOnDeactivate }
        set { _hidesOnDeactivate = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/ignoresmouseevents
    @MainActor open var ignoresMouseEvents: Bool {
        get { _ignoresMouseEvents }
        set { _ignoresMouseEvents = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/inliveresize
    @MainActor open var inLiveResize: Bool { false }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/initialfirstresponder
    @MainActor open var initialFirstResponder: NSView? {
        get { _initialFirstResponder }
        set { _initialFirstResponder = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/inserttitlebaraccessoryviewcontroller(_:at:)
    @available(macOS 10.10, *)
    @MainActor open func insertTitlebarAccessoryViewController(_ childViewController: NSTitlebarAccessoryViewController, at index: Int) { _insertTitlebarAccessory(childViewController, at: index) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/invalidatecursorrects(for:)
    @MainActor open func invalidateCursorRects(for view: NSView) { view._cursorRectsValid = false }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/invalidateshadow()
    @MainActor open func invalidateShadow() { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/isautodisplay
    @MainActor open var isAutodisplay: Bool {
        get { _isAutodisplay }
        set { _isAutodisplay = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/isdocumentedited
    /// The edited state shows as a dot in the close button of a package-drawn title bar
    /// (as macOS marks it) and as the platform's own mark in native title bars (an
    /// asterisk before the title on Windows and Linux).
    @MainActor open var isDocumentEdited: Bool {
        get { _isDocumentEdited }
        set {
            guard _isDocumentEdited != newValue else { return }
            _isDocumentEdited = newValue
            _platform?.setDocumentEdited(newValue)
            _ensureWindowButtons()
            _windowButtons?.close.isDocumentEdited = newValue
            if _hasClientSideTitleBar { _setNeedsDisplayWhole() }
        }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/isexcludedfromwindowsmenu
    @MainActor open var isExcludedFromWindowsMenu: Bool {
        get { _isExcludedFromWindowsMenu }
        set { _isExcludedFromWindowsMenu = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/isfloatingpanel
    /// False for a window (`NSPanel` answers its own).
    @MainActor open var isFloatingPanel: Bool { false }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/isflushwindowdisabled
    @MainActor open var isFlushWindowDisabled: Bool { _flushDisabledCount > 0 }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/iskeywindow
    @MainActor open var isKeyWindow: Bool { _isKey }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/ismainwindow
    @MainActor open var isMainWindow: Bool { _isMain }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/isminiaturizable
    @MainActor open var isMiniaturizable: Bool { _styleMask.contains(.miniaturizable) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/isminiaturized
    @MainActor open var isMiniaturized: Bool { _platform?.isMiniaturized ?? false }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/ismodalpanel
    @MainActor open var isModalPanel: Bool { false }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/ismovable
    @MainActor open var isMovable: Bool {
        get { _isMovable }
        set { _isMovable = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/ismovablebywindowbackground
    @MainActor open var isMovableByWindowBackground: Bool {
        get { _isMovableByWindowBackground }
        set { _isMovableByWindowBackground = newValue; _updateChrome() }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/isonactivespace
    /// True while shown: there is one space per screen on Windows and Linux as the port
    /// sees them (virtual desktops are not reported).
    @MainActor open var isOnActiveSpace: Bool { isVisible }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/isoneshot
    @MainActor open var isOneShot: Bool {
        get { _isOneShot }
        set { _isOneShot = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/isopaque
    @MainActor open var isOpaque: Bool {
        get { _isOpaque }
        set { _isOpaque = newValue; _updateChrome(); _setNeedsDisplayWhole() }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/isreleasedwhenclosed
    @MainActor open var isReleasedWhenClosed: Bool {
        get { _isReleasedWhenClosed }
        set { _isReleasedWhenClosed = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/isresizable
    @MainActor open var isResizable: Bool { _styleMask.contains(.resizable) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/isrestorable
    @MainActor open var isRestorable: Bool {
        get { _isRestorable }
        set { _isRestorable = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/issheet
    @MainActor open var isSheet: Bool { _sheetParent != nil }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/isvisible
    @MainActor open var isVisible: Bool { _platform?.isVisible ?? false }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/iszoomable
    /// A resizable window that can show a zoom control.
    @MainActor open var isZoomable: Bool { _styleMask.contains(.resizable) && _styleMask.contains(.titled) && !_styleMask.contains(.utilityWindow) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/iszoomed
    @MainActor open var isZoomed: Bool { _userStateFrame != nil || (_platform?.isZoomed ?? false) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/keyviewselectiondirection
    /// Which way the key view loop is moving while a view becomes first responder.
    @MainActor open var keyViewSelectionDirection: NSWindow.SelectionDirection { _keyViewSelectionDirection }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/layoutifneeded()
    @MainActor open func layoutIfNeeded() { _contentView?.layoutSubtreeIfNeeded() }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/level
    @MainActor open var level: NSWindow.Level {
        get { _level }
        set { _level = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/makefirstresponder(_:)
    @MainActor open func makeFirstResponder(_ responder: NSResponder?) -> Bool {
        let target = responder ?? self
        if _firstResponder === target { return true }
        if target !== self && !target.acceptsFirstResponder { return false }
        if let current = _firstResponder, current !== self, !current.resignFirstResponder() { return false }
        _firstResponder = target
        if target !== self && !target.becomeFirstResponder() {
            _firstResponder = self
            _accessibilityNotify(.focus(nil))
            return false
        }
        if NSView._traceInvalidation { NSView._trace("a11y focus '\(_title)' -> \(String(describing: type(of: target))) element \(accessibilityFocusedElementID.map(String.init) ?? "none")") }
        _updateTextInputContext()
        _accessibilityNotify(.focus(accessibilityFocusedElementID))
        _trackingActivityDidChange()
        return true
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/makekey()
    @MainActor open func makeKey() {
        guard canBecomeKey else { return }
        _platform?.makeKey()
        if !_isKey { becomeKey() }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/makekeyandorderfront(_:)
    @MainActor open func makeKeyAndOrderFront(_ sender: Any?) {
        orderFront(sender)
        makeKey()
        if canBecomeMain { makeMain() }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/makemain()
    @MainActor open func makeMain() {
        guard canBecomeMain, !_isMain else { return }
        NSApplication.shared.mainWindow?.resignMain()
        becomeMain()
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/maxfullscreencontentsize
    @available(macOS 10.11, *)
    @MainActor open var maxFullScreenContentSize: NSSize {
        get { _maxFullScreenContentSize }
        set { _maxFullScreenContentSize = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/maxsize
    @MainActor open var maxSize: NSSize {
        get { _platform?.maxSize ?? NSSize(width: 100_000, height: 100_000) }
        set { _platform?.maxSize = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/menuchanged(_:)
    /// The port's menus observe their own changes (the menu bar and pop-ups rebuild), so
    /// there is nothing more to tell.
    @MainActor public class func menuChanged(_ menu: NSMenu) { menu._menuTreeChanged() }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/mergeallwindows(_:)
    @available(macOS 10.12, *)
    /// Tabs are not modelled (ADR-0036): nothing to merge.
    @MainActor open func mergeAllWindows(_ sender: Any?) { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/minframewidth(withtitle:stylemask:)
    /// The narrowest frame that shows the title: the title bar's buttons and padding (69
    /// pt, as macOS) plus the title in the title bar font; 4 pt without a title bar.
    @MainActor public class func minFrameWidth(withTitle title: String, styleMask style: NSWindow.StyleMask) -> CGFloat {
        guard style.contains(.titled) else { return 4 }
        guard !title.isEmpty else { return 69 }
        let font = NSFont.titleBarFont(ofSize: NSFont.systemFontSize)
        return 69 + 8 + NSAttributedString(string: title, attributes: [.font: font]).size().width
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/minfullscreencontentsize
    @available(macOS 10.11, *)
    @MainActor open var minFullScreenContentSize: NSSize {
        get { _minFullScreenContentSize }
        set { _minFullScreenContentSize = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/minsize
    @MainActor open var minSize: NSSize {
        get { _platform?.minSize ?? .zero }
        set { _platform?.minSize = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/miniaturize(_:)
    @MainActor open func miniaturize(_ sender: Any?) {
        post(NSWindow.willMiniaturizeNotification)
        _platform?.miniaturize()
        _noteMiniaturized()
    }
    /// Whether the did-miniaturize notification is outstanding: the backend may report the
    /// system's minimise synchronously inside `miniaturize()` or on its own later, and the
    /// delegate hears each change once either way.
    private var _miniaturizedNoted = false
    private func _noteMiniaturized() {
        guard !_miniaturizedNoted else { return }
        _miniaturizedNoted = true
        post(NSWindow.didMiniaturizeNotification)
        delegate?.windowDidMiniaturize(Notification(name: NSWindow.didMiniaturizeNotification, object: self))
    }
    private func _noteDeminiaturized() {
        guard _miniaturizedNoted else { return }
        _miniaturizedNoted = false
        post(NSWindow.didDeminiaturizeNotification)
        delegate?.windowDidDeminiaturize(Notification(name: NSWindow.didDeminiaturizeNotification, object: self))
    }
    public func platformWindowDidMiniaturize() { _noteMiniaturized() }
    public func platformWindowDidDeminiaturize() { _noteDeminiaturized() }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/miniwindowimage
    /// Recorded: taskbar and dock thumbnails are the platform's own.
    @MainActor open var miniwindowImage: NSImage? {
        get { _miniwindowImage }
        set { _miniwindowImage = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/miniwindowtitle
    /// The title unless one was set.
    @MainActor open var miniwindowTitle: String! {
        get { _miniwindowTitle ?? _title }
        set { _miniwindowTitle = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/mouselocationoutsideofeventstream
    /// The pointer now, in window base coordinates.
    @MainActor open var mouseLocationOutsideOfEventStream: NSPoint { convertPoint(fromScreen: NSEvent.mouseLocation) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/movetabtonewwindow(_:)
    @available(macOS 10.12, *)
    @MainActor open func moveTabToNewWindow(_ sender: Any?) { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/nextevent(matching:)
    @MainActor open func nextEvent(matching mask: NSEvent.EventTypeMask) -> NSEvent? { NSApplication.shared.nextEvent(matching: mask, until: nil, inMode: .default, dequeue: true) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/nextevent(matching:until:inmode:dequeue:)
    @MainActor open func nextEvent(matching mask: NSEvent.EventTypeMask, until expiration: Date?, inMode mode: RunLoop.Mode, dequeue deqFlag: Bool) -> NSEvent? { NSApplication.shared.nextEvent(matching: mask, until: expiration, inMode: mode, dequeue: deqFlag) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/occlusionstate
    /// Visible while ordered in and not minimised (the port does not track other windows
    /// covering it).
    @MainActor open var occlusionState: NSWindow.OcclusionState { isVisible && !isMiniaturized ? .visible : [] }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/oldcolorspaceuserinfokey
    static public var oldColorSpaceUserInfoKey: String { "NSBackingPropertyOldColorSpaceKey" }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/oldscalefactoruserinfokey
    static public var oldScaleFactorUserInfoKey: String { "NSBackingPropertyOldScaleFactorKey" }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/order(_:relativeto:)
    @MainActor open func order(_ place: NSWindow.OrderingMode, relativeTo otherWin: Int) {
        switch place {
        case .out: orderOut(nil)
        case .below: orderBack(nil)
        default: orderFront(nil)
        }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/orderback(_:)
    @MainActor open func orderBack(_ sender: Any?) {
        _reopenIfNeeded()
        let appearing = !isVisible
        if appearing { _contentView?._windowVisibilityWillChange(true) }
        _platform?.show()
        _platform?.orderBack()
        NSApplication.shared._windowOrdered(self, front: false)
        if appearing { _contentView?._windowVisibilityDidChange(true) }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/orderfront(_:)
    @MainActor open func orderFront(_ sender: Any?) {
        _reopenIfNeeded()
        let appearing = !isVisible
        if appearing { _contentView?._windowVisibilityWillChange(true) }
        _platform?.show()
        _platform?.displayIfNeeded()
        NSApplication.shared._windowOrdered(self, front: true)
        if appearing { _contentView?._windowVisibilityDidChange(true) }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/orderfrontregardless()
    @MainActor open func orderFrontRegardless() { orderFront(nil) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/orderout(_:)
    @MainActor open func orderOut(_ sender: Any?) {
        if _sheetParent != nil { _cancelSheetIfAttached(); return }       // endSheet orders the sheet out
        let disappearing = isVisible
        if disappearing { _contentView?._windowVisibilityWillChange(false) }
        if _isKey { resignKey() }
        if _isMain { resignMain() }
        _platform?.hide()
        if disappearing { _contentView?._windowVisibilityDidChange(false) }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/orderedindex
    /// The position among the application's windows front to back.
    @MainActor open var orderedIndex: Int {
        get { NSApplication.shared.orderedWindows.firstIndex { $0 === self } ?? -1 }
        set {
            let others = NSApplication.shared.orderedWindows.filter { $0 !== self }
            if newValue <= 0 || others.isEmpty { orderFront(nil) }
            else { order(.below, relativeTo: others[min(newValue, others.count) - 1].windowNumber) }
        }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/parent
    @MainActor open var parent: NSWindow? {
        get { _parent }
        set { _parent = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/performclose(_:)
    /// The delegate's `windowShouldClose` first; then a window with a document asks the
    /// document (`shouldCloseWindowController`), whose unsaved-changes alert may cancel.
    @MainActor open func performClose(_ sender: Any?) {
        guard _styleMask.contains(.closable), !_isBlockedBySheet else { Platform.backend.beep(); return }
        guard delegate?.windowShouldClose(self) ?? true else { return }
        if let wc = _windowController, let doc = wc.document as? NSDocument {
            doc._shouldCloseWindowController(wc) { [weak self] shouldClose in if shouldClose { self?.close() } }
            return
        }
        close()
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/performdrag(with:)
    @available(macOS 10.11, *)
    /// Moves the window with the pointer from `event` (a mouse-down) until the button is released.
    @MainActor open func performDrag(with event: NSEvent) {
        let start = NSEvent.mouseLocation, origin = frame.origin
        trackEvents(matching: [.leftMouseDragged, .leftMouseUp], timeout: .greatestFiniteMagnitude, mode: .eventTracking) { e, stop in
            guard let e else { stop.pointee = true; return }
            let p = NSEvent.mouseLocation
            setFrameOrigin(NSPoint(x: origin.x + p.x - start.x, y: origin.y + p.y - start.y))
            if e.type == .leftMouseUp { stop.pointee = true }
        }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/performminiaturize(_:)
    @MainActor open func performMiniaturize(_ sender: Any?) {
        guard _styleMask.contains(.miniaturizable) else { return }
        miniaturize(sender)
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/performzoom(_:)
    @MainActor open func performZoom(_ sender: Any?) {
        guard _styleMask.contains(.resizable) else { return }
        zoom(sender)
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/postevent(_:atstart:)
    @MainActor open func postEvent(_ event: NSEvent, atStart flag: Bool) { NSApplication.shared.postEvent(event, atStart: flag) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/preferredbackinglocation
    @MainActor open var preferredBackingLocation: NSWindow.BackingLocation {
        get { _preferredBackingLocation }
        set { _preferredBackingLocation = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/preservescontentduringliveresize
    @MainActor open var preservesContentDuringLiveResize: Bool {
        get { _preservesContentDuringLiveResize }
        set { _preservesContentDuringLiveResize = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/preventsapplicationterminationwhenmodal
    @MainActor open var preventsApplicationTerminationWhenModal: Bool {
        get { _preventsApplicationTerminationWhenModal }
        set { _preventsApplicationTerminationWhenModal = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/printwindow(_:)
    /// File > Print… reaching the window: prints the content view (ADR-0022).
    @MainActor open func printWindow(_ sender: Any?) { _contentView?.printView(sender) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/recalculatekeyviewloop()
    /// Links the content's key views into a loop in reading order: top to bottom, then
    /// left to right (window coordinates), the last back to the first.
    @MainActor open func recalculateKeyViewLoop() {
        guard let content = _contentView else { return }
        var views: [NSView] = []
        func visit(_ v: NSView) {
            if v !== content, !v.isHidden, v.canBecomeKeyView || v.acceptsFirstResponder { views.append(v) }
            for s in v.subviews { visit(s) }
        }
        visit(content)
        let keyed = views.map { ($0, $0.convert($0.bounds, to: nil)) }.sorted { a, b in
            if abs(a.1.maxY - b.1.maxY) > 0.5 { return a.1.maxY > b.1.maxY }
            return a.1.minX < b.1.minX
        }.map(\.0)
        for (i, v) in keyed.enumerated() { v.nextKeyView = keyed[(i + 1) % keyed.count] }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/registerfordraggedtypes(_:)
    /// Registers the content view (drags are delivered to views here).
    @MainActor open func registerForDraggedTypes(_ newTypes: [NSPasteboard.PasteboardType]) {
        _registeredDraggedTypes = Array(Set(_registeredDraggedTypes + newTypes))
        _contentView?.registerForDraggedTypes(newTypes)
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/removechildwindow(_:)
    @MainActor open func removeChildWindow(_ childWin: NSWindow) {
        _childWindows.removeAll { $0 === childWin }
        childWin._parent = nil
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/removeframe(usingname:)
    @MainActor public class func removeFrame(usingName name: NSWindow.FrameAutosaveName) {
        UserDefaults.standard.removeObject(forKey: "NSWindow Frame \(name)")
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/removetitlebaraccessoryviewcontroller(at:)
    @available(macOS 10.10, *)
    @MainActor open func removeTitlebarAccessoryViewController(at index: Int) {
        guard _titlebarAccessories.indices.contains(index) else { return }
        let vc = _titlebarAccessories.remove(at: index)
        vc._stopObservingViewFrame()
        vc.viewIfLoaded?.removeFromSuperview()
        vc._window = nil
        _toolbarGeometryDidChange()
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/representedfilename
    @MainActor open var representedFilename: String {
        get { _representedURL?.path ?? "" }
        set { _representedURL = newValue.isEmpty ? nil : URL(fileURLWithPath: newValue) }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/representedurl
    @MainActor open var representedURL: URL? {
        get { _representedURL }
        set { _representedURL = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/requestsharingofwindow(_:)
    @available(macOS 15.0, *)
    @MainActor open func requestSharingOfWindow(_ window: NSWindow) async throws { appleOnlyUnavailable("NSWindow.requestSharingOfWindow — window sharing is a macOS service") }
    // DUPLICATE: @MainActor open func requestSharingOfWindow(_ window: NSWindow) async throws
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/requestsharingofwindow(usingpreview:title:)
    @available(macOS 15.0, *)
    @MainActor open func requestSharingOfWindow(usingPreview image: NSImage, title: String) async throws { appleOnlyUnavailable("NSWindow.requestSharingOfWindow — window sharing is a macOS service") }
    // DUPLICATE: @MainActor open func requestSharingOfWindow(usingPreview image: NSImage, title: String) async throws
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/resetcursorrects()
    @MainActor open func resetCursorRects() { discardCursorRects() }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/resignkey()
    @MainActor open func resignKey() {
        defer { _ensureWindowButtons(); _windowButtons?.needsDisplay = true }
        guard _isKey else { return }
        if NSView._traceInvalidation { NSView._trace("resignKey \'\(_title)\'") }
        _isKey = false
        _parent?._chromeActivityDidChange()
        _menuBarRow?.deactivateKeyboard()
        _menuBarRow?.needsDisplay = true
        // Losing the keyboard (another window or application activated) dismisses open menus.
        if let t = _NSMenuTracker.current, !t.isMenuWindow(self) { t.cancel() }
        if let p = _NSComboBoxPopUp.current, p.window !== self { p.dismiss() }
        let app = NSApplication.shared
        if app.keyWindow === self { app._keyWindow = nil }
        if let current = NSTextInputContext.current, (current._liveClient as? NSView)?.window === self { current.deactivate() }
        _redisplayControlsForKeyChange()
        post(NSWindow.didResignKeyNotification)
        _trackingActivityDidChange()
        delegate?.windowDidResignKey(Notification(name: NSWindow.didResignKeyNotification, object: self))
    }
    /// Under the macOS control look (ADR-0051) the accent colours grey out with the window,
    /// so every view repaints when the window gains or loses the keyboard.
    private func _redisplayControlsForKeyChange() {
        guard _NSControlStyle.macControls, let root = _contentView else { return }
        func mark(_ v: NSView) { v.needsDisplay = true; for s in v.subviews { mark(s) } }
        mark(root)
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/resignmain()
    @MainActor open func resignMain() {
        guard _isMain else { return }
        _isMain = false
        let app = NSApplication.shared
        if app.mainWindow === self { app._mainWindow = nil }
        post(NSWindow.didResignMainNotification)
        delegate?.windowDidResignMain(Notification(name: NSWindow.didResignMainNotification, object: self))
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/resizeflags
    /// The modifier keys held while a live resize runs.
    @MainActor open var resizeFlags: NSEvent.ModifierFlags { inLiveResize ? NSEvent.modifierFlags : [] }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/resizeincrements
    @MainActor open var resizeIncrements: NSSize {
        get { _resizeIncrements }
        set { _resizeIncrements = newValue; _applyResizeConstraints() }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/restorationclass
    @MainActor open var restorationClass: (any NSWindowRestoration.Type)? {
        get { _restorationClass }
        set { _restorationClass = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/restorecachedimage()
    @MainActor open func restoreCachedImage() { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/runtoolbarcustomizationpalette(_:)
    @MainActor open func runToolbarCustomizationPalette(_ sender: Any?) { _toolbar?.runCustomizationPalette(sender) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/saveframe(usingname:)
    /// Writes `frameDescriptor` to the user defaults under "NSWindow Frame <name>".
    @MainActor open func saveFrame(usingName name: NSWindow.FrameAutosaveName) {
        guard !name.isEmpty else { return }
        UserDefaults.standard.set(frameDescriptor, forKey: "NSWindow Frame \(name)")
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/screen
    @MainActor open var screen: NSScreen? {
        // A backend that knows which monitor holds the window answers directly (its scale
        // is the window's); otherwise the screen holding most of the frame wins.
        if let d = _platform?.currentDisplay { return NSScreen(display: d) }
        let f = frame
        let all = NSScreen.screens
        return all.max { $0.frame.intersection(f).area < $1.frame.intersection(f).area } ?? all.first
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/selectkeyview(following:)
    @MainActor open func selectKeyView(following view: NSView) { _selectKeyView(forward: true, from: view) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/selectkeyview(preceding:)
    @MainActor open func selectKeyView(preceding view: NSView) { _selectKeyView(forward: false, from: view) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/selectnextkeyview(_:)
    @MainActor open func selectNextKeyView(_ sender: Any?) { _selectKeyView(forward: true, from: nil) }

    /// A key the responder chain did not use: Tab and Shift-Tab move the key view, as
    /// AppKit's window does when a plain view is the first responder.
    @MainActor open override func keyDown(with event: NSEvent) {
        if event.charactersIgnoringModifiers == "\t" || event.charactersIgnoringModifiers == "\u{19}" {
            if event.modifierFlags.contains(.shift) || event.charactersIgnoringModifiers == "\u{19}" { selectPreviousKeyView(self) } else { selectNextKeyView(self) }
            if NSView._traceInvalidation { NSView._trace("window '\(_title)' Tab -> first responder \(firstResponder.map { String(describing: type(of: $0)) } ?? "nil")") }
            return
        }
        super.keyDown(with: event)
    }

    /// Moves focus through the views that accept first responder, in hierarchy order
    /// (`nextKeyView` chains are not wired yet).
    private func _selectKeyView(forward: Bool, from start: NSView?) {
        guard let content = _contentView else { return }
        var views: [NSView] = []
        func visit(_ v: NSView) {
            if !v.isHidden && v.acceptsFirstResponder && !(v is NSText) { views.append(v) }
            for s in v.subviews { visit(s) }
        }
        visit(content)
        guard !views.isEmpty else { return }
        var current: NSView? = start ?? (firstResponder as? NSView)
        if let t = current as? NSText, let owner = t.superview { current = owner }
        // An explicit key view loop (nextKeyView set by the app or by
        // recalculateKeyViewLoop) wins over the default order.
        if _autorecalculatesKeyViewLoop { recalculateKeyViewLoop() }
        if let cur = current, cur.nextKeyView != nil || cur.previousKeyView != nil {
            var candidate = forward ? cur.nextValidKeyView : cur.previousValidKeyView
            var seen = Set<ObjectIdentifier>()
            while let c = candidate, seen.insert(ObjectIdentifier(c)).inserted {
                _keyViewSelectionDirection = forward ? .selectingNext : .selectingPrevious
                defer { _keyViewSelectionDirection = .directSelection }
                if c !== cur, makeFirstResponder(c) { return }
                candidate = forward ? c.nextValidKeyView : c.previousValidKeyView
            }
        }
        _keyViewSelectionDirection = forward ? .selectingNext : .selectingPrevious
        defer { _keyViewSelectionDirection = .directSelection }
        var index = current.flatMap { c in views.firstIndex { $0 === c } } ?? (forward ? -1 : views.count)
        for _ in 0..<views.count {
            index = (index + (forward ? 1 : -1) + views.count) % views.count
            if views[index] !== current, makeFirstResponder(views[index]) { return }
        }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/selectnexttab(_:)
    @available(macOS 10.12, *)
    @MainActor open func selectNextTab(_ sender: Any?) { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/selectpreviouskeyview(_:)
    @MainActor open func selectPreviousKeyView(_ sender: Any?) { _selectKeyView(forward: false, from: nil) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/selectprevioustab(_:)
    @available(macOS 10.12, *)
    @MainActor open func selectPreviousTab(_ sender: Any?) { }
    /// The event's location, or nil for the far-away location the backends send when
    /// the pointer leaves the window.
    private func _pointerLocation(of event: NSEvent) -> NSPoint? {
        let p = event.locationInWindow
        return p.x <= -50_000 || p.y <= -50_000 ? nil : p
    }

    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/sendevent(_:)
    @MainActor open func sendEvent(_ event: NSEvent) {
        _currentEvent = event
        defer { _currentEvent = nil }
        switch event.type {
        case .leftMouseDown, .rightMouseDown, .otherMouseDown, .keyDown, .scrollWheel: _NSToolTipManager.shared.dismiss()
        case .mouseExited where _pointerLocation(of: event) == nil: _NSToolTipManager.shared.dismiss()
        default: break
        }
        // A child window that is key (a popover) takes the keyboard: on Wayland its keys
        // arrive here, focus staying with the toplevel (ADR-0025).
        if let child = _childWindows.last(where: { $0._isKey && $0.isVisible && $0 !== self }) {
            switch event.type {
            case .keyDown, .keyUp, .flagsChanged: child.sendEvent(event); return
            default: break
            }
        }
        // Blocked by a sheet: the keyboard goes to the sheet (on Wayland the key events
        // arrive here, focus staying with the toplevel), the content takes no mouse.
        if let sheet = attachedSheet, sheet.isVisible {
            switch event.type {
            case .keyDown, .keyUp, .flagsChanged: sheet.sendEvent(event)
            case .mouseMoved: _updateCursor(at: event.locationInWindow)
            default: break
            }
            return
        }
        switch event.type {
        case .leftMouseDown, .rightMouseDown, .otherMouseDown:
            guard !_ignoresMouseEvents else { return }
            _lastMouseLocation = event.locationInWindow
            let hit = _hitTest(event.locationInWindow)
            if NSView._traceInvalidation { NSView._trace("mouse down '\(_title)' at \(event.locationInWindow) -> \(hit.map { String(describing: type(of: $0)) } ?? "window") accessory host \(_accessoryHost.map { "\($0.frame) hidden \($0.isHidden) bands \($0.paintedBands)" } ?? "none")") }
            if NSView._traceViews { NSView._traceViewTree(hit: hit, in: self) }
            _mouseDownView = hit
            if let v = hit, v._takesFirstResponderOnMouseDown, firstResponder !== v { _ = makeFirstResponder(v) }
            _dispatchMouse(event, to: hit ?? self)
        case .leftMouseDragged, .rightMouseDragged, .otherMouseDragged:
            _lastMouseLocation = _pointerLocation(of: event)
            _evaluateTrackingAreas(at: _lastMouseLocation, event: event, dragging: true)
            _dispatchMouse(event, to: _mouseDownView ?? _hitTest(event.locationInWindow) ?? self)
        case .leftMouseUp, .rightMouseUp, .otherMouseUp:
            let target: NSResponder = _mouseDownView ?? _hitTest(event.locationInWindow) ?? self
            _mouseDownView = nil
            _dispatchMouse(event, to: target)
            // The drag is over: areas that stood still during it catch up with the pointer.
            _lastMouseLocation = _pointerLocation(of: event)
            _evaluateTrackingAreas(at: _lastMouseLocation, event: nil, dragging: false)
        case .mouseMoved:
            _lastMouseLocation = _pointerLocation(of: event)
            let cursorOwned = _evaluateTrackingAreas(at: _lastMouseLocation, event: event, dragging: false)
            if !cursorOwned { _updateCursor(at: event.locationInWindow) }
            _windowButtons?.updateHover(event.locationInWindow)
            _menuBarRow?.updateHover(_lastMouseLocation)
            if let p = _lastMouseLocation { _NSToolTipManager.shared.mouseMoved(in: self, at: p) } else { _NSToolTipManager.shared.dismiss() }
            guard _acceptsMouseMovedEvents else { return }
            _dispatchMouse(event, to: _hitTest(event.locationInWindow) ?? self)
        case .scrollWheel, .mouseEntered, .mouseExited:
            if event.type == .mouseExited { _windowButtons?.updateHover(event.locationInWindow); _menuBarRow?.updateHover(_pointerLocation(of: event)) }
            _dispatchMouse(event, to: _hitTest(event.locationInWindow) ?? self)
        case .magnify, .rotate, .swipe, .smartMagnify, .beginGesture, .endGesture, .pressure:
            // Gestures go to the view under the pointer, or to the one tracking a press.
            let target = _mouseDownView ?? _hitTest(event.locationInWindow) ?? self
            if NSView._traceInvalidation {
                var chain: [String] = []
                var v = target as? NSView
                while let view = v { if !view.gestureRecognizers.isEmpty { chain.append("\(type(of: view))×\(view.gestureRecognizers.count)") }; v = view.superview }
                NSView._trace("gesture \(event.type) '\(_title)' at \(event.locationInWindow) -> \(type(of: target)) magnification \(event.magnification) recognizers [\(chain.joined(separator: ", "))]")
            }
            _dispatchMouse(event, to: target)
        case .keyDown:
            // An editing text field commits on Return before the default button sees it.
            if let editor = firstResponder as? NSTextView, editor._consumesReturnKey, event.charactersIgnoringModifiers == "\r",
               event.modifierFlags.intersection([.command, .control, .option]).isEmpty {
                editor.keyDown(with: event)
                _ = _contentView?.performKeyEquivalent(with: event)
                return
            }
            // Then the toolbar's buttons, whose key equivalents SwiftUI's `.keyboardShortcut`
            // sets (the toolbar is an overlay root, not under the content view).
            if !(_contentView?.performKeyEquivalent(with: event) ?? false), !(_toolbarView.map { !$0.isHidden && $0.performKeyEquivalent(with: event) } ?? false) {
                // Escape ends a sheet that opted in (SwiftUI's), when no Cancel button took it.
                if _sheetParent != nil, _cancelsSheetOnEscape, event.charactersIgnoringModifiers == "\u{1B}",
                   event.modifierFlags.intersection([.command, .control, .option, .shift]).isEmpty {
                    _cancelSheetIfAttached()
                    return
                }
                firstResponder?.keyDown(with: event)
            }
        case .keyUp:
            firstResponder?.keyUp(with: event)
        case .flagsChanged:
            firstResponder?.flagsChanged(with: event)
        default:
            break
        }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/setanchorattribute(_:for:)
    @MainActor open func setAnchorAttribute(_ attr: NSLayoutConstraint.Attribute, for orientation: NSLayoutConstraint.Orientation) { _anchorAttributes[orientation] = attr }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/setautorecalculatescontentborderthickness(_:for:)
    @MainActor open func setAutorecalculatesContentBorderThickness(_ flag: Bool, for edge: NSRectEdge) { _autorecalculatesContentBorderThickness[edge] = flag }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/setcontentborderthickness(_:for:)
    /// Recorded per edge; the port draws no textured bottom bar, so it only reports back.
    @MainActor open func setContentBorderThickness(_ thickness: CGFloat, for edge: NSRectEdge) { _contentBorderThickness[edge] = thickness }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/setcontentsize(_:)
    @MainActor open func setContentSize(_ size: NSSize) {
        let cr = contentRect(forFrameRect: frame)
        setFrame(frameRect(forContentRect: NSRect(origin: cr.origin, size: size)), display: true)
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/setdynamicdepthlimit(_:)
    @MainActor open func setDynamicDepthLimit(_ flag: Bool) { _hasDynamicDepthLimit = flag }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/setframe(_:display:)
    @MainActor open func setFrame(_ frameRect: NSRect, display flag: Bool) {
        if NSView._traceInvalidation { NSView._trace("setFrame \'\(_title)\' \(frameRect)") }
        var rect = frameRect
        if let d = delegate, rect.size != frame.size {
            rect.size = d.windowWillResize(self, to: rect.size)
        }
        if let screen = _placementScreen { _platform?.setFrame(rect, onDisplay: screen._platformDisplay) } else { _platform?.frame = rect }
        if flag { display() }
    }
    /// The screen a frame set on this window is meant for, when the point frame alone is
    /// ambiguous (menus opened from a window on a monitor of another scale; see
    /// `PlatformWindow.setFrame(_:onDisplay:)`).
    internal var _placementScreen: NSScreen? = nil
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/setframe(_:display:animate:)
    /// Animated, the frame moves there over `animationResizeTime(_:)` and the call returns
    /// when it has arrived, as AppKit's does (events are processed meanwhile).
    @MainActor open func setFrame(_ frameRect: NSRect, display displayFlag: Bool, animate animateFlag: Bool) {
        let duration = animateFlag && isVisible ? animationResizeTime(frameRect) : 0
        guard duration > 0 else { setFrame(frameRect, display: displayFlag); return }
        let start = frame, began = Date()
        let done = _NSAnimationDone()
        let timer = Timer(timeInterval: 1.0 / 60, repeats: true) { t in
            MainActor.assumeIsolated {
                let f = min(1, CGFloat(Date().timeIntervalSince(began) / duration))
                let e = f < 0.5 ? 2 * f * f : 1 - pow(-2 * f + 2, 2) / 2   // ease in-out
                func lerp(_ a: CGFloat, _ b: CGFloat) -> CGFloat { a + (b - a) * e }
                self.setFrame(NSRect(x: lerp(start.minX, frameRect.minX), y: lerp(start.minY, frameRect.minY),
                                     width: lerp(start.width, frameRect.width), height: lerp(start.height, frameRect.height)), display: displayFlag)
                if f >= 1 { t.invalidate(); done.value = true }
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        Platform.backend.runNested { done.value }
        if frame != frameRect { setFrame(frameRect, display: displayFlag) }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/setframe(from:)
    /// Applies a `frameDescriptor`: the saved frame moved by however far the saved screen
    /// is from the screen with that origin now, then kept on screen. A window that cannot
    /// resize keeps its size and its top-left corner goes where the saved one was.
    @MainActor open func setFrame(from string: NSWindow.PersistableFrameDescriptor) {
        guard let saved = NSWindow._parseFrameDescriptor(string) else { return }
        setFrame(_restoredFrame(saved.frame, savedScreen: saved.screen), display: true)
    }
    internal static func _parseFrameDescriptor(_ s: String) -> (frame: NSRect, screen: NSRect?)? {
        let n = s.split(separator: " ").compactMap { Double($0) }.map { CGFloat($0) }
        guard n.count >= 4, n[2] > 0, n[3] > 0 else { return nil }
        return (NSRect(x: n[0], y: n[1], width: n[2], height: n[3]), n.count >= 8 ? NSRect(x: n[4], y: n[5], width: n[6], height: n[7]) : nil)
    }
    private func _restoredFrame(_ savedFrame: NSRect, savedScreen: NSRect?) -> NSRect {
        var f = savedFrame
        if !_styleMask.contains(.resizable) {
            f = NSRect(x: f.minX, y: f.maxY - frame.height, width: frame.width, height: frame.height)
        }
        let target = NSScreen.screens.first { $0.frame.intersects(f) } ?? screen ?? NSScreen.main
        if let s = savedScreen, let now = target?.frame, s.origin != now.origin {
            f.origin.x += now.minX - s.minX
            f.origin.y += now.minY - s.minY
        }
        return constrainFrameRect(f, to: target)
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/setframeautosavename(_:)
    /// Claims `name` (false if another live window has it), restores the frame saved
    /// under it, and saves the frame there whenever it changes from now on.
    @MainActor open func setFrameAutosaveName(_ name: NSWindow.FrameAutosaveName) -> Bool {
        if !name.isEmpty, let owner = NSWindow._autosaveOwners[name]?.window, owner !== self { return false }
        if !_frameAutosaveName.isEmpty { NSWindow._autosaveOwners[_frameAutosaveName] = nil }
        _frameAutosaveName = name
        guard !name.isEmpty else { return true }
        NSWindow._autosaveOwners[name] = _NSWeakWindow(self)
        if !setFrameUsingName(name) { saveFrame(usingName: name) }
        return true
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/setframeorigin(_:)
    @MainActor open func setFrameOrigin(_ point: NSPoint) { setFrame(NSRect(origin: point, size: frame.size), display: false) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/setframetopleftpoint(_:)
    @MainActor open func setFrameTopLeftPoint(_ point: NSPoint) { setFrameOrigin(NSPoint(x: point.x, y: point.y - frame.height)) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/setframeusingname(_:)
    @MainActor open func setFrameUsingName(_ name: NSWindow.FrameAutosaveName) -> Bool { setFrameUsingName(name, force: false) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/setframeusingname(_:force:)
    /// Restores the frame saved under `name`; false if there is none. `force` applies
    /// the saved size to a window that cannot resize too.
    @MainActor open func setFrameUsingName(_ name: NSWindow.FrameAutosaveName, force: Bool) -> Bool {
        guard !name.isEmpty, let s = UserDefaults.standard.string(forKey: "NSWindow Frame \(name)"),
              let saved = NSWindow._parseFrameDescriptor(s) else { return false }
        var f = _restoredFrame(saved.frame, savedScreen: saved.screen)
        if force { f.size = saved.frame.size; f = constrainFrameRect(f, to: screen) }
        setFrame(f, display: true)
        return true
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/setisminiaturized(_:)
    @MainActor open func setIsMiniaturized(_ flag: Bool) {
        guard flag != isMiniaturized else { return }
        if flag { miniaturize(nil) } else { deminiaturize(nil) }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/setisvisible(_:)
    @MainActor open func setIsVisible(_ flag: Bool) { if flag { orderFront(nil) } else { orderOut(nil) } }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/setiszoomed(_:)
    @MainActor open func setIsZoomed(_ flag: Bool) {
        guard flag != isZoomed else { return }
        zoom(nil)
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/settitlewithrepresentedfilename(_:)
    @MainActor open func setTitleWithRepresentedFilename(_ filename: String) {
        representedFilename = filename
        title = (filename as NSString).lastPathComponent
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/sharingtype
    /// Recorded: whether other processes may read the window is the platform's policy.
    @MainActor open var sharingType: NSWindow.SharingType {
        get { _sharingType }
        set { _sharingType = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/sheetparent
    @MainActor open var sheetParent: NSWindow? { _sheetParent }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/sheets
    @MainActor open var sheets: [NSWindow] { _sheets }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/showsresizeindicator
    @MainActor open var showsResizeIndicator: Bool {
        get { _showsResizeIndicator }
        set { _showsResizeIndicator = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/showstoolbarbutton
    @MainActor open var showsToolbarButton: Bool {
        get { _showsToolbarButton }
        set { _showsToolbarButton = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/standardwindowbutton(_:)
    @MainActor open func standardWindowButton(_ b: NSWindow.ButtonType) -> NSButton? {
        guard let v = _ensureWindowButtons(create: true) else { return nil }
        switch b {
        case .closeButton: return v.close
        case .miniaturizeButton: return v.miniaturize
        case .zoomButton: return v.zoom
        default: return nil
        }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/standardwindowbutton(_:for:)
    @MainActor public class func standardWindowButton(_ b: NSWindow.ButtonType, for styleMask: NSWindow.StyleMask) -> NSButton? {
        switch b {
        case .closeButton, .miniaturizeButton, .zoomButton:
            let button = _NSWindowButton(kind: b, style: Platform.windowButtonStyle)
            button.isEnabled = b == .closeButton ? styleMask.contains(.closable) : b == .miniaturizeButton ? styleMask.contains(.miniaturizable) : styleMask.contains(.resizable)
            return button
        default: return nil
        }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/stylemask
    @MainActor open var styleMask: NSWindow.StyleMask {
        get { _styleMask }
        set { _styleMask = newValue; _platform?.styleMask = newValue; _updateChrome(); _toolbarGeometryDidChange() }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/subtitle
    @available(macOS 11.0, *)
    @MainActor open var subtitle: String {
        get { _subtitle }
        set { guard _subtitle != newValue else { return }; _subtitle = newValue; _toolbarTitleDidChange() }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/tab
    @available(macOS 10.13, *)
    /// Out of scope (ADR-0036): window tabs are not modelled (`NSWindowTab` is a stub).
    @MainActor open var tab: NSWindowTab { unimplemented("NSWindow.tab — window tabs are not modelled") }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/tabgroup
    @available(macOS 10.13, *)
    /// Nil: the port does not group windows into tabs.
    @MainActor open var tabGroup: NSWindowTabGroup? { nil }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/tabbedwindows
    @available(macOS 10.12, *)
    /// Nil: the window is in no tab group.
    @MainActor open var tabbedWindows: [NSWindow]? { nil }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/tabbingidentifier
    @available(macOS 10.12, *)
    /// AppKit derives the default from the window's class and controller; this one from the class.
    @MainActor open var tabbingIdentifier: NSWindow.TabbingIdentifier {
        get { _tabbingIdentifier ?? "\(type(of: self))-\(_windowController.map { "\(type(of: $0))" } ?? "(null)")-(null)-VT-" }
        set { _tabbingIdentifier = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/tabbingmode
    @available(macOS 10.12, *)
    @MainActor open var tabbingMode: NSWindow.TabbingMode {
        get { _tabbingMode }
        set { _tabbingMode = newValue }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/title
    @MainActor open var title: String {
        get { _title }
        set { _title = newValue; _platform?.title = newValue; _accessibilityNotify(.name(_accessibilityElementID)); _toolbarTitleDidChange(); if _usesUnifiedCaption { _ensureWindowButtons() } }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/titlevisibility
    @available(macOS 10.10, *)
    @MainActor open var titleVisibility: NSWindow.TitleVisibility {
        get { _titleVisibility }
        set { _titleVisibility = newValue; _updateChrome(); _toolbarTitleDidChange(); if _usesUnifiedCaption { _ensureWindowButtons() } }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/titlebaraccessoryviewcontrollers
    @available(macOS 10.10, *)
    @MainActor open var titlebarAccessoryViewControllers: [NSTitlebarAccessoryViewController] {
        get { _titlebarAccessories }
        set {
            while !_titlebarAccessories.isEmpty { removeTitlebarAccessoryViewController(at: _titlebarAccessories.count - 1) }
            for vc in newValue { addTitlebarAccessoryViewController(vc) }
        }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/titlebarappearstransparent
    @available(macOS 10.10, *)
    @MainActor open var titlebarAppearsTransparent: Bool {
        get { _titlebarAppearsTransparent }
        set {
            let wasUnified = _usesUnifiedCaption
            _titlebarAppearsTransparent = newValue
            // Opting in or out of the unified caption (ADR-0053) moves the menu bar row.
            if _usesUnifiedCaption != wasUnified { _toolbarGeometryDidChange() } else { _updateChrome() }
        }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/titlebarseparatorstyle
    @available(macOS 11.0, *)
    @MainActor open var titlebarSeparatorStyle: NSTitlebarSeparatorStyle {
        get { _titlebarSeparatorStyle }
        set { _titlebarSeparatorStyle = newValue; _contentView?.needsDisplay = true }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/togglefullscreen(_:)
    /// Fills the screen (`.fullScreen` in the style mask, frame = the screen's frame,
    /// above other windows) or goes back, with the will/did notifications and delegate
    /// calls. The platform's own full-screen state is not entered (ADR-0036): a native
    /// title bar stays where the platform draws one.
    @MainActor open func toggleFullScreen(_ sender: Any?) {
        if let restore = _fullScreenRestore {
            post(NSWindow.willExitFullScreenNotification)
            delegate?.windowWillExitFullScreen(Notification(name: NSWindow.willExitFullScreenNotification, object: self))
            _fullScreenRestore = nil
            styleMask = restore.style
            level = restore.level
            setFrame(restore.frame, display: true)
            post(NSWindow.didExitFullScreenNotification)
            delegate?.windowDidExitFullScreen(Notification(name: NSWindow.didExitFullScreenNotification, object: self))
            return
        }
        guard !collectionBehavior.contains(.fullScreenNone), let s = screen ?? NSScreen.main else { return }
        post(NSWindow.willEnterFullScreenNotification)
        delegate?.windowWillEnterFullScreen(Notification(name: NSWindow.willEnterFullScreenNotification, object: self))
        _fullScreenRestore = (frame, _styleMask, level)
        styleMask = _styleMask.union(.fullScreen)
        var target = s.frame
        if let proposed = delegate?.window(self, willUseFullScreenContentSize: s.frame.size) { target.size = proposed }
        level = .statusBar
        setFrame(target, display: true)
        post(NSWindow.didEnterFullScreenNotification)
        delegate?.windowDidEnterFullScreen(Notification(name: NSWindow.didEnterFullScreenNotification, object: self))
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/toggletabbar(_:)
    @available(macOS 10.12, *)
    @MainActor open func toggleTabBar(_ sender: Any?) { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/toggletaboverview(_:)
    @available(macOS 10.13, *)
    @MainActor open func toggleTabOverview(_ sender: Any?) { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/toggletoolbarshown(_:)
    @MainActor open func toggleToolbarShown(_ sender: Any?) { _toolbar?.isVisible.toggle() }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/toolbar
    @MainActor open var toolbar: NSToolbar? {
        get { _toolbar }
        set { _setToolbar(newValue) }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/toolbarstyle
    @available(macOS 11.0, *)
    @MainActor open var toolbarStyle: NSWindow.ToolbarStyle {
        get { _toolbarStyle }
        set { guard _toolbarStyle != newValue else { return }; _toolbarStyle = newValue; _toolbarGeometryDidChange() }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/trackevents(matching:timeout:mode:handler:)
    @available(macOS 10.10, *)
    /// Runs `trackingHandler` for each matching event until it sets the stop flag; a
    /// timeout with no event hands it nil.
    @MainActor open func trackEvents(matching mask: NSEvent.EventTypeMask, timeout: TimeInterval, mode: RunLoop.Mode, handler trackingHandler: (NSEvent?, UnsafeMutablePointer<ObjCBool>) -> Void) {
        var stop = ObjCBool(false)
        while !stop.boolValue {
            let until = timeout.isFinite && timeout < 1e9 ? Date(timeIntervalSinceNow: timeout) : Date.distantFuture
            let e = NSApplication.shared.nextEvent(matching: mask, until: until, inMode: mode, dequeue: true)
            withUnsafeMutablePointer(to: &stop) { trackingHandler(e, $0) }
        }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/transferwindowsharing(to:)
    @available(macOS 13.3, *)
    @MainActor open func transferWindowSharing(to window: NSWindow) async throws { appleOnlyUnavailable("NSWindow.transferWindowSharing — window sharing is a macOS service") }
    // DUPLICATE: @MainActor open func transferWindowSharing(to window: NSWindow) async throws
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/trytoperform(_:with:)
    @MainActor open override func tryToPerform(_ action: Selector, with object: Any?) -> Bool { super.tryToPerform(action, with: object) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/unregisterdraggedtypes()
    @MainActor open func unregisterDraggedTypes() {
        _registeredDraggedTypes = []
        _contentView?.unregisterDraggedTypes()
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/update()
    @MainActor open func update() { post(NSWindow.didUpdateNotification) }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/updateconstraintsifneeded()
    @MainActor open func updateConstraintsIfNeeded() { _contentView?.updateConstraintsForSubtreeIfNeeded() }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/useoptimizeddrawing(_:)
    /// Deprecated; AppKit ignores it.
    @MainActor open func useOptimizedDrawing(_ flag: Bool) { }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/usertabbingpreference
    @available(macOS 10.12, *)
    @MainActor class public var userTabbingPreference: NSWindow.UserTabbingPreference { NSWindow.UserTabbingPreference(rawValue: 2)! }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/validrequestor(forsendtype:returntype:)
    /// The delegate gets a say (when it is a responder), then the application.
    @MainActor open override func validRequestor(forSendType sendType: NSPasteboard.PasteboardType?, returnType: NSPasteboard.PasteboardType?) -> Any? {
        if let d = delegate as? NSResponder, let r = d.validRequestor(forSendType: sendType, returnType: returnType) { return r }
        return NSApplication.shared.validRequestor(forSendType: sendType, returnType: returnType)
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/viewsneeddisplay
    @MainActor open var viewsNeedDisplay: Bool {
        get { _contentView?.needsDisplay ?? false }
        set { if newValue { _setNeedsDisplayWhole() } }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/visualizeconstraints(_:)
    /// Out of scope (ADR-0036): the constraint debugging overlay is a macOS developer tool.
    @MainActor open func visualizeConstraints(_ constraints: [NSLayoutConstraint]?) { unimplemented("NSWindow.visualizeConstraints — constraint debugging overlay not available") }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/willbeginsheetnotification
    static public var willBeginSheetNotification: NSNotification.Name { NSNotification.Name(rawValue: "NSWindowWillBeginSheetNotification") }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/willclosenotification
    static public var willCloseNotification: NSNotification.Name { NSNotification.Name(rawValue: "NSWindowWillCloseNotification") }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/willenterfullscreennotification
    static public var willEnterFullScreenNotification: NSNotification.Name { NSNotification.Name(rawValue: "NSWindowWillEnterFullScreenNotification") }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/willenterversionbrowsernotification
    static public var willEnterVersionBrowserNotification: NSNotification.Name { NSNotification.Name(rawValue: "NSWindowWillEnterVersionBrowserNotification") }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/willexitfullscreennotification
    static public var willExitFullScreenNotification: NSNotification.Name { NSNotification.Name(rawValue: "NSWindowWillExitFullScreenNotification") }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/willexitversionbrowsernotification
    static public var willExitVersionBrowserNotification: NSNotification.Name { NSNotification.Name(rawValue: "NSWindowWillExitVersionBrowserNotification") }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/willminiaturizenotification
    static public var willMiniaturizeNotification: NSNotification.Name { NSNotification.Name(rawValue: "NSWindowWillMiniaturizeNotification") }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/willmovenotification
    static public var willMoveNotification: NSNotification.Name { NSNotification.Name(rawValue: "NSWindowWillMoveNotification") }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/willstartliveresizenotification
    static public var willStartLiveResizeNotification: NSNotification.Name { NSNotification.Name(rawValue: "NSWindowWillStartLiveResizeNotification") }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/windowcontroller
    /// The controller is the window's next responder, so actions and the undo manager
    /// reach it and its document.
    @MainActor open var windowController: NSWindowController? {
        get { _windowController }
        set {
            _windowController = newValue
            nextResponder = newValue
        }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/undomanager
    /// The delegate's (`windowWillReturnUndoManager`), else the window controller's (a
    /// document's), else one of the window's own.
    private var _ownUndoManager: UndoManager? = nil
    @MainActor open override var undoManager: UndoManager? {
        if let d = delegate, let m = d.windowWillReturnUndoManager(self) { return m }
        if let wc = _windowController, let m = wc.undoManager { return m }
        if _ownUndoManager == nil { _ownUndoManager = UndoManager() }
        return _ownUndoManager
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/windownumber
    @MainActor open var windowNumber: Int { _windowNumber }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/windownumber(at:belowwindowwithwindownumber:)
    /// The frontmost of this application's windows under `point` (screen), skipping those
    /// at or in front of `windowNumber` when it is non-zero; 0 if none.
    @MainActor public class func windowNumber(at point: NSPoint, belowWindowWithWindowNumber windowNumber: Int) -> Int {
        var windows = NSApplication.shared.orderedWindows
        if windowNumber != 0, let i = windows.firstIndex(where: { $0.windowNumber == windowNumber }) { windows = Array(windows[(i + 1)...]) }
        return windows.first { $0.frame.contains(point) && !$0.ignoresMouseEvents }?.windowNumber ?? 0
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/windownumbers(options:)
    /// This application's visible windows front to back (other applications' windows are
    /// not visible to the port, so `.allApplications` lists the same).
    @MainActor public class func windowNumbers(options: NSWindow.NumberListOptions = []) -> [NSNumber]? {
        NSApplication.shared.orderedWindows.map { NSNumber(value: $0.windowNumber) }
    }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/windowref
    @MainActor open var windowRef: UnsafeMutableRawPointer { appleOnlyUnavailable("NSWindow.windowRef — Carbon WindowRef is macOS-only") }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/windowtitlebarlayoutdirection
    @available(macOS 10.12, *)
    @MainActor open var windowTitlebarLayoutDirection: NSUserInterfaceLayoutDirection { _contentView?.userInterfaceLayoutDirection ?? NSApplication._resolvedLayoutDirection }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/workswhenmodal
    /// False for a window (`NSPanel` answers its own).
    @MainActor open var worksWhenModal: Bool { false }
    /// - SeeAlso: https://developer.apple.com/documentation/appkit/nswindow/zoom(_:)
    /// Toggles between the user's frame and the standard frame: the screen's visible
    /// frame (the platform maximises), or what the delegate's
    /// `windowWillUseStandardFrame(_:defaultFrame:)` makes of it (the window is framed there).
    @MainActor open func zoom(_ sender: Any?) {
        let defaultFrame = screen?.visibleFrame ?? frame
        let standard = delegate?.windowWillUseStandardFrame(self, defaultFrame: defaultFrame) ?? defaultFrame
        if let user = _userStateFrame {
            _userStateFrame = nil
            guard delegate?.windowShouldZoom(self, toFrame: user) ?? true else { _userStateFrame = user; return }
            setFrame(user, display: true, animate: true)
            return
        }
        guard delegate?.windowShouldZoom(self, toFrame: standard) ?? true else { return }
        if standard == defaultFrame {
            _platform?.zoom()
        } else {
            _userStateFrame = frame
            setFrame(standard, display: true, animate: true)
        }
    }
    // MARK: Accessibility (ADR-0013)

    /// Stable identity of the window in the platform accessibility tree.
    public var _accessibilityElementID: Int {
        if _accessibilityID == 0 { _accessibilityID = _NSAccessibilityIDs.next() }
        return _accessibilityID
    }
    /// Forwards a change to the platform window (UI Automation, AT-SPI) and keeps it for tests.
    @MainActor internal func _accessibilityNotify(_ change: PlatformAccessibilityChange) {
        _platform?.accessibilityDidChange(change)
    }
    open func accessibilityRole() -> NSAccessibility.Role? { _a11yOverrides.role ?? (isSheet ? .sheet : .window) }
    open func setAccessibilityRole(_ accessibilityRole: NSAccessibility.Role?) { _a11yOverrides.role = accessibilityRole }
    open func accessibilitySubrole() -> NSAccessibility.Subrole? {
        if let s = _a11yOverrides.subrole { return s }
        if isSheet { return .dialog }
        if self is NSPanel { return _styleMask.contains(.utilityWindow) ? .floatingWindow : .dialog }
        return .standardWindow
    }
    open func setAccessibilitySubrole(_ accessibilitySubrole: NSAccessibility.Subrole?) { _a11yOverrides.subrole = accessibilitySubrole }
    open func accessibilityTitle() -> String? { _a11yOverrides.title ?? _title }
    open func setAccessibilityTitle(_ accessibilityTitle: String?) { _a11yOverrides.title = accessibilityTitle; _accessibilityNotify(.name(_accessibilityElementID)) }
    open func accessibilityLabel() -> String? { _a11yOverrides.label }
    open func setAccessibilityLabel(_ accessibilityLabel: String?) { _a11yOverrides.label = accessibilityLabel; _accessibilityNotify(.name(_accessibilityElementID)) }
    open func accessibilityIdentifier() -> String { _a11yOverrides.identifier ?? _identifier?.rawValue ?? "" }
    open func setAccessibilityIdentifier(_ accessibilityIdentifier: String?) { _a11yOverrides.identifier = accessibilityIdentifier }
    open func accessibilityHelp() -> String? { _a11yOverrides.help }
    open func setAccessibilityHelp(_ accessibilityHelp: String?) { _a11yOverrides.help = accessibilityHelp }
    open func isAccessibilityElement() -> Bool { _a11yOverrides.isElement ?? true }
    open func setAccessibilityElement(_ accessibilityElement: Bool) { _a11yOverrides.isElement = accessibilityElement }
    open func isAccessibilityHidden() -> Bool { _a11yOverrides.isHidden }
    open func setAccessibilityHidden(_ accessibilityHidden: Bool) { _a11yOverrides.isHidden = accessibilityHidden }
    open func isAccessibilityEnabled() -> Bool { _a11yOverrides.isEnabled ?? true }
    open func setAccessibilityEnabled(_ accessibilityEnabled: Bool) { _a11yOverrides.isEnabled = accessibilityEnabled }
    /// The window frame in screen coordinates.
    open func accessibilityFrame() -> NSRect { _a11yOverrides.frame ?? frame }
    open func setAccessibilityFrame(_ accessibilityFrame: NSRect) { _a11yOverrides.frame = accessibilityFrame }
    open func accessibilityParent() -> Any? { _a11yOverrides.parent ?? NSApplication.shared }
    open func setAccessibilityParent(_ accessibilityParent: Any?) { _a11yOverrides.parent = accessibilityParent }
    /// The content view's elements (the content view itself is ignored, like a plain view).
    open func accessibilityChildren() -> [Any]? {
        if let c = _a11yOverrides.children { return c }
        guard let cv = _contentView else { return [] }
        var children: [Any] = (cv.isAccessibilityElement() ? [cv] : cv.accessibilityChildren()) ?? []
        if let t = _toolbarView, !t.isHidden { children.append(t) }
        if let a = _accessoryHost, !a.isHidden { children.append(contentsOf: a.accessibilityChildren() ?? []) }
        return children
    }
    open func setAccessibilityChildren(_ accessibilityChildren: [Any]?) { _a11yOverrides.children = accessibilityChildren; _accessibilityNotify(.structure(_accessibilityElementID)) }
    open func accessibilityVisibleChildren() -> [Any]? { accessibilityChildren() }
    open func accessibilityChildrenInNavigationOrder() -> [any NSAccessibilityElementProtocol]? { accessibilityChildren()?.compactMap { $0 as? any NSAccessibilityElementProtocol } }
    open func isAccessibilityFocused() -> Bool { _isKey }
    open func setAccessibilityFocused(_ accessibilityFocused: Bool) { if accessibilityFocused { makeKeyAndOrderFront(nil) } }
    open func isAccessibilityMain() -> Bool { isMainWindow }
    open func isAccessibilityMinimized() -> Bool { isMiniaturized }
    open func setAccessibilityMinimized(_ accessibilityMinimized: Bool) { if accessibilityMinimized { miniaturize(nil) } else { deminiaturize(nil) } }
    open func isAccessibilityModal() -> Bool { NSApplication.shared.modalWindow === self }
    open func accessibilityWindow() -> Any? { self }
    open func accessibilityTopLevelUIElement() -> Any? { self }
    open func accessibilityActivationPoint() -> NSPoint { NSPoint(x: frame.midX, y: frame.midY) }
    open func accessibilityPerformRaise() -> Bool { makeKeyAndOrderFront(nil); return true }
    /// Nothing to cancel on a plain window; an open menu's window closes the menu.
    open func accessibilityPerformCancel() -> Bool { false }
    /// The element with keyboard focus: the first responder view, or the text field a
    /// focused field editor edits. Nil when focus is on a view that is not an element.
    open func accessibilityApplicationFocusedUIElement() -> Any? {
        guard let v = (firstResponder as? NSView)?._accessibilityFocusTarget else { return nil }
        return v.isAccessibilityElement() && !v.isHiddenOrHasHiddenAncestor && !v.isAccessibilityHidden() ? v : nil
    }
    // Required by the superclass (NSCoding).
    /// AppKit's plain initializer: a small titled window, as `NSWindow()` gives on macOS.
    @MainActor public override convenience init() {
        self.init(contentRect: NSRect(x: 0, y: 0, width: 100, height: 100), styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: true)
    }

    @MainActor public required init?(coder: NSCoder) {
        _styleMask = []
        super.init(coder: coder)
    }
}

/// A window that carries no in-window menu bar where menus attach per window (Windows,
/// Linux), as `NSPanel`s do not: dialogs such as SwiftUI's Settings window. Its key
/// equivalents still reach the main menu through `NSApplication.sendEvent`.
public protocol _MenuBarExemptWindow: AnyObject {}

extension NSWindow: PlatformWindowOwner {
    public var platformWantsMenuBar: Bool { !(self is NSPanel) && !(self is any _MenuBarExemptWindow) }
    public var platformAccessibility: any PlatformAccessibilityProvider { self }
}

// MARK: - The platform's view of the window's accessibility tree (ADR-0013)

extension NSWindow: PlatformAccessibilityProvider {
    /// The window as the root of a snapshot: title, frame, key state and the content
    /// view's elements below it.
    public func accessibilityTree() -> PlatformAccessibilityElement {
        var e = PlatformAccessibilityElement(id: _accessibilityElementID, role: (accessibilityRole() ?? .window).rawValue, frame: accessibilityFrame())
        e.subrole = accessibilitySubrole()?.rawValue
        e.title = accessibilityTitle()
        e.label = accessibilityLabel()
        e.help = accessibilityHelp()
        let identifier = accessibilityIdentifier()
        e.identifier = identifier.isEmpty ? nil : identifier
        e.isEnabled = isAccessibilityEnabled()
        e.isFocusable = canBecomeKey
        e.isFocused = _isKey
        e.actions = NSAccessibility._actions(for: accessibilityRole() ?? .window)
        e.clientFrame = _platform?.contentRect(forFrameRect: e.frame) ?? contentRect(forFrameRect: e.frame)
        e.children = NSAccessibility._childElements(accessibilityChildren())
        return e
    }

    public var accessibilityFocusedElementID: Int? { (accessibilityApplicationFocusedUIElement() as? NSView)?._accessibilityElementID }

    /// The view behind an element id, the window itself for its own id.
    @MainActor internal func _accessibilityView(withID id: Int) -> NSView? {
        _contentView?._accessibilityView(withID: id) ?? _toolbarView?._accessibilityView(withID: id) ?? _accessoryHost?._accessibilityView(withID: id) ?? _menuBarRow?._accessibilityView(withID: id)
    }

    public func accessibilityPerform(_ action: PlatformAccessibilityAction, on elementID: Int) -> Bool {
        if elementID == _accessibilityElementID {
            switch action {
            case .raise: return accessibilityPerformRaise()
            case .cancel: return accessibilityPerformCancel()
            default: return false
            }
        }
        guard let v = _accessibilityView(withID: elementID) else {
            if let e = _contentView?._accessibilityVirtualElement(withID: elementID) { return e._accessibilityPerform(action) }
            // Custom actions, and virtual elements outside the content view (menu items).
            return NSAccessibility._performOnRegistered(action, id: elementID) ?? false
        }
        switch action {
        case .press: return v.accessibilityPerformPress() || v._accessibilityPressThroughContainer()
        case .increment: return v.accessibilityPerformIncrement()
        case .decrement: return v.accessibilityPerformDecrement()
        case .showMenu: return v.accessibilityPerformShowMenu()
        case .confirm: return v.accessibilityPerformConfirm()
        case .cancel: return v.accessibilityPerformCancel()
        case .pick: return v.accessibilityPerformPick()
        case .raise: return v.accessibilityPerformRaise()
        case .expand, .collapse:
            guard v._accessibilityExpandedState() != nil else { return false }
            v.setAccessibilityExpanded(action == .expand)
            return true
        }
    }

    public func accessibilitySetValue(_ value: PlatformAccessibilityValue, on elementID: Int) -> Bool {
        guard let v = _accessibilityView(withID: elementID) else {
            return _contentView?._accessibilityVirtualElement(withID: elementID)?._accessibilitySetValue(value) ?? false
        }
        guard v.isAccessibilityEnabled() else { return false }
        return v._accessibilitySetValue(value)
    }

    public func accessibilityFocus(_ elementID: Int) -> Bool {
        if elementID == _accessibilityElementID { makeKeyAndOrderFront(nil); return true }
        guard let v = _accessibilityView(withID: elementID) ?? _contentView?._accessibilityVirtualElement(withID: elementID)?._accessibilityOwnerView else { return false }
        if !_isKey { makeKeyAndOrderFront(nil) }
        return makeFirstResponder(v)
    }

    public func accessibilitySetSelected(_ selected: Bool, on elementID: Int, extending: Bool) -> Bool {
        guard let v = _accessibilityView(withID: elementID) else {
            // A tab or a segment: selecting it is pressing it.
            guard selected, let e = _contentView?._accessibilityVirtualElement(withID: elementID) else { return false }
            return e._accessibilityPerform(.press)
        }
        return v._accessibilitySetSelected(selected, extending: extending)
    }
}

// MARK: - Sheet slide (ADR-0019)

/// Slides a sheet out from under its parent's title band and back: the sheet's frame grows
/// downwards from the attachment line to its full height (or shrinks back) with the content
/// pinned to the top, one step per frame of a `CADisplayLink` on Core Animation's clock
/// (`CARuntime.now`, so tests drive it with a fake clock and `CARuntime.tick()`).
@MainActor final class _NSSheetSlide {
    enum Direction { case `in`, out }
    private let sheet: NSWindow
    private let target: NSRect
    private let direction: Direction
    private let duration: TimeInterval
    private let completion: () -> Void
    private var startTime: CFTimeInterval = 0
    private var link: CADisplayLink?
    private var finished = false

    init(sheet: NSWindow, target: NSRect, direction: Direction, duration: TimeInterval, completion: @escaping () -> Void) {
        self.sheet = sheet
        self.target = target
        self.direction = direction
        self.duration = duration
        self.completion = completion
    }

    /// Applies the first step and schedules the rest.
    func start() {
        guard duration > 0 else { finish(); return }
        startTime = CARuntime.now()
        apply(0)
        let l = CADisplayLink { [weak self] _ in self?.step() }
        link = l
        l.add(to: .main, forMode: .default)
    }

    private func step() {
        let t = min(1, max(0, (CARuntime.now() - startTime) / duration))
        // Ease out: fast off the line, settling at the end.
        let eased = 1 - (1 - t) * (1 - t)
        apply(eased)
        if t >= 1 { finish() }
    }

    private func apply(_ progress: Double) {
        let visible = direction == .in ? progress : 1 - progress
        sheet._applySheetSlide(fraction: CGFloat(visible), target: target)
    }

    /// Jumps to the end state and runs the completion (once).
    func finish() {
        guard !finished else { return }
        finished = true
        link?.invalidate()
        link = nil
        apply(1)
        if direction == .in { sheet._repaintAfterSheetSlide() }
        completion()
    }
}


/// Weak references for NSWindow's registries.
@MainActor internal final class _NSWeakWindow {
    weak var window: NSWindow?
    init(_ window: NSWindow) { self.window = window }
}
@MainActor internal final class _NSWeakDrawer {
    weak var drawer: NSDrawer?
    init(_ drawer: NSDrawer) { self.drawer = drawer }
}
/// A flag an animation's timer sets for the nested loop waiting on it.
@MainActor internal final class _NSAnimationDone {
    var value = false
}

/// The text work a paint did, for the `frames paint` trace line and tests (ADR-0054):
/// strings drawn through the platform text backend, how many of them had to be laid out
/// (line cache misses), and platform fonts built (font cache misses).
@MainActor
internal struct _NSPaintTextCounters {
    var stringsDrawn = 0, linesLaidOut = 0, fontsMade = 0
    var drawMilliseconds = 0.0, fontMilliseconds = 0.0

    static func read() -> _NSPaintTextCounters {
        var c = _NSPaintTextCounters()
        #if canImport(CoreText) && canImport(CoreGraphics)
        c.stringsDrawn = HostTextBackend.stringsDrawn
        c.linesLaidOut = HostTextBackend.linesLaidOut
        c.drawMilliseconds = HostTextBackend.drawMilliseconds
        #endif
        c.fontsMade = NSFont._platformFontsMade
        c.fontMilliseconds = NSFont._platformFontMilliseconds
        return c
    }

    func since(_ earlier: _NSPaintTextCounters) -> _NSPaintTextCounters {
        _NSPaintTextCounters(stringsDrawn: stringsDrawn - earlier.stringsDrawn, linesLaidOut: linesLaidOut - earlier.linesLaidOut,
                             fontsMade: fontsMade - earlier.fontsMade, drawMilliseconds: drawMilliseconds - earlier.drawMilliseconds,
                             fontMilliseconds: fontMilliseconds - earlier.fontMilliseconds)
    }
}
