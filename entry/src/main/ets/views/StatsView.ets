import { C } from '../common/Theme';
import { EnergyDay, EventKind } from '../model/History';
import { StateStore } from '../service/StateStore';
import { DeviceRank, RuleRank, StatsService } from '../service/StatsService';
import { SectionHeader, Tag } from '../components/Common';

@Component
export struct StatsView {
  @ObjectLink store: StateStore;
  @State byWater: boolean = false;

  private maxValue(): number {
    const values: number[] = this.store.energy.map((d: EnergyDay): number => this.byWater ? d.waterL : d.kwh);
    return StatsService.chartMax(values);
  }

  private todayValue(): number {
    return this.byWater ? StatsService.totalWater(this.store.devices) : StatsService.totalKwh(this.store.devices);
  }

  private yesterday(): number {
    if (this.store.energy.length < 2) {
      return 0;
    }
    const item: EnergyDay = this.store.energy[this.store.energy.length - 2];
    return this.byWater ? item.waterL : item.kwh;
  }

  private waterOf(id: string): number {
    const d = this.store.deviceById(id);
    return d === null ? 0 : d.todayWaterL;
  }

  private kwhOf(id: string): number {
    const d = this.store.deviceById(id);
    return d === null ? 0 : d.todayKwh;
  }

  private deltaText(): string {
    const diff: number = this.todayValue() - this.yesterday();
    if (Math.abs(diff) < 0.01) {
      return '与昨日持平';
    }
    return (diff > 0 ? '比昨日多 ' : '比昨日少 ') + Math.abs(diff).toFixed(1);
  }

