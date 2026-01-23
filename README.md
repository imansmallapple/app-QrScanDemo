# QrScanDemo

QrScanDemo is an OpenHarmony / HarmonyOS sample that demonstrates efficient QR code scanning by combining OpenCV-based detection with zxing-based decoding. The goal is to reduce CPU load and device heating compared with decoding every camera frame directly.

## Table of Contents
- [Screenshots](#screenshots)  
- [How to Start](#how-to-start)  
- [License](#license)  
- [Modules](#modules)  
- [QR Scanning Pipeline](#qr-scanning-pipeline)
- [Workflow](#workflow)
- [Tech Stack](#tech-stack)
- [Development Notes](#development-notes)
- [Building and Running](#building-and-running)
- [Performance Tuning](#performance-tuning)

## Screenshots
![alt text](images/image1.jpg)  
![alt text](images/image2.jpg)  

## How to Start

1. **Clone the repository**
- On your development machine run:

```python
git clone https://github.com/eclipse-oniro4openharmony/app-QrScanDemo
```

```
cd QrScanDemo
```

2. **Open in DevEco Studio**
- Start DevEco Studio and choose **Open Existing Project**.
- Select the cloned `QrScanDemo` directory.

3. **Install ZXing dependency for mobile module**
- Go into the mobile module directory and install the QR decoding library:

```bash
cd mobile
```

```bash
ohpm install @ohos/zxing
```

4. **Select run configuration**
- In DevEco Studio, choose the `mobile` module as the run target (you can also run the `wearable` module on your HarmonyOS watch).
- Make sure a device or emulator with camera capability is connected.

> **Note**:
> For `mobile` module, device os is `OpenHarmony` and for `wearable` module, device os is `HarmonyOS`.

5. **Build and run**
- Click **Run** to build and deploy.
- On the device, grant camera permission when prompted, then point the camera at a QR code to see detection and decoding in action.

## License
This project is licensed under the Apache License, Version 2.0.

For the complete license terms, see the Apache 2.0 license at:
https://www.apache.org/licenses/LICENSE-2.0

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

## Workflow

- Launch the app and open the QR scanning page (mobile or opencv demo).
- The app requests camera permission (`ohos.permission.CAMERA`) from the user.
- Once granted, `CameraPreviewController` initializes the camera input, preview output, and `ImageReceiver`.
- The preview stream is rendered to the `XComponent`, while `ImageReceiver` pulls frames for analysis.
- For every N-th frame (according to `detectFrameInterval`):
  - The gray/Y buffer is passed to the native `detectQr` function in `libentry.so`.
  - If `hasQr` is true and detection is stable enough, ZXing `decodeQr` is invoked on the same buffer.
- The decoded QR text is propagated back to the page and displayed in the UI.
- When leaving the page or ability, the capture session and camera input are stopped and resources are released.

## Tech Stack

- **Platform**
  - OpenHarmony / HarmonyOS application, buildable with DevEco Studio and hvigor.

- **Languages & UI**
  - ArkTS / ETS for application logic and UI components.
  - `XComponent`, `Column`, `Stack`, `Text`, and `Image` for building the scanning UI.

- **Native & Computer Vision**
  - C++ native module exposed via NAPI (`libentry.so`).
  - OpenCV (e.g., `cv::QRCodeDetector`) for QR region detection on gray/Y frames.

- **Decoding Library**
  - `@ohos/zxing` for QR code decoding (`MultiFormatReader`, `RGBLuminanceSource`, `BinaryBitmap`, `HybridBinarizer`).

- **System APIs**
  - `@ohos.multimedia.camera` for camera devices, inputs, and preview outputs.
  - `@ohos.multimedia.image` for `ImageReceiver`, `PixelMap`, and image buffers.
  - `@ohos.abilityAccessCtrl` for runtime permission requests.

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


