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

export const add: (a: number, b: number) => number;

// 使用 OpenCV 只做二维码检测（不解码），返回是否存在二维码候选区域以及顶点坐标。
// @param rgbaBuffer 相机帧灰度 / Y 数据，对应 width * height 字节
// @param width      图像宽度
// @param height     图像高度
export const detectQr: (rgbaBuffer: ArrayBuffer, width: number, height: number) => QrDetectResult;