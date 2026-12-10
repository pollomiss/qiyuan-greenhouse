import { C } from '../common/Theme';

@Component
export struct SceneCard {
  name: string = '';
  icon: string = '';
  tagline: string = '';
  summary: string = '';
  color: string = C.green;
  active: boolean = false;
  onApply: () => void = () => {
  };

  build() {
    Row({ space: 14 }) {
      Text(this.icon)
        .fontSize(24)
        .width(54)
        .height(54)
        .textAlign(TextAlign.Center)
        .borderRadius(18)
        .linearGradient({
          angle: 135,
          colors: [[this.color + '40', 0.0], [this.color + '12', 1.0]]
        })

      Column({ space: 5 }) {
        Row({ space: 8 }) {
          Text(this.name)
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor(C.text)
          if (this.active) {
            Text('使用中')
              .fontSize(9)
              .fontColor('#06130D')
              .backgroundColor(this.color)
              .borderRadius(10)
              .padding({ left: 7, right: 7, top: 3, bottom: 3 })
          }
        }

        Text(this.tagline)
          .fontSize(11)
          .fontColor(C.sub)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(this.summary)
          .fontSize(10)
          .fontColor(C.faint)
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      Column({ space: 2 }) {
        Text(this.active ? '已应用' : '应用')
          .fontSize(12)
          .fontColor(this.active ? this.color : C.text)
        Text('›')
          .fontSize(14)
          .fontColor(this.active ? this.color : C.faint)
      }
      .alignItems(HorizontalAlign.End)
    }
    .width('100%')
    .padding(16)
    .backgroundColor(this.active ? '#173024' : C.card)
    .borderRadius(20)
    .border({ width: 1, color: this.active ? this.color + '59' : C.line })
    .onClick(() => this.onApply())
  }
}
