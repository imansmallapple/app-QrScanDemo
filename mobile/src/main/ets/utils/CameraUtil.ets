import camera from '@ohos.multimedia.camera'
import image from '@ohos.multimedia.image'
import abilityAccessCtrl, { Permissions } from '@ohos.abilityAccessCtrl'
import common from '@ohos.app.ability.common'
import { decodeQr } from 'shared_library'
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
  // Frame skipping: perform OpenCV detection and ZXing decoding only every detectFrameInterval-th frame
  private frameIndex: number = 0
  private readonly detectFrameInterval: number = 3

  // Throttling parameters for OpenCV detection + ZXing decoding
  private lastDecodeTime: number = 0
  // Minimum time interval between two actual ZXing decodes to avoid overheating from frequent decoding
  private readonly decodeIntervalMs: number = 800
  // Number of consecutive frames with QR detected before triggering a decode, used to filter jitter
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

    // Create an ImageReceiver to pull frame data from the camera preview stream for QR analysis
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

    // Listen to preview frames: first use OpenCV to check for QR codes, then decode with ZXing when needed
    this.imageReceiver.on('imageArrival', async () => {
      if (this.decoding || !this.imageReceiver) {
        return
      }

      this.decoding = true
      try {
        const imageData: image.Image = await this.imageReceiver.readNextImage()

        // Frame skipping: only run detection and decoding every detectFrameInterval-th frame; drop other frames to reduce CPU load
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
          // If native detection fails, fall back to the old logic: decode directly with ZXing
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