import AppKit
import Observation
import SwiftUI

@MainActor
@Observable
final class NotchController: NSObject, NSWindowDelegate {
    private(set) var expanded = false
    private(set) var notchDepth: CGFloat = 0
    private(set) var focusRequest: UUID?
    private(set) var confirmingDelete = false

    private let store: MemoStore
    @ObservationIgnored private var hostedPanel: MemoPanel?
    @ObservationIgnored private let clock = ContinuousClock()
    @ObservationIgnored private let startedAt = ContinuousClock.now
    @ObservationIgnored private var hover = HoverState()
    @ObservationIgnored private var geometry: NotchGeometry?
    @ObservationIgnored private weak var editor: MemoTextView?
    @ObservationIgnored private var editorMemoID: UUID?
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var globalMouseMonitor: Any?
    @ObservationIgnored private var localMouseMonitor: Any?
    @ObservationIgnored private var closeTask: Task<Void, Never>?
    @ObservationIgnored private var trackingMenu = false

    init(store: MemoStore) {
        self.store = store
        super.init()
        refreshGeometry()
    }

    private var panel: MemoPanel {
        if let hostedPanel { return hostedPanel }
        let panel = MemoPanel(
            contentRect: NSRect(x: 0, y: 0, width: 400, height: 260),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: true
        )
        panel.level = .statusBar
        // Keep the panel anchored to the notch during the system’s Show Desktop animation.
        panel.collectionBehavior = [.fullScreenAuxiliary, .ignoresCycle, .stationary]
        // SwiftUI animates the panel content when AppKit orders the window in or out.
        panel.animationBehavior = .none
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        panel.becomesKeyOnlyIfNeeded = true
        panel.delegate = self
        panel.onEscape = { [weak self] in self?.dismiss() }
        panel.appearance = NSAppearance(named: .darkAqua)
        hostedPanel = panel
        panel.contentView = NSHostingView(rootView: MemoPanelView(controller: self, store: store))
        return panel
    }

