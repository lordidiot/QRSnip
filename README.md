# QRRegionScanner

Native macOS utility app that immediately opens a screen-region picker, captures the selected area, scans it for QR codes, and shows all decoded payloads in a result window.

## Requirements

- macOS 14 or newer
- Xcode 15 or newer

## Build

### Terminal

```bash
swift build
```

Run the app:

```bash
swift run QRRegionScanner
```

Build a standalone `.app` bundle:

```bash
./scripts/build_app.sh
```

The app bundle will be created at:

```bash
dist/QRRegionScanner.app
```

You can then launch it from Finder or with:

```bash
open dist/QRRegionScanner.app
```

### Xcode

1. Open the package folder in Xcode.
2. Select the `QRRegionScanner` executable product.
3. Run it.

## Notes

- When launched from the standalone app bundle, macOS will attribute Screen Recording permission to `QRRegionScanner` instead of iTerm2.
- On first launch, macOS may ask for Screen Recording permission.
- If permission is denied, the app shows a short explanation and a button to open the relevant System Settings page.
- Closing the result window quits the app.