  build() {
    Scroll() {
      Column({ space: 16 }) {
        Row() {
          Column({ space: 4 }) {
            Text('统计分析')
              .fontSize(23)
              .fontWeight(FontWeight.Bold)
              .fontColor(C.text)
            Text('资源消耗与自动化效果')
              .fontSize(11)
              .fontColor(C.faint)
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)

          Row() {
            Text('用电')
              .fontSize(11)
              .fontColor(!this.byWater ? '#06130D' : C.sub)
              .backgroundColor(!this.byWater ? C.green : C.card)
              .padding({ left: 12, right: 12, top: 6, bottom: 6 })
              .borderRadius(16)
              .onClick(() => this.byWater = false)
            Text('用水')
              .fontSize(11)
              .fontColor(this.byWater ? '#06130D' : C.sub)
              .backgroundColor(this.byWater ? C.cyan : C.card)
              .padding({ left: 12, right: 12, top: 6, bottom: 6 })
              .borderRadius(16)
              .onClick(() => this.byWater = true)
          }
          .backgroundColor(C.card)
          .borderRadius(18)
          .padding(3)
        }
        .width('100%')

        // 今日总量
        Column({ space: 8 }) {
          Row() {
            Text(this.byWater ? '今日用水' : '今日用电')
              .fontSize(12)
              .fontColor(C.sub)
            Blank()
            Text(this.deltaText())
              .fontSize(11)
              .fontColor(C.faint)
          }
          .width('100%')
          Row({ space: 4 }) {
            Text(this.todayValue().toFixed(1))
              .fontSize(38)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.byWater ? C.cyan : C.green)
            Text(this.byWater ? 'L' : 'kWh')
              .fontSize(13)
              .fontColor(C.sub)
              .margin({ top: 16 })
          }
          .width('100%')
          .alignItems(VerticalAlign.Bottom)

          Row({ space: 6 }) {
            Text('灌溉 ' + this.waterOf('irrigation').toFixed(0) + 'L')
              .fontSize(10)
              .fontColor(C.faint)
            Text('·')
              .fontSize(10)
              .fontColor(C.faint)
            Text('加热 ' + this.kwhOf('heater').toFixed(2) + 'kWh')
              .fontSize(10)
              .fontColor(C.faint)
          }
          .width('100%')
        }
        .width('100%')
        .padding(18)
        .backgroundColor(C.card)
        .borderRadius(22)
        .border({ width: 1, color: C.line })

        // 7 日柱状图
        Column({ space: 14 }) {
          SectionHeader({ title: this.byWater ? '7 日用水' : '7 日用电', sub: '单位：' + (this.byWater ? 'L' : 'kWh') })
          Row() {
            ForEach(this.store.energy, (day: EnergyDay, index: number) => {
              Column({ space: 5 }) {
                Text((this.byWater ? day.waterL : day.kwh).toFixed(this.byWater ? 0 : 1))
                  .fontSize(8)
                  .fontColor(this.byWater ? C.cyan : C.green)
                  .maxLines(1)
                Stack({ alignContent: Alignment.Bottom }) {
                  Column()
                    .width(16)
                    .height(8 + (this.byWater ? day.waterL : day.kwh) / this.maxValue() * 86)
                    .borderRadius(6)
                    .backgroundColor(index === this.store.energy.length - 1
                      ? (this.byWater ? C.cyan : C.green)
                      : '#2C4A37')
                }
                .height(96)
                .width('100%')
                Text(day.label)
                  .fontSize(8)
                  .fontColor(C.faint)
              }
              .layoutWeight(1)
            }, (day: EnergyDay) => day.label)
          }
          .width('100%')
          .alignItems(VerticalAlign.Bottom)
        }
        .width('100%')
        .padding(16)
        .backgroundColor(C.card)
        .borderRadius(22)
        .border({ width: 1, color: C.line })

        // 设备排名
        Column({ space: 14 }) {
          SectionHeader({ title: '设备排名', sub: this.byWater ? '按今日用水量' : '按今日用电量' })
          ForEach(StatsService.rank(this.store.devices, this.byWater).slice(0, 5), (item: DeviceRank) => {
            Column({ space: 5 }) {
              Row() {
                Text(item.icon + '  ' + item.name)
                  .fontSize(12)
                  .fontColor(C.text)
                Blank()
                Text((this.byWater ? item.waterL.toFixed(0) + ' L' : item.kwh.toFixed(2) + ' kWh'))
                  .fontSize(10)
                  .fontColor(C.faint)
              }
              .width('100%')
              Stack({ alignContent: Alignment.Start }) {
                Row()
                  .width('100%')
                  .height(5)
                  .borderRadius(5)
                  .backgroundColor('#23392C')
                Row()
                  .width(Math.max(2, Math.min(100, item.pct)).toString() + '%')
                  .height(5)
                  .borderRadius(5)
                  .backgroundColor(this.byWater ? C.cyan : C.green)
              }
              .width('100%')
              .height(5)
            }
            .width('100%')
            .margin({ bottom: 4 })
          }, (item: DeviceRank) => item.name)
        }
        .width('100%')
        .padding(16)
        .backgroundColor(C.card)
        .borderRadius(22)
        .border({ width: 1, color: C.line })

        // 规则排名 + 告警
        Column({ space: 12 }) {
          SectionHeader({ title: '自动化效果', sub: '累计触发次数' })
          if (StatsService.ruleRank(this.store.rules).length === 0) {
            Text('还没有规则触发记录，切换到“规则”页开启自动模式试试。')
              .fontSize(11)
              .fontColor(C.faint)
          } else {
            ForEach(StatsService.ruleRank(this.store.rules).slice(0, 4), (item: RuleRank) => {
              Row() {
                Text(item.name)
                  .fontSize(12)
                  .fontColor(C.text)
                  .layoutWeight(1)
                Text('P' + item.priority.toString())
                  .fontSize(9)
                  .fontColor(C.amber)
                  .margin({ right: 8 })
                Text(item.count.toString() + ' 次')
                  .fontSize(11)
                  .fontColor(C.leaf)
              }
              .width('100%')
            }, (item: RuleRank) => item.name)
          }

          Row() {
            Text('累计告警')
              .fontSize(11)
              .fontColor(C.faint)
            Blank()
            Text(this.store.alarmCount.toString() + ' 条')
              .fontSize(11)
              .fontColor(C.red)
          }
          .width('100%')
          .padding({ top: 6 })
        }
        .width('100%')
        .padding(16)
        .backgroundColor(C.card)
        .borderRadius(22)
        .border({ width: 1, color: C.line })

        Text(StatsService.insight(this.store.devices, this.store.env, this.store.crop))
          .fontSize(11)
          .fontColor(C.sub)
          .lineHeight(18)
          .padding(14)
          .width('100%')
          .backgroundColor('#12241A')
          .borderRadius(14)
      }
      .width('100%')
      .padding({ left: 18, right: 18, bottom: 20 })
    }
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
    .width('100%')
    .height('100%')
    .align(Alignment.Top)
  }
}

