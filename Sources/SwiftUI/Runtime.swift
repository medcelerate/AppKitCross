// The runtime: type-erased view boxes, the node tree, reconciliation, primitives and the
// hosting root that connects the tree to AppKit's NSHostingView.

import Foundation
#if canImport(QuartzCore)
import QuartzCore
#endif

// MARK: Boxes

/// A view value with its static type, able to build and update nodes.
@MainActor
public protocol _AnyViewBox {
    var id: AnyHashable? { get }
    var viewType: Any.Type { get }
    var value: Any { get }
    var isPrimitive: Bool { get }
    func makePrimitive(node: _ViewNode) -> _Primitive?
    /// Installs dynamic properties and evaluates `body` (composite views only).
    func body(node: _ViewNode) -> _AnyViewBox?
}

@MainActor
final class _ViewBox<V: View>: _AnyViewBox {
    let view: V
    let id: AnyHashable?
    nonisolated init(_ view: V, id: AnyHashable? = nil) {
        self.view = view
        self.id = id
    }
    var viewType: Any.Type { V.self }
    var value: Any { view }
    var isPrimitive: Bool { V.Body.self == Never.self }
    func makePrimitive(node: _ViewNode) -> _Primitive? {
        if let p = view as? any _PrimitiveView { return p._makePrimitive(node: node) }
        if let r = view as? any NSViewRepresentable { return _makeRepresentablePrimitive(r) }
        if let r = view as? any NSViewControllerRepresentable { return _makeControllerRepresentablePrimitive(r) }
        return nil
    }
    func body(node: _ViewNode) -> _AnyViewBox? {
        guard !isPrimitive else { return nil }
        var slot = 0
        _installDynamicProperties(in: view, node: node, slot: &slot)
        return _ViewBox<V.Body>(view.body)
    }
}

@MainActor func _makeRepresentablePrimitive<R: NSViewRepresentable>(_ r: R) -> _Primitive { _RepresentablePrimitive(r) }
@MainActor func _makeControllerRepresentablePrimitive<R: NSViewControllerRepresentable>(_ r: R) -> _Primitive { _ControllerRepresentablePrimitive(r) }

func _boxView(_ value: Any) -> _AnyViewBox? {
    guard let v = value as? any View else { return nil }
    return _box(v)
}

func _box<V: View>(_ v: V) -> _AnyViewBox { _ViewBox(v) }

// MARK: Nodes

/// One view in the live hierarchy.
@MainActor
public final class _ViewNode {
    public private(set) var box: _AnyViewBox
    public internal(set) weak var root: _ViewRoot?
    public internal(set) weak var parent: _ViewNode?
    public internal(set) var children: [_ViewNode] = []
    public internal(set) var primitive: _Primitive?
    public var environment = EnvironmentValues()
    /// The frame placed by layout, in host view coordinates (y down).
    public internal(set) var frame = CGRect.zero
    var needsUpdate = true
    /// A node below re-runs at the next update: the walk visits only such subtrees (a meter
    /// tick walked every node of the window to reach one GeometryReader).
    var subtreeNeedsUpdate = false
    /// Layout: this node places again although its rect is unchanged (it re-ran, or what it
    /// or a descendant measures changed). A clean node in an unchanged rect keeps its
    /// subtree's frames: the pass skips it (the transcript list beside a meter that ticked).
    var needsPlace = true
    private var placedGeneration = -1
    /// The subtree holds a primitive whose placement reads more than its rect and its
    /// children's sizes (a scroll view's insets, a split view's columns): it never skips.
    private var subtreePlacesFromState = true
    /// Placed (or re-made) since the backing views were last synced: a sync after a pass
    /// that skipped this subtree leaves its views alone.
    private var needsSync = true
    var isAttached = false
    /// The primitive was made, updated or attached since the last `didLayout`: a primitive
    /// that only redraws there (`_RedrawsWhenChanged`) is told again.
    private var primitiveChanged = true
    private var cells: [Int: _StorageCell] = [:]
    private var retained: [Int: AnyObject] = [:]
    /// Set by an enclosing stack before measuring its items (Spacer reads it).
    var stackAxis: Axis? = nil
    var layoutPriority: Double = 0
    /// Set by `.zIndex`; siblings' backing views are stacked by it (ties keep tree order).
    var zIndex: Double? = nil
    /// The z-index this subtree asks its container for: its own, else its single child's.
    var effectiveZIndex: Double { zIndex ?? (children.count == 1 ? children[0].effectiveZIndex : 0) }
    /// `.gridColumnAlignment` and `.gridCellColumns` on this subtree (a cell's single-child
    /// chain is searched, as for the z-index).
    var gridColumnAlignment: HorizontalAlignment? = nil
    var gridCellColumns: Int? = nil
    /// `.layoutValue(key:value:)` values a `Layout` reads through its subview proxies.
    var layoutValues: [ObjectIdentifier: Any] = [:]
    func trait<T>(_ keyPath: KeyPath<_ViewNode, T?>) -> T? {
        if let v = self[keyPath: keyPath] { return v }
        return children.count == 1 ? children[0].trait(keyPath) : nil
    }
    /// A trait set on this leaf or on the transparent wrappers between it and `container`
    /// (a container lists its layout leaves, which sit below such wrappers).
    func trait<T>(_ keyPath: KeyPath<_ViewNode, T?>, upTo container: _ViewNode?) -> T? {
        if let v = trait(keyPath) { return v }
        var p = parent
        while let n = p, n !== container {
            if let v = n[keyPath: keyPath] { return v }
            p = n.parent
        }
        return nil
    }
    /// The view's dimensions at `size`, with the baselines of the first and last text in it.
    func dimensions(for size: CGSize) -> ViewDimensions {
        ViewDimensions(width: size.width, height: size.height) { @MainActor [self] in
            var first: CGFloat? = nil, last: CGFloat? = nil
            @MainActor func visit(_ n: _ViewNode) {
                if let t = n.primitive as? _TextPrimitive {
                    let b = t.baselines(for: size)
                    if first == nil { first = b.first }
                    last = size.height - (t.lastMeasuredHeight - b.last)
                    return
                }
                for c in n.children { visit(c) }
            }
            visit(self)
            return (first, last)
        }
    }
    /// Children in drawing order: by z-index, stable.
    var childrenByZIndex: [_ViewNode] {
        guard children.count > 1, children.contains(where: { $0.effectiveZIndex != 0 }) else { return children }
        return children.enumerated().sorted { a, b in
            let (za, zb) = (a.element.effectiveZIndex, b.element.effectiveZIndex)
            return za == zb ? a.offset < b.offset : za < zb
        }.map(\.element)
    }
    var onAppear: [() -> Void] = []
    var onDisappear: [() -> Void] = []
    private var appeared = false
    // Animation state (Animation.swift drives it): interpolated presentation, running
    // animations, exit transitions and the implicit animation of an `.animation` scope.
    var presentation = _Presentation()
    var runningAnimations: [_RunningAnimation] = []
    var implicitAnimation: Animation? = nil
    /// The transaction this node was invalidated under in the pending pass: `.some(nil)` for
    /// a plain state change, `.some(animation)` under `withAnimation`. Cleared with the pass.
    var invalidationAnimation: Animation?? = nil
    var transition: AnyTransition? = nil
    var insertedThisPass = false
    var hasLaidOut = false
    /// A list row whose body has not run: the `ForEach` element box and environment it
    /// will run with once it scrolls near the visible rows (`_ListRowsPrimitive` realizes
    /// it from `sizeThatFits`/`place`). Until then it has no primitive, no children and no
    /// backing views, and the list sizes it by its estimate of a row.
    var deferred: (box: _AnyViewBox, environment: EnvironmentValues)? = nil
    var isDeferred: Bool { deferred != nil }
    /// Runs the deferred row's body now (during the list's layout pass).
    func realize() {
        guard let d = deferred else { return }
        deferred = nil
        update(box: d.box, environment: d.environment, force: true)
    }
    /// Puts a realized row back into the deferred state: its subtree goes (backing views
    /// leave the hierarchy, `onDisappear` fires, measurements drop), its `@State` cells stay,
    /// and the next pass that finds it near the visible rows runs its body again. The list
    /// does this to rows far from the band, so a transcript growing at its live edge keeps
    /// a bounded number of realized rows however long it gets (ADR-0058 round 3: 1,000
    /// realized rows cost 200 KB each and every animation frame walked them all).
    func derealize() {
        guard deferred == nil, !isExiting else { return }
        let attached = isAttached
        remove()
        primitive = nil
        isAttached = attached
        needsUpdate = false
        clearOwnMeasurements()
        deferred = (box, environment)
    }
    var isExiting = false
    var exiting: [_ViewNode] = []

    /// Live nodes (a trace counter: `APPKITWIN_TRACE_FRAMES` prints it once a second).
    nonisolated(unsafe) public static var _live = 0
    /// Nodes made since launch (cost tests diff it around an operation).
    nonisolated(unsafe) public static var _made = 0

    nonisolated init(box: _AnyViewBox, parent: _ViewNode?, root: _ViewRoot?) {
        _ViewNode._live += 1
        _ViewNode._made &+= 1
        self.box = box
        self.parent = parent
        self.root = root
    }
    deinit { _ViewNode._live -= 1 }

    public var viewType: Any.Type { box.viewType }
    public var backingView: NSView? { primitive?.nsView }

    /// The nearest backing AppKit view above this node (the host view at the top).
    var parentBackingView: NSView? {
        var p = parent
        while let n = p {
            if let v = n.primitive?.nsView { return v }
            p = n.parent
        }
        return root?.host?.hostView
    }

    func storageCell(_ slot: Int, make: () -> _StorageCell) -> _StorageCell {
        if let c = cells[slot] { return c }
        let c = make()
        cells[slot] = c
        return c
    }

    func retain(_ object: AnyObject, slot: Int) { retained[slot] = object }

    /// Marks the body stale; the host lays out again at the next display cycle.
    public func setNeedsUpdate() {
        if NSView._traceInvalidation { NSView._trace("setNeedsUpdate \(viewType)") }
        needsUpdate = true
        var p = parent
        while let n = p { n.subtreeNeedsUpdate = true; p = n.parent }
        clearMeasurementUpChain()
        root?.noteTransaction(Transaction._current, on: self)
        root?.scheduleUpdate()
        if root == nil { onNeedsUpdate?() }
    }
    /// A node outside any hosting tree (the App's own node, App.swift) is told this way.
    var onNeedsUpdate: (() -> Void)?

    /// The animation in effect for a frame change found in this pass: the transaction of
    /// the invalidation that explains it (this node's own or an ancestor's, the nearest one
    /// made under `withAnimation` winning), else the root's transaction, else the nearest
    /// enclosing `.animation(_:value:)` scope whose value changed.
    ///
    /// A node whose subtree re-ran from a plain change takes none even while a
    /// `withAnimation` runs elsewhere in the pass: a meter's capsule resized by a reading
    /// landed in the same pass as a transcript line appended under a spring, and took the
    /// spring (ADR-0058 round 6: the level bar followed the transcript's overshoot, and its
    /// mask was rasterised on every tick of it). A node nothing on its path re-ran, moved by
    /// a sibling's animated change, still takes the root's transaction: a row whose text
    /// re-ran plainly while the rows above it were trimmed under the spring finds the
    /// trim's animated invalidation on its path and slides with the pack.
    var effectiveAnimation: Animation? {
        var n: _ViewNode? = self
        var plain = false
        var implicit: Animation? = nil
        while let node = n {
            if implicit == nil, let a = node.implicitAnimation { implicit = a }
            if let recorded = node.invalidationAnimation {
                if let a = recorded { return a }
                plain = true
            }
            n = node.parent
        }
        if plain { return implicit }
        return root?.transactionAnimation ?? implicit
    }

    /// The animation for a change to this node's own values (a decoration's offset or
    /// opacity, set when its body re-ran): the nearest `.animation(_:value:)` scope whose
    /// value changed, else the transaction of the nearest invalidation that explains the
    /// re-run (this node's own, or an ancestor's). A `withAnimation` elsewhere in the same
    /// pass does not reach it: a meter ticking beside a transcript that scrolls under a
    /// spring kept its peak line, not the spring's overshoot.
    var ownChangeAnimation: Animation? {
        var n: _ViewNode? = self
        while let node = n {
            if let a = node.implicitAnimation { return a }
            if let recorded = node.invalidationAnimation { return recorded }
            n = node.parent
        }
        return root?.transactionAnimation
    }

    /// Starts (or retargets) an animation of one presentation property. `start`: an earlier
    /// start time, to run in phase with an animation already in flight (a list row inserted
    /// mid-animation rides along with the row above it); it is shown at that phase at once.
    func animate(_ property: _Presentation.Property, from: [CGFloat], to: [CGFloat], with animation: Animation, start: CFTimeInterval? = nil) {
        let now = CARuntime.now()
        runningAnimations.removeAll { $0.property == property }
        runningAnimations.append(_RunningAnimation(property: property, from: from, to: to, animation: animation, start: start ?? now))
        if NSView._traceInvalidation { NSView._trace("animate \(viewType) \(property) \(from) -> \(to) at \(now)") }
        if let start, now > start {
            let p = CGFloat(animation.progress(at: now - start))
            presentation.set(property, from.indices.map { from[$0] + (to[$0] - from[$0]) * p })
        } else {
            presentation.set(property, from)      // shown at the start value until the first frame
        }
        root?.animationsDidStart()
    }

    /// Advances running animations to `now`; true while any is still running.
    func advanceAnimations(now: CFTimeInterval) -> Bool {
        guard !runningAnimations.isEmpty else { return false }
        var remaining: [_RunningAnimation] = []
        for a in runningAnimations {
            let elapsed = now - a.start
            let p = a.animation.progress(at: elapsed)
            presentation.set(a.property, a.from.indices.map { a.from[$0] + (a.to[$0] - a.from[$0]) * CGFloat(p) })
            if a.animation.totalDuration.isFinite, elapsed >= a.animation.totalDuration {
                presentation.set(a.property, a.to)
                if a.property == .transition, presentation.transition <= 0, isExiting { finishExit() }
            } else {
                remaining.append(a)
            }
        }
        runningAnimations = remaining
        primitive?.didSyncBackingViews(node: self)
        return !runningAnimations.isEmpty
    }

    /// Begins the removal transition; the node leaves the tree when it ends.
    func beginExit(with animation: Animation) {
        isExiting = true
        parent?.exiting.append(self)
        animate(.transition, from: [presentation.transition], to: [0], with: animation)
    }

    private func finishExit() {
        let p = parent
        p?.exiting.removeAll { $0 === self }
        remove()
    }

    /// The frame currently shown (interpolated while a frame animation runs).
    var presentedFrame: CGRect { presentation.frame ?? frame }

    // MARK: Update

