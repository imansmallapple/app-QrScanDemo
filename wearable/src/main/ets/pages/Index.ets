import image from '@ohos.multimedia.image'
import { encodeQrToPixelMap } from 'shared_library'

@Entry
@Component
struct QRCodeExample {
  @State qrCodeValue: string = 'hello world';
  @State qrPixelMap: image.PixelMap | null = null;

  async aboutToAppear() {
    await this.generateQrPixelMap();
  }

  private async generateQrPixelMap() {
    try {
      // Generate PixelMap for Image component display
      const size: number = 300;
      this.qrPixelMap = await encodeQrToPixelMap(this.qrCodeValue, size);
    } catch (e) {
      // ignore single generate failure
      this.qrPixelMap = null;
    }
  }

  build() {
    Column({ space: 24 }) {
      // Center white rounded card containing the QR code
      Column() {
        if (this.qrPixelMap) {
          Image(this.qrPixelMap)
            .width('80%')
            .aspectRatio(1)
        }
      }
      .width('72%')
      .padding(16)
      .backgroundColor('#FFFFFFFF')
      .borderRadius(24)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#FF000000')
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
  }
}
