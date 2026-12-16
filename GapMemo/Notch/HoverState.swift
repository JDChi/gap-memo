import Foundation

nonisolated struct HoverState {
    enum Phase: Equatable {
        case hidden, preview, editing
    }

    enum Change: Equatable {
        case show, hide
    }

    private(set) var phase: Phase = .hidden
    private var deadline: Duration?
    private var waitForExit = false

    mutating func sample(
        inTrigger: Bool, inPanel: Bool, isHeld: Bool, now: Duration
    ) -> Change? {
        switch phase {
        case .hidden:
            if !inTrigger {
                waitForExit = false
                deadline = nil
            } else if !waitForExit, elapsed(.milliseconds(200), now: now) {
                phase = .preview
                return .show
            }
        case .preview:
            if inTrigger || inPanel || isHeld {
                deadline = nil
            } else if elapsed(.milliseconds(300), now: now) {
                phase = .hidden
                return .hide
            }
        case .editing:
            break
        }
        return nil
    }

    mutating func beginEditing() {
        guard phase != .hidden else { return }
        phase = .editing
        deadline = nil
    }

    mutating func dismiss(waitForExit: Bool = true) {
        phase = .hidden
        self.waitForExit = waitForExit
        deadline = nil
    }

    private mutating func elapsed(_ delay: Duration, now: Duration) -> Bool {
        let target = deadline ?? now + delay
        if now >= target {
            deadline = nil
            return true
        }
        deadline = target
        return false
    }
}
