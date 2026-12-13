import AppKit

@main
enum GapMemoApp {
    @MainActor
    static func main() {
        let application = NSApplication.shared
        let delegate = AppDelegate()
        application.delegate = delegate
        withExtendedLifetime(delegate) {
            application.run()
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
