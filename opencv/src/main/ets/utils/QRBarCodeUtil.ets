import {
  MultiFormatReader,
  BarcodeFormat,
  DecodeHintType,
  RGBLuminanceSource,
  BinaryBitmap,
  HybridBinarizer,
  BitMatrix,
  EncodeHintType,
  MultiFormatWriter
} from "@ohos/zxing";
import image from '@ohos.multimedia.image'

//zxing解析二维码
// luminances: 输入的像素数据（通常是 RGB 或 RGBA 解出来的数组）
// width/height: 图片宽高
export function decodeQr(
  luminances: Uint8ClampedArray | Int32Array,
  width: number,
  height: number
): string {
  const hints: Map<DecodeHintType, BarcodeFormat[]> = new Map();
  const formats: BarcodeFormat[] = [BarcodeFormat.QR_CODE];
  hints.set(DecodeHintType.POSSIBLE_FORMATS, formats);

  const reader: MultiFormatReader = new MultiFormatReader();
  reader.setHints(hints);

  const luminanceSource: RGBLuminanceSource =
    new RGBLuminanceSource(luminances, width, height);

  // 灰度 -> 二值化 -> ZXing 标准输入
  const binaryBitmap: BinaryBitmap =
    new BinaryBitmap(new HybridBinarizer(luminanceSource));

  try {
    const result = reader.decode(binaryBitmap);
    return result.getText();
  } catch (e) {
    // 没识别到二维码是正常情况
    return 'qr code not detected!'
  }
}

/**
 * 生成二维码 BitMatrix
 *
 * @param content 要编码的内容
 * @param width   二维码宽度
 * @param height  二维码高度
 * @param margin  边缘留白（quiet zone），建议 >= 1
 */
export function encodeQrToMatrix(
  content: string,
  width: number,
  height: number,
  margin: number = 1
): BitMatrix {
  const hints: Map<EncodeHintType, number> = new Map();
  hints.set(EncodeHintType.MARGIN, margin);

  const writer: MultiFormatWriter = new MultiFormatWriter();
  const matrix: BitMatrix = writer.encode(
    content,
    BarcodeFormat.QR_CODE,
    width,
    height,
    hints
  );

  return matrix;
}

// Convert the BitMatrix into the pixel format required by the Zxing decoder
export function bitMatrixToArgbInt32(
  matrix: BitMatrix,
  width: number,
  height: number
): Int32Array {
  const pixels: Int32Array = new Int32Array(width * height);

  let i: number = 0;
  for (let y: number = 0; y < height; y++) {
    for (let x: number = 0; x < width; x++) {
      const black: boolean = matrix.get(x, y);
      const v: number = black ? 0 : 255;

      // 0xAARRGGBB
      const argb: number = (255 << 24) | (v << 16) | (v << 8) | v;
      pixels[i++] = argb;
    }
  }
  return pixels;
}

// Convert BitMatrix to RGBA_8888 byte buffer for PixelMap
export function bitMatrixToRgba8888(
  matrix: BitMatrix,
  width: number,
  height: number
): Uint8Array {
  const pixels: Uint8Array = new Uint8Array(width * height * 4);

  let i: number = 0;
  for (let y: number = 0; y < height; y++) {
    for (let x: number = 0; x < width; x++) {
      const black: boolean = matrix.get(x, y);
      const v: number = black ? 0 : 255;

      pixels[i++] = v;   // R
      pixels[i++] = v;   // G
      pixels[i++] = v;   // B
      pixels[i++] = 255; // A
    }
  }

  return pixels;
}

// Encode content to QR BitMatrix and then to PixelMap for Image component
export async function encodeQrToPixelMap(
  content: string,
  size: number,
  margin: number = 2
): Promise<image.PixelMap> {
  const matrix: BitMatrix = encodeQrToMatrix(content, size, size, margin);
  const rgbaPixels: Uint8Array = bitMatrixToRgba8888(matrix, size, size);

  const initializingOptions: image.InitializationOptions = {
    size: { width: size, height: size },
    pixelFormat: image.PixelMapFormat.RGBA_8888,
    alphaType: image.AlphaType.PREMUL,
    editable: false
  };

  const pixelMap: image.PixelMap = await image.createPixelMap(
    rgbaPixels.buffer as ArrayBuffer,
    initializingOptions
  );

  return pixelMap;
}

export function testQrDecode(value: string, width: number, height: number): string {
  try {
    const width: number = 200;
    const height: number = 200;

    // 建议 margin 不要 0, 生成二维码矩阵
    const matrix: BitMatrix = encodeQrToMatrix(value, width, height, 2);
    // BitMatrix → ARGB 像素数组
    const pixels: Int32Array = bitMatrixToArgbInt32(matrix, width, height);
    // 用 Zxing 解码
    const text: string | null = decodeQr(pixels, width, height);

    return text ?? 'qr code not detected!';
  } catch (e) {
    return '(decode failed)';
  }
}