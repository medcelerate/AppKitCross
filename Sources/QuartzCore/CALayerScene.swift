// A layer tree flattened for a native compositor (DirectComposition on Windows). Not part
// of Apple's API: this is the seam between QuartzCore and the platform. The scene is
// retained-mode: the platform keeps one visual per node id and re-rasterises a node's
// content only when its `version` changes. Everything the software compositor cannot
// express as a visual (masks, shadows, sublayer transforms) is flattened into one node.

import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif

/// A layer delegate that can say its layer has nothing of its own to draw (a view that
/// only holds subviews). Such a layer gets no raster surface in a native host: on Windows
/// every content node owns a DirectComposition surface of its pixel size, and a window
/// full of transparent container views would own a window-sized surface each.
public protocol _CALayerContentHinting: AnyObject {
    @MainActor var _layerDrawsNoContent: Bool { get }
}

/// Drawable content of a scene node. `draw` receives a context whose space is points with
/// a bottom-left origin and `size` extent (the same convention as window drawing); the
/// node's pixels are `size` times the scene scale.
public struct _CALayerSceneContent {
    public let version: Int
    public let draw: @MainActor (CGContext) -> Void
    public init(version: Int, draw: @escaping @MainActor (CGContext) -> Void) {
        self.version = version
        self.draw = draw
    }
}

/// One visual. `transform` maps the node's local space (points, y-down, origin at its
/// top-left) into the parent's local space; the root's parent is the window's content
/// area (points, y-down). Nodes come in pre-order, so a parent precedes its children, and
/// children are already in back-to-front order.
public struct _CALayerSceneNode {
    /// Stable across scenes for the same layer (derived from its identity).
    public var id: Int
    public var parent: Int?
    public var transform: CGAffineTransform
    /// The full local → parent-local matrix when it is not affine (a 3D rotation, a
    /// perspective sublayerTransform). `transform` then holds the affine approximation for
    /// hosts without 3D compositing; a host that has it applies this instead.
    public var transform3D: CATransform3D? = nil
    public var size: CGSize
    public var opacity: Float
    /// Clips content and children to the node's rect, rounded by `cornerRadius` on `maskedCorners`.
    public var clipsToBounds: Bool
    public var cornerRadius: CGFloat
    public var maskedCorners: CACornerMask
    public var content: _CALayerSceneContent?
    /// Content the compositor shows directly instead of a rasterised surface: on Windows an
    /// `IDXGISwapChain1` (a `CAMetalLayer` presenting through DirectComposition). The node's
    /// own `content` is nil then; children still composite above it.
    public var nativeContent: UnsafeMutableRawPointer?
    public var name: String?
}

public struct _CALayerScene {
    public var nodes: [_CALayerSceneNode] = []
    /// Backing scale: content rasterises at `size * scale` pixels.
    public var scale: CGFloat = 1
    public var contentSize: CGSize = .zero
    public init() {}
}

extension _CALayerScene {
    /// Each node's translation in its parent, in pixels at `scale`, with every node whose
    /// placement chain is pure translation moved (by under half a pixel) so that its absolute
    /// position is a whole pixel. A compositor that places a surface at a fractional pixel
    /// offset resamples it bilinearly: a crisp 1.5x symbol in a toolbar item at x + 0.5 px
    /// comes out with every vertical edge spread over two pixels. Nodes under a scale,
    /// rotation, flip or 3D transform keep their exact translation (`nil` where the node is
    /// not snapped); the result is indexed like `nodes`.
    public func _pixelSnappedTranslations(scale: CGFloat) -> [CGPoint?] {
        var exact = [CGPoint?](repeating: nil, count: nodes.count)
        var rounded = [CGPoint?](repeating: nil, count: nodes.count)
        var result = [CGPoint?](repeating: nil, count: nodes.count)
        for (i, node) in nodes.enumerated() {
            let t = node.transform
            guard node.transform3D == nil, t.a == 1, t.b == 0, t.c == 0, t.d == 1 else { continue }
            let parentExact: CGPoint, parentRounded: CGPoint
            if let p = node.parent {
                // `parent` is an index into `nodes` (a parent precedes its children).
                guard p < i, let e = exact[p], let r = rounded[p] else { continue }
                parentExact = e; parentRounded = r
            } else {
                parentExact = .zero; parentRounded = .zero
            }
            let e = CGPoint(x: parentExact.x + t.tx * scale, y: parentExact.y + t.ty * scale)
            let r = CGPoint(x: e.x.rounded(), y: e.y.rounded())
            exact[i] = e; rounded[i] = r
            result[i] = CGPoint(x: r.x - parentRounded.x, y: r.y - parentRounded.y)
        }
        return result
    }
}

