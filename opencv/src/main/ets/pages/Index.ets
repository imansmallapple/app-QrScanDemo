import {
  CameraPreviewController,
  requestCameraPermission,
} from 'shared_library'
import { abilityAccessCtrl, common, Permissions } from '@kit.AbilityKit';
import Log from '../utils/Log';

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
  private context: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
  private atManager: abilityAccessCtrl.AtManager | null = null;

  aboutToDisappear(): void {
    this.camPreview?.stop()
  }

  aboutToAppear(): void {
    this.atManager = abilityAccessCtrl.createAtManager();
    this.requestPermissionsAndStart();
  }

  async requestPermissionsAndStart(): Promise<void> {
    const perms: Permissions[] = ['ohos.permission.CAMERA'];
    try {
      if (this.atManager && this.context) {
        const result = await this.atManager.requestPermissionsFromUser(this.context, perms);
        Log.info('permission request result: ' + JSON.stringify(result));
        // 简单检查授权状态（生产请详判每个权限）
      }
    } catch (err) {
      console.warn('permission request failed: ' + JSON.stringify(err));
    }
  }

  build() {
    Column({ space: 10 }) {
      Text(this.liveQrResult)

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
