import AppKit
import Foundation

final class SelectionOverlayController: NSObject {
    var onSelection: ((SelectedRegion) -> Void)?
    var onCancel: (() -> Void)?

    private var windows: [SelectionWindow] = []
    private var keyMonitor: Any?
    private var isDismissed = false

    func present() {
        NSApp.activate(ignoringOtherApps: true)

        windows = NSScreen.screens.compactMap { screen in
            let window = SelectionWindow(screen: screen)
            let overlayView = SelectionOverlayView(frame: window.contentView?.bounds ?? .zero)
            overlayView.autoresizingMask = [.width, .height]
            overlayView.onSelection = { [weak self] rect in
                DispatchQueue.main.async {
                    self?.completeSelection(on: screen, rect: rect)
                }
            }
            overlayView.onCancel = { [weak self] in
                DispatchQueue.main.async {
                    self?.cancel()
                }
            }
            window.contentView = overlayView
            return window
        }

        for window in windows {
            window.makeKeyAndOrderFront(nil)
            window.orderFrontRegardless()
        }

        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            if event.keyCode == 53 {
                self?.cancel()
                return nil
            }
            return event
        }
    }

    private func completeSelection(on screen: NSScreen, rect: CGRect) {
        guard
            let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber
        else {
            cancel()
            return
        }

        dismiss()
        onSelection?(
            SelectedRegion(
                displayID: CGDirectDisplayID(number.uint32Value),
                rect: rect,
                displayFrame: screen.frame,
                backingScaleFactor: screen.backingScaleFactor
            )
        )
    }

    private func cancel() {
        dismiss()
        onCancel?()
    }

    private func dismiss() {
        guard !isDismissed else { return }
        isDismissed = true

        if let keyMonitor {
            NSEvent.removeMonitor(keyMonitor)
            self.keyMonitor = nil
        }

        windows.forEach { $0.orderOut(nil) }
    }
}

private final class SelectionWindow: NSWindow {
    init(screen: NSScreen) {
        super.init(
            contentRect: screen.frame,
            styleMask: .borderless,
            backing: .buffered,
            defer: false
        )

        level = .screenSaver
        backgroundColor = .clear
        isOpaque = false
        hasShadow = false
        ignoresMouseEvents = false
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        setFrame(screen.frame, display: false)
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

private final class SelectionOverlayView: NSView {
    var onSelection: ((CGRect) -> Void)?
    var onCancel: (() -> Void)?

    private var dragStartPoint: CGPoint?
    private var currentPoint: CGPoint?
    private var trackingArea: NSTrackingArea?

    override var acceptsFirstResponder: Bool { true }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        window?.acceptsMouseMovedEvents = true
        window?.invalidateCursorRects(for: self)
        NSCursor.crosshair.set()
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()

        if let trackingArea {
            removeTrackingArea(trackingArea)
        }

        let trackingArea = NSTrackingArea(
            rect: bounds,
            options: [.activeAlways, .inVisibleRect, .cursorUpdate, .mouseMoved],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(trackingArea)
        self.trackingArea = trackingArea
    }

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: .crosshair)
    }

    override func cursorUpdate(with event: NSEvent) {
        NSCursor.crosshair.set()
    }

    override func mouseMoved(with event: NSEvent) {
        NSCursor.crosshair.set()
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
        true
    }

    override func mouseDown(with event: NSEvent) {
        NSCursor.crosshair.set()
        let point = clamp(point: convert(event.locationInWindow, from: nil))
        dragStartPoint = point
        currentPoint = point
        needsDisplay = true
    }

    override func mouseDragged(with event: NSEvent) {
        guard dragStartPoint != nil else { return }
        currentPoint = clamp(point: convert(event.locationInWindow, from: nil))
        needsDisplay = true
    }

    override func mouseUp(with event: NSEvent) {
        guard let start = dragStartPoint else { return }
        let end = clamp(point: convert(event.locationInWindow, from: nil))
        let localRect = normalizedRect(from: start, to: end)

        dragStartPoint = nil
        currentPoint = nil
        needsDisplay = true

        guard localRect.width >= 4, localRect.height >= 4, let window else {
            return
        }

        let globalRect = localRect.offsetBy(dx: window.frame.minX, dy: window.frame.minY)
        onSelection?(globalRect.integral)
    }

    override func draw(_ dirtyRect: NSRect) {
        NSColor.black.withAlphaComponent(0.28).setFill()
        dirtyRect.fill()

        drawInstructions()

        guard let selectionRect else { return }

        NSGraphicsContext.current?.cgContext.saveGState()
        NSGraphicsContext.current?.cgContext.setBlendMode(.clear)
        NSBezierPath(rect: selectionRect).fill()
        NSGraphicsContext.current?.cgContext.restoreGState()

        NSColor.white.setStroke()
        let outline = NSBezierPath(rect: selectionRect.insetBy(dx: 0.5, dy: 0.5))
        outline.lineWidth = 2
        outline.stroke()
    }

    private var selectionRect: CGRect? {
        guard let start = dragStartPoint, let current = currentPoint else { return nil }
        return normalizedRect(from: start, to: current)
    }

    private func drawInstructions() {
        let instruction = "Drag to select a screen region to scan for QR codes"
        let detail = "Press Esc to cancel"

        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = .center

        let instructionAttributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 24, weight: .semibold),
            .foregroundColor: NSColor.white,
            .paragraphStyle: paragraphStyle
        ]
        let detailAttributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 14, weight: .medium),
            .foregroundColor: NSColor.white.withAlphaComponent(0.9),
            .paragraphStyle: paragraphStyle
        ]

        let instructionSize = instruction.size(withAttributes: instructionAttributes)
        let detailSize = detail.size(withAttributes: detailAttributes)
        let totalWidth = max(instructionSize.width, detailSize.width) + 48
        let totalHeight = instructionSize.height + detailSize.height + 28

        let panelRect = CGRect(
            x: bounds.midX - (totalWidth / 2),
            y: bounds.midY - (totalHeight / 2),
            width: totalWidth,
            height: totalHeight
        )

        let panelPath = NSBezierPath(roundedRect: panelRect, xRadius: 14, yRadius: 14)
        NSColor.black.withAlphaComponent(0.35).setFill()
        panelPath.fill()

        let instructionRect = CGRect(
            x: panelRect.minX + 24,
            y: panelRect.minY + detailSize.height + 18,
            width: panelRect.width - 48,
            height: instructionSize.height
        )
        let detailRect = CGRect(
            x: panelRect.minX + 24,
            y: panelRect.minY + 10,
            width: panelRect.width - 48,
            height: detailSize.height
        )

        instruction.draw(in: instructionRect, withAttributes: instructionAttributes)
        detail.draw(in: detailRect, withAttributes: detailAttributes)
    }

    private func normalizedRect(from start: CGPoint, to end: CGPoint) -> CGRect {
        CGRect(
            x: min(start.x, end.x),
            y: min(start.y, end.y),
            width: abs(end.x - start.x),
            height: abs(end.y - start.y)
        )
    }

    private func clamp(point: CGPoint) -> CGPoint {
        CGPoint(
            x: min(max(point.x, bounds.minX), bounds.maxX),
            y: min(max(point.y, bounds.minY), bounds.maxY)
        )
    }
}
