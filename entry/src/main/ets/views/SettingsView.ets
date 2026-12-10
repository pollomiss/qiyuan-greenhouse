import { promptAction } from '@kit.ArkUI';
import { AppMeta, C } from '../common/Theme';
import { TimeUtil } from '../common/TimeUtil';
import { StateStore } from '../service/StateStore';
import { SectionHeader } from '../components/Common';

@Component
export struct SettingsView {
  @ObjectLink store: StateStore;
  now: number = 0;

  private savedText(): string {
    if (this.store.lastSavedAt === 0) {
      return '等待首次自动保存';
    }
    return '最近保存 ' + TimeUtil.clock(this.store.lastSavedAt);
  }

  build() {
    Scroll() {
      Column({ space: 16 }) {
        Column({ space: 4 }) {
          Text('设置')
            .fontSize(23)
            .fontWeight(FontWeight.Bold)
            .fontColor(C.text)
          Text('运行策略、仿真条件与数据管理')
            .fontSize(11)
            .fontColor(C.faint)
        }
        .alignItems(HorizontalAlign.Start)
        .width('100%')

        // 自动化
        Column({ space: 14 }) {
          Row() {
            Column({ space: 3 }) {
              Text('自动模式')
                .fontSize(14)
                .fontColor(C.text)
              Text('关闭后仅保留手动控制')
                .fontSize(10)
                .fontColor(C.faint)
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
            Toggle({ type: ToggleType.Switch, isOn: this.store.autoMode })
              .selectedColor(C.green)
              .switchPointColor('#FFFFFF')
              .onChange((value: boolean) => {
                this.store.setAutoMode(value);
                promptAction.showToast({ message: value ? '自动模式已开启' : '自动模式已暂停' });
              })
          }
          .width('100%')

          Divider()
            .color(C.line)

          Column({ space: 8 }) {
            Row() {
              Text('天气条件')
                .fontSize(13)
                .fontColor(C.text)
              Blank()
              Text('影响室外光照与温度')
                .fontSize(10)
                .fontColor(C.faint)
            }
            .width('100%')
            Row({ space: 8 }) {
              this.weatherChip('晴天', 'sunny')
              this.weatherChip('多云', 'cloudy')
              this.weatherChip('阴雨', 'rainy')
            }
            .width('100%')
          }
          .width('100%')

          Column({ space: 8 }) {
            Row() {
              Text('仿真倍速')
                .fontSize(13)
                .fontColor(C.text)
              Blank()
              Text('演示时建议 2×')
                .fontSize(10)
                .fontColor(C.faint)
            }
            .width('100%')
            Row({ space: 8 }) {
              this.speedChip(1)
              this.speedChip(2)
              this.speedChip(4)
            }
            .width('100%')
          }
          .width('100%')
        }
        .width('100%')
        .padding(16)
        .backgroundColor(C.card)
        .borderRadius(22)
        .border({ width: 1, color: C.line })

        // 数据
        Column({ space: 12 }) {
          SectionHeader({ title: '本地数据', sub: this.savedText() })
          Text(this.store.restoreNote.length > 0 ? this.store.restoreNote : '数据保存在本机 Preferences，不上传网络。')
            .fontSize(11)
            .fontColor(C.faint)
            .lineHeight(17)
            .width('100%')

          Row() {
            Column({ space: 2 }) {
              Text('设备与规则')
                .fontSize(12)
                .fontColor(C.text)
              Text('8 台设备 · ' + this.store.rules.length.toString() + ' 条规则 · ' + this.store.scenes.length.toString() + ' 个场景')
                .fontSize(10)
                .fontColor(C.faint)
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
            Text('恢复默认')
              .fontSize(12)
              .fontColor(C.red)
              .padding({ left: 12, right: 4, top: 6, bottom: 6 })
              .onClick(() => {
                AlertDialog.show({
                  title: '恢复默认配置',
                  message: '设备、环境、作物、规则与统计都会重置，且不可撤销。',
                  primaryButton: {
                    value: '取消',
                    action: () => {
                    }
                  },
                  secondaryButton: {
                    value: '确认重置',
                    fontColor: C.red,
                    action: () => {
                      this.store.resetAll();
                      promptAction.showToast({ message: '已恢复默认配置' });
                    }
                  }
                });
              })
          }
          .width('100%')
        }
        .width('100%')
        .padding(16)
        .backgroundColor(C.card)
        .borderRadius(22)
        .border({ width: 1, color: C.line })

        // 关于
        Column({ space: 12 }) {
          Row({ space: 12 }) {
            Text('🌿')
              .fontSize(26)
              .width(52)
              .height(52)
              .textAlign(TextAlign.Center)
              .backgroundColor('#1B3026')
              .borderRadius(16)
            Column({ space: 3 }) {
              Text(AppMeta.appName + ' ' + AppMeta.enName)
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor(C.text)
              Text('版本 ' + AppMeta.version + ' · HarmonyOS 5.0.5')
                .fontSize(10)
                .fontColor(C.faint)
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
          }
          .width('100%')

          Text(AppMeta.slogan)
            .fontSize(11)
            .fontColor(C.sub)

          Divider().color(C.line)

          Row() {
            Text('GitHub')
              .fontSize(11)
              .fontColor(C.faint)
            Blank()
            Text(AppMeta.githubUser)
              .fontSize(11)
              .fontColor(C.leaf)
          }
          .width('100%')
          Row() {
            Text('仓库')
              .fontSize(11)
              .fontColor(C.faint)
            Blank()
            Text('qiyuan-greenhouse')
              .fontSize(11)
              .fontColor(C.sub)
          }
          .width('100%')
          Row() {
            Text('技术栈')
              .fontSize(11)
              .fontColor(C.faint)
            Blank()
            Text('ArkTS · ArkUI · Preferences')
              .fontSize(11)
              .fontColor(C.sub)
          }
          .width('100%')
        }
        .width('100%')
        .padding(16)
        .backgroundColor(C.card)
        .borderRadius(22)
        .border({ width: 1, color: C.line })

        Text('本应用为课程期末大作业，环境数据由物理模型模拟生成，不连接真实硬件。')
          .fontSize(10)
          .fontColor(C.faint)
          .lineHeight(16)
          .width('100%')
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

  @Builder
  weatherChip(label: string, key: string) {
    Text(label)
      .fontSize(11)
      .fontColor(this.store.weather === key ? '#06130D' : C.sub)
      .backgroundColor(this.store.weather === key ? C.green : '#1B3026')
      .borderRadius(16)
      .padding({ left: 14, right: 14, top: 7, bottom: 7 })
      .onClick(() => {
        this.store.setWeather(key);
        promptAction.showToast({ message: '天气已切换为' + label });
      })
  }

  @Builder
  speedChip(value: number) {
    Text(value.toString() + '×')
      .fontSize(11)
      .fontColor(this.store.speed === value ? '#06130D' : C.sub)
      .backgroundColor(this.store.speed === value ? C.leaf : '#1B3026')
      .borderRadius(16)
      .padding({ left: 16, right: 16, top: 7, bottom: 7 })
      .onClick(() => {
        this.store.setSpeed(value);
        promptAction.showToast({ message: '仿真倍速 ' + value.toString() + '×' });
      })
  }
}

