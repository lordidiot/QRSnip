import AppKit
import Foundation

final class AppCoordinator: NSObject, NSApplicationDelegate {
    private let screenCaptureService = ScreenCaptureService()
    private let qrScanner = QRCodeScanner()

    private var selectionController: SelectionOverlayController?
    private var resultWindowController: ResultsWindowController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        beginFlow()
    }

    func applicationDidResignActive(_ notification: Notification) {
        let hasVisibleResult = resultWindowController?.window?.isVisible == true
        let hasActiveOverlay = selectionController != nil

        guard hasVisibleResult || hasActiveOverlay else { return }

        DispatchQueue.main.async {
            if !NSApp.isActive {
                NSApp.terminate(nil)
            }
        }
    }

    @MainActor
    private func beginFlow() {
        NSApp.activate(ignoringOtherApps: true)

        if CGPreflightScreenCaptureAccess() {
            presentSelectionOverlay()
            return
        }

        let granted = CGRequestScreenCaptureAccess()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { [weak self] in
            guard let self else { return }
            if granted || CGPreflightScreenCaptureAccess() {
                self.presentSelectionOverlay()
            } else {
                self.presentResult(
                    .failure(
                        title: "Screen Recording Permission Required",
                        message: "This utility needs macOS Screen Recording permission so it can capture the selected screen region. Grant permission in System Settings > Privacy & Security > Screen Recording, then relaunch the app.",
                        showOpenSettings: true,
                        preview: nil
                    )
                )
            }
        }
    }

    @MainActor
    private func presentSelectionOverlay() {
        resultWindowController?.close()
        resultWindowController = nil

        let controller = SelectionOverlayController()
        controller.onSelection = { [weak self] region in
            self?.selectionController = nil
            self?.scan(region: region)
        }
        controller.onCancel = { [weak self] in
            self?.selectionController = nil
            NSApp.terminate(nil)
        }

        selectionController = controller
        controller.present()
    }

    private func scan(region: SelectedRegion) {
        Task { [weak self] in
            guard let self else { return }

            let result: ScanResult

            do {
                try await Task.sleep(nanoseconds: 80_000_000)
                let image = try screenCaptureService.capture(region: region)
                let preview = NSImage(
                    cgImage: image,
                    size: NSSize(width: image.width, height: image.height)
                )
                let payloads = try qrScanner.scan(image: image)

                if payloads.isEmpty {
                    result = .empty(preview: preview)
                } else {
                    result = .success(payloads, preview: preview)
                }
            } catch {
                result = .failure(
                    title: "Scan Failed",
                    message: error.localizedDescription,
                    showOpenSettings: false,
                    preview: nil
                )
            }

            await MainActor.run {
                self.presentResult(result)
            }
        }
    }

    @MainActor
    private func presentResult(_ result: ScanResult) {
        NSApp.activate(ignoringOtherApps: true)

        let controller = ResultsWindowController(result: result)
        controller.onClose = { [weak self] in
            self?.resultWindowController = nil
            NSApp.terminate(nil)
        }
        resultWindowController = controller
        controller.showWindow(nil)
        controller.window?.makeKeyAndOrderFront(nil)
    }
}
