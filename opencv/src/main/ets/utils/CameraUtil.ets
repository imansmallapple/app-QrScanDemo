import camera from '@ohos.multimedia.camera'
import image from '@ohos.multimedia.image'
import abilityAccessCtrl, { Permissions } from '@ohos.abilityAccessCtrl'
import common from '@ohos.app.ability.common'
import { decodeQr } from './QRBarCodeUtil'
import nativeCv from 'libentry.so'

interface QrPoint {
  x: number;
  y: number;
}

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
  private detectCallback: ((hasQr: boolean, points: QrPoint[], frameWidth: number, frameHeight: number) => void) | null = null
  private frameWidth: number = 0
  private frameHeight: number = 0
  // 跳帧检测：只在每 detectFrameInterval 帧上做一次 OpenCV 检测和 ZXing 解码
  private frameIndex: number = 0
  private readonly detectFrameInterval: number = 3

  // 使用 OpenCV 做检测 + ZXing 解码 的节流参数
  private lastDecodeTime: number = 0
  // 两次真正 ZXing 解码之间的最小时间间隔，避免频繁解码导致发热
  private readonly decodeIntervalMs: number = 800
  // 需要连续检测到多少帧二维码后才触发一次解码，用来过滤抖动
  private detectStableCount: number = 0
  private readonly detectStableThreshold: number = 3

  constructor(ctx: common.Context) {
    this.ctx = ctx
    this.manager = camera.getCameraManager(ctx)
  }

  setQrCallback(cb: (text: string) => void): void {
    this.qrCallback = cb
  }

  // Report whether OpenCV sees a QR candidate in the current frame and its bounding points
  // also passes the frame width/height for coordinate scaling on the UI side
  setDetectCallback(cb: (hasQr: boolean, points: QrPoint[], frameWidth: number, frameHeight: number) => void): void {
    this.detectCallback = cb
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

    // Record the frame size used for preview and ImageReceiver
    this.frameWidth = profile.size.width
    this.frameHeight = profile.size.height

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

    // 监听相机预览帧：先用 OpenCV 检测是否存在二维码，再按需用 ZXing 解码
    this.imageReceiver.on('imageArrival', async () => {
      if (this.decoding || !this.imageReceiver) {
        return
      }

      this.decoding = true
      try {
        const imageData: image.Image = await this.imageReceiver.readNextImage()

        // 跳帧：只在每 detectFrameInterval 帧上做一次检测和解码，其余帧直接丢弃以降低 CPU 负载
        this.frameIndex++
        if (this.frameIndex % this.detectFrameInterval !== 0) {
          await imageData.release()
          return
        }
        const component: image.Component = await imageData.getComponent(4)
        const buffer: ArrayBuffer = component.byteBuffer

        const width: number = imageData.size.width
        const height: number = imageData.size.height
        const pixels: Uint8ClampedArray = new Uint8ClampedArray(buffer)

        let hasQr: boolean = false
        let points: QrPoint[] = []
        try {
          const detectResult = nativeCv.detectQr(buffer, width, height)
          hasQr = detectResult.hasQr
          points = detectResult.points as QrPoint[]
        } catch (e) {
          // 如果 native 检测异常，退回到旧逻辑：直接 ZXing 解码
          hasQr = true
          points = []
        }

        if (this.detectCallback) {
          this.detectCallback(hasQr, points, width, height)
        }

        if (hasQr) {
          this.detectStableCount++
        } else {
          this.detectStableCount = 0
        }

        const now: number = Date.now()
        const canDecodeByTime: boolean = (now - this.lastDecodeTime) >= this.decodeIntervalMs
        const canDecodeByStable: boolean = this.detectStableCount >= this.detectStableThreshold

        if (hasQr && canDecodeByTime && canDecodeByStable) {
          const text: string = decodeQr(pixels, width, height)
          if (text && text !== 'qr code not detected!' && this.qrCallback) {
            this.lastDecodeTime = now
            this.qrCallback(text)
          }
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