    /// Brings this node up to date with `box` under `environment`. `force` re-evaluates the
    /// body even when nothing of this node's own changed (the parent handed a new value).
    func update(box newBox: _AnyViewBox?, environment env: EnvironmentValues, force: Bool) {
        // A deferred row has no body to re-run until the list realizes it (an observed
        // value a de-realized row once read may still mark it stale).
        if deferred != nil { return }
        if let newBox { box = newBox }
        // Cleared before the walk: a body run below may mark nodes stale again.
        let walksChildren = subtreeNeedsUpdate
        subtreeNeedsUpdate = false
        let envChanged = !_sameEnvironment(environment, env)
        environment = env
        let rerun = force || needsUpdate || envChanged || newBox != nil
        // A re-run node measures afresh, and so do its ancestors (their sizes depend on it).
        // A forced node's parent re-ran in this same walk and already cleared the chain.
        if rerun {
            if force { clearOwnMeasurements() } else { clearMeasurementUpChain() }
        }
        if box.isPrimitive {
            if rerun || primitive == nil {
                guard let fresh = _trackingObservation(self, { box.makePrimitive(node: self) }) else { return }
                if let old = primitive, type(of: old) == type(of: fresh) {
                    old.update(from: fresh)
                } else {
                    primitive?.detach()
                    primitive = fresh
                    fresh.attach(to: self)
                    // A new backing view: everything below goes into it at the next sync,
                    // kept children included.
                    markSubtreeNeedsPlace()
                }
                primitiveChanged = true
                needsPlace = true
            }
            needsUpdate = false
            if rerun || walksChildren || _ViewNode._noSkipDebug {
                var childEnv = env
                primitive?.environmentTransform?(&childEnv)
                reconcile(primitive?.children ?? [], environment: childEnv, force: rerun)
            }
        } else {
            if rerun {
                needsUpdate = false
                needsPlace = true
                if let bodyBox = _trackingObservation(self, { box.body(node: self) }) { reconcile([bodyBox], environment: env, force: true) }
            } else if walksChildren || _ViewNode._noSkipDebug {
                for c in children { c.update(box: nil, environment: env, force: false) }
            }
        }
        if !appeared, isAttached {
            appeared = true
            for a in onAppear { a() }
        }
    }

    /// The list whose rows this `ForEach` supplies directly (through transparent groups and
    /// row providers such as Section): its elements run their bodies only near the visible
    /// rows. Sibyl's live transcript and post-show log hold thousands of rows; running every
    /// row's body for each appended line (and all of them at first render) slowed the app as
    /// the text grew.
    private var lazyRowsContainer: _ListRowsPrimitive? {
        guard primitive is _ForEachPrimitive else { return nil }
        var p = parent
        while let n = p {
            if let prim = n.primitive {
                if let list = prim as? _ListRowsPrimitive { return list }
                if !prim.isLayoutTransparent { return nil }
            } else if !(n.box.value is any _ListRowsProvider) { return nil }
            p = n.parent
        }
        return nil
    }

    private func reconcile(_ boxes: [_AnyViewBox], environment env: EnvironmentValues, force: Bool) {
        let old = children
        var next: [_ViewNode] = []
        next.reserveCapacity(boxes.count)
        // Kept children by id: a linear search of the old children for each box was
        // quadratic (3,000 identified rows: 4.5 million AnyHashable comparisons a pass).
        var byID: [AnyHashable: [Int]] = [:]
        for (k, o) in old.enumerated() { if let id = o.box.id { byID[id, default: []].append(k) } }
        var taken = [Bool](repeating: false, count: old.count)
        let lazy = lazyRowsContainer
        lazy?.refreshBand()
        var cursor: CGFloat = 0
        for (i, b) in boxes.enumerated() {
            var match: _ViewNode? = nil
            if let id = b.id {
                if let k = byID[id]?.first(where: { !taken[$0] && old[$0].box.viewType == b.viewType }) { taken[k] = true; match = old[k] }
            } else if i < old.count, !taken[i], old[i].box.id == nil, old[i].box.viewType == b.viewType {
                // Positional matching stays aligned: a kept child keeps its index.
                taken[i] = true
                match = old[i]
            }
            let node: _ViewNode
            if let m = match {
                node = m
            } else {
                node = _ViewNode(box: b, parent: self, root: root)
                node.isAttached = isAttached
                node.insertedThisPass = true
                root?.noteInserted(node)
            }
            node.parent = self
            if let lazy {
                if !lazy.shouldRealize(node, cursor: &cursor) {
                    node.deferred = (b, env)
                    next.append(node)
                    continue
                }
                if node.isDeferred {
                    // Scrolled into range since the last pass: its first body run.
                    node.deferred = nil
                    node.update(box: b, environment: env, force: true)
                    next.append(node)
                    continue
                }
            }
            // An unforced pass hands a kept child the box it already has (the primitive was
            // not re-made): the child re-runs only if it is stale itself, so its measurements
            // stay valid.
            let unchanged = !force && match != nil && (b as AnyObject) === (node.box as AnyObject)
            // A forced pass (the parent re-ran) hands a kept leaf an equal value under an
            // equal environment (the 40 rows of a list whose body re-ran for an appended
            // line): it keeps its primitive, its measurements and its pixels.
            let equal = force && match != nil && !node.needsUpdate && _sameLeafValue(node.box, b) && _equalEnvironment(node.environment, env)
            node.update(box: unchanged || equal ? nil : b, environment: env, force: (force && !equal) || match == nil)
            next.append(node)
        }
        for (k, o) in old.enumerated() where !taken[k] {
            if let t = o.transition, let anim = o.effectiveAnimation, t.removal != .identity, !o.isExiting {
                o.beginExit(with: anim)
            } else {
                o.remove()
            }
        }
        children = next
    }

    private var _placeholder: _ViewNode { _ViewNode.placeholder }
    nonisolated(unsafe) static let placeholder: _ViewNode = _ViewNode(box: _ViewBox(EmptyView()), parent: nil, root: nil)

    /// Detaches this subtree (backing views leave the hierarchy, onDisappear fires).
    func remove() {
        for c in children { c.remove() }
        children = []
        if appeared { for d in onDisappear { d() } }
        appeared = false
        primitive?.detach()
        isAttached = false
    }

    /// The whole subtree places and syncs again in the next pass.
    func markSubtreeNeedsPlace() {
        needsPlace = true
        needsSync = true
        for c in children { c.markSubtreeNeedsPlace() }
    }

    func markAttached() {
        isAttached = true
        for c in children { c.markAttached() }
    }

    // MARK: Layout

    /// Items a stack lays out: structural groups are transparent, everything else is one item.
    var layoutLeaves: [_ViewNode] {
        if let p = primitive {
            return p.isLayoutTransparent ? children.flatMap(\.layoutLeaves) : [self]
        }
        return children.flatMap(\.layoutLeaves)
    }

    /// Measurements are memoised per proposal, and the memo survives layout passes: stacks
    /// probe each item's flexibility with extra proposals (nested stacks would otherwise
    /// measure the leaves exponentially often, SwiftUICharts' hierarchy), and a pass after
    /// one leaf changed re-measures only that leaf's ancestors. The memo is dropped when the
    /// node re-runs or is marked stale (with its ancestors' memos), when its backing view
    /// changed size on its own (`invalidateMeasurement()`), and for the whole tree when the
    /// root's generation moves (new content, a new root environment). Primitives that read
    /// state of their backing view that changes without a re-run (`_MeasuresBackingViewState`)
    /// are measured afresh in every pass, with their ancestors.
    private var sizeCache: [_SizeKey: CGSize] = [:]
    private var sizeCacheGeneration = -1
    private struct _SizeKey: Hashable { let width: CGFloat?; let height: CGFloat? }

    public func sizeThatFits(_ proposal: ProposedViewSize) -> CGSize {
        let generation = root?.measureGeneration ?? -1
        if generation != sizeCacheGeneration { sizeCache.removeAll(keepingCapacity: true); sizeCacheGeneration = generation }
        let key = _SizeKey(width: proposal.width, height: proposal.height)
        if generation >= 0, let cached = sizeCache[key] { return cached }
        let size = computeSizeThatFits(proposal)
        if generation >= 0 {
            sizeCache[key] = size
            if let v = primitive as? _MeasuresBackingViewState, v.measuresBackingViewState { root?.noteVolatileMeasurement(self) }
        }
        return size
    }

