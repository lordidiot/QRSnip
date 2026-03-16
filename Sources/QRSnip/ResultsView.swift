import AppKit
import SwiftUI

struct ResultsView: View {
    let result: ScanResult

    var body: some View {
        Group {
            switch result {
            case .success(let payloads, let preview):
                SuccessResultsView(payloads: payloads, preview: preview)
            case .empty(let preview):
                MessageResultsView(
                    title: "No QR code detected.",
                    message: "The selected screen region did not contain any decodable QR codes.",
                    preview: preview
                )
            case .failure(let title, let message, let showOpenSettings, let preview):
                MessageResultsView(
                    title: title,
                    message: message,
                    showOpenSettings: showOpenSettings,
                    preview: preview
                )
            }
        }
        .frame(minWidth: 640, minHeight: 360)
    }
}

private struct SuccessResultsView: View {
    let payloads: [QRCodePayload]
    let preview: NSImage

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 18) {
                Text(payloads.count == 1 ? "1 QR payload found" : "\(payloads.count) QR payloads found")
                    .font(.title2.weight(.semibold))

                ForEach(Array(payloads.enumerated()), id: \.element.id) { index, payload in
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Payload \(index + 1)")
                                    .font(.headline)

                                Text(payload.openableURL == nil ? "Selectable plain text" : "Selectable text with openable link")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()

                            Button("Copy to Clipboard") {
                                NSPasteboard.general.clearContents()
                                NSPasteboard.general.setString(payload.value, forType: .string)
                            }
                            .buttonStyle(.bordered)

                            if let url = payload.openableURL {
                                Button("Open") {
                                    NSWorkspace.shared.open(url)
                                }
                                .buttonStyle(.borderedProminent)
                            }
                        }

                        Text(payload.value)
                            .textSelection(.enabled)
                            .font(.system(size: 13, weight: .regular, design: .monospaced))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(14)
                            .background(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(Color(nsColor: .textBackgroundColor))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .stroke(Color(nsColor: .separatorColor), lineWidth: 1)
                            )
                    }
                    .padding(18)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(Color(nsColor: .windowBackgroundColor))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(Color(nsColor: .separatorColor), lineWidth: 1)
                    )
                }

                PreviewSection(preview: preview, startsExpanded: false)
            }
            .padding(24)
        }
        .background(Color(nsColor: .controlBackgroundColor))
    }
}

private struct MessageResultsView: View {
    let title: String
    let message: String
    var showOpenSettings: Bool = false
    var preview: NSImage? = nil

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(title)
                    .font(.title2.weight(.semibold))

                Text(message)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                if let preview {
                    PreviewSection(preview: preview, startsExpanded: true)
                }

                HStack(spacing: 12) {
                    if showOpenSettings {
                        Button("Open System Settings") {
                            if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture") {
                                NSWorkspace.shared.open(url)
                            }
                        }
                    }

                    Button("Close") {
                        NSApp.keyWindow?.close()
                    }
                    .keyboardShortcut(.defaultAction)
                }
            }
            .padding(24)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .background(Color(nsColor: .controlBackgroundColor))
    }
}

private struct PreviewSection: View {
    let preview: NSImage
    let startsExpanded: Bool
    @State private var isExpanded = false

    var body: some View {
        DisclosureGroup(isExpanded: $isExpanded) {
            Image(nsImage: preview)
                .resizable()
                .interpolation(.none)
                .aspectRatio(contentMode: .fit)
                .frame(maxWidth: 360, alignment: .leading)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(Color(nsColor: .separatorColor), lineWidth: 1)
                )
                .padding(.top, 8)
        } label: {
            Text("Captured Image")
                .font(.headline)
        }
        .onAppear {
            isExpanded = startsExpanded
        }
    }
}
