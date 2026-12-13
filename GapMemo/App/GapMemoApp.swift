import AppKit

@main
enum GapMemoApp {
    @MainActor
    static func main() {
        let application = NSApplication.shared
        // Copies launched from different folders share the same notes and hover region.
        guard !hasEarlierInstance() else { return }
        let delegate = AppDelegate()
        application.delegate = delegate
        withExtendedLifetime(delegate) {
            application.run()
        }
    }

    @MainActor
    private static func hasEarlierInstance() -> Bool {
        let current = NSRunningApplication.current
        guard let id = Bundle.main.bundleIdentifier else { return false }
        return NSRunningApplication.runningApplications(withBundleIdentifier: id).contains { app in
            guard !app.isTerminated, app.processIdentifier != current.processIdentifier else { return false }
            if let start = current.launchDate, let otherStart = app.launchDate, start != otherStart {
                return otherStart < start
            }
            return app.processIdentifier < current.processIdentifier
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var controller: NotchController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let fileURL = URL.applicationSupportDirectory
            .appending(path: "GapMemo", directoryHint: .isDirectory)
            .appending(path: "memos.json")
        let store = MemoStore(file: MemoFile(url: fileURL))
        let controller = NotchController(store: store)
        self.controller = controller
        controller.start()
    }

    func applicationDidChangeScreenParameters(_ notification: Notification) {
        controller?.refreshGeometry()
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        controller?.prepareToQuit() == false ? .terminateCancel : .terminateNow
    }
}
