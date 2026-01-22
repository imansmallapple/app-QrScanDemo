import { BitMatrix } from '@ohos/zxing';
import {
  decodeQr,
  encodeQrToMatrix,
  bitMatrixToArgbInt32
} from '../utils/QRBarCodeUtil'

@Entry
@Component
struct QRCodeExample {
  @State value: string = 'hello world';
  @State decodedText: string = '';

  testQrDecode(): void {
    try {
      const width: number = 200;
      const height: number = 200;

      // 建议 margin 不要 0, 生成二维码矩阵
      const matrix: BitMatrix = encodeQrToMatrix(this.value, width, height, 2);
      // BitMatrix → ARGB 像素数组
      const pixels: Int32Array = bitMatrixToArgbInt32(matrix, width, height);
      // 用 Zxing 解码
      const text: string | null = decodeQr(pixels, width, height);
      // 显示解码结果
      this.decodedText = text ?? 'qr code not detected!';
    } catch (e) {
      this.decodedText = '(decode failed)';
    }
  }


  build() {
    Column({ space: 10 }) {
      QRCode(this.value)
        .width(200)
        .height(200)
        .backgroundColor("#00ffffff")

      Text(this.decodedText)

      Button('Test Decode')
        .onClick(() => this.testQrDecode())
    }
    .width('100%')
    .margin({ top: 5 })
  }
}