    private func clearOwnMeasurements() {
        needsPlace = true
        if !sizeCache.isEmpty { sizeCache.removeAll(keepingCapacity: true) }
    }

    /// Drops this node's measurements and every ancestor's (a parent's size depends on its
    /// children's). Body nodes and structural groups are rarely measured themselves (stacks
    /// measure through them), so the walk does not stop at an empty memo.
    ///
    /// Above a node whose size is a function of the proposal alone (a GeometryReader, a
    /// shape) nothing measures differently: the ancestors keep their memos and only place
    /// again, down to the change (a meter's GeometryReader re-measured its whole row,
    /// list and split view at every tick).
    func clearMeasurementUpChain() {
        var n: _ViewNode? = self
        var clears = true
        while let node = n {
            if clears { node.clearOwnMeasurements() } else { node.needsPlace = true }
            if node.primitive is _SizedByProposalAlone { clears = false }
            n = node.parent
        }
    }

    /// The backing view changed size on its own (a divider drag, rows that grew): this node
    /// and its ancestors measure again and the host lays out at the next display cycle.
    public func invalidateMeasurement() {
        clearMeasurementUpChain()
        root?.scheduleUpdate()
    }

    /// `APPKITWIN_FULL_LAYOUT=1`: every pass updates, places and syncs the whole tree, as
    /// before passes skipped clean subtrees (for telling a stale-frame bug from the skipping).
    nonisolated(unsafe) static let _noSkipDebug = ProcessInfo.processInfo.environment["APPKITWIN_FULL_LAYOUT"] != nil
    /// Sees every placement a layout pass runs (tests count them per primitive).
    nonisolated(unsafe) static var _placeObserver: ((_ViewNode) -> Void)?
    /// Sees every measurement the memo did not answer (tests count them per primitive).
    nonisolated(unsafe) static var _measureObserver: ((_ViewNode, ProposedViewSize) -> Void)?

    private func computeSizeThatFits(_ proposal: ProposedViewSize) -> CGSize {
        _ViewNode._measureObserver?(self, proposal)
        if let p = primitive, !p.isLayoutTransparent {
            let s = p.sizeThatFits(proposal, node: self)
            // A non-finite answer to a finite (or absent) proposal is a bug; infinity for an
            // infinite proposal is a Spacer or a flexible frame answering as SwiftUI's do.
            if NSView._traceInvalidation,
               (!s.width.isFinite && proposal.width?.isFinite ?? true) || (!s.height.isFinite && proposal.height?.isFinite ?? true) {
                NSView._trace("swiftui non-finite size \(s) from \(type(of: p)) for \(viewType) proposal \(proposal.width.map { "\($0)" } ?? "nil")x\(proposal.height.map { "\($0)" } ?? "nil")")
            }
            return s
        }
        let leaves = layoutLeaves
        if leaves.count == 1 { return leaves[0].sizeThatFits(proposal) }
        var size = CGSize.zero
        for l in leaves {
            let s = l.sizeThatFits(proposal)
            size.width = max(size.width, s.width)
            size.height = max(size.height, s.height)
        }
        return size
    }

    public func place(in rect: CGRect) {
        let generation = root?.measureGeneration ?? -1
        if !_ViewNode._noSkipDebug, hasLaidOut, !needsPlace, rect == frame, generation == placedGeneration, generation >= 0,
           !subtreePlacesFromState, runningAnimations.isEmpty, exiting.isEmpty {
            return
        }
        needsPlace = false
        needsSync = true
        // The sync walks down to this node only through ancestors that need it: one that a
        // container usually places through (a ForEach element, an `.id` wrapper) but that was
        // placed itself once keeps `hasLaidOut` with `needsSync` false, and a skipping sync
        // stopped there for good. A list realizes a deferred row in `place` when the band
        // moved without a re-measure (a taller window, a reader's `scrollTo`), and places
        // that row's element directly in that one pass; from the next pass on it places the
        // leaf below it, and the leaf's text stayed parked a row pitch off its slot while the
        // rows moved up under it (Sibyl's matrix after a maximize, ADR-0058).
        var up = parent
        while let p = up, !p.needsSync { p.needsSync = true; up = p.parent }
        placedGeneration = generation
        _ViewNode._placeObserver?(self)
        let moved = rect != frame
        if hasLaidOut, primitive?.nsView != nil, rect != frame, let anim = effectiveAnimation {
            let from = presentedFrame
            animate(.frame, from: [from.minX, from.minY, from.width, from.height], to: [rect.minX, rect.minY, rect.width, rect.height], with: anim)
        } else if let k = runningAnimations.firstIndex(where: { $0.property == .frame }) {
            // Moved without an animation while one runs: the running one is retargeted by
            // the same delta (additive, as SwiftUI's are), so it still ends on the frame it
            // was given. Left alone it slid on to the stale frame and stayed there: a list
            // row moved by an unanimated append mid-slide ended a row off (ADR-0058 round 5).
            let a = runningAnimations[k]
            if hasLaidOut, rect != frame, a.from.count == 4, a.to.count == 4 {
                let d = [rect.minX - frame.minX, rect.minY - frame.minY, rect.width - frame.width, rect.height - frame.height]
                runningAnimations[k] = _RunningAnimation(property: .frame, from: a.from.indices.map { a.from[$0] + d[$0] },
                                                         to: a.to.indices.map { a.to[$0] + d[$0] }, animation: a.animation, start: a.start)
                if let shown = presentation.frame {
                    presentation.frame = CGRect(x: shown.minX + d[0], y: shown.minY + d[1], width: shown.width + d[2], height: shown.height + d[3])
                }
            }
        } else {
            presentation.frame = nil
        }
        frame = rect
        hasLaidOut = true
        if let p = primitive, !p.isLayoutTransparent {
            p.place(node: self, in: rect)
        } else {
            // Several leaves outside a stack overlap like a ZStack.
            let leaves = layoutLeaves
            for l in leaves {
                let s = l.sizeThatFits(ProposedViewSize(rect.size))
                l.place(in: CGRect(x: rect.midX - s.width / 2, y: rect.midY - s.height / 2, width: s.width, height: s.height).integralIfNeeded)
            }
            for c in children where !leaves.contains(where: { $0 === c }) { c.frame = rect }
        }
        if let p = primitive {
            // A primitive that only invalidates its view there is told when something changed;
            // an unchanged leaf in an unchanged place keeps its pixels (a meter tick used to
            // redraw every text in the window).
            if primitiveChanged || moved || !(p is _RedrawsWhenChanged) { p.didLayout(node: self) }
            primitiveChanged = false
        }
        subtreePlacesFromState = ownPlacementReadsState || children.contains { $0.placesFromState }
    }
    private var ownPlacementReadsState: Bool {
        guard let p = primitive else { return false }
        if let v = p as? _MeasuresBackingViewState, v.measuresBackingViewState { return true }   // a table's rows
        return !(p is _PlacesFromRectAndSizes)
    }
    /// `subtreePlacesFromState` as of the last placement; a node a container places
    /// through (never placed itself) answers for the leaves below it.
    private var placesFromState: Bool {
        hasLaidOut ? subtreePlacesFromState : ownPlacementReadsState || children.contains { $0.placesFromState }
    }

    /// All backing views in this subtree in drawing order, stopping at nested backing views.
    func collectBackingViews(into out: inout [NSView]) {
        if let v = primitive?.nsView { out.append(v); return }
        for c in childrenByZIndex { c.collectBackingViews(into: &out) }
        for e in exiting { e.collectBackingViews(into: &out) }
    }

