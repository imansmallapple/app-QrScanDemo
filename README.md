# QrScanDemo

QrScanDemo is an OpenHarmony / HarmonyOS sample that demonstrates efficient QR code scanning by combining OpenCV-based detection with ZXing-based decoding. The goal is to reduce CPU load and device heating compared with decoding every camera frame directly.

## Modules

- **AppScope**
  - Global app configuration and resources.

- **mobile**
  - Phone UI module.
  - Uses the shared_library and native OpenCV NAPI to implement QR scanning.

- **wearable**
  - Wearable UI module.
  - Shows QR code rendering using shared_library utilities (PixelMap generation).

- **opencv**
  - Native + ETS module for OpenCV integration.
  - Exposes NAPI entry `libentry.so` with `detectQr` function.
  - Contains a demo page that shows OpenCV detection status and ZXing decode result.

- **shared_library**
  - Shared ETS utilities, including QR encode/decode helpers based on `@ohos/zxing`.

## QR Scanning Pipeline

1. **Camera capture**
   - `CameraPreviewController` (in `mobile/src/main/ets/utils/CameraUtil.ets`) sets up a camera preview and an `ImageReceiver`.
   - Frames are received from the preview stream as gray/Y data buffers.

2. **OpenCV detection (native)**
   - Native function `detectQr` (exported from `libentry.so`) receives a gray buffer, width, and height.
   - It constructs an OpenCV `cv::Mat` and uses `cv::QRCodeDetector::detect` to check whether a QR candidate exists.
   - The function returns an object with `hasQr` and optional corner points.

3. **Throttling and frame skipping**
   - On the ETS side, frames are processed serially.
   - Only every N-th frame (`detectFrameInterval`) runs detection/decoding to reduce CPU usage.
   - Additional throttling:
     - Minimum interval `decodeIntervalMs` between two ZXing decode calls.
     - `detectStableThreshold` requires several consecutive frames with QR detected before decoding.

4. **ZXing decoding (ETS)**
   - If OpenCV reports `hasQr = true` and throttling conditions are satisfied, `decodeQr` from `shared_library` is called.
   - `decodeQr` wraps `@ohos/zxing` (`MultiFormatReader`, `RGBLuminanceSource`, `BinaryBitmap`, etc.) to decode the QR code.

5. **UI display**
   - The `opencv` module demo page displays:
     - OpenCV detection status (whether a QR is currently detected).
     - Last decoded QR string from ZXing.
   - The camera preview is rendered via `XComponent`.

## Development Notes

- **NAPI / native**
  - Main native bridge is defined in `opencv/src/main/cpp` and exposed as `libentry.so`.
  - Type definitions for `detectQr` and related structures are in:
    - `opencv/src/main/ets/entry.d.ts`
    - `opencv/src/main/ets/types/libentry/Index.d.ts` (depending on your project layout)

- **ZXing utilities**
  - Shared QR helpers live in `shared_library/src/main/ets/utils/QRBarCodeUtil.ets`:
    - `decodeQr` — decode from luminance buffer.
    - `encodeQrToMatrix` — generate `BitMatrix`.
    - `encodeQrToPixelMap` — render QR as `PixelMap` for Image components.

- **Permissions**
  - Camera permission (`ohos.permission.CAMERA`) is requested via `abilityAccessCtrl` in `CameraUtil.ets`.

## Building and Running

You can open this project in DevEco Studio and run it on a HarmonyOS / OpenHarmony device or emulator:

1. Import the project as an existing OpenHarmony application project.
2. Select the target module (e.g. `mobile` or `opencv`) as the run configuration.
3. Ensure the device/emulator has camera capability enabled.
4. Click **Run** to deploy and test QR scanning.

Alternatively, you can use `hvigor` from the command line according to your OpenHarmony toolchain version (details may vary by SDK version).

## Performance Tuning

Key knobs to balance responsiveness and thermal performance:

- `detectFrameInterval` — how many frames to skip between detection attempts.
- `decodeIntervalMs` — minimum time between ZXing decode calls.
- `detectStableThreshold` — how many consecutive detected frames are required before decoding.

You can adjust these values in `CameraPreviewController` to suit different devices or use cases.

## License

This project is provided as a demonstration/sample. Add your own license text here if needed.
