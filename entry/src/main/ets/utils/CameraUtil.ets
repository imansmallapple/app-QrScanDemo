import camera from '@ohos.multimedia.camera'
import abilityAccessCtrl, { Permissions } from '@ohos.abilityAccessCtrl'
import common from '@ohos.app.ability.common'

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

  constructor(ctx: common.Context) {
    this.ctx = ctx
    this.manager = camera.getCameraManager(ctx)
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

    this.session = this.manager.createCaptureSession()
    this.session.beginConfig()
    this.session.addInput(this.input)
    this.session.addOutput(this.previewOutput)
    await this.session.commitConfig()
    await this.session.start()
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
  }
}

export { CameraPreviewController, requestCameraPermission }