    /// Puts backing views under their backing ancestors in tree order and sets their frames.
    /// `skipsClean`: a subtree the last layout pass did not place keeps its views as they are
    /// (the root's pass after a change; an animation frame or a mask syncs everything).
    func syncBackingViews(in container: NSView, containerFrame: CGRect, skipsClean: Bool = false) {
        // A node a container places through (a ForEach, a body) is never placed itself: it
        // is walked, and the leaves below answer for themselves.
        if skipsClean, !_ViewNode._noSkipDebug, hasLaidOut, !needsSync { return }
        var views: [NSView] = []
        collectBackingViews(into: &views)
        let wanted = Set(views.map(ObjectIdentifier.init))
        let current = container.subviews.filter { $0 is _SwiftUIBackedView || wanted.contains(ObjectIdentifier($0)) }
        if current.map({ ObjectIdentifier($0) }) != views.map({ ObjectIdentifier($0) }) {
            if NSView._traceInvalidation {
                NSView._trace("syncBackingViews reorders \(type(of: container)): have \(current.map { "\(type(of: $0))" }) want \(views.map { "\(type(of: $0))" })")
            }
            for v in current where !wanted.contains(ObjectIdentifier(v)) { v.removeFromSuperview() }
            let kept = current.filter { wanted.contains(ObjectIdentifier($0)) }
            let keptIDs = Set(kept.map(ObjectIdentifier.init))
            if kept.map(ObjectIdentifier.init) == views.filter({ keptIDs.contains(ObjectIdentifier($0)) }).map(ObjectIdentifier.init) {
                // The views that stay are in order: only the new ones go in, next to their
                // neighbours (an appended row no longer re-adds, and so repaints, every row).
                var previous: NSView? = nil
                for v in views {
                    if !keptIDs.contains(ObjectIdentifier(v)) {
                        if let p = previous { container.addSubview(v, positioned: .above, relativeTo: p) }
                        else if let first = kept.first { container.addSubview(v, positioned: .below, relativeTo: first) }
                        else { container.addSubview(v) }
                    }
                    previous = v
                }
            } else {
                for v in views { v.removeFromSuperview(); container.addSubview(v) }
            }
        }
        syncFrames(containerFrame: containerFrame, skipsClean: skipsClean)
    }

    /// The fade the wrapper nodes above this one impose through a transition of their own
    /// (and this node's, when no primitive of its own applies it): the product of their
    /// `presentation.transition`, up to the nearest ancestor with a backing view, which
    /// carries its own on that view. A `List` gives a row inserted under an animation the
    /// default `.opacity` transition on its element node, which has no view; before this,
    /// that transition ran on the node and reached no view, and the new row was drawn
    /// opaque over the row it displaced for the first frame (ADR-0058 round 7).
    /// `_DecorationPrimitive` folds its own node's transition into its view itself.
    var inheritedTransitionAlpha: CGFloat {
        func factor(_ n: _ViewNode) -> CGFloat {
            guard n.transition != nil, !(n.primitive is _DecorationPrimitive) else { return 1 }
            return min(1, max(0, n.presentation.transition))
        }
        var alpha = factor(self)
        var n = parent
        while let node = n, node.primitive?.nsView == nil {
            alpha *= factor(node)
            n = node.parent
        }
        return alpha
    }
    /// The backing view carries a wrapper's fade (true once it was set below 1, so it is
    /// put back to 1 when the fade ends and left alone otherwise: a representable's own
    /// alpha is its own).
    var fadedByWrapper = false
    private func applyInheritedTransition(to v: NSView) {
        if primitive is _DecorationPrimitive { return }          // folds it into applyPresentation
        let alpha = inheritedTransitionAlpha
        guard alpha < 1 || fadedByWrapper else { return }
        if v.alphaValue != alpha { v.alphaValue = alpha }
        fadedByWrapper = alpha < 1
    }
    /// Puts a wrapper node's transition on the backing views below it now: the pass that
    /// started it synced them already, and waiting for the first frame tick showed the
    /// new row opaque for a frame.
    func applyInheritedTransitionNow() {
        if let v = primitive?.nsView {
            if primitive is _DecorationPrimitive { primitive?.didSyncBackingViews(node: self) }
            else { applyInheritedTransition(to: v) }
            return
        }
        for c in children { c.applyInheritedTransitionNow() }
    }

    func syncFrames(containerFrame: CGRect, skipsClean: Bool = false) {
        if skipsClean, !_ViewNode._noSkipDebug, hasLaidOut, !needsSync { return }
        needsSync = false
        if let v = primitive?.nsView {
            let pf = presentedFrame
            let f = CGRect(x: pf.minX - containerFrame.minX, y: pf.minY - containerFrame.minY, width: pf.width, height: pf.height)
            if v.frame != f { v.frame = f }
            applyInheritedTransition(to: v)
            // Children of a backing view live inside it, or inside the container the
            // primitive names (a scroll view's document view).
            let inner = primitive?.childContainer ?? v
            for c in children { c.syncBackingViews(in: inner, containerFrame: pf, skipsClean: skipsClean) }
            for e in exiting { e.syncBackingViews(in: inner, containerFrame: pf) }
            primitive?.didSyncBackingViews(node: self)
            return
        }
        for c in children { c.syncFrames(containerFrame: containerFrame, skipsClean: skipsClean) }
        for e in exiting { e.syncFrames(containerFrame: containerFrame) }
    }
}

func _sameEnvironment(_ a: EnvironmentValues, _ b: EnvironmentValues) -> Bool {
    a.storage.keys == b.storage.keys && a._objects.count == b._objects.count && a._generation == b._generation
}

/// A value a forced pass may keep: an equal `Text` (its value is all it draws), or a
/// composite view (or `.id` wrapper) whose stored properties are all equal
/// (ViewEquality.swift: an appended line no longer re-runs every realized row's body).
@MainActor func _sameLeafValue(_ a: _AnyViewBox, _ b: _AnyViewBox) -> Bool {
    guard a.viewType == Text.self, b.viewType == Text.self, let x = a.value as? Text, let y = b.value as? Text else { return _sameViewValue(a, b) }
    return x == y
}

/// The environments hold the same values: equal where the values are `Equatable`, the
/// same object where they are objects; any other value (a closure, an existential style)
/// counts as changed.
func _equalEnvironment(_ a: EnvironmentValues, _ b: EnvironmentValues) -> Bool {
    guard a.storage.count == b.storage.count, a._objects.count == b._objects.count else { return false }
    for (k, o) in a._objects { guard let p = b._objects[k], p === o else { return false } }
    for (k, v) in a.storage {
        guard let w = b.storage[k], _anyValuesEqual(v, w) else { return false }
    }
    return true
}

private func _anyValuesEqual(_ a: Any, _ b: Any) -> Bool {
    if let e = a as? any Equatable { return e._isEqual(toAny: b) }
    if type(of: a) is AnyClass, type(of: b) is AnyClass { return (a as AnyObject) === (b as AnyObject) }
    return false
}

extension Equatable {
    fileprivate func _isEqual(toAny other: Any) -> Bool {
        guard let o = other as? Self else { return false }
        return self == o
    }
}

extension EnvironmentValues {
    /// Changes bump a generation so nodes notice new values without comparing every entry.
    var _generation: Int { storage.count &* 31 &+ _objects.count }
}

extension CGRect {
    var integralIfNeeded: CGRect { CGRect(x: minX.rounded(), y: minY.rounded(), width: width.rounded(), height: height.rounded()) }
}

// MARK: Primitives

/// A primitive whose measurement reads state of its backing view that can change without
/// the node re-running (a representable's own view, a table's measured rows, a vertical
/// field's typed text): its memo, and its ancestors', last one layout pass.
@MainActor
protocol _MeasuresBackingViewState: AnyObject {
    var measuresBackingViewState: Bool { get }
}
extension _RepresentablePrimitive: _MeasuresBackingViewState { var measuresBackingViewState: Bool { true } }
extension _ControllerRepresentablePrimitive: _MeasuresBackingViewState { var measuresBackingViewState: Bool { true } }
extension _NSTablePrimitive: _MeasuresBackingViewState { var measuresBackingViewState: Bool { true } }
extension _TextFieldPrimitive: _MeasuresBackingViewState { var measuresBackingViewState: Bool { axis == .vertical } }
extension _DatePickerPrimitive: _MeasuresBackingViewState { var measuresBackingViewState: Bool { true } }

