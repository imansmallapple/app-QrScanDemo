declare module 'libentry.so' {
  import resourceManager from '@ohos.resourceManager';

  export interface PixelInfo {
    rows: number;
    cols: number;
    buffSize: number;
    byteBuffer: ArrayBuffer;
  }

  const mod: {
    add(a: number, b: number): number;
    img2Gray(resmgr: resourceManager.ResourceManager, path: string, file: string): PixelInfo;
  };

  export default mod;
}
