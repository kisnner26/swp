import Foundation

/// 0 open, 1 folded, 2 inside the closed case. Reversing time undocks the glasses.
struct DevicePose {
    let left: CGFloat
    let right: CGFloat
    let tray: CGFloat
    let layFlat: CGFloat
    let insert: CGFloat
    let lid: CGFloat

    init(_ time: CGFloat) {
        func smooth(_ start: CGFloat, _ finish: CGFloat) -> CGFloat {
            let t = min(1, max(0, (time - start) / (finish - start)))
            return t * t * (3 - 2 * t)
        }
        left = smooth(0, 0.49)
        right = smooth(0.51, 1)
        tray = smooth(1, 1.32)
        layFlat = smooth(1.1, 1.48)
        insert = smooth(1.49, 1.76)
        lid = smooth(1.77, 2)
    }
}
