import AppKit
import CoreImage
import Foundation
import Vision

struct QRCodeScanner {
    func scan(image: CGImage) throws -> [QRCodePayload] {
        let request = VNDetectBarcodesRequest()
        request.symbologies = [.qr]

        let handler = VNImageRequestHandler(cgImage: image, options: [:])
        try handler.perform([request])

        let observations = request.results ?? []

        return observations
            .sorted(by: Self.observationSort)
            .compactMap { observation in
                let value = decodedValue(for: observation)?
                    .trimmingCharacters(in: .whitespacesAndNewlines)

                guard let value, !value.isEmpty else { return nil }

                return QRCodePayload(
                    value: value,
                    openableURL: Self.openableURL(from: value)
                )
            }
    }

    private func decodedValue(for observation: VNBarcodeObservation) -> String? {
        if let payloadStringValue = observation.payloadStringValue {
            return payloadStringValue
        }

        guard
            let descriptor = observation.barcodeDescriptor as? CIQRCodeDescriptor
        else {
            return nil
        }

        let payload = descriptor.errorCorrectedPayload
        if let text = String(data: payload, encoding: .utf8) {
            return text
        }

        return payload.base64EncodedString()
    }

    private static func openableURL(from value: String) -> URL? {
        guard
            let url = URL(string: value),
            let scheme = url.scheme,
            !scheme.isEmpty,
            NSWorkspace.shared.urlForApplication(toOpen: url) != nil
        else {
            return nil
        }

        return url
    }

    private static func observationSort(lhs: VNBarcodeObservation, rhs: VNBarcodeObservation) -> Bool {
        let lhsTop = lhs.boundingBox.maxY
        let rhsTop = rhs.boundingBox.maxY

        if abs(lhsTop - rhsTop) > 0.05 {
            return lhsTop > rhsTop
        }

        return lhs.boundingBox.minX < rhs.boundingBox.minX
    }
}
