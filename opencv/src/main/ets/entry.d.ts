declare module 'libentry.so' {
  // 与原生 PixelInfo 结构保持一致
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
     * 使用 OpenCV 只做二维码检测（不解码），返回是否存在二维码候选区域及其顶点坐标。
     * @param rgbaBuffer 相机帧灰度 / Y 数据，对应 width * height 字节
     * @param width      图像宽度
     * @param height     图像高度
     */
    detectQr(rgbaBuffer: ArrayBuffer, width: number, height: number): QrDetectResult;
  };

  export default mod;
}
