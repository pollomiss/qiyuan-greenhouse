import { C } from '../common/Theme';

@Component
export struct SectionHeader {
  title: string = '';
  sub: string = '';
  action: string = '';
  onAction: () => void = () => {
  };

  build() {
    Row() {
      Column({ space: 3 }) {
        Text(this.title)
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(C.text)
        if (this.sub.length > 0) {
          Text(this.sub)
            .fontSize(12)
            .fontColor(C.faint)
        }
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      if (this.action.length > 0) {
        Text(this.action)
          .fontSize(13)
          .fontColor(C.green)
          .padding({ left: 10, right: 4, top: 6, bottom: 6 })
          .onClick(() => this.onAction())
      }
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
  }
}

@Component
export struct Tag {
  text: string = '';
  color: string = C.green;
  filled: boolean = false;

  build() {
    Text(this.text)
      .fontSize(11)
      .fontColor(this.filled ? '#06130D' : this.color)
      .backgroundColor(this.filled ? this.color : '#1B3026')
      .borderRadius(20)
      .padding({ left: 10, right: 10, top: 5, bottom: 5 })
  }
}
