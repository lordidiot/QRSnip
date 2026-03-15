import AppKit

private let appCoordinator = AppCoordinator()

@main
struct QRRegionScannerMain {
    static func main() {
        let app = NSApplication.shared
        app.delegate = appCoordinator
        app.setActivationPolicy(.accessory)
        app.run()
    }
}
