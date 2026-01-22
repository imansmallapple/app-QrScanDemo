@Entry
@Component
struct QRCodeExample {
  @State qrCodeValue: string = 'hello world';

  build() {
    Column({ space: 10 }) {
      QRCode(this.qrCodeValue)
        .width('70%')
        .aspectRatio(1)
        .backgroundColor("#ffffffff")
    }
    .width('100%')
    .height('100%')
    .backgroundColor("#ffffffff")
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .padding({ left: 12, right: 12 })
  }
}
