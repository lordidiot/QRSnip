import AppKit
import Foundation

enum ScreenCaptureError: LocalizedError {
    case screenshotFailed

    var errorDescription: String? {
        switch self {
        case .screenshotFailed:
            return "macOS did not return an image for the selected region."
        }
    }
}

struct ScreenCaptureService {
    func capture(region: SelectedRegion) throws -> CGImage {
        let localRect = CGRect(
            x: region.rect.minX - region.displayFrame.minX,
            y: region.rect.minY - region.displayFrame.minY,
            width: region.rect.width,
            height: region.rect.height
        )

        let pixelRect = CGRect(
            x: localRect.minX * region.backingScaleFactor,
            y: (region.displayFrame.height - localRect.maxY) * region.backingScaleFactor,
            width: localRect.width * region.backingScaleFactor,
            height: localRect.height * region.backingScaleFactor
        ).integral

        guard let image = CGDisplayCreateImage(region.displayID, rect: pixelRect) else {
            throw ScreenCaptureError.screenshotFailed
        }

        return image
    }
}
