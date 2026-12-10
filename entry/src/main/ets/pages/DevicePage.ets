import { promptAction, router } from '@kit.ArkUI';
import { C } from '../common/Theme';
import { TimeUtil } from '../common/TimeUtil';
import { Device, DeviceType } from '../model/Device';
import { StateStore, appStore } from '../service/StateStore';

interface DeviceParams {
  deviceId: string;
}

@Entry
@Component
struct DevicePage {
  @State store: StateStore = appStore;
  @State deviceId: string = '';

  aboutToAppear(): void {
    const params: DeviceParams = router.getParams() as DeviceParams;
    if (params !== null && params.deviceId !== undefined) {
      this.deviceId = params.deviceId;
    }
  }

  private d(): Device | null {
    return this.store.deviceById(this.deviceId);
  }

  private interlockTip(d: Device): string {
    if (d.type === DeviceType.HEATER) {
      return '加热棒开启时，联锁会关闭通风风机与湿帘，避免热量被排走。';
    }
    if (d.type === DeviceType.FAN) {
      return '通风风机会在湿帘开启时被强制启动；加热棒开启时会被联锁关闭。';
    }
    if (d.type === DeviceType.WET_CURTAIN) {
      return '湿帘必须配合风机使用，开启时会自动拉起通风风机；加热时会被关闭。';
    }
    if (d.type === DeviceType.IRRIGATION) {
      return '灌溉开启时会自动开启循环泵；空气湿度高于 88% 时禁止灌溉。';
    }
    return '该设备不参与强制联锁，但仍受手动保护（120 秒）约束。';
  }