    func start() {
        guard timer == nil else { return }
        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(activeSpaceDidChange),
            name: NSWorkspace.activeSpaceDidChangeNotification, object: NSWorkspace.shared
        )
        timer = Timer.scheduledTimer(withTimeInterval: 1.0 / 30, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.updatePointer(NSEvent.mouseLocation)
            }
        }
        timer?.tolerance = 0.005
    }

    func refreshGeometry() {
        geometry = NSScreen.screens.lazy.compactMap(NotchGeometry.init(screen:)).first
        guard let geometry else {
            if hover.phase != .hidden { dismiss() }
            notchDepth = 0
            return
        }
        notchDepth = geometry.depth
        if expanded, panel.frame != geometry.panel {
            panel.setFrame(geometry.panel, display: true)
        }
    }

    func updatePointer(_ point: NSPoint) {
        guard let geometry else { return }
        let change = hover.sample(
            inTrigger: geometry.trigger.contains(point),
            inPanel: geometry.panel.contains(point),
            isHeld: confirmingDelete || trackingMenu,
            now: startedAt.duration(to: clock.now)
        )
        switch change {
        case .show: show(at: geometry.panel)
        case .hide: dismiss(blockHover: false)
        case nil: break
        }
    }

    func attachEditor(_ editor: MemoTextView, id: UUID) {
        self.editor = editor
        editorMemoID = id
    }

    func editByClick() {
        hover.beginEditing()
        if !panel.isKeyWindow { panel.makeKey() }
        if let editor { panel.makeFirstResponder(editor) }
    }

    func selectMemo(_ id: UUID) {
        guard id != store.document.selectedMemoID else { return }
        finishComposition()
        store.select(id)
        if hover.phase == .editing { focusRequest = UUID() }
    }

    func addMemo() {
        finishComposition()
        guard store.add() else { return }
        hover.beginEditing()
        panel.makeKey()
        focusRequest = UUID()
    }

    func openMenu() {
        trackingMenu = true
        defer { trackingMenu = false }
        let menu = NSMenu()
        if store.loadError == nil {
            let item = NSMenuItem(
                title: "删除当前便签", action: #selector(askToDelete), keyEquivalent: ""
            )
            item.target = self
            menu.addItem(item)
            menu.addItem(.separator())
        }
        let quitItem = NSMenuItem(title: "退出 Gap Memo", action: #selector(quit), keyEquivalent: "")
        quitItem.target = self
        menu.addItem(quitItem)
        menu.popUp(positioning: nil, at: NSEvent.mouseLocation, in: nil)
    }

    @objc func askToDelete() {
        finishComposition()
        panel.makeFirstResponder(nil)
        confirmingDelete = true
    }

    func cancelDelete() {
        confirmingDelete = false
        if hover.phase == .editing { focusRequest = UUID() }
    }

    func deleteMemo() {
        finishComposition()
        store.deleteSelected()
        confirmingDelete = false
        if hover.phase == .editing { focusRequest = UUID() }
    }

    @objc func quit() {
        NSApp.terminate(nil)
    }

    func prepareToQuit() -> Bool {
        finishComposition()
        return store.saveNow()
    }

    func windowDidResignKey(_ notification: Notification) {
        if hover.phase == .editing, !trackingMenu { dismiss() }
    }

    @objc private func activeSpaceDidChange(_ notification: Notification) {
        let pointerInTrigger = geometry?.trigger.contains(NSEvent.mouseLocation) == true
        hover.dismiss(waitForExit: pointerInTrigger)
        dismiss(blockHover: false, immediately: true)
        // The next hover orders a fresh window on the current Space.
        hostedPanel?.delegate = nil
        hostedPanel?.contentView = nil
        hostedPanel = nil
        editor = nil
        editorMemoID = nil
    }

    private func show(at frame: CGRect) {
        closeTask?.cancel()
        closeTask = nil
        panel.setFrame(frame, display: true)
        panel.ignoresMouseEvents = false
        panel.orderFront(nil)
        expanded = true
        let mask: NSEvent.EventTypeMask = [.leftMouseDown, .rightMouseDown, .otherMouseDown]
        globalMouseMonitor = NSEvent.addGlobalMonitorForEvents(matching: mask) { [weak self] _ in
            MainActor.assumeIsolated { self?.outsideClick() }
        }
        localMouseMonitor = NSEvent.addLocalMonitorForEvents(matching: mask) { [weak self] event in
            if let self, event.window !== self.panel { self.outsideClick() }
            return event
        }
    }

    private func outsideClick() {
        guard !trackingMenu else { return }
        dismiss()
    }

    private func dismiss(blockHover: Bool = true, immediately: Bool = false) {
        if immediately {
            closeTask?.cancel()
            closeTask = nil
        }
        guard expanded else {
            if immediately { hostedPanel?.orderOut(nil) }
            return
        }
        if blockHover { hover.dismiss() }
        finishComposition()
        store.saveNow()
        confirmingDelete = false
        focusRequest = nil
        expanded = false
        panel.ignoresMouseEvents = true
        let wasKey = panel.isKeyWindow
        if wasKey { panel.makeFirstResponder(nil) }
        if wasKey || immediately { panel.orderOut(nil) }
        if let globalMouseMonitor { NSEvent.removeMonitor(globalMouseMonitor) }
        if let localMouseMonitor { NSEvent.removeMonitor(localMouseMonitor) }
        globalMouseMonitor = nil
        localMouseMonitor = nil
        guard !immediately else { return }
        closeTask = Task { [weak self] in
            do {
                try await Task.sleep(for: .milliseconds(170))
            } catch {
                return
            }
            guard !Task.isCancelled else { return }
            guard let self else { return }
            hostedPanel?.orderOut(nil)
            closeTask = nil
        }
    }

    private func finishComposition() {
        guard let editor, let editorMemoID else { return }
        if editor.hasMarkedText() { editor.unmarkText() }
        store.edit(editor.string, id: editorMemoID)
    }
}
