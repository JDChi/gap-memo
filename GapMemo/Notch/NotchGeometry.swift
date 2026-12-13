import AppKit

struct NotchGeometry: Equatable {
    let trigger: CGRect
    let panel: CGRect
    let depth: CGFloat

    init?(screen: NSScreen) {
        let left = screen.auxiliaryTopLeftArea
        let right = screen.auxiliaryTopRightArea
        let top = screen.frame.maxY
        depth = screen.safeAreaInsets.top
        guard depth > 0, let left, let right,
              !left.isEmpty, !right.isEmpty, right.minX > left.maxX else { return nil }
        trigger = CGRect(
            x: left.maxX, y: top - depth - 4,
            width: right.minX - left.maxX, height: depth + 5
        )
        panel = CGRect(x: trigger.midX - 200, y: top - 260, width: 400, height: 260)
    }
}
