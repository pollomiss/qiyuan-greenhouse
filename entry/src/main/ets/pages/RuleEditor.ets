import { promptAction, router } from '@kit.ArkUI';
import { C } from '../common/Theme';
import { ActionType, CompareOp, Condition, LogicOp, Rule, RuleAction, Subject, SubjectMeta } from '../model/Rule';
import { CropStage } from '../model/Crop';
import { Device } from '../model/Device';
import { StateStore, appStore } from '../service/StateStore';
import { RuleDecision, RuleEngine } from '../service/RuleEngine';
import { InterlockOutcome, SafetyGuard } from '../service/SafetyGuard';

interface EditorParams {
  ruleId: string;
}

@Entry
@Component
struct RuleEditor {
  @State store: StateStore = appStore;
  @State ruleId: string = 'new';
  @State name: string = '';
  @State description: string = '';
  @State logic: LogicOp = LogicOp.AND;
  @State priority: number = 50;
  @State cooldownSec: number = 300;
  @State conditions: Condition[] = [];
  @State actions: RuleAction[] = [];
  @State dryRan: boolean = false;
  @State dryMatched: boolean = false;
  @State dryLines: string[] = [];
  @State dryActionLines: string[] = [];
  @State dryNotes: string[] = [];
  private lastFiredAt: number = 0;
  private fireCount: number = 0;
  private ruleEnabled: boolean = true;

  aboutToAppear(): void {
    const params: EditorParams = router.getParams() as EditorParams;
    if (params !== null && params.ruleId !== undefined) {
      this.ruleId = params.ruleId;
    }
    let rule: Rule | null = null;
    if (this.ruleId !== 'new') {
      rule = this.store.ruleById(this.ruleId);
    }
    if (rule === null) {
      rule = this.store.newRuleTemplate();
      this.ruleId = 'new';
    }
    this.name = rule.name;
    this.description = rule.description;
    this.logic = rule.logic;
    this.priority = rule.priority;
    this.cooldownSec = rule.cooldownSec;
    this.ruleEnabled = rule.enabled;
    this.lastFiredAt = rule.lastFiredAt;
    this.fireCount = rule.fireCount;
    this.conditions = rule.conditions.map((c: Condition): Condition => c.copy());
    this.actions = rule.actions.map((a: RuleAction): RuleAction => a.copy());
  }

  private subjectOptions(): SelectOption[] {
    return SubjectMeta.list().map((s: Subject): SelectOption => {
      return { value: SubjectMeta.label(s) };
    });
  }

  private opOptions(): SelectOption[] {
    return SubjectMeta.ops().map((op: CompareOp): SelectOption => {
      return { value: op.toString() };
    });
  }

  private actionOptions(): SelectOption[] {
    const list: ActionType[] = [ActionType.POWER, ActionType.LEVEL, ActionType.TARGET_TEMP];
    return list.map((t: ActionType): SelectOption => {
      return { value: SubjectMeta.actionLabel(t) };
    });
  }

  private deviceOptions(): SelectOption[] {
    return this.store.devices.map((d: Device): SelectOption => {
      return { value: d.name };
    });
  }

  private stageOptions(): SelectOption[] {
    return CropStage.stageNames.map((n: string): SelectOption => {
      return { value: n };
    });
  }

  private updateCondition(index: number, next: Condition): void {
    this.conditions = this.conditions.map((c: Condition, i: number): Condition => i === index ? next : c);
  }

  private updateAction(index: number, next: RuleAction): void {
    this.actions = this.actions.map((a: RuleAction, i: number): RuleAction => i === index ? next : a);
  }

  private deviceIndex(id: string): number {
    for (let i = 0; i < this.store.devices.length; i++) {
      if (this.store.devices[i].id === id) {
        return i;
      }
    }
    return 0;
  }

  private buildRule(): Rule {
    return new Rule(this.ruleId === 'new' ? this.store.newRuleTemplate().id : this.ruleId,
      this.name.length > 0 ? this.name : '未命名规则', this.description, this.ruleEnabled,
      Math.round(this.priority), this.logic,
      this.conditions.map((c: Condition): Condition => c.copy()),
      this.actions.map((a: RuleAction): RuleAction => a.copy()),
      Math.max(0, Math.round(this.cooldownSec)), this.lastFiredAt, this.fireCount);
  }

