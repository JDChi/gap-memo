import Testing

@Test func previewRespectsHoverAndLeaveDelays() {
    var state = HoverState()
    #expect(state.sample(inTrigger: true, inPanel: false, isHeld: false, now: .zero) == nil)
    #expect(state.sample(inTrigger: true, inPanel: false, isHeld: false, now: .milliseconds(199)) == nil)
    #expect(state.sample(inTrigger: true, inPanel: false, isHeld: false, now: .milliseconds(200)) == .show)
    #expect(state.sample(inTrigger: false, inPanel: false, isHeld: false, now: .milliseconds(250)) == nil)
    #expect(state.sample(inTrigger: false, inPanel: true, isHeld: false, now: .milliseconds(500)) == nil)
    #expect(state.sample(inTrigger: false, inPanel: false, isHeld: false, now: .milliseconds(550)) == nil)
    #expect(state.sample(inTrigger: false, inPanel: false, isHeld: false, now: .milliseconds(849)) == nil)
    #expect(state.sample(inTrigger: false, inPanel: false, isHeld: false, now: .milliseconds(850)) == .hide)
}

@Test func editingHoldsPanelAndDismissRequiresLeavingTrigger() {
    var state = HoverState()
    _ = state.sample(inTrigger: true, inPanel: false, isHeld: false, now: .zero)
    _ = state.sample(inTrigger: true, inPanel: false, isHeld: false, now: .milliseconds(200))
    state.beginEditing()
    #expect(state.sample(inTrigger: false, inPanel: false, isHeld: false, now: .seconds(1)) == nil)
    #expect(state.phase == .editing)
    state.dismiss()
    #expect(state.sample(inTrigger: true, inPanel: false, isHeld: false, now: .seconds(2)) == nil)
    #expect(state.sample(inTrigger: true, inPanel: false, isHeld: false, now: .seconds(3)) == nil)
    _ = state.sample(inTrigger: false, inPanel: false, isHeld: false, now: .seconds(4))
    _ = state.sample(inTrigger: true, inPanel: false, isHeld: false, now: .seconds(5))
    #expect(state.sample(inTrigger: true, inPanel: false, isHeld: false, now: .milliseconds(5200)) == .show)
}

@Test func spaceChangeClearsPendingHoverWhenPointerIsOutsideTrigger() {
    var state = HoverState()
    #expect(state.sample(inTrigger: true, inPanel: false, isHeld: false, now: .zero) == nil)
    state.dismiss(waitForExit: false)
    #expect(state.sample(inTrigger: true, inPanel: false, isHeld: false, now: .milliseconds(300)) == nil)
    #expect(state.sample(inTrigger: true, inPanel: false, isHeld: false, now: .milliseconds(499)) == nil)
    #expect(state.sample(inTrigger: true, inPanel: false, isHeld: false, now: .milliseconds(500)) == .show)
}

@Test(arguments: [false, true])
func spaceChangeFromOpenPanelRearmsAfterPointerLeavesTrigger(editing: Bool) {
    var state = HoverState()
    _ = state.sample(inTrigger: true, inPanel: false, isHeld: false, now: .zero)
    #expect(state.sample(inTrigger: true, inPanel: false, isHeld: false, now: .milliseconds(200)) == .show)
    if editing { state.beginEditing() }

    state.dismiss(waitForExit: true)
    #expect(state.phase == .hidden)
    #expect(state.sample(inTrigger: true, inPanel: false, isHeld: false, now: .milliseconds(500)) == nil)
    #expect(state.sample(inTrigger: true, inPanel: false, isHeld: false, now: .milliseconds(800)) == nil)
    _ = state.sample(inTrigger: false, inPanel: false, isHeld: false, now: .milliseconds(900))
    #expect(state.sample(inTrigger: true, inPanel: false, isHeld: false, now: .seconds(1)) == nil)
    #expect(state.sample(inTrigger: true, inPanel: false, isHeld: false, now: .milliseconds(1200)) == .show)
}
