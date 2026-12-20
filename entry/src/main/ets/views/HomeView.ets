import { promptAction } from '@kit.ArkUI';
import { AppMeta, C } from '../common/Theme';
import { TimeUtil } from '../common/TimeUtil';
import { DeviceCard } from '../components/DeviceCard';
import { Device } from '../model/Device';
import { EnvRing, EventRow } from '../components/Indicators';
import { SectionHeader, Tag } from '../components/Common';
import { StateStore } from '../service/StateStore';
import { StatsService } from '../service/StatsService';
import { AppEvent, EventKind } from '../model/History';
import { Scene } from '../model/Scene';

@Component
export struct HomeView {
  @ObjectLink store: StateStore;
  now: number = 0;
  onOpenDevice: (id: string) => void = () => {
  };

  private weatherText(): string {
    if (this.store.weather === 'cloudy') {
      return '多云';
    }
    if (this.store.weather === 'rainy') {
      return '阴雨';
    }
    return '晴';
  }

  private weatherIcon(): string {
    if (this.store.weather === 'cloudy') {
      return '⛅';
    }
    if (this.store.weather === 'rainy') {
      return '🌧️';
    }
    return '☀️';
  }

  private activeCount(): number {
    let n: number = 0;
    for (let i = 0; i < this.store.devices.length; i++) {
      if (this.store.devices[i].on) {
        n++;
      }
    }
    return n;
  }

  private alarm(): AppEvent | null {
    for (let i = 0; i < this.store.events.length; i++) {
      const e: AppEvent = this.store.events[i];
      if (e.kind === EventKind.ALERT && this.now - e.ts < 600000) {
        return e;
      }
    }
    return null;
  }

  private tempPct(): number {
    return Math.max(2, Math.min(100, (this.store.env.temperature - 5) / 35 * 100));
  }

  private humPct(): number {
    return Math.max(2, Math.min(100, this.store.env.humidity));
  }

  private lightPct(): number {
    return Math.max(2, Math.min(100, this.store.env.light / 100000 * 100));
  }

  private co2Pct(): number {
    return Math.max(2, Math.min(100, (this.store.env.co2 - 350) / 1650 * 100));
  }

  private soilPct(): number {
    return Math.max(2, Math.min(100, this.store.env.soilMoisture));
  }

  private soilTempPct(): number {
    return Math.max(2, Math.min(100, (this.store.env.soilTemp - 5) / 35 * 100));
  }

