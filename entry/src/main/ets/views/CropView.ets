import { promptAction } from '@kit.ArkUI';
import { C } from '../common/Theme';
import { CropStage } from '../model/Crop';
import { Device } from '../model/Device';
import { StateStore } from '../service/StateStore';
import { StatsService } from '../service/StatsService';
import { SectionHeader } from '../components/Common';

@Component
export struct CropView {
  @ObjectLink store: StateStore;
  now: number = 0;

  private zoneActive(zone: string): number {
    let n: number = 0;
    for (let i = 0; i < this.store.devices.length; i++) {
      const d: Device = this.store.devices[i];
      if (d.zone === zone && d.on) {
        n++;
      }
    }
    return n;
  }

  private zoneTotal(zone: string): number {
    let n: number = 0;
    for (let i = 0; i < this.store.devices.length; i++) {
      if (this.store.devices[i].zone === zone) {
        n++;
      }
    }
    return n;
  }

  build() {
    Scroll() {
      Column({ space: 16 }) {
        Column({ space: 4 }) {
          Text('作物管理')
            .fontSize(23)
            .fontWeight(FontWeight.Bold)
            .fontColor(C.text)
          Text('批次信息、生育期与阶段目标')
            .fontSize(11)
            .fontColor(C.faint)
        }
        .alignItems(HorizontalAlign.Start)
        .width('100%')

        // 批次卡
        Column({ space: 14 }) {
          Row() {
            Column({ space: 5 }) {
              Text(this.store.crop.variety)
                .fontSize(20)
                .fontWeight(FontWeight.Bold)
                .fontColor(C.text)
              Text('定植 ' + this.store.crop.dayAge(this.now).toString() + ' 天 · ' +
                this.store.crop.area.toString() + ' m² · ' + this.store.crop.stageName())
                .fontSize(11)
                .fontColor(C.sub)
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)

            Column({ space: 1 }) {
              Text(StatsService.suitability(this.store.env, this.store.crop).toString())
                .fontSize(28)
                .fontWeight(FontWeight.Bold)
                .fontColor(C.green)
              Text(StatsService.suitabilityLabel(StatsService.suitability(this.store.env, this.store.crop)))
                .fontSize(10)
                .fontColor(C.faint)
            }
            .alignItems(HorizontalAlign.End)
          }
          .width('100%')

          Column({ space: 6 }) {
            Row() {
              Text('生长进度')
                .fontSize(11)
                .fontColor(C.sub)
              Blank()
              Text(Math.round(this.store.crop.progress * 100).toString() + '%')
                .fontSize(11)
                .fontColor(C.leaf)
            }
            .width('100%')
            Stack({ alignContent: Alignment.Start }) {
              Row()
                .width('100%')
                .height(7)
                .borderRadius(7)
                .backgroundColor('#23392C')
              Row()
                .width((this.store.crop.progress * 100).toString() + '%')
                .height(7)
                .borderRadius(7)
                .linearGradient({
                  angle: 90,
                  colors: [[C.green, 0.0], [C.leaf, 1.0]]
                })
            }
            .width('100%')
            .height(7)
          }
          .width('100%')

          Row({ space: 10 }) {
            Column({ space: 3 }) {
              Text('目标温度')
                .fontSize(10)
                .fontColor(C.faint)
              Text(this.store.crop.targetTemp.toString() + '°C')
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor(C.text)
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
            .padding(12)
            .backgroundColor('#1B3026')
            .borderRadius(14)

            Column({ space: 3 }) {
              Text('目标湿度')
                .fontSize(10)
                .fontColor(C.faint)
              Text(this.store.crop.targetHumidity.toString() + '%')
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor(C.text)
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
            .padding(12)
            .backgroundColor('#1B3026')
            .borderRadius(14)
          }
          .width('100%')
        }
        .width('100%')
        .padding(18)
        .backgroundColor(C.card)
        .borderRadius(22)
        .border({ width: 1, color: C.line })

        // 生育期切换
        Column({ space: 14 }) {
          SectionHeader({ title: '生育期', sub: '切换后目标温湿度与阶段规则同步生效' })

          Row() {
            ForEach(CropStage.stageNames, (name: string, index: number) => {
              Column({ space: 6 }) {
                Text((index + 1).toString())
                  .fontSize(13)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(this.store.crop.stage === index ? '#06130D' : C.sub)
                  .width(30)
                  .height(30)
                  .textAlign(TextAlign.Center)
                  .backgroundColor(this.store.crop.stage === index ? C.green : '#1B3026')
                  .borderRadius(15)
                Text(name)
                  .fontSize(10)
                  .fontColor(this.store.crop.stage === index ? C.text : C.faint)
              }
              .layoutWeight(1)
              .onClick(() => {
                this.store.setStage(index);
                promptAction.showToast({ message: '已切换为「' + name + '」' });
              })
            }, (name: string) => name)
          }
          .width('100%')

          Text(CropStage.tip(this.store.crop.stage))
            .fontSize(12)
            .fontColor(C.sub)
            .lineHeight(19)
            .padding(12)
            .width('100%')
            .backgroundColor('#152A1F')
            .borderRadius(12)
        }
        .width('100%')
        .padding(16)
        .backgroundColor(C.card)
        .borderRadius(22)
        .border({ width: 1, color: C.line })

        // 棚区
        Column({ space: 12 }) {
          SectionHeader({ title: '棚区状态', sub: 'A 区育苗，B 区栽培' })

          Row({ space: 12 }) {
            Column({ space: 5 }) {
              Text('A 区 · 育苗')
                .fontSize(13)
                .fontWeight(FontWeight.Medium)
                .fontColor(C.text)
              Text(this.zoneActive('A 区').toString() + ' / ' + this.zoneTotal('A 区').toString() + ' 台运行')
                .fontSize(11)
                .fontColor(C.faint)
              Text('土壤 ' + Math.round(this.store.env.soilMoisture).toString() + '%')
                .fontSize(10)
                .fontColor(C.leaf)
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
            .padding(14)
            .backgroundColor(C.card)
            .borderRadius(16)
            .border({ width: 1, color: C.line })

            Column({ space: 5 }) {
              Text('公共设备')
                .fontSize(13)
                .fontWeight(FontWeight.Medium)
                .fontColor(C.text)
              Text(this.zoneActive('公共').toString() + ' / ' + this.zoneTotal('公共').toString() + ' 台运行')
                .fontSize(11)
                .fontColor(C.faint)
              Text('遮阳 ' + Math.round(this.store.env.light / 1000).toString() + 'k lux')
                .fontSize(10)
                .fontColor(C.amber)
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
            .padding(14)
            .backgroundColor(C.card)
            .borderRadius(16)
            .border({ width: 1, color: C.line })
          }
          .width('100%')
        }
        .width('100%')

        // 阶段建议
        Column({ space: 8 }) {
          SectionHeader({ title: '阶段管理建议' })
          Text('· 开花坐果期湿度高于 82% 时，花期防病规则会自动加强通风。')
            .fontSize(11)
            .fontColor(C.sub)
          Text('· 灌溉后土壤含水率超过 58%，灌溉停止规则会自动关阀。')
            .fontSize(11)
            .fontColor(C.sub)
          Text('· 夜间低于 21°C 时，夜间保温规则会加温并放下遮阳帘。')
            .fontSize(11)
            .fontColor(C.sub)
        }
        .width('100%')
        .padding(16)
        .backgroundColor(C.card)
        .borderRadius(22)
        .border({ width: 1, color: C.line })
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

