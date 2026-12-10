import { common } from '@kit.AbilityKit';
import { router } from '@kit.ArkUI';
import { AppMeta, C } from '../common/Theme';
import { TimeUtil } from '../common/TimeUtil';
import { HomeView } from '../views/HomeView';
import { CropView } from '../views/CropView';
import { RuleView } from '../views/RuleView';
import { StatsView } from '../views/StatsView';
import { SettingsView } from '../views/SettingsView';
import { StateStore, appStore } from '../service/StateStore';

@Entry
@Component
struct Index {
  @State store: StateStore = appStore;
  @State tab: number = 0;
  @State now: number = Date.now();
  private simTimer: number = -1;
  private clockTimer: number = -1;

  aboutToAppear(): void {
    this.store.init(getContext(this) as common.UIAbilityContext).then(() => {
      this.now = Date.now();
    });
    this.simTimer = setInterval(() => {
      this.store.tick();
    }, 3000);
    this.clockTimer = setInterval(() => {
      this.now = Date.now();
    }, 1000);
  }

  aboutToDisappear(): void {
    if (this.simTimer >= 0) {
      clearInterval(this.simTimer);
    }
    if (this.clockTimer >= 0) {
      clearInterval(this.clockTimer);
    }
    this.store.persist();
  }

  private tabItem(index: number, icon: string, label: string): void {
  }

  @Builder
  TabBarItem(index: number, icon: string, label: string) {
    Column({ space: 3 }) {
      Text(icon)
        .fontSize(17)
        .opacity(this.tab === index ? 1 : 0.55)
      Text(label)
        .fontSize(10)
        .fontColor(this.tab === index ? C.green : C.faint)
        .fontWeight(this.tab === index ? FontWeight.Medium : FontWeight.Normal)
    }
    .layoutWeight(1)
    .height(56)
    .justifyContent(FlexAlign.Center)
    .onClick(() => {
      this.tab = index;
    })
  }

  build() {
    Column() {
      // 顶部品牌栏
      Row() {
        Text('栖')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor('#06130D')
          .width(36)
          .height(36)
          .textAlign(TextAlign.Center)
          .borderRadius(12)
          .linearGradient({
            angle: 135,
            colors: [[C.leaf, 0.0], [C.green, 1.0]]
          })
        Column({ space: 1 }) {
          Text(AppMeta.appName + ' ' + AppMeta.enName)
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor(C.text)
          Text(AppMeta.greenhouse)
            .fontSize(9)
            .fontColor(C.faint)
        }
        .alignItems(HorizontalAlign.Start)
        .margin({ left: 10 })
        .layoutWeight(1)

        Column({ space: 1 }) {
          Text(TimeUtil.clock(this.now))
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .fontColor(C.text)
          Text(this.store.autoMode ? '自动运行' : '手动模式')
            .fontSize(9)
            .fontColor(this.store.autoMode ? C.green : C.faint)
        }
        .alignItems(HorizontalAlign.End)
      }
      .width('100%')
      .padding({ left: 18, right: 18, top: 14, bottom: 12 })

      // 页面内容
      Stack() {
        if (this.tab === 0) {
          HomeView({
            store: this.store,
            now: this.now,
            onOpenDevice: (id: string) => {
              router.pushUrl({ url: 'pages/DevicePage', params: { deviceId: id } });
            }
          })
        } else if (this.tab === 1) {
          CropView({ store: this.store, now: this.now })
        } else if (this.tab === 2) {
          RuleView({
            store: this.store,
            onCreate: () => {
              router.pushUrl({ url: 'pages/RuleEditor', params: { ruleId: 'new' } });
            },
            onOpenRule: (id: string) => {
              router.pushUrl({ url: 'pages/RuleEditor', params: { ruleId: id } });
            }
          })
        } else if (this.tab === 3) {
          StatsView({ store: this.store })
        } else {
          SettingsView({ store: this.store, now: this.now })
        }
      }
      .width('100%')
      .layoutWeight(1)

      // 底部标签
      Row() {
        this.TabBarItem(0, '🌿', '总览')
        this.TabBarItem(1, '🌱', '作物')
        this.TabBarItem(2, '⚡', '规则')
        this.TabBarItem(3, '📊', '统计')
        this.TabBarItem(4, '⚙️', '设置')
      }
      .width('100%')
      .padding({ bottom: 8 })
      .backgroundColor('#0D1A13')
      .border({ width: { top: 1 }, color: C.line })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(C.bg)
    .linearGradient({
      angle: 180,
      colors: [[C.bgTop, 0.0], [C.bg, 0.45], [C.bg, 1.0]]
    })
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
  }
}

