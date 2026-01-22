import camera from '@ohos.multimedia.camera'
import image from '@ohos.multimedia.image'
import abilityAccessCtrl, { Permissions } from '@ohos.abilityAccessCtrl'
import common from '@ohos.app.ability.common'
import { decodeQr } from './QRBarCodeUtil'

async function requestCameraPermission(ctx: common.Context): Promise<boolean> {
  const atManager = abilityAccessCtrl.createAtManager()
  const permissions: Permissions[] = ['ohos.permission.CAMERA']
  const res = await atManager.requestPermissionsFromUser(ctx, permissions)
  return res.authResults.length > 0 && res.authResults[0] === 0
}

class CameraPreviewController {
  private ctx: common.Context
  private manager: camera.CameraManager
  private input: camera.CameraInput | null = null
  private session: camera.CaptureSession | null = null
  private previewOutput: camera.PreviewOutput | null = null
  private scanOutput: camera.PreviewOutput | null = null
  private imageReceiver: image.ImageReceiver | null = null
  private decoding: boolean = false
  private qrCallback: ((text: string) => void) | null = null

  constructor(ctx: common.Context) {
    this.ctx = ctx
    this.manager = camera.getCameraManager(ctx)
  }

  setQrCallback(cb: (text: string) => void): void {
    this.qrCallback = cb
  }

  async start(surfaceId: string): Promise<void> {
    const devices: camera.CameraDevice[] = this.manager.getSupportedCameras()
    if (devices.length === 0) {
      throw new Error('No camera device')
    }

    const device: camera.CameraDevice = devices[0]
    const caps: camera.CameraOutputCapability = this.manager.getSupportedOutputCapability(device)
    if (caps.previewProfiles.length === 0) {
      throw new Error('No preview profile')
    }

    const profile: camera.Profile = caps.previewProfiles[0]

    this.input = await this.manager.createCameraInput(device)
    await this.input.open()

    this.previewOutput = this.manager.createPreviewOutput(profile, surfaceId)

    // 创建一个 ImageReceiver 用于从相机预览流中获取帧数据做二维码解析
    this.imageReceiver = image.createImageReceiver(
      profile.size.width,
      profile.size.height,
      2000,
      8
    )
    const recvSurfaceId = await this.imageReceiver.getReceivingSurfaceId()
    this.scanOutput = this.manager.createPreviewOutput(profile, recvSurfaceId)

    this.session = this.manager.createCaptureSession()
    this.session.beginConfig()
    this.session.addInput(this.input)
    this.session.addOutput(this.previewOutput)
    this.session.addOutput(this.scanOutput)
    await this.session.commitConfig()
    await this.session.start()

    // 监听相机预览帧并尝试解析二维码
    this.imageReceiver.on('imageArrival', async () => {
      if (this.decoding || !this.imageReceiver) {
        return
      }

      this.decoding = true
      try {
        const imageData: image.Image = await this.imageReceiver.readNextImage()
        const component: image.Component = await imageData.getComponent(4)
        const buffer: ArrayBuffer = component.byteBuffer

        const width: number = imageData.size.width
        const height: number = imageData.size.height
        const pixels: Uint8ClampedArray = new Uint8ClampedArray(buffer)

        const text: string = decodeQr(pixels, width, height)
        if (text && text !== 'qr code not detected!' && this.qrCallback) {
          this.qrCallback(text)
        }

        await imageData.release()
      } catch (e) {
        // ignore single frame failures
      } finally {
        this.decoding = false
      }
    })
  }

  async stop(): Promise<void> {
    if (this.session !== null) {
      await this.session.stop()
      this.session = null
    }
    if (this.input !== null) {
      await this.input.close()
      this.input = null
    }
    this.previewOutput = null
    this.scanOutput = null
    this.imageReceiver = null
  }
}

export { CameraPreviewController, requestCameraPermission }