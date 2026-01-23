declare module 'libentry.so' {
  // Keep consistent with native PixelInfo structure
  export interface PixelInfo {
    rows: number;
    cols: number;
    buffSize: number;
    byteBuffer: ArrayBuffer;
  }

  export interface QrDetectPoint {
    x: number;
    y: number;
  }

  export interface QrDetectResult {
    hasQr: boolean;
    points: QrDetectPoint[];
  }

  const mod: {
    add(a: number, b: number): number;

    /**
      * Use OpenCV only for QR detection (no decoding), and return whether a candidate region exists and its corner points.
      * @param rgbaBuffer Camera frame gray / Y data, corresponding to width * height bytes
      * @param width      Image width
      * @param height     Image height
     */
    detectQr(rgbaBuffer: ArrayBuffer, width: number, height: number): QrDetectResult;
  };

  export default mod;
}
