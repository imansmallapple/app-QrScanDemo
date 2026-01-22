import {
  CameraPreviewController,
  requestCameraPermission,
  testQrDecode
} from 'shared_library'
import { common } from '@kit.AbilityKit';

@Entry
@Component
struct Index {
  // @State qrCodeValue: string = 'hello world';
  @State decodedText: string = '';
  @State qrCodeWidth: number = 200;
  @State qrCodeHeight: number = 200;
  private xController: XComponentController = new XComponentController()
  @State private surfaceId: string = ''
  private camPreview: CameraPreviewController | null = null
  @State private cameraError: string = ''
  @State private liveQrResult: string = ''
  private context: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;

  aboutToDisappear(): void {
    this.camPreview?.stop()
  }

  build() {
    Column({ space: 10 }) {
      // QRCode(this.qrCodeValue)
      //   .width(200)
      //   .height(200)
      //   .backgroundColor("#00ffffff")

      // Text(this.decodedText)

      // 实时扫码结果
      Text(this.liveQrResult)

      // Button('Test Decode')
      //   .onClick(() =>
      //   this.decodedText = testQrDecode(this.qrCodeValue, this.qrCodeWidth, this.qrCodeHeight)
      //   )

      Column() {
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
              this.camPreview.setQrCallback((text: string) => {
                this.liveQrResult = text
              })
              await this.camPreview.start(this.surfaceId)

              this.cameraError = ''
            } catch (e) {
              this.cameraError = String(e)
            }
          })
          .width("100%")
          .height(480)
          .margin({ left: 45 })
      }
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
      .width("100%")
    }
    .width('100%')
    .margin({ top: 5 })
  }
}