/// A primitive whose `didLayout` only invalidates its view: it is called when the node's
/// rect or primitive changed, not on every pass (a frame change marks the view too).
@MainActor
protocol _RedrawsWhenChanged: AnyObject {}

/// Primitives whose placement of their children is a function of their rect and the
/// children's measurements alone, with nothing to do in `didLayout` for an unchanged
/// rect: a layout pass skips such a subtree when nothing in it changed and its rect did
/// not move. Anything else (scroll views, split views, representables, readers of
/// backing-view state) is placed in every pass, as before.
/// Primitives whose size is a function of the proposal alone, whatever their content and
/// their own parameters: a change inside one leaves its ancestors' measurements valid.
@MainActor
protocol _SizedByProposalAlone: AnyObject {}
extension _GeometryReaderPrimitive: _SizedByProposalAlone {}
extension _ShapeViewPrimitive: _SizedByProposalAlone {}

@MainActor
protocol _PlacesFromRectAndSizes: AnyObject {}
extension _GroupPrimitive: _PlacesFromRectAndSizes {}
extension _StackPrimitive: _PlacesFromRectAndSizes {}
extension _SpacerPrimitive: _PlacesFromRectAndSizes {}
extension _FramePrimitive: _PlacesFromRectAndSizes {}
extension _PaddingPrimitive: _PlacesFromRectAndSizes {}
extension _FixedSizePrimitive: _PlacesFromRectAndSizes {}
extension _LayoutPriorityPrimitive: _PlacesFromRectAndSizes {}
extension _DecorationPrimitive: _PlacesFromRectAndSizes {}
extension _TextPrimitive: _PlacesFromRectAndSizes {}
extension _ShapeViewPrimitive: _PlacesFromRectAndSizes {}
extension _DividerPrimitive: _PlacesFromRectAndSizes {}
extension _ControlPrimitive: _PlacesFromRectAndSizes {}
// Not a list's rows: their placement mirrors the selection binding, which may change with
// no re-run (an @Observable model's property behind `$model.selection`). Its rows skip.
extension _TextPrimitive: _RedrawsWhenChanged {}
extension _ShapeViewPrimitive: _RedrawsWhenChanged {}
extension _DecorationPrimitive: _RedrawsWhenChanged {}
extension _GradientPrimitive: _RedrawsWhenChanged {}
extension _MaskPrimitive: _RedrawsWhenChanged {}

/// Marker for AppKit views the runtime created (so it can reorder them safely).
@MainActor
protocol _SwiftUIBackedView: AnyObject {}

/// The runtime object behind a primitive view: measures and places its node, and may own
/// an AppKit view. Subclasses implement one of three shapes: transparent groups, content
/// wrappers (one content child) and leaves (an AppKit view, no children).
@MainActor
open class _Primitive {
    public weak var node: _ViewNode?
    public var children: [_AnyViewBox] = []
    public var environmentTransform: ((inout EnvironmentValues) -> Void)?
    public nonisolated init() {}
    open var isLayoutTransparent: Bool { false }
    open var nsView: NSView? { nil }
    open func update(from other: _Primitive) {
        children = other.children
        environmentTransform = other.environmentTransform
    }
    open func attach(to node: _ViewNode) { self.node = node }
    open func detach() { nsView?.removeFromSuperview() }
    /// Default: the single content item, or a ZStack of several.
    open func sizeThatFits(_ proposal: ProposedViewSize, node: _ViewNode) -> CGSize {
        let leaves = node.children.flatMap(\.layoutLeaves)
        if leaves.count == 1 { return leaves[0].sizeThatFits(proposal) }
        var size = CGSize.zero
        for l in leaves {
            let s = l.sizeThatFits(proposal)
            size.width = max(size.width, s.width); size.height = max(size.height, s.height)
        }
        return size
    }
    open func place(node: _ViewNode, in rect: CGRect) {
        let leaves = node.children.flatMap(\.layoutLeaves)
        for l in leaves {
            let s = l.sizeThatFits(ProposedViewSize(rect.size))
            l.place(in: CGRect(x: rect.midX - s.width / 2, y: rect.midY - s.height / 2, width: min(s.width, rect.width), height: min(s.height, rect.height)).integralIfNeeded)
        }
        for c in node.children where !leaves.contains(where: { $0 === c }) { c.frame = rect }
    }
    open func didLayout(node: _ViewNode) {}
    open func didSyncBackingViews(node: _ViewNode) {}
    /// Where the children's backing views go; nil puts them inside `nsView` itself.
    open var childContainer: NSView? { nil }
    /// Node trees the primitive owns outside `node.children` (a mask's hierarchy); the
    /// root advances their animations and tooling can find them.
    open var extraNodes: [_ViewNode] { [] }
}

/// A structural group: its children are the stack's items.
@MainActor
public final class _GroupPrimitive: _Primitive {
    public nonisolated init(children: [_AnyViewBox]) {
        super.init()
        self.children = children
    }
    public override var isLayoutTransparent: Bool { true }
}

