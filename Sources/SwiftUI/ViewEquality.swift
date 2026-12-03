// Whether a kept child's new view value equals the one it has (ADR-0058 round 8). SwiftUI
// compares a view's stored properties when its parent re-runs and skips the body of a
// view whose inputs did not change; the port re-ran every kept child of a forced parent
// except an equal `Text`. A transcript `List` whose body re-ran for each appended line so
// re-ran every realized row's body, re-made its stack and frames and re-measured them:
// the work of one line grew with the realized rows (two to three hundred at the live
// edge), and on the PC each line cost a late frame of 100-170 ms by 80 lines.

import Foundation

/// Views compared by value through their wrapper when a forced pass reaches them (`.id`
/// rows of a `ForEach`): a primitive whose only job is to carry its content.
protocol _ComparedByValue {}

/// The value `b` a forced pass hands a kept node shows exactly what `a` did, so the node
/// keeps its body, primitive and measurements. Composite views (those with a `body`) and
/// `_ComparedByValue` wrappers are compared member by member: `Equatable` members with
/// `==`, objects by identity, structs, tuples, optionals and arrays recursively. Anything
/// else (a closure, a metatype, a non-`Equatable` enum) and any `DynamicProperty` (its
/// storage box is made afresh with each value) counts as changed, so such views re-run as
/// before. Primitives other than `Text` are not compared: they re-make their primitive.
@MainActor func _sameViewValue(_ a: _AnyViewBox, _ b: _AnyViewBox) -> Bool {
    guard a.viewType == b.viewType, !a.isPrimitive || a.value is _ComparedByValue else { return false }
    return _sameMembers(a.value, b.value, depth: 0)
}

private func _sameMembers(_ a: Any, _ b: Any, depth: Int) -> Bool {
    guard depth < 12, type(of: a) == type(of: b) else { return false }
    if a is DynamicProperty { return false }
    if let e = a as? any Equatable { return e._sameValue(as: b) }
    if type(of: a) is AnyClass { return (a as AnyObject) === (b as AnyObject) }
    let ma = Mirror(reflecting: a), mb = Mirror(reflecting: b)
    switch ma.displayStyle {
    case .struct?, .tuple?, .optional?, .collection?:
        guard ma.children.count == mb.children.count else { return false }
        for (x, y) in zip(ma.children, mb.children) {
            guard x.label == y.label, _sameMembers(x.value, y.value, depth: depth + 1) else { return false }
        }
        return true
    default:
        // Closures, metatypes, enums and dictionaries without `Equatable`: unknown.
        return false
    }
}

private extension Equatable {
    func _sameValue(as other: Any) -> Bool {
        guard let o = other as? Self else { return false }
        return self == o
    }
}