  private runDry(): void {
    const rule: Rule = this.buildRule();
    const decision: RuleDecision = RuleEngine.dryRun(rule, this.store.contextNow());
    this.dryMatched = decision.matched;
    this.dryLines = decision.results.map((r) => (r.passed ? '✓  ' : '✗  ') + r.text);
    const outcome = RuleEngine.apply(rule.actions, this.store.devices);
    const guarded: InterlockOutcome = SafetyGuard.resolve(outcome.devices, this.store.env);
    this.dryActionLines = outcome.applied;
    this.dryNotes = guarded.notes;
    this.dryRan = true;
  }

  private save(): void {
    if (this.name.trim().length === 0) {
      promptAction.showToast({ message: '请填写规则名称' });
      return;
    }
    if (this.conditions.length === 0) {
      promptAction.showToast({ message: '至少添加一个条件' });
      return;
    }
    if (this.actions.length === 0) {
      promptAction.showToast({ message: '至少添加一个动作' });
      return;
    }
    this.store.upsertRule(this.buildRule());
    promptAction.showToast({ message: '规则已保存' });
    router.back();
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
        Column({ space: 1 }) {
          Text(this.ruleId === 'new' ? '新建规则' : '编辑规则')
            .fontSize(17)
            .fontWeight(FontWeight.Bold)
            .fontColor(C.text)
          Text('条件 → 动作 → 联锁')
            .fontSize(9)
            .fontColor(C.faint)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        Text('保存')
          .fontSize(13)
          .fontColor('#06130D')
          .backgroundColor(C.green)
          .borderRadius(18)
          .padding({ left: 16, right: 16, top: 8, bottom: 8 })
          .onClick(() => this.save())
      }
      .width('100%')
      .padding({ left: 10, right: 18, top: 10, bottom: 8 })

      Scroll() {
        Column({ space: 14 }) {
          // 基本信息
          Column({ space: 12 }) {
            TextInput({ text: this.name, placeholder: '规则名称，如：花期防病' })
              .fontSize(15)
              .fontColor(C.text)
              .placeholderColor(C.faint)
              .backgroundColor('#1B3026')
              .borderRadius(12)
              .padding(12)
              .onChange((v: string) => this.name = v)
            TextInput({ text: this.description, placeholder: '一句话描述这条规则（可选）' })
              .fontSize(12)
              .fontColor(C.sub)
              .placeholderColor(C.faint)
              .backgroundColor('#1B3026')
              .borderRadius(12)
              .padding(12)
              .onChange((v: string) => this.description = v)
          }
          .width('100%')

          // 条件
          Column({ space: 12 }) {
            Row() {
              Text('条件')
                .fontSize(15)
                .fontWeight(FontWeight.Bold)
                .fontColor(C.text)
              Blank()
              Text(this.logic === LogicOp.AND ? '全部满足（AND）' : '任一满足（OR）')
                .fontSize(11)
                .fontColor(C.leaf)
            }
            .width('100%')

            Row({ space: 8 }) {
              Text('AND')
                .fontSize(11)
                .fontColor(this.logic === LogicOp.AND ? '#06130D' : C.sub)
                .backgroundColor(this.logic === LogicOp.AND ? C.green : '#1B3026')
                .borderRadius(14)
                .padding({ left: 14, right: 14, top: 6, bottom: 6 })
                .onClick(() => this.logic = LogicOp.AND)
              Text('OR')
                .fontSize(11)
                .fontColor(this.logic === LogicOp.OR ? '#06130D' : C.sub)
                .backgroundColor(this.logic === LogicOp.OR ? C.green : '#1B3026')
                .borderRadius(14)
                .padding({ left: 14, right: 14, top: 6, bottom: 6 })
                .onClick(() => this.logic = LogicOp.OR)
            }
            .width('100%')

            ForEach(this.conditions, (condition: Condition, index: number) => {
              Column({ space: 8 }) {
                Row({ space: 6 }) {
                  Select(this.subjectOptions())
                    .selected(SubjectMeta.list().indexOf(condition.subject))
                    .value(SubjectMeta.label(condition.subject))
                    .font({ size: 12 })
                    .fontColor(C.text)
                    .backgroundColor('#20382A')
                    .borderRadius(10)
                    .layoutWeight(1)
                    .onSelect((i: number) => {
                      this.updateCondition(index,
                        new Condition(SubjectMeta.list()[i], condition.op, condition.value));
                    })
                  Select(this.opOptions())
                    .selected(SubjectMeta.ops().indexOf(condition.op))
                    .value(condition.op.toString())
                    .font({ size: 12 })
                    .fontColor(C.text)
                    .backgroundColor('#20382A')
                    .borderRadius(10)
                    .width(74)
                    .onSelect((i: number) => {
                      this.updateCondition(index,
                        new Condition(condition.subject, SubjectMeta.ops()[i], condition.value));
                    })
                  Text('✕')
                    .fontSize(12)
                    .fontColor(C.faint)
                    .padding(6)
                    .onClick(() => {
                      this.conditions = this.conditions.filter((c: Condition, i: number): boolean => i !== index);
                    })
                }
                .width('100%')

                if (condition.subject === Subject.STAGE) {
                  Select(this.stageOptions())
                    .selected(Math.round(condition.value))
                    .value(CropStage.stageName(condition.value))
                    .font({ size: 12 })
                    .fontColor(C.text)
                    .backgroundColor('#20382A')
                    .borderRadius(10)
                    .width('100%')
                    .onSelect((i: number) => {
                      this.updateCondition(index, new Condition(condition.subject, condition.op, i));
                    })
                } else {
                  TextInput({ text: condition.value.toString(), placeholder: '阈值' })
                    .type(InputType.Number)
                    .fontSize(13)
                    .fontColor(C.text)
                    .placeholderColor(C.faint)
                    .backgroundColor('#20382A')
                    .borderRadius(10)
                    .padding({ left: 12, right: 12, top: 8, bottom: 8 })
                    .onChange((v: string) => {
                      const n: number = Number(v);
                      if (!Number.isNaN(n)) {
                        this.updateCondition(index, new Condition(condition.subject, condition.op, n));
                      }
                    })
                }
              }
              .width('100%')
              .padding(10)
              .backgroundColor('#152A1F')
              .borderRadius(12)
            }, (condition: Condition, index: number) => index.toString() + condition.subject)

            Text('+ 添加条件')
              .fontSize(12)
              .fontColor(C.leaf)
              .width('100%')
              .textAlign(TextAlign.Center)
              .padding(10)
              .border({ width: 1, color: C.line, style: BorderStyle.Dashed })
              .borderRadius(12)
              .onClick(() => {
                this.conditions = this.conditions.concat([new Condition(Subject.TEMPERATURE, CompareOp.GT, 30)]);
              })
          }
          .width('100%')
          .padding(14)
          .backgroundColor(C.card)
          .borderRadius(18)
          .border({ width: 1, color: C.line })

          // 动作
          Column({ space: 12 }) {
            Text('动作')
              .fontSize(15)
              .fontWeight(FontWeight.Bold)
              .fontColor(C.text)
              .width('100%')

            ForEach(this.actions, (action: RuleAction, index: number) => {
              Column({ space: 8 }) {
                Row({ space: 6 }) {
                  Select(this.actionOptions())
                    .selected([ActionType.POWER, ActionType.LEVEL, ActionType.TARGET_TEMP].indexOf(action.type))
                    .value(SubjectMeta.actionLabel(action.type))
                    .font({ size: 12 })
                    .fontColor(C.text)
                    .backgroundColor('#20382A')
                    .borderRadius(10)
                    .width(92)
                    .onSelect((i: number) => {
                      const list: ActionType[] = [ActionType.POWER, ActionType.LEVEL, ActionType.TARGET_TEMP];
                      this.updateAction(index, new RuleAction(list[i], action.deviceId, action.value));
                    })
                  Select(this.deviceOptions())
                    .selected(this.deviceIndex(action.deviceId))
                    .value(this.store.devices[this.deviceIndex(action.deviceId)].name)
                    .font({ size: 12 })
                    .fontColor(C.text)
                    .backgroundColor('#20382A')
                    .borderRadius(10)
                    .layoutWeight(1)
                    .onSelect((i: number) => {
                      this.updateAction(index,
                        new RuleAction(action.type, this.store.devices[i].id, action.value));
                    })
                  Text('✕')
                    .fontSize(12)
                    .fontColor(C.faint)
                    .padding(6)
                    .onClick(() => {
                      this.actions = this.actions.filter((a: RuleAction, i: number): boolean => i !== index);
                    })
                }
                .width('100%')

                TextInput({
                  text: action.value.toString(),
                  placeholder: action.type === ActionType.POWER ? '1 开 / 0 关' :
                    (action.type === ActionType.LEVEL ? '档位 0—100' : '目标温度 10—35')
                })
                  .type(InputType.Number)
                  .fontSize(13)
                  .fontColor(C.text)
                  .placeholderColor(C.faint)
                  .backgroundColor('#20382A')
                  .borderRadius(10)
                  .padding({ left: 12, right: 12, top: 8, bottom: 8 })
                  .onChange((v: string) => {
                    const n: number = Number(v);
                    if (!Number.isNaN(n)) {
                      this.updateAction(index, new RuleAction(action.type, action.deviceId, n));
                    }
                  })
              }
              .width('100%')
              .padding(10)
              .backgroundColor('#152A1F')
              .borderRadius(12)
            }, (action: RuleAction, index: number) => index.toString() + action.deviceId)

            Text('+ 添加动作')
              .fontSize(12)
              .fontColor(C.leaf)
              .width('100%')
              .textAlign(TextAlign.Center)
              .padding(10)
              .border({ width: 1, color: C.line, style: BorderStyle.Dashed })
              .borderRadius(12)
              .onClick(() => {
                this.actions = this.actions.concat([new RuleAction(ActionType.LEVEL, 'fan', 60)]);
              })
          }
          .width('100%')
          .padding(14)
          .backgroundColor(C.card)
          .borderRadius(18)
          .border({ width: 1, color: C.line })

          // 调度参数
          Column({ space: 12 }) {
            Row() {
              Text('优先级')
                .fontSize(13)
                .fontColor(C.text)
              Blank()
              Text(this.priority.toString())
                .fontSize(13)
                .fontColor(C.amber)
            }
            .width('100%')
            Slider({ value: this.priority, min: 1, max: 100, step: 1 })
              .selectedColor(C.green)
              .trackColor('#23392C')
              .blockColor(C.leaf)
              .onChange((v: number) => this.priority = Math.round(v))

            Row() {
              Text('冷却时间（秒）')
                .fontSize(13)
                .fontColor(C.text)
              Blank()
              TextInput({ text: this.cooldownSec.toString() })
                .type(InputType.Number)
                .width(90)
                .fontSize(13)
                .fontColor(C.text)
                .backgroundColor('#20382A')
                .borderRadius(10)
                .padding(8)
                .onChange((v: string) => {
                  const n: number = Number(v);
                  if (!Number.isNaN(n)) {
                    this.cooldownSec = n;
                  }
                })
            }
            .width('100%')
          }
          .width('100%')
          .padding(14)
          .backgroundColor(C.card)
          .borderRadius(18)
          .border({ width: 1, color: C.line })

          // 试运行
          Column({ space: 10 }) {
            Row() {
              Text('试运行')
                .fontSize(15)
                .fontWeight(FontWeight.Bold)
                .fontColor(C.text)
              Blank()
              Text('不写回设备')
                .fontSize(10)
                .fontColor(C.faint)
            }
            .width('100%')
            Text('运行一次判定，查看每个条件的实际值与联锁结果')
              .fontSize(11)
              .fontColor(C.faint)
            Text(this.dryRan ? '重新试运行' : '开始试运行')
              .fontSize(12)
              .fontColor('#06130D')
              .backgroundColor(C.leaf)
              .borderRadius(16)
              .padding({ left: 16, right: 16, top: 8, bottom: 8 })
              .onClick(() => this.runDry())

            if (this.dryRan) {
              Text(this.dryMatched ? '条件满足，将执行以下动作' : '条件未满足，不会执行动作')
                .fontSize(12)
                .fontColor(this.dryMatched ? C.green : C.amber)
                .width('100%')
              ForEach(this.dryLines, (line: string) => {
                Text(line)
                  .fontSize(10)
                  .fontColor(line.startsWith('✓') ? C.leaf : C.faint)
                  .width('100%')
                  .lineHeight(16)
              }, (line: string, index: number) => index.toString() + line)
              ForEach(this.dryActionLines, (line: string) => {
                Text('· ' + line)
                  .fontSize(10)
                  .fontColor(C.sub)
                  .width('100%')
              }, (line: string, index: number) => 'a' + index.toString())
              ForEach(this.dryNotes, (line: string) => {
                Text('⚠ ' + line)
                  .fontSize(10)
                  .fontColor(C.amber)
                  .width('100%')
                  .lineHeight(16)
              }, (line: string, index: number) => 'n' + index.toString())
            }
          }
          .alignItems(HorizontalAlign.Start)
          .width('100%')
          .padding(14)
          .backgroundColor('#12241A')
          .borderRadius(18)
          .border({ width: 1, color: C.line })

          if (this.ruleId !== 'new') {
            Text('删除这条规则')
              .fontSize(12)
              .fontColor(C.red)
              .width('100%')
              .textAlign(TextAlign.Center)
              .padding(12)
              .onClick(() => {
                AlertDialog.show({
                  title: '删除规则',
                  message: '删除后不可恢复，确定继续？',
                  primaryButton: {
                    value: '取消',
                    action: () => {
                    }
                  },
                  secondaryButton: {
                    value: '删除',
                    fontColor: C.red,
                    action: () => {
                      this.store.deleteRule(this.ruleId);
                      router.back();
                    }
                  }
                });
              })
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
}