/// A plain flipped container view for decorated content and documents.
@MainActor
final class _ContainerView: NSView {
    override var isFlipped: Bool { true }
    var drawHandler: ((NSRect, NSView) -> Void)?
    var mouseDownHandler: ((NSEvent) -> Bool)?
    var mouseUpHandler: ((NSEvent) -> Void)?
    var hoverHandler: ((Bool) -> Void)?
    var continuousHoverHandler: ((HoverPhase) -> Void)?
    var continuousHoverSpace: CoordinateSpace = .local
    /// The tracking area behind `.onHover`/`.onContinuousHover`, kept to the bounds.
    private var hoverArea: NSTrackingArea?
    /// The hover handlers changed: the area is rebuilt before the window next evaluates it.
    var needsTrackingAreaUpdate = false { didSet { if needsTrackingAreaUpdate { _setNeedsUpdateTrackingAreas() } } }
    override func draw(_ dirtyRect: NSRect) { drawHandler?(dirtyRect, self) }
    /// A container without a draw handler draws nothing: no raster surface in a native host.
    override var _drawsNoLayerContent: Bool { drawHandler == nil }
    /// Whether what the container draws depends on its size (a decoration's border). A
    /// plain container draws nothing: a resize repaints only what it exposed or covered,
    /// and the children it moves mark themselves (a list growing by a row repainted it all).
    var redrawsOnResize = false
    override var layerContentsRedrawPolicy: NSView.LayerContentsRedrawPolicy {
        get { redrawsOnResize ? super.layerContentsRedrawPolicy : .onSetNeedsDisplay }
        set { super.layerContentsRedrawPolicy = newValue }
    }
    override func updateTrackingAreas() {
        if let a = hoverArea { removeTrackingArea(a); hoverArea = nil }
        if hoverHandler != nil || continuousHoverHandler != nil {
            var options: NSTrackingArea.Options = [.mouseEnteredAndExited, .activeInKeyWindow, .inVisibleRect]
            if continuousHoverHandler != nil { options.insert(.mouseMoved) }
            let a = NSTrackingArea(rect: bounds, options: options, owner: self, userInfo: nil)
            addTrackingArea(a)
            hoverArea = a
        }
        super.updateTrackingAreas()
    }
    private func hoverPoint(_ event: NSEvent) -> CGPoint {
        let local = convert(event.locationInWindow, from: nil)
        switch continuousHoverSpace {
        case .local: return local
        case .global, .named:
            // The hosting root's space, as GeometryReader reports global frames.
            var root: NSView = self
            while let s = root.superview, !(root is any NSHostingRootHost) { root = s }
            return root.convert(local, from: self)
        }
    }
    override func mouseDown(with event: NSEvent) {
        if mouseDownHandler?(event) != true { super.mouseDown(with: event) }
    }
    /// A container that handles presses (a custom button, a gesture) is a control for the
    /// window: a press on it, or on the label inside it, never drags the window.
    override var mouseDownCanMoveWindow: Bool {
        if mouseDownHandler != nil || !installedRecognizers.isEmpty { return false }
        return super.mouseDownCanMoveWindow
    }
    override func mouseUp(with event: NSEvent) {
        if let h = mouseUpHandler { h(event) } else { super.mouseUp(with: event) }
    }
    override func mouseEntered(with event: NSEvent) {
        hoverHandler?(true)
        continuousHoverHandler?(.active(hoverPoint(event)))
    }
    override func mouseExited(with event: NSEvent) {
        hoverHandler?(false)
        continuousHoverHandler?(.ended)
    }
    override func mouseMoved(with event: NSEvent) {
        if let h = continuousHoverHandler { h(.active(hoverPoint(event))) } else { super.mouseMoved(with: event) }
    }
    override var acceptsFirstResponder: Bool { false }
    /// Set by a custom button: the container is then an AXButton that presses through it.
    var accessibilityPress: (() -> Void)?
    override func isAccessibilityElement() -> Bool { accessibilityPress != nil || super.isAccessibilityElement() }
    override func accessibilityRole() -> NSAccessibility.Role? { super.accessibilityRole() ?? (accessibilityPress != nil ? .button : nil) }
    /// A custom button is labelled by the text it contains.
    override func accessibilityLabel() -> String? {
        if let l = super.accessibilityLabel() { return l }
        guard accessibilityPress != nil else { return nil }
        func texts(_ v: NSView) -> [String] { (v as? _TextView).map { [$0.storage.string] } ?? v.subviews.flatMap(texts) }
        let t = texts(self).filter { !$0.isEmpty }
        return t.isEmpty ? nil : t.joined(separator: " ")
    }
    /// The label text is read through the button; it is not a separate element.
    override func accessibilityChildren() -> [Any]? { accessibilityPress != nil ? [] : super.accessibilityChildren() }
    override func accessibilityPerformPress() -> Bool {
        guard let press = accessibilityPress, !isHiddenOrHasHiddenAncestor else { return false }
        press()
        return true
    }
    var passesThroughHits = true
    /// Recognizers the decoration installed for `.gesture` modifiers.
    var installedRecognizers: [NSGestureRecognizer] = []
    override func hitTest(_ point: NSPoint) -> NSView? {
        let hit = super.hitTest(point)
        if hit === self, passesThroughHits, mouseDownHandler == nil, hoverHandler == nil, continuousHoverHandler == nil, installedRecognizers.isEmpty { return nil }
        return hit
    }
}

// MARK: Root

/// The `NSHostingRoot` of a SwiftUI view tree.
@MainActor
public final class _ViewRoot: NSHostingRoot {
    public internal(set) weak var host: (any NSHostingRootHost)?
    public private(set) var rootNode: _ViewNode?
    private var contentBox: _AnyViewBox
    private var rootEnvironment = EnvironmentValues()
    private var updateScheduled = false
    private var contentChanged = true
    /// The animation of the transaction that caused the pending update, if any.
    public private(set) var transactionAnimation: Animation?
    private var implicitScopes: [_ViewNode] = []
    private var invalidatedNodes: [_ViewNode] = []
    private var insertedNodes: [_ViewNode] = []
    private var animating: [_ViewNode] = []
    private var displayLink: CADisplayLink?

    init<V: View>(content: V) {
        contentBox = _ViewBox(content)
        if NSView._liveTraceExtra == nil { NSView._liveTraceExtra = { "\(_ViewNode._live) view nodes, " } }
    }

    func setContent<V: View>(_ content: V) {
        contentBox = _ViewBox(content)
        contentChanged = true
        measureGeneration &+= 1
    }

    public func attach(to host: any NSHostingRootHost) {
        self.host = host
        environmentDidChange(host.environment)
        let node = _ViewNode(box: contentBox, parent: nil, root: self)
        rootNode = node
        node.markAttached()
        updateIfNeeded()
    }

    public func detach() {
        rootNode?.remove()
        rootNode = nil
        host = nil
        displayLink?.invalidate()
        displayLink = nil
    }

    /// Off screen (the window closed or ordered out, the host view removed) the display link
    /// stops: the animations keep their state and resume, from where the clock then stands,
    /// when the host shows again. Before, a window closed mid-animation kept its root's
    /// link running for as long as the root lived, and the frame clock with it.
    public func hostVisibilityDidChange(_ visible: Bool) {
        if !visible {
            displayLink?.invalidate()
            displayLink = nil
        } else if displayLink == nil, hasRunningAnimations {
            animationsDidStart()
        }
    }

    /// Whether any node of the tree still animates.
    var hasRunningAnimations: Bool {
        func visit(_ n: _ViewNode) -> Bool {
            if !n.runningAnimations.isEmpty { return true }
            return n.children.contains(where: visit) || n.exiting.contains(where: visit)
                || (n.primitive?.extraNodes ?? []).contains(where: visit)
        }
        return rootNode.map(visit) ?? false
    }

    public func contentDidChange() {
        contentChanged = true
        measureGeneration &+= 1
        scheduleUpdate()
    }

    public func environmentDidChange(_ environment: NSHostingEnvironment) {
        rootEnvironment.colorScheme = environment.isDarkAppearance ? .dark : .light
        rootEnvironment.displayScale = environment.displayScale
        rootEnvironment.layoutDirection = environment.layoutDirection == .rightToLeft ? .rightToLeft : .leftToRight
        rootEnvironment.locale = environment.locale
        switch environment.controlActiveState {
        case .key: rootEnvironment.controlActiveState = .key
        case .active: rootEnvironment.controlActiveState = .active
        case .inactive: rootEnvironment.controlActiveState = .inactive
        }
        rootNode?.needsUpdate = true
        measureGeneration &+= 1
        scheduleUpdate()
    }

    func noteTransaction(_ t: Transaction?, on node: _ViewNode) {
        let animation = (t?.disablesAnimations ?? false) ? nil : t?.animation
        if let animation { transactionAnimation = animation }
        // Invalidated twice in one pass, once under `withAnimation`: the animation stands.
        if case .some(.some) = node.invalidationAnimation, animation == nil { return }
        if node.invalidationAnimation == nil { invalidatedNodes.append(node) }
        node.invalidationAnimation = .some(animation)
    }
    func noteImplicitAnimation(_ node: _ViewNode) { implicitScopes.append(node) }
    func noteInserted(_ node: _ViewNode) { insertedNodes.append(node) }

    func animationsDidStart() {
        guard displayLink == nil, let host else { return }
        let link = host.makeDisplayLink { [weak self] _ in self?.advanceAnimations() }
        link.add(to: .main, forMode: .default)
        displayLink = link
    }

