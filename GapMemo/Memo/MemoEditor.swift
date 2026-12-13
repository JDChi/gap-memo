import AppKit
import SwiftUI

final class MemoTextView: NSTextView {
    var onBeginEditing: (() -> Void)?
    private var requestedFocus: UUID?
    private var appliedFocus: UUID?

    func requestFocus(_ request: UUID?) {
        requestedFocus = request
        scheduleFocus()
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        scheduleFocus()
    }

    private func scheduleFocus() {
        guard let requestedFocus, requestedFocus != appliedFocus, window != nil else { return }
        Task { @MainActor [weak self] in
            guard let self, self.requestedFocus == requestedFocus, self.appliedFocus != requestedFocus,
                  let window = self.window, window.isVisible, window.isKeyWindow else { return }
            if window.makeFirstResponder(self) { self.appliedFocus = requestedFocus }
        }
    }

    override var needsPanelToBecomeKey: Bool { true }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func mouseDown(with event: NSEvent) {
        onBeginEditing?()
        super.mouseDown(with: event)
    }

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        let modifiers = event.modifierFlags.intersection([.command, .shift, .control, .option])
        guard window?.firstResponder === self, modifiers.contains(.command) else {
            return super.performKeyEquivalent(with: event)
        }
        switch (event.charactersIgnoringModifiers?.lowercased(), modifiers) {
        case ("a", .command): selectAll(nil)
        case ("c", .command): copy(nil)
        case ("x", .command): cut(nil)
        case ("v", .command): pasteAsPlainText(nil)
        case ("z", .command): undoManager?.undo()
        case ("z", [.command, .shift]): undoManager?.redo()
        default: return super.performKeyEquivalent(with: event)
        }
        return true
    }
}

final class MemoScrollView: NSScrollView {
    override func tile() {
        super.tile()
        guard let editor = documentView as? NSTextView else { return }
        let height = contentView.bounds.height
        editor.minSize = NSSize(width: 0, height: height)
        if editor.frame.height < height {
            editor.setFrameSize(NSSize(width: editor.frame.width, height: height))
        }
    }
}

struct MemoEditor: NSViewRepresentable {
    let memo: Memo
    let focusRequest: UUID?
    let onAttach: (MemoTextView, UUID) -> Void
    let onBeginEditing: () -> Void
    let onEdit: (String, UUID) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(id: memo.id, onEdit: onEdit)
    }

    func makeNSView(context: Context) -> NSScrollView {
        let scroll = MemoScrollView()
        scroll.drawsBackground = false
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        scroll.scrollerStyle = .overlay
        scroll.scrollerKnobStyle = .light

        let editor = MemoTextView(frame: scroll.contentView.bounds)
        editor.isRichText = false
        editor.allowsUndo = true
        editor.isAutomaticQuoteSubstitutionEnabled = false
        editor.isAutomaticDashSubstitutionEnabled = false
        editor.drawsBackground = false
        editor.font = .systemFont(ofSize: 14)
        editor.textColor = .white
        editor.insertionPointColor = .white
        editor.textContainerInset = NSSize(width: 3, height: 4)
        editor.isVerticallyResizable = true
        editor.isHorizontallyResizable = false
        editor.autoresizingMask = [.width]
        editor.textContainer?.widthTracksTextView = true
        editor.textContainer?.containerSize = NSSize(width: 0, height: CGFloat.greatestFiniteMagnitude)
        editor.string = memo.content
        editor.delegate = context.coordinator
        editor.onBeginEditing = onBeginEditing
        editor.setAccessibilityLabel("便签正文")
        scroll.documentView = editor
        onAttach(editor, memo.id)
        editor.requestFocus(focusRequest)
        return scroll
    }

    func updateNSView(_ scroll: NSScrollView, context: Context) {
        (scroll.documentView as? MemoTextView)?.requestFocus(focusRequest)
    }

    final class Coordinator: NSObject, NSTextViewDelegate {
        let id: UUID
        let onEdit: (String, UUID) -> Void

        init(id: UUID, onEdit: @escaping (String, UUID) -> Void) {
            self.id = id
            self.onEdit = onEdit
        }

        func textDidChange(_ notification: Notification) {
            guard let editor = notification.object as? NSTextView, !editor.hasMarkedText() else { return }
            onEdit(editor.string, id)
        }
    }
}
