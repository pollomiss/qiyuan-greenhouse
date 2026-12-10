import { promptAction } from '@kit.ArkUI';
import { C } from '../common/Theme';
import { Rule } from '../model/Rule';
import { RuleCard } from '../components/RuleCard';
import { SectionHeader, Tag } from '../components/Common';
import { StateStore } from '../service/StateStore';
import { StatsService } from '../service/StatsService';
import { RuleDecision } from '../service/RuleEngine';

@Component
export struct RuleView {
  @ObjectLink store: StateStore;
  @State onlyEnabled: boolean = false;
  onCreate: () => void = () => {
  };
  onOpenRule: (id: string) => void = () => {
  };

  private visibleRules(): Rule[] {
    if (!this.onlyEnabled) {
      return this.store.rules;
    }
    return this.store.rules.filter((r: Rule): boolean => r.enabled);
  }

  build() {
    Scroll() {
      Column({ space: 14 }) {
        Column({ space: 4 }) {
          Text('规则中心')
            .fontSize(23)
            .fontWeight(FontWeight.Bold)
            .fontColor(C.text)
          Text('条件 → 优先级 → 动作 → 联锁')
            .fontSize(11)
            .fontColor(C.faint)
        }
        .alignItems(HorizontalAlign.Start)
        .width('100%')

        Row({ space: 10 }) {
          Column({ space: 2 }) {
            Text(StatsService.enabledCount(this.store.rules).toString() + ' / ' + this.store.rules.length.toString())
              .fontSize(18)
              .fontWeight(FontWeight.Bold)
              .fontColor(C.green)
            Text('启用规则')
              .fontSize(10)
              .fontColor(C.faint)
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)
          .padding(12)
          .backgroundColor(C.card)
          .borderRadius(14)

          Column({ space: 2 }) {
            Text(this.store.todayFired.toString())
              .fontSize(18)
              .fontWeight(FontWeight.Bold)
              .fontColor(C.amber)
            Text('今日触发')
              .fontSize(10)
              .fontColor(C.faint)
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)
          .padding(12)
          .backgroundColor(C.card)
          .borderRadius(14)

          Column({ space: 2 }) {
            Text('3')
              .fontSize(18)
              .fontWeight(FontWeight.Bold)
              .fontColor(C.cyan)
            Text('联锁保护')
              .fontSize(10)
              .fontColor(C.faint)
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)
          .padding(12)
          .backgroundColor(C.card)
          .borderRadius(14)
        }
        .width('100%')

        Row({ space: 8 }) {
          Text('全部')
            .fontSize(12)
            .fontColor(!this.onlyEnabled ? '#06130D' : C.sub)
            .backgroundColor(!this.onlyEnabled ? C.green : C.card)
            .borderRadius(20)
            .padding({ left: 14, right: 14, top: 7, bottom: 7 })
            .onClick(() => this.onlyEnabled = false)
          Text('已启用')
            .fontSize(12)
            .fontColor(this.onlyEnabled ? '#06130D' : C.sub)
            .backgroundColor(this.onlyEnabled ? C.green : C.card)
            .borderRadius(20)
            .padding({ left: 14, right: 14, top: 7, bottom: 7 })
            .onClick(() => this.onlyEnabled = true)
          Blank()
          Text('+ 新建')
            .fontSize(12)
            .fontColor('#06130D')
            .backgroundColor(C.leaf)
            .borderRadius(20)
            .padding({ left: 14, right: 14, top: 7, bottom: 7 })
            .onClick(() => this.onCreate())
        }
        .width('100%')

        ForEach(this.visibleRules(), (rule: Rule) => {
          RuleCard({
            name: rule.name,
            description: rule.description,
            conditionText: rule.conditionSummary(),
            ruleEnabled: rule.enabled,
            priority: rule.priority,
            lastText: rule.fireCount > 0 ? '已触发 ' + rule.fireCount.toString() + ' 次' : '尚未触发',
            matched: this.store.decisionFor(rule).matched,
            onToggle: (value: boolean) => {
              this.store.toggleRule(rule.id);
              promptAction.showToast({ message: (value ? '已启用 ' : '已停用 ') + rule.name });
            },
            onOpen: () => this.onOpenRule(rule.id)
          })
          .margin({ bottom: 2 })
        }, (rule: Rule) => rule.id)

        if (this.visibleRules().length === 0) {
          Column({ space: 8 }) {
            Text('🪴')
              .fontSize(28)
            Text('没有启用的规则')
              .fontSize(13)
              .fontColor(C.sub)
            Text('点击右上角“新建”添加一条自动化')
              .fontSize(11)
              .fontColor(C.faint)
          }
          .width('100%')
          .padding(28)
          .backgroundColor(C.card)
          .borderRadius(20)
        }

        Column({ space: 6 }) {
          Text('联锁说明')
            .fontSize(12)
            .fontColor(C.leaf)
          Text('加热时禁止通风与湿帘；湿帘开启必须配合风机；灌溉必须开循环泵，湿度高于 88% 时禁止灌溉。')
            .fontSize(10)
            .fontColor(C.faint)
            .lineHeight(16)
        }
        .alignItems(HorizontalAlign.Start)
        .width('100%')
        .padding(14)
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