    /// One animation frame: advances every running animation and redraws what moved.
    ///
    /// A frame animation repaints through the backing views' frame setters (where a view
    /// was and where it is); a property the view draws itself (opacity, offset, scale,
    /// rotation, a transition, a gradient's stops) marks that view. The whole hosting view
    /// was marked every frame before, which painted the whole transcript for each line
    /// that landed animated. `APPKITWIN_FULL_LAYOUT=1` keeps the whole-view mark.
    public func advanceAnimations() {
        let now = CARuntime.now()
        var still = false
        var drawn: [NSView] = []
        func visit(_ n: _ViewNode) {
            if !n.runningAnimations.isEmpty {
                let drawsItself = n.runningAnimations.contains { $0.property != .frame }
                if n.advanceAnimations(now: now) { still = true }
                if drawsItself || _ViewNode._noSkipDebug, let v = n.primitive?.nsView { drawn.append(v) }
            }
            for c in n.children { visit(c) }
            for e in n.exiting { visit(e) }
            for x in n.primitive?.extraNodes ?? [] { visit(x) }
        }
        if let r = rootNode { visit(r) }
        if let r = rootNode, let host { r.syncBackingViews(in: host.hostView, containerFrame: .zero) }
        if _ViewNode._noSkipDebug { host?.setNeedsDisplay(in: nil) }
        for v in drawn { v.needsDisplay = true }
        if NSView._traceInvalidation { NSView._trace("advanceAnimations at \(now): still animating \(still), \(drawn.count) views drawn") }
        if !still {
            displayLink?.invalidate()
            displayLink = nil
        }
    }

    /// True while any node animates (tests).
    public var isAnimating: Bool { displayLink != nil }

    private var dirty = false
    /// Set once a preference primitive attaches; the tree is then walked after layout.
    var usesPreferences = false
    /// Bumped for root-level changes (new content, a new root environment, an explicit
    /// `invalidateAllMeasurements()`); every node then drops its measurement memo. Changes
    /// below the root clear only the changed node's chain of ancestors (`_ViewNode`).
    var measureGeneration = 0

    /// Drops every node's measurements (a change the tree cannot attribute to a node).
    public func invalidateAllMeasurements() {
        measureGeneration &+= 1
        scheduleUpdate()
    }

    /// Nodes whose primitive measures backing-view state that changes without a re-run.
    private var volatileMeasurements: [ObjectIdentifier: _WeakNode] = [:]
    private struct _WeakNode { weak var node: _ViewNode? }

    func noteVolatileMeasurement(_ node: _ViewNode) {
        volatileMeasurements[ObjectIdentifier(node)] = _WeakNode(node: node)
    }

    /// At the start of a pass: such nodes and their ancestors measure again (their unchanged
    /// siblings answer from their memos).
    private func invalidateVolatileMeasurements() {
        guard !volatileMeasurements.isEmpty else { return }
        for (key, entry) in volatileMeasurements {
            guard let n = entry.node, n.isAttached, n.root === self else { volatileMeasurements[key] = nil; continue }
            n.clearMeasurementUpChain()
        }
    }

    func scheduleUpdate() {
        dirty = true
        guard !updateScheduled, let host else { return }
        updateScheduled = true
        host.setNeedsLayout()
        host.rootDidScheduleUpdate()
        // No repaint of the whole host: layout marks what it moved or resized, and each
        // primitive marks its own view when its content changes.
    }

    /// Re-evaluates stale bodies and reconciles the tree.
    public func updateIfNeeded() {
        updateScheduled = false
        dirty = false
        guard let node = rootNode else { return }
        node.update(box: contentChanged ? contentBox : nil, environment: rootEnvironment, force: contentChanged)
        contentChanged = false
    }

    /// Root measurements and layout passes since launch (tests check that an idle tree
    /// performs none).
    nonisolated(unsafe) public static var _sizeThatFitsCount = 0
    nonisolated(unsafe) public static var _layoutPassCount = 0

    public func sizeThatFits(_ proposal: NSHostingSizeProposal) -> NSSize {
        _ViewRoot._sizeThatFitsCount &+= 1
        updateIfNeeded()
        invalidateVolatileMeasurements()
        guard let node = rootNode else { return .zero }
        let s = node.sizeThatFits(ProposedViewSize(width: proposal.width, height: proposal.height))
        if NSView._traceInvalidation { NSView._trace("swiftui root sizeThatFits \(proposal.width.map { "\($0)" } ?? "nil")x\(proposal.height.map { "\($0)" } ?? "nil") -> \(s)") }
        return NSSize(width: s.width.rounded(.up), height: s.height.rounded(.up))
    }

    public func layout(in bounds: NSRect) {
        _ViewRoot._layoutPassCount &+= 1
        updateIfNeeded()
        invalidateVolatileMeasurements()
        guard let node = rootNode, let host else { return }
        node.place(in: bounds)
        deliverPreferences()
        // Bodies may feed state back during a pass (a page setting its navigation title,
        // an onPreferenceChange handler storing a height): settle such updates now rather
        // than a display cycle later.
        var passes = 0
        while dirty && passes < 4 {
            passes += 1
            updateIfNeeded()
            invalidateVolatileMeasurements()
            node.place(in: bounds)
            deliverPreferences()
        }
        if NSView._traceInvalidation { NSView._trace("root layout in \(bounds): \(passes) settle passes, still dirty: \(dirty)") }
        node.syncBackingViews(in: host.hostView, containerFrame: .zero, skipsClean: true)
        // Insertion transitions start once the new nodes have a frame.
        for n in insertedNodes where n.isAttached {
            if let t = n.transition, t.insertion != .identity, let anim = n.effectiveAnimation {
                n.presentation.transition = 0
                n.animate(.transition, from: [0], to: [1], with: anim)
                n.primitive?.didSyncBackingViews(node: n)
                n.applyInheritedTransitionNow()     // a row that is its own element (a bare Text) included
            }
            n.insertedThisPass = false
        }
        insertedNodes = []
        for s in implicitScopes { s.implicitAnimation = nil }
        implicitScopes = []
        for n in invalidatedNodes { n.invalidationAnimation = nil }
        invalidatedNodes = []
        transactionAnimation = nil
        updateScheduled = false
    }

    public func draw(_ dirtyRect: NSRect, in context: NSGraphicsContext) {}
    public func handle(_ event: NSEvent) -> Bool { false }
    public func responder(at point: NSPoint) -> NSResponder? { nil }

    /// The node for a view type, depth first (tests and tooling).
    public func firstNode(where predicate: (_ViewNode) -> Bool) -> _ViewNode? {
        func visit(_ n: _ViewNode) -> _ViewNode? {
            if predicate(n) { return n }
            for c in n.children { if let f = visit(c) { return f } }
            for x in n.primitive?.extraNodes ?? [] { if let f = visit(x) { return f } }
            return nil
        }
        return rootNode.flatMap(visit)
    }
}


// MARK: Presentation

/// The values a node is currently shown with (its model values while nothing animates).
public struct _Presentation {
    public enum Property: Equatable { case frame, opacity, offset, scale, rotation, rotation3D, transition, custom }
    public var frame: CGRect? = nil
    public var opacity: CGFloat = 1
    public var offset = CGSize.zero
    public var scale = CGSize(width: 1, height: 1)
    public var rotation: CGFloat = 0           // radians
    public var rotation3D: CGFloat = 0         // radians, about the `.rotation3DEffect` axis
    public var transition: CGFloat = 1         // 1 = fully present, 0 = removed state
    /// A primitive's own animatable vector (a gradient's end points); nil when at rest.
    public var custom: [CGFloat]? = nil

    mutating func set(_ p: Property, _ v: [CGFloat]) {
        switch p {
        case .frame: if v.count == 4 { frame = CGRect(x: v[0], y: v[1], width: v[2], height: v[3]) }
        case .opacity: opacity = v[0]
        case .offset: if v.count == 2 { offset = CGSize(width: v[0], height: v[1]) }
        case .scale: if v.count == 2 { scale = CGSize(width: v[0], height: v[1]) }
        case .rotation: rotation = v[0]
        case .rotation3D: rotation3D = v[0]
        case .transition: transition = v[0]
        case .custom: custom = v
        }
    }
}

struct _RunningAnimation {
    let property: _Presentation.Property
    let from: [CGFloat]
    let to: [CGFloat]
    let animation: Animation
    let start: CFTimeInterval
}
