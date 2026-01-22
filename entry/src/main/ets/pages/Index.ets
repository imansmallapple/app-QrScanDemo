import {
  testQrDecode
} from '../utils/QRBarCodeUtil'

@Entry
@Component
struct QRCodeExample {
  @State qrCodeValue: string = 'hello world';
  @State decodedText: string = '';
  @State qrCodeWidth: number = 200;
  @State qrCodeHeight: number = 200;

  build() {
    Column({ space: 10 }) {
      QRCode(this.qrCodeValue)
        .width(200)
        .height(200)
        .backgroundColor("#00ffffff")

      Text(this.decodedText)

      Button('Test Decode')
        .onClick(() =>
         this.decodedText = testQrDecode(this.qrCodeValue, this.qrCodeWidth, this.qrCodeHeight)
        )
    }
    .width('100%')
    .margin({ top: 5 })
  }
}
