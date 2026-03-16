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
            VStack(alignment: .leading, spacing: 20) {
                Text(payloads.count == 1 ? "1 QR payload found" : "\(payloads.count) QR payloads found")
                    .font(.title2.weight(.semibold))

                ForEach(Array(payloads.enumerated()), id: \.element.id) { index, payload in
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("Payload \(index + 1)")
                                .font(.headline)

                            Spacer()

                            Button("Copy to Clipboard") {
                                NSPasteboard.general.clearContents()
                                NSPasteboard.general.setString(payload.value, forType: .string)
                            }

                            if let url = payload.openableURL {
                                Button("Open") {
                                    NSWorkspace.shared.open(url)
                                }
                            }
                        }

                        SelectableTextView(text: payload.value)
                            .frame(minHeight: 110)
                    }
                    .padding(16)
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

private struct SelectableTextView: NSViewRepresentable {
    let text: String

    func makeNSView(context: Context) -> NSScrollView {
        let textView = NSTextView()
        textView.isEditable = false
        textView.isSelectable = true
        textView.isVerticallyResizable = true
        textView.isHorizontallyResizable = false
        textView.isRichText = false
        textView.importsGraphics = false
        textView.drawsBackground = false
        textView.font = .monospacedSystemFont(ofSize: 13, weight: .regular)
        textView.minSize = NSSize(width: 0, height: 0)
        textView.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        textView.textContainerInset = NSSize(width: 8, height: 8)
        textView.textContainer?.containerSize = NSSize(width: 0, height: CGFloat.greatestFiniteMagnitude)
        textView.textContainer?.widthTracksTextView = true
        textView.string = text

        let scrollView = NSScrollView()
        scrollView.hasVerticalScroller = true
        scrollView.autohidesScrollers = true
        scrollView.borderType = .bezelBorder
        scrollView.drawsBackground = true
        scrollView.backgroundColor = .textBackgroundColor
        scrollView.documentView = textView
        return scrollView
    }

    func updateNSView(_ nsView: NSScrollView, context: Context) {
        guard let textView = nsView.documentView as? NSTextView else { return }
        if textView.string != text {
            textView.string = text
        }
    }
}