extension CALayer {
    /// Returns the sublayers plus any layers a host attaches below this one outside the
    /// layer tree (AppKit views that host a foreign layer). Installed by the host.
    @MainActor public static var _sceneExtraChildren: ((CALayer) -> [CALayer])?

    /// Flattens this tree into a scene. `parentFlipped`/`parentBounds` describe the space the
    /// root is positioned in (for a window: unflipped, the content rect at origin zero).
    /// `frame` is a counter that makes animating rasters re-draw every commit.
    @MainActor
    public func _buildScene(parentFlipped: Bool, parentBounds: CGRect, scale: CGFloat, frame: Int) -> _CALayerScene {
        var scene = _CALayerScene()
        scene.scale = scale
        scene.contentSize = parentBounds.size
        _appendNodes(to: &scene, parent: nil, parentFlipped: parentFlipped, parentBounds: parentBounds, time: CARuntime.now(), frame: frame,
                     parentClip: CGRect(origin: .zero, size: parentBounds.size))
        return scene
    }

    /// The part of a content layer to rasterise when an ancestor's clip shows far less of it
    /// than its bounds (a list's document view, tens of thousands of points tall): the clip
    /// rect grown by half its size each way, kept from one commit to the next while it
    /// still covers the clip, so a scroll of a few rows redraws nothing and a large one
    /// redraws once. Nil means the whole layer is rasterised as usual; an empty rect means
    /// nothing of it shows (then no surface at all). All rects are local y-down.
    @MainActor
    func _partialRasterRect(localBounds: CGRect, clip: CGRect?, flipped: Bool) -> CGRect? {
        guard let clip, !localBounds.isEmpty else { _partialRaster = nil; return nil }
        let visible = clip.intersection(localBounds)
        let slack = CGRect(x: clip.minX - clip.width / 2, y: clip.minY - clip.height / 2, width: clip.width * 2, height: clip.height * 2)
        if slack.contains(localBounds) { _partialRaster = nil; return nil }          // small enough: whole
        if visible.isNull || visible.isEmpty {
            // Entirely beyond the slack: no raster. Within it (a row just outside the band)
            // keep whatever is rastered, or the whole layer when it is small.
            if slack.intersects(localBounds) { return _partialRaster?.rect ?? (localBounds.width * localBounds.height <= 4 * slack.width * slack.height ? nil : .zero) }
            _partialRaster = nil
            return .zero
        }
        if let kept = _partialRaster, kept.rect.contains(visible), kept.rect.intersection(localBounds) == kept.rect { return kept.rect }
        var r = slack.intersection(localBounds).integral
        // Whole points keep the surface on the pixel grid at integral scales.
        r = CGRect(x: r.minX.rounded(.down), y: r.minY.rounded(.down), width: r.width.rounded(.up), height: r.height.rounded(.up)).intersection(localBounds)
        _partialRaster = (r, (_partialRaster?.serial ?? 0) &+ 1)
        return r
    }

    /// A node id per layer instance and part. Not the layer's address: a native compositor
    /// caches rasters by node id and version, and a layer allocated where a freed one lived
    /// (table rows remade by a reload) would inherit that layer's cached surface.
    private static func _nodeID(_ layer: CALayer, part: Int) -> Int {
        layer._sceneSerial &* 4 &+ part
    }

    /// True when the layer's own rasterised content is animating (so it must redraw each frame).
    private var _rasterAnimates: Bool {
        func animates(_ a: CAAnimation) -> Bool {
            if let g = a as? CAAnimationGroup { return (g.animations ?? []).contains(where: animates) }
            guard let kp = (a as? CAPropertyAnimation)?.keyPath else { return true }
            // "transform.scale", "position.x": the property is the first path component.
            let property = kp.split(separator: ".", maxSplits: 1).first.map(String.init) ?? kp
            return !CALayer.compositingOnlyKeys.contains(property)
        }
        return animations.contains { animates($0.animation) }
    }

