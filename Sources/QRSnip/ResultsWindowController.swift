import AppKit
import SwiftUI

final class ResultsWindowController: NSWindowController, NSWindowDelegate {
    var onClose: (() -> Void)?

    init(result: ScanResult) {
        let contentView = ResultsView(result: result)
        let hostingController = NSHostingController(rootView: contentView)

        let window = ResultsWindow(contentViewController: hostingController)
        window.title = "QRSnip Results"
        window.styleMask = [.titled, .closable, .miniaturizable, .resizable]
        window.setContentSize(NSSize(width: 760, height: 520))
        window.minSize = NSSize(width: 680, height: 420)
        window.center()
        window.isReleasedWhenClosed = false

        super.init(window: window)

        self.window?.delegate = self
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func windowWillClose(_ notification: Notification) {
        onClose?()
    }
}

private final class ResultsWindow: NSWindow {
    override func cancelOperation(_ sender: Any?) {
        close()
    }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == 53 {
            close()
            return
        }

        super.keyDown(with: event)
    }
}