  build() {
    Scroll() {
      Column({ space: 16 }) {
        // 顶部问候
        Row() {
          Column({ space: 4 }) {
            Text(TimeUtil.greeting(new Date(this.now).getHours()) + '，李想')
              .fontSize(23)
              .fontWeight(FontWeight.Bold)
              .fontColor(C.text)
            Text(TimeUtil.dateLabel(this.now) + ' · ' + AppMeta.greenhouse)
              .fontSize(11)
              .fontColor(C.faint)
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)

          Column({ space: 2 }) {
            Text(this.weatherIcon() + ' ' + this.weatherText())
              .fontSize(12)
              .fontColor(C.leaf)
            Text('室外 ' + this.store.env.outsideTemp.toFixed(0) + '°C')
              .fontSize(10)
              .fontColor(C.faint)
          }
          .alignItems(HorizontalAlign.End)
        }
        .width('100%')

        // 作物与适宜度
        Column({ space: 12 }) {
          Row() {
            Column({ space: 5 }) {
              Text(this.store.crop.variety + ' · ' + this.store.crop.stageName())
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor('#062014')
              Text('定植 ' + this.store.crop.dayAge(this.now).toString() + ' 天 · ' +
                this.store.crop.area.toString() + ' m²')
                .fontSize(11)
                .fontColor('#1C4A33')
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)

            Column({ space: 1 }) {
              Text(StatsService.suitability(this.store.env, this.store.crop).toString())
                .fontSize(30)
                .fontWeight(FontWeight.Bold)
                .fontColor('#062014')
              Text(StatsService.suitabilityLabel(StatsService.suitability(this.store.env, this.store.crop)))
                .fontSize(10)
                .fontColor('#1C4A33')
            }
            .alignItems(HorizontalAlign.End)
          }
          .width('100%')

          Row({ space: 10 }) {
            Text('目标 ' + this.store.crop.targetTemp.toString() + '°C / ' +
              this.store.crop.targetHumidity.toString() + '%')
              .fontSize(11)
              .fontColor('#123A28')
              .backgroundColor('#FFFFFF55')
              .borderRadius(20)
              .padding({ left: 10, right: 10, top: 5, bottom: 5 })
            Text('自动模式 ' + (this.store.autoMode ? '运行中' : '已暂停'))
              .fontSize(11)
              .fontColor('#123A28')
              .backgroundColor('#FFFFFF55')
              .borderRadius(20)
              .padding({ left: 10, right: 10, top: 5, bottom: 5 })
            Blank()
            Text('')
              .fontSize(11)
              .fontColor('#062014')
          }
          .width('100%')
        }
        .width('100%')
        .padding(18)
        .borderRadius(24)
        .linearGradient({
          angle: 135,
          colors: [['#8CF0B4', 0.0], ['#4ADE80', 0.62], ['#22B573', 1.0]]
        })

        // 告警
        if (this.alarm() !== null) {
          Row({ space: 10 }) {
            Text('⚠️')
              .fontSize(16)
            Column({ space: 2 }) {
              Text((this.alarm() as AppEvent).title)
                .fontSize(13)
                .fontWeight(FontWeight.Medium)
                .fontColor(C.red)
              Text((this.alarm() as AppEvent).detail)
                .fontSize(11)
                .fontColor(C.sub)
                .maxLines(2)
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
          }
          .width('100%')
          .padding(14)
          .backgroundColor('#2A1717')
          .borderRadius(16)
          .border({ width: 1, color: '#7F1D1D' })
        }

        // 环境指标
        Column({ space: 12 }) {
          SectionHeader({
            title: '温室环境',
            sub: '模拟传感器 · 每 3 秒刷新',
            action: this.store.env.weather === 'rainy' ? '阴雨' : '正常'
          })
          Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
            EnvRing({
              label: '空气温度',
              value: this.store.env.temperature.toFixed(1),
              unit: '°C',
              icon: '🌡️',
              color: C.orange,
              percent: this.tempPct()
            })
            EnvRing({
              label: '空气湿度',
              value: Math.round(this.store.env.humidity).toString(),
              unit: '%',
              icon: '💧',
              color: C.cyan,
              percent: this.humPct()
            })
            EnvRing({
              label: '光照',
              value: Math.round(this.store.env.light / 1000).toString(),
              unit: 'k',
              icon: '☀️',
              color: C.amber,
              percent: this.lightPct()
            })
            EnvRing({
              label: 'CO₂',
              value: Math.round(this.store.env.co2).toString(),
              unit: 'ppm',
              icon: '🫧',
              color: C.green,
              percent: this.co2Pct()
            })
            EnvRing({
              label: '土壤含水率',
              value: Math.round(this.store.env.soilMoisture).toString(),
              unit: '%',
              icon: '🌱',
              color: C.leaf,
              percent: this.soilPct()
            })
            EnvRing({
              label: '土壤温度',
              value: this.store.env.soilTemp.toFixed(1),
              unit: '°C',
              icon: '🪴',
              color: C.violet,
              percent: this.soilTempPct()
            })
          }
          .width('100%')
        }
        .width('100%')
        .padding(16)
        .backgroundColor(C.card)
        .borderRadius(22)
        .border({ width: 1, color: C.line })

        // 场景快捷
        Column({ space: 12 }) {
          SectionHeader({
            title: '场景模式',
            sub: '一键批量下发设备状态',
          })
          Scroll() {
            Row({ space: 10 }) {
              ForEach(this.store.scenes, (scene: Scene) => {
                Column({ space: 6 }) {
                  Text(scene.icon)
                    .fontSize(20)
                  Text(scene.name.replace('模式', ''))
                    .fontSize(11)
                    .fontColor(this.store.activeSceneId === scene.id ? '#06130D' : C.sub)
                }
                .width(72)
                .height(70)
                .justifyContent(FlexAlign.Center)
                .backgroundColor(this.store.activeSceneId === scene.id ? scene.color : C.cardSoft)
                .borderRadius(16)
                .border({ width: 1, color: this.store.activeSceneId === scene.id ? scene.color : C.line })
                .onClick(() => {
                  this.store.applyScene(scene.id);
                  promptAction.showToast({ message: '已应用「' + scene.name + '」' });
                })
              }, (scene: Scene) => scene.id)
            }
          }
          .scrollable(ScrollDirection.Horizontal)
          .scrollBar(BarState.Off)
          .width('100%')
        }
        .width('100%')

        // 执行器
        Column({ space: 12 }) {
          Row() {
            Text('执行器')
              .fontSize(18)
              .fontWeight(FontWeight.Bold)
              .fontColor(C.text)
            Blank()
            Text('共 8 台设备')
              .fontSize(11)
              .fontColor(C.green)
          }
          .width('100%')

          Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
            ForEach(this.store.devices, (device: Device) => {
              DeviceCard({
                name: device.name,
                icon: device.icon(),
                typeName: device.typeName(),
                zone: device.zone,
                accent: device.accent(),
                isOn: device.on,
                status: device.statusText(),
                level: device.level,
                supportsLevel: device.supportsLevel(),
                onToggle: (value: boolean) => {
                  this.store.toggleDevice(device.id);
                  promptAction.showToast({ message: device.name + (value ? ' 已开启' : ' 已关闭') });
                },
                onOpen: () => this.onOpenDevice(device.id)
              })
            }, (device: Device) => device.id)
          }
          .width('100%')
        }
        .width('100%')

        // 自动化时间线
        Column({ space: 14 }) {
          SectionHeader({
            title: '自动化动态',
            sub: '最近 3 条事件',
          })
          ForEach(this.store.events.slice(0, 3), (event: AppEvent) => {
            EventRow({
              icon: event.icon(),
              title: event.title,
              detail: event.detail,
              time: TimeUtil.ago(event.ts, this.now),
              color: event.color()
            })
          }, (event: AppEvent) => event.id)
        }
        .width('100%')
        .padding(16)
        .backgroundColor(C.card)
        .borderRadius(22)
        .border({ width: 1, color: C.line })

        Text(AppMeta.slogan)
          .fontSize(10)
          .fontColor(C.faint)
          .margin({ top: 4, bottom: 8 })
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