    private var _subtreeAnimates: Bool {
        if !animations.isEmpty { return true }
        if let m = _mask, m._subtreeAnimates { return true }
        return _sublayers.contains { $0._subtreeAnimates }
    }

    /// Whether this layer must be rendered through the software compositor as one surface.
    private var _needsFlattening: Bool {
        if _mask != nil { return true }
        if _shadowOpacity > 0 && _shadowColor != nil { return true }
        return false
    }

    /// The local (points, y-down, origin top-left) → parent-local transform of a presentation,
    /// including the parent's sublayerTransform (applied about the parent's anchor point, as
    /// the software compositor does). Affine inputs give an affine result exactly.
    /// With `affineOnly`, the 3D factors contribute their affine parts, as the software
    /// compositor draws them: the approximation a 2D-only host shows.
    static func _nodeTransform(_ p: CALayer, parentFlipped: Bool, parentBounds: CGRect,
                               parentSublayerTransform: CATransform3D, parentAnchor: CGPoint, affineOnly: Bool = false) -> CATransform3D {
        func m3(_ m: CGAffineTransform) -> CATransform3D { CATransform3DMakeAffineTransform(m) }
        let m = _planeTransform(p, parentFlipped: parentFlipped, parentSublayerTransform: parentSublayerTransform,
                                parentBounds: parentBounds, parentAnchor: parentAnchor, affineOnly: affineOnly)
        // Local y-down → oriented bounds space of `p`.
        let toSelf: CGAffineTransform = p._isGeometryFlipped
            ? CGAffineTransform(translationX: p._bounds.minX, y: p._bounds.minY)
            : CGAffineTransform(scaleX: 1, y: -1).concatenating(CGAffineTransform(translationX: p._bounds.minX, y: p._bounds.maxY))
        // Parent's oriented bounds space → parent local y-down.
        let fromParent: CGAffineTransform = parentFlipped
            ? CGAffineTransform(translationX: -parentBounds.minX, y: -parentBounds.minY)
            : CGAffineTransform(scaleX: 1, y: -1).concatenating(CGAffineTransform(translationX: -parentBounds.minX, y: parentBounds.maxY))
        return m3(toSelf).concatenating(m).concatenating(m3(fromParent))
    }

    /// The oriented bounds space of a presentation `p` → the parent's oriented bounds
    /// space, as the software compositor places the layer: the geometry flip, the anchor,
    /// `transform`, `position`, then the parent's `sublayerTransform` about the parent's
    /// anchor. Its z = 0 plane map (`_CAHomography`) is what hit-testing inverts and what
    /// the software compositor draws through when it is not affine.
    static func _planeTransform(_ p: CALayer, parentFlipped: Bool, parentSublayerTransform: CATransform3D,
                                parentBounds: CGRect, parentAnchor: CGPoint, affineOnly: Bool = false) -> CATransform3D {
        func m3(_ m: CGAffineTransform) -> CATransform3D { CATransform3DMakeAffineTransform(m) }
        func factor(_ t: CATransform3D) -> CATransform3D { affineOnly ? m3(t.affineTransform) : t }
        let ax = p._bounds.minX + p._anchorPoint.x * p._bounds.width
        let ay = p._bounds.minY + p._anchorPoint.y * p._bounds.height
        var m = CATransform3DIdentity
        if p._isGeometryFlipped != parentFlipped {
            m = m3(CGAffineTransform(scaleX: 1, y: -1).concatenating(CGAffineTransform(translationX: 0, y: p._bounds.minY + p._bounds.maxY)))
        }
        m = m.concatenating(m3(CGAffineTransform(translationX: -ax, y: -ay)))
            .concatenating(factor(p._transform))
            .concatenating(m3(CGAffineTransform(translationX: p._position.x, y: p._position.y)))
        if !parentSublayerTransform.isIdentity {
            let px = parentBounds.minX + parentAnchor.x * parentBounds.width
            let py = parentBounds.minY + parentAnchor.y * parentBounds.height
            m = m.concatenating(m3(CGAffineTransform(translationX: -px, y: -py)))
                .concatenating(factor(parentSublayerTransform))
                .concatenating(m3(CGAffineTransform(translationX: px, y: py)))
        }
        return m
    }

