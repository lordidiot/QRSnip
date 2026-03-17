import AppKit
import Foundation

struct SelectedRegion {
    let displayID: CGDirectDisplayID
    let rect: CGRect
    let displayFrame: CGRect
}

struct QRCodePayload: Identifiable {
    let id = UUID()
    let value: String
    let openableURL: URL?
}

enum ScanResult {
    case success([QRCodePayload], preview: NSImage)
    case empty(preview: NSImage)
    case failure(title: String, message: String, showOpenSettings: Bool, preview: NSImage?)
}
