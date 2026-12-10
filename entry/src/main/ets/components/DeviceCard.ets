import { C } from '../common/Theme';

/** 执行器卡片：开关 + 状态 + 进入调节页 */
@Component
export struct DeviceCard {
  name: string = '';
  icon: string = '';
  typeName: string = '';
  zone: string = '';
  accent: string = C.green;
  isOn: boolean = false;
  status: string = '';
  level: number = 0;
  supportsLevel: boolean = true;
  onToggle: (isOn: boolean) => void = () => {
  };
  onOpen: () => void = () => {
  };

  build() {
    Column({ space: 9 }) {
      Row() {
        Text(this.icon)
          .fontSize(17)
          .width(36)
          .height(36)
          .textAlign(TextAlign.Center)
          .backgroundColor(this.isOn ? this.accent + '26' : '#1E3228')
          .borderRadius(12)

        Blank()

        Toggle({ type: ToggleType.Switch, isOn: this.isOn })
          .selectedColor(this.accent)
          .switchPointColor('#FFFFFF')
          .width(40)
          .height(22)
          .onChange((value: boolean) => this.onToggle(value))
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Column({ space: 3 }) {
        Row({ space: 6 }) {
          Text(this.name)
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(C.text)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Text(this.zone)
            .fontSize(8)
            .fontColor(C.faint)
            .borderRadius(6)
            .backgroundColor('#1B3026')
            .padding({ left: 5, right: 5, top: 2, bottom: 2 })
        }
        Text(this.typeName + ' · ' + (this.isOn ? this.status : '已关闭'))
          .fontSize(10)
          .fontColor(this.isOn ? C.sub : C.faint)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .alignItems(HorizontalAlign.Start)
      .width('100%')

      Row() {
        if (this.supportsLevel) {
          Row()
            .width(Math.max(6, this.isOn ? this.level : 0).toString() + '%')
            .height(3)
            .borderRadius(3)
            .backgroundColor(this.isOn ? this.accent : '#2A4436')
        }
        Blank()
        Text('调节 ›')
          .fontSize(11)
          .fontColor(this.accent)
          .onClick(() => this.onOpen())
      }
      .width('100%')
      .height(14)
      .alignItems(VerticalAlign.Center)
    }
    .width('48.5%')
    .padding(13)
    .margin({ bottom: 12 })
    .backgroundColor(this.isOn ? '#173024' : C.card)
    .borderRadius(18)
    .border({ width: 1, color: this.isOn ? this.accent + '4D' : C.line })
  }
}
