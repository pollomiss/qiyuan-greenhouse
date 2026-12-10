import { C } from '../common/Theme';

/** 环境指标环 */
@Component
export struct EnvRing {
  label: string = '';
  value: string = '';
  unit: string = '';
  icon: string = '';
  color: string = C.green;
  percent: number = 0;

  build() {
    Column({ space: 6 }) {
      Stack({ alignContent: Alignment.Center }) {
        Progress({ value: this.percent, total: 100, type: ProgressType.Ring })
          .width(70)
          .height(70)
          .color(this.color)
          .backgroundColor('#23392C')
          .style({ strokeWidth: 6, enableSmoothEffect: true })

        Column({ space: 0 }) {
          Text(this.icon)
            .fontSize(12)
          Row({ space: 1 }) {
            Text(this.value)
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor(C.text)
            Text(this.unit)
              .fontSize(8)
              .fontColor(C.sub)
              .margin({ top: 4 })
          }
        }
      }

      Text(this.label)
        .fontSize(10)
        .fontColor(C.sub)
    }
    .width('33.3%')
    .margin({ bottom: 12 })
  }
}

@Component
export struct StatBar {
  label: string = '';
  icon: string = '';
  valueText: string = '';
  percent: number = 0;
  color: string = C.green;

  build() {
    Column({ space: 7 }) {
      Row() {
        Text(this.icon + '  ' + this.label)
          .fontSize(13)
          .fontColor(C.text)
          .layoutWeight(1)
        Text(this.valueText)
          .fontSize(12)
          .fontColor(C.sub)
      }
      .width('100%')

      Stack({ alignContent: Alignment.Start }) {
        Row()
          .width('100%')
          .height(6)
          .borderRadius(6)
          .backgroundColor('#23392C')
        Row()
          .width(Math.max(2, Math.min(100, this.percent)).toString() + '%')
          .height(6)
          .borderRadius(6)
          .backgroundColor(this.color)
      }
      .width('100%')
      .height(6)
    }
    .width('100%')
  }
}

@Component
export struct EventRow {
  icon: string = '';
  title: string = '';
  detail: string = '';
  time: string = '';
  color: string = C.sub;

  build() {
    Row({ space: 12 }) {
      Text(this.icon)
        .fontSize(15)
        .width(34)
        .height(34)
        .textAlign(TextAlign.Center)
        .backgroundColor('#1B3026')
        .borderRadius(12)

      Column({ space: 3 }) {
        Text(this.title)
          .fontSize(13)
          .fontColor(C.text)
          .fontWeight(FontWeight.Medium)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(this.detail)
          .fontSize(11)
          .fontColor(C.faint)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      Text(this.time)
        .fontSize(10)
        .fontColor(C.faint)
    }
    .width('100%')
    .alignItems(VerticalAlign.Top)
  }
}
