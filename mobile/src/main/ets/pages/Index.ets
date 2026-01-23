import {
  CameraPreviewController,
  requestCameraPermission,
} from '../utils/CameraUtil'
import { common } from '@kit.AbilityKit';

@Entry
@Component
struct Index {
  @State decodedText: string = '';
  @State qrCodeWidth: number = 200;
  @State qrCodeHeight: number = 200;
  private xController: XComponentController = new XComponentController()
  @State private surfaceId: string = ''
  private camPreview: CameraPreviewController | null = null
  @State private cameraError: string = ''
  @State private liveQrResult: string = ''
  @State private openCvDetection: string = 'OpenCV: No QR detected'
  private context: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;

  aboutToDisappear(): void {
    this.camPreview?.stop()
  }

  build() {
    Column() {
      // Header
      Column() {
        Text('OpenCV QR Scanner')
          .fontSize(26)
          .fontWeight(FontWeight.Bold)
          .fontColor(Color.White)
          .margin({ bottom: 4 })

        Text('Fast detection powered by OpenCV + ZXing')
          .fontSize(14)
          .fontColor(Color.Grey)
      }
      .width('100%')
      .padding({ top: 24, left: 24, right: 24 })

      // Status card
      Column() {
        // Detection status
        Text(this.openCvDetection)
          .fontSize(18)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.openCvDetection.indexOf('detected') >= 0 ? Color.Green : Color.Grey)

        // Decode result
        Text(this.liveQrResult && this.liveQrResult.length > 0
          ? `ZXing result: ${this.liveQrResult}`
          : 'ZXing result: Waiting for QR code...')
          .fontSize(14)
          .fontColor(Color.White)
          .margin({ top: 8 })

        if (this.cameraError && this.cameraError.length > 0) {
          Text(`Camera error: ${this.cameraError}`)
            .fontSize(12)
            .fontColor(Color.Red)
            .margin({ top: 8 })
        }
      }
      .width('100%')
      .padding({ top: 16, bottom: 16, left: 20, right: 20 })
      .margin({ top: 8, left: 16, right: 16 })
      .backgroundColor(Color.Gray)
      .borderRadius(12)

      // Camera preview area
      Column() {
        Text('Live camera preview')
          .fontSize(14)
          .fontColor(Color.Grey)
          .margin({ bottom: 6 })

        Stack({ alignContent: Alignment.Center }) {
          XComponent({
            id: 'cameraPreview',
            type: XComponentType.SURFACE,
            controller: this.xController
          })
          .onLoad(async () => {
            try {
              this.xController.setXComponentSurfaceRect({
                offsetX: 0,
                offsetY: 0,
                surfaceWidth: 1080,
                surfaceHeight: 1080
              })

              this.surfaceId = this.xController.getXComponentSurfaceId()
              if (this.surfaceId.length === 0) {
                throw new Error('surfaceId is empty')
              }

              const ok: boolean = await requestCameraPermission(this.context)
              if (!ok) {
                throw new Error('camera permission denied')
              }

              this.camPreview = new CameraPreviewController(this.context)
              this.camPreview.setDetectCallback((hasQr: boolean, _points, _frameWidth, _frameHeight) => {
                this.openCvDetection = hasQr
                  ? 'OpenCV: QR code detected'
                  : 'OpenCV: No QR detected'
              })
              this.camPreview.setQrCallback((text: string) => {
                this.liveQrResult = text
              })
              await this.camPreview.start(this.surfaceId)

              this.cameraError = ''
            } catch (e) {
              this.cameraError = String(e)
            }
          })
          .width('100%')
          .height(420)
        }
        .margin({ left: 50 })
        .width('100%')
        .height(420)
      }
      .width('100%')
      .margin({ top: 16, left: 16, right: 16, bottom: 24 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Color.Black)
  }
}