  build() {
    Column() {
      Row() {
        Text('‹')
          .fontSize(28)
          .fontColor(C.text)
          .width(36)
          .height(40)
          .textAlign(TextAlign.Center)
          .onClick(() => router.back())
        Text('设备调节')
          .fontSize(17)
          .fontWeight(FontWeight.Bold)
          .fontColor(C.text)
          .layoutWeight(1)
        Text('完成')
          .fontSize(13)
          .fontColor(C.green)
          .onClick(() => router.back())
      }
      .width('100%')
      .padding({ left: 10, right: 18, top: 10, bottom: 8 })

      Scroll() {
        Column({ space: 16 }) {
          if (this.d() !== null) {
            // 主卡
            Column({ space: 14 }) {
              Row({ space: 14 }) {
                Text((this.d() as Device).icon())
                  .fontSize(30)
                  .width(64)
                  .height(64)
                  .textAlign(TextAlign.Center)
                  .backgroundColor((this.d() as Device).accent() + '26')
                  .borderRadius(20)
                Column({ space: 4 }) {
                  Text((this.d() as Device).name)
                    .fontSize(20)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(C.text)
                  Text((this.d() as Device).typeName() + ' · ' + (this.d() as Device).zone)
                    .fontSize(11)
                    .fontColor(C.faint)
                  Text((this.d() as Device).statusText())
                    .fontSize(12)
                    .fontColor((this.d() as Device).on ? (this.d() as Device).accent() : C.faint)
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)

                Toggle({ type: ToggleType.Switch, isOn: (this.d() as Device).on })
                  .selectedColor((this.d() as Device).accent())
                  .switchPointColor('#FFFFFF')
                  .onChange((value: boolean) => {
                    this.store.toggleDevice(this.deviceId);
                    promptAction.showToast({ message: value ? '已开启' : '已关闭' });
                  })
              }
              .width('100%')

              if ((this.d() as Device).on) {
                Row({ space: 6 }) {
                  Text('●')
                    .fontSize(8)
                    .fontColor((this.d() as Device).accent())
                  Text('运行中 · 已累计 ' + TimeUtil.duration((this.d() as Device).runtimeMin))
                    .fontSize(10)
                    .fontColor(C.sub)
                }
                .width('100%')
              }
            }
            .width('100%')
            .padding(18)
            .backgroundColor(C.card)
            .borderRadius(22)
            .border({ width: 1, color: C.line })

            // 档位
            if ((this.d() as Device).supportsLevel()) {
              Column({ space: 12 }) {
                Row() {
                  Text((this.d() as Device).type === DeviceType.SHADE ? '开合度' : '档位')
                    .fontSize(14)
                    .fontColor(C.text)
                  Blank()
                  Text(Math.round((this.d() as Device).level).toString() + '%')
                    .fontSize(14)
                    .fontWeight(FontWeight.Bold)
                    .fontColor((this.d() as Device).accent())
                }
                .width('100%')
                Slider({ value: (this.d() as Device).level, min: 0, max: 100, step: 5 })
                  .selectedColor((this.d() as Device).accent())
                  .trackColor('#23392C')
                  .blockColor('#FFFFFF')
                  .onChange((v: number) => this.store.setLevel(this.deviceId, Math.round(v)))
                Text('拖动后立即生效，2 分钟内自动化不会覆盖')
                  .fontSize(10)
                  .fontColor(C.faint)
              }
              .width('100%')
              .padding(18)
              .backgroundColor(C.card)
              .borderRadius(22)
              .border({ width: 1, color: C.line })
            }

            // 加热温度
            if ((this.d() as Device).supportsTemp()) {
              Column({ space: 12 }) {
                Row() {
                  Text('目标温度')
                    .fontSize(14)
                    .fontColor(C.text)
                  Blank()
                  Text((this.d() as Device).targetTemp.toString() + '°C')
                    .fontSize(20)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(C.orange)
                }
                .width('100%')
                Row({ space: 14 }) {
                  Text('−')
                    .fontSize(22)
                    .fontColor(C.text)
                    .width(48)
                    .height(48)
                    .textAlign(TextAlign.Center)
                    .backgroundColor('#20382A')
                    .borderRadius(14)
                    .onClick(() => this.store.setTargetTemp(this.deviceId, (this.d() as Device).targetTemp - 1))
                  Slider({
                    value: (this.d() as Device).targetTemp,
                    min: 10,
                    max: 35,
                    step: 1
                  })
                    .selectedColor(C.orange)
                    .trackColor('#23392C')
                    .blockColor('#FFFFFF')
                    .layoutWeight(1)
                    .onChange((v: number) => this.store.setTargetTemp(this.deviceId, Math.round(v)))
                  Text('+')
                    .fontSize(22)
                    .fontColor(C.text)
                    .width(48)
                    .height(48)
                    .textAlign(TextAlign.Center)
                    .backgroundColor('#20382A')
                    .borderRadius(14)
                    .onClick(() => this.store.setTargetTemp(this.deviceId, (this.d() as Device).targetTemp + 1))
                }
                .width('100%')
              }
              .width('100%')
              .padding(18)
              .backgroundColor(C.card)
              .borderRadius(22)
              .border({ width: 1, color: C.line })
            }

            // 运行数据
            Column({ space: 14 }) {
              Text('今日运行数据')
                .fontSize(15)
                .fontWeight(FontWeight.Bold)
                .fontColor(C.text)
                .width('100%')
              Row({ space: 10 }) {
                this.metric('用电', (this.d() as Device).todayKwh.toFixed(2), 'kWh')
                this.metric('用水', (this.d() as Device).todayWaterL.toFixed(0), 'L')
              }
              .width('100%')
              Row({ space: 10 }) {
                this.metric('运行', TimeUtil.duration((this.d() as Device).runtimeMin), '')
                this.metric('额定功率', (this.d() as Device).powerW.toString(), 'W')
              }
              .width('100%')
            }
            .width('100%')
            .padding(18)
            .backgroundColor(C.card)
            .borderRadius(22)
            .border({ width: 1, color: C.line })

            // 联锁说明
            Row({ space: 10 }) {
              Text('🔒')
                .fontSize(16)
              Text(this.interlockTip(this.d() as Device))
                .fontSize(11)
                .fontColor(C.sub)
                .lineHeight(17)
                .layoutWeight(1)
            }
            .width('100%')
            .padding(14)
            .backgroundColor('#12241A')
            .borderRadius(16)

            Text('数据持久化：设备状态与用水用电会在 400ms 内自动保存，关闭应用后重新打开可恢复。')
              .fontSize(10)
              .fontColor(C.faint)
              .lineHeight(16)
              .width('100%')
          } else {
            Column({ space: 10 }) {
              Text('🪴')
                .fontSize(30)
              Text('设备不存在')
                .fontSize(14)
                .fontColor(C.sub)
              Text('返回总览重新选择')
                .fontSize(11)
                .fontColor(C.faint)
            }
            .width('100%')
            .padding(40)
          }
        }
        .width('100%')
        .padding({ left: 18, right: 18, bottom: 30 })
      }
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
      .width('100%')
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(C.bg)
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
  }

  @Builder
  metric(label: string, value: string, unit: string) {
    Column({ space: 3 }) {
      Text(label)
        .fontSize(10)
        .fontColor(C.faint)
      Row({ space: 2 }) {
        Text(value)
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(C.text)
        if (unit.length > 0) {
          Text(unit)
            .fontSize(9)
            .fontColor(C.sub)
            .margin({ top: 6 })
        }
      }
    }
    .alignItems(HorizontalAlign.Start)
    .layoutWeight(1)
    .padding(12)
    .backgroundColor('#1B3026')
    .borderRadius(14)
  }
}