    /// Sets `ctx` (points, bottom-left origin, `rect.size` extent) up as this layer's
    /// oriented bounds space, with `rect` (that space) filling the context.
    private func _enterBoundsSpace(_ ctx: CGContext, p: CALayer, rect: CGRect? = nil) {
        let r = rect ?? p._bounds
        if p._isGeometryFlipped {
            ctx.translateBy(x: 0, y: r.height)
            ctx.scaleBy(x: 1, y: -1)
        }
        ctx.translateBy(x: -r.minX, y: -r.minY)
    }

    @MainActor
    private func _appendNodes(to scene: inout _CALayerScene, parent: Int?, parentFlipped: Bool, parentBounds: CGRect, time: CFTimeInterval, frame: Int,
                              parentSublayerTransform: CATransform3D = CATransform3DIdentity, parentAnchor: CGPoint = .zero, parentClip: CGRect? = nil) {
        hasPresentation = true
        let p = animations.isEmpty ? self : _presentation(at: time)
        guard !p._isHidden, p._opacity > 0 else { return }
        if !p._isDoubleSided {
            // A single-sided layer showing its back is not drawn, nor are its sublayers.
            let plane = _CAHomography(CALayer._planeTransform(p, parentFlipped: parentFlipped, parentSublayerTransform: parentSublayerTransform,
                                                              parentBounds: parentBounds, parentAnchor: parentAnchor))
            if !plane.showsFront(of: p._bounds) { return }
        }
        if _needsLayout { _needsLayout = false; layoutSublayers() }
        let full = CALayer._nodeTransform(p, parentFlipped: parentFlipped, parentBounds: parentBounds,
                                          parentSublayerTransform: parentSublayerTransform, parentAnchor: parentAnchor)
        let transform = full.isAffine ? full.affineTransform
            : CALayer._nodeTransform(p, parentFlipped: parentFlipped, parentBounds: parentBounds,
                                     parentSublayerTransform: parentSublayerTransform, parentAnchor: parentAnchor, affineOnly: true).affineTransform
        let index = scene.nodes.count
        var node = _CALayerSceneNode(id: CALayer._nodeID(self, part: 0), parent: parent, transform: transform, size: p._bounds.size,
                                     opacity: p._opacity, clipsToBounds: p._masksToBounds, cornerRadius: p._cornerRadius,
                                     maskedCorners: p.maskedCorners, content: nil, name: name)
        if !full.isAffine { node.transform3D = full }

        if _needsFlattening {
            // One surface for the whole subtree, drawn by the software compositor. It covers
            // everything the raster reaches (sublayers outside the bounds, the shadow), so
            // the node is placed at that rect's corner rather than the bounds'.
            let extent = _flattenedExtent(presentation: p)
            let b = p._bounds
            let offset = CGPoint(x: extent.minX - b.minX, y: p._isGeometryFlipped ? extent.minY - b.minY : b.maxY - extent.maxY)
            node.transform = CGAffineTransform(translationX: offset.x, y: offset.y).concatenating(transform)
            if !full.isAffine { node.transform3D = CATransform3DMakeAffineTransform(CGAffineTransform(translationX: offset.x, y: offset.y)).concatenating(full) }
            node.size = extent.size
            let version = _subtreeAnimates ? frame : _treeVersion
            node.content = _CALayerSceneContent(version: version) { [self] ctx in
                _enterBoundsSpace(ctx, p: p, rect: extent)
                render(in: ctx)
            }
            node.clipsToBounds = false       // the compositor already applied masksToBounds
            node.opacity = 1                 // and the opacity
            scene.nodes.append(node)
            return
        }

        // A delegate that only holds sublayers (a container view) draws nothing: no surface.
        let delegateDraws = delegate != nil && (delegate as? _CALayerContentHinting)?._layerDrawsNoContent != true
        let hasOwnContent = p._backgroundColor != nil || _contents != nil || delegateDraws || !(type(of: self) == CALayer.self || self is CATransformLayer)
        // What of this node an ancestor's clip lets through, in local y-down space: nil when
        // unbounded or not axis-aligned (a rotation, a 3D placement).
        let localBounds = CGRect(origin: .zero, size: p._bounds.size)
        var clipLocal: CGRect? = nil
        if let pc = parentClip, node.transform3D == nil, transform.b == 0, transform.c == 0, transform.a != 0, transform.d != 0 {
            clipLocal = pc.applying(transform.inverted())
        }
        var partialContent: _CALayerSceneNode? = nil
        if let native = _nativeContent {
            node.nativeContent = native
        } else if hasOwnContent {
            let version = _rasterAnimates ? frame : _rasterVersion
            if let raster = _partialRasterRect(localBounds: localBounds, clip: clipLocal, flipped: p._isGeometryFlipped) {
                // Far larger than what shows of it (a scroll view's document): only the part
                // around the visible rect is rasterised, as a child placed at that offset.
                if !raster.isEmpty {
                    let b = p._bounds
                    let r = raster
                    let boundsRect = p._isGeometryFlipped
                        ? CGRect(x: b.minX + r.minX, y: b.minY + r.minY, width: r.width, height: r.height)
                        : CGRect(x: b.minX + r.minX, y: b.maxY - r.maxY, width: r.width, height: r.height)
                    partialContent = _CALayerSceneNode(id: CALayer._nodeID(self, part: 2), parent: index, transform: CGAffineTransform(translationX: r.minX, y: r.minY),
                                                       size: r.size, opacity: 1, clipsToBounds: false, cornerRadius: 0, maskedCorners: [],
                                                       content: _CALayerSceneContent(version: version &* 1_000_003 &+ _partialRasterSerial) { [self] ctx in
                                                           _enterBoundsSpace(ctx, p: p, rect: boundsRect)
                                                           ctx.clip(to: boundsRect)
                                                           _drawOwnContent(into: ctx, presentation: p)
                                                       }, name: name.map { "\($0).visible" })
                }
            } else {
                node.content = _CALayerSceneContent(version: version) { [self] ctx in
                    _enterBoundsSpace(ctx, p: p)
                    _drawOwnContent(into: ctx, presentation: p)
                }
            }
        }
        scene.nodes.append(node)
        if let partialContent { scene.nodes.append(partialContent) }

        // What the children see of the ancestors' clips, in this node's local space.
        var childClip = clipLocal
        if p._masksToBounds { childClip = childClip.map { $0.intersection(localBounds) } ?? localBounds }
        let subs = p._sublayers.isEmpty ? _sublayers : p._sublayers
        for s in _orderedSublayers(subs, of: p) {
            s._appendNodes(to: &scene, parent: index, parentFlipped: p._isGeometryFlipped, parentBounds: p._bounds, time: time, frame: frame,
                           parentSublayerTransform: p._sublayerTransform, parentAnchor: p._anchorPoint, parentClip: childClip)
        }
        for extra in CALayer._sceneExtraChildren?(self) ?? [] {
            extra._appendNodes(to: &scene, parent: index, parentFlipped: p._isGeometryFlipped, parentBounds: p._bounds, time: time, frame: frame,
                               parentSublayerTransform: p._sublayerTransform, parentAnchor: p._anchorPoint, parentClip: childClip)
        }

        if p._borderWidth > 0, p._borderColor != nil {
            // The border sits above the sublayers: its own node, last among the children.
            let border = _CALayerSceneNode(id: CALayer._nodeID(self, part: 1), parent: index, transform: .identity, size: p._bounds.size,
                                           opacity: 1, clipsToBounds: false, cornerRadius: 0, maskedCorners: [],
                                           content: _CALayerSceneContent(version: _rasterAnimates ? frame : _borderVersion) { ctx in
                                               p._enterBoundsSpace(ctx, p: p)
                                               p._drawBorder(into: ctx)
                                           }, name: name.map { "\($0).border" })
            scene.nodes.append(border)
        }
    }
}
