// CGGradient for the port's CoreGraphics (Windows and Linux): the colour stops a context
// draws with `drawLinearGradient`. Apple's initializers that take component pointers are
// here; the one taking a `CFArray` of colours is `init?(colorsSpace:colors:locations:)`
// over a Swift array, since the port has no toll-free CFArray.

import Foundation

public struct CGGradientDrawingOptions: OptionSet, Sendable {
    public let rawValue: UInt32
    public init(rawValue: UInt32) { self.rawValue = rawValue }
    public static let drawsBeforeStartLocation = CGGradientDrawingOptions(rawValue: 1 << 0)
    public static let drawsAfterEndLocation = CGGradientDrawingOptions(rawValue: 1 << 1)
}

public final class CGGradient: @unchecked Sendable {
    /// The stops: colour and location in 0...1, in ascending location order.
    public let colors: [CGColor]
    public let locations: [CGFloat]

    /// - SeeAlso: https://developer.apple.com/documentation/coregraphics/cggradient/init(colorspace:colorcomponents:locations:count:)
    /// `colorComponents` holds `count` colours of the space's component count plus alpha
    /// (RGBA for an RGB space, gray and alpha for a monochrome one); `locations` nil spreads
    /// the colours evenly.
    public init?(colorSpace space: CGColorSpace?, colorComponents: UnsafePointer<CGFloat>, locations: UnsafePointer<CGFloat>?, count: Int) {
        guard count > 0 else { return nil }
        let space = space ?? CGColorSpace(name: CGColorSpace.sRGB)!
        let n = space.model == .monochrome ? 2 : (space.model == .cmyk ? 5 : 4)
        var cs: [CGColor] = []
        for i in 0..<count {
            guard let c = CGColor(colorSpace: space, components: colorComponents + i * n) else { return nil }
            cs.append(c)
        }
        let ls = locations.map { p in (0..<count).map { p[$0] } } ?? (0..<count).map { count == 1 ? 0 : CGFloat($0) / CGFloat(count - 1) }
        let order = ls.indices.sorted { ls[$0] < ls[$1] }
        colors = order.map { cs[$0] }
        self.locations = order.map { min(1, max(0, ls[$0])) }
    }

    /// Apple's `init?(colorsSpace:colors:locations:)` takes a `CFArray` of `CGColor`; the
    /// port takes the Swift array.
    public init?(colorsSpace space: CGColorSpace?, colors: [CGColor], locations: [CGFloat]?) {
        guard !colors.isEmpty, locations == nil || locations!.count == colors.count else { return nil }
        let ls = locations ?? (0..<colors.count).map { colors.count == 1 ? 0 : CGFloat($0) / CGFloat(colors.count - 1) }
        let order = ls.indices.sorted { ls[$0] < ls[$1] }
        self.colors = order.map { colors[$0] }
        self.locations = order.map { min(1, max(0, ls[$0])) }
    }

    /// The stops as (r, g, b, a, location) for the backends.
    var _flatStops: [Float] {
        var out: [Float] = []
        out.reserveCapacity(colors.count * 5)
        for (c, l) in zip(colors, locations) {
            let (r, g, b, a) = c.rgba
            out += [Float(r), Float(g), Float(b), Float(a), Float(l)]
        }
        return out
    }
}
