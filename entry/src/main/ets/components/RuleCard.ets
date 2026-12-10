import { C } from '../common/Theme';

@Component
export struct RuleCard {
  name: string = '';
  description: string = '';
  conditionText: string = '';
  ruleEnabled: boolean = true;
  priority: number = 50;
  lastText: string = '';
  matched: boolean = false;
  onToggle: (isOn: boolean) => void = () => {
  };
  onOpen: () => void = () => {
  };

  build() {
    Row({ space: 10 }) {
      Column({ space: 8 }) {
        Row({ space: 8 }) {
          Text(this.name)
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.ruleEnabled ? C.text : C.faint)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Text('P' + this.priority.toString())
            .fontSize(9)
            .fontColor(C.amber)
            .backgroundColor('#2A2416')
            .borderRadius(6)
            .padding({ left: 5, right: 5, top: 2, bottom: 2 })
        }
        .width('100%')

        Text(this.conditionText)
          .fontSize(11)
          .fontColor(C.sub)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })

        Row({ space: 6 }) {
          Text('●')
            .fontSize(8)
            .fontColor(this.matched && this.ruleEnabled ? C.green : C.faint)
          Text(this.matched && this.ruleEnabled ? '条件满足' : (this.ruleEnabled ? '待触发' : '已停用'))
            .fontSize(10)
            .fontColor(this.matched && this.ruleEnabled ? C.green : C.faint)
          Text('·')
            .fontSize(10)
            .fontColor(C.faint)
          Text(this.lastText)
            .fontSize(10)
            .fontColor(C.faint)
            .layoutWeight(1)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .width('100%')
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      .onClick(() => this.onOpen())

      Toggle({ type: ToggleType.Switch, isOn: this.ruleEnabled })
        .selectedColor(C.green)
        .switchPointColor('#FFFFFF')
        .width(40)
        .height(22)
        .onChange((value: boolean) => this.onToggle(value))
    }
    .width('100%')
    .padding(15)
    .backgroundColor(this.ruleEnabled ? C.card : '#111E17')
    .borderRadius(18)
    .border({ width: 1, color: this.matched && this.ruleEnabled ? C.green + '3D' : C.line })
  }
}

