import { ActionType, CompareOp, Condition, LogicOp, Rule, RuleAction, Subject } from '../model/Rule';
import { CropStage } from '../model/Crop';
import { CropBatch } from '../model/Crop';
import { Device } from '../model/Device';
import { Environment } from '../model/Environment';

/** 规则求值上下文：环境、设备、作物、时间 */
export class EvalContext {
  env: Environment;
  devices: Device[];
  crop: CropBatch;
  hour: number;
  now: number;

  constructor(env: Environment, devices: Device[], crop: CropBatch, hour: number, now: number) {
    this.env = env;
    this.devices = devices;
    this.crop = crop;
    this.hour = hour;
    this.now = now;
  }

  valueOf(subject: Subject): number {
    if (subject === Subject.TEMPERATURE) {
      return this.env.temperature;
    }
    if (subject === Subject.HUMIDITY) {
      return this.env.humidity;
    }
    if (subject === Subject.LIGHT) {
      return this.env.light;
    }
    if (subject === Subject.CO2) {
      return this.env.co2;
    }
    if (subject === Subject.SOIL) {
      return this.env.soilMoisture;
    }
    if (subject === Subject.SOIL_TEMP) {
      return this.env.soilTemp;
    }
    if (subject === Subject.STAGE) {
      return this.crop.stage;
    }
    if (subject === Subject.OUTSIDE_TEMP) {
      return this.env.outsideTemp;
    }
    return this.hour;
  }

  findDevice(id: string): Device | null {
    for (let i = 0; i < this.devices.length; i++) {
      if (this.devices[i].id === id) {
        return this.devices[i];
      }
    }
    return null;
  }
}

export class ConditionResult {
  index: number;
  passed: boolean;
  actual: number;
  text: string;

  constructor(index: number, passed: boolean, actual: number, text: string) {
    this.index = index;
    this.passed = passed;
    this.actual = actual;
    this.text = text;
  }
}

export class RuleDecision {
  ruleId: string;
  ruleName: string;
  enabled: boolean;
  matched: boolean;
  blockedByCooldown: boolean;
  results: ConditionResult[];
  reason: string;

  constructor(ruleId: string, ruleName: string, enabled: boolean, matched: boolean,
    blockedByCooldown: boolean, results: ConditionResult[], reason: string) {
    this.ruleId = ruleId;
    this.ruleName = ruleName;
    this.enabled = enabled;
    this.matched = matched;
    this.blockedByCooldown = blockedByCooldown;
    this.results = results;
    this.reason = reason;
  }
}

export class EngineResult {
  decisions: RuleDecision[];
  actions: RuleAction[];
  firedRuleIds: string[];

  constructor(decisions: RuleDecision[], actions: RuleAction[], firedRuleIds: string[]) {
    this.decisions = decisions;
    this.actions = actions;
    this.firedRuleIds = firedRuleIds;
  }
}

export class ActionOutcome {
  devices: Device[];
  applied: string[];
  skipped: string[];

  constructor(devices: Device[], applied: string[], skipped: string[]) {
    this.devices = devices;
    this.applied = applied;
    this.skipped = skipped;
  }
}

/** 规则引擎：只依赖领域模型，不依赖 ArkUI / 持久化，可在 Node 侧直接单测 */
export class RuleEngine {
  static compare(actual: number, op: CompareOp, expected: number): boolean {
    if (op === CompareOp.GT) {
      return actual > expected;
    }
    if (op === CompareOp.GTE) {
      return actual >= expected;
    }
    if (op === CompareOp.LT) {
      return actual < expected;
    }
    if (op === CompareOp.LTE) {
      return actual <= expected;
    }
    return Math.abs(actual - expected) < 0.0001;
  }

  static formatValue(subject: Subject, v: number): string {
    if (subject === Subject.STAGE) {
      return CropStage.stageName(v);
    }
    if (subject === Subject.TEMPERATURE || subject === Subject.SOIL_TEMP || subject === Subject.OUTSIDE_TEMP) {
      return v.toFixed(1) + '°C';
    }
    if (subject === Subject.HUMIDITY || subject === Subject.SOIL) {
      return Math.round(v).toString() + '%';
    }
    if (subject === Subject.LIGHT) {
      return Math.round(v).toString() + 'lux';
    }
    if (subject === Subject.CO2) {
      return Math.round(v).toString() + 'ppm';
    }
    return Math.round(v).toString() + ' 点';
  }

  static evaluateCondition(c: Condition, ctx: EvalContext, index: number): ConditionResult {
    const actual: number = ctx.valueOf(c.subject);
    const passed: boolean = RuleEngine.compare(actual, c.op, c.value);
    return new ConditionResult(index, passed, actual,
      c.describe() + '（实际 ' + RuleEngine.formatValue(c.subject, actual) + '）');
  }

  static evaluate(rule: Rule, ctx: EvalContext): RuleDecision {
    const results: ConditionResult[] = [];
    for (let i = 0; i < rule.conditions.length; i++) {
      results.push(RuleEngine.evaluateCondition(rule.conditions[i], ctx, i));
    }
    let matched: boolean = false;
    if (rule.conditions.length === 0) {
      matched = false;
    } else if (rule.logic === LogicOp.AND) {
      matched = results.every((r: ConditionResult): boolean => r.passed);
    } else {
      matched = results.some((r: ConditionResult): boolean => r.passed);
    }
    let blocked: boolean = false;
    if (matched && rule.lastFiredAt > 0 && rule.cooldownSec > 0) {
      blocked = ctx.now - rule.lastFiredAt < rule.cooldownSec * 1000;
    }
    let reason: string = '';
    if (!rule.enabled) {
      reason = '规则已停用';
    } else if (!matched) {
      reason = '条件未满足';
    } else if (blocked) {
      reason = '冷却中，' + Math.ceil((rule.cooldownSec * 1000 - (ctx.now - rule.lastFiredAt)) / 1000).toString() + ' 秒后可再次触发';
    } else {
      reason = '条件满足，可执行 ' + rule.actions.length.toString() + ' 个动作';
    }
    return new RuleDecision(rule.id, rule.name, rule.enabled, matched, blocked, results, reason);
  }

  /** 按优先级调度；同设备同动作只保留最高优先级规则的那一条 */
  static plan(rules: Rule[], ctx: EvalContext): EngineResult {
    const sorted: Rule[] = rules.slice().sort((a: Rule, b: Rule): number => b.priority - a.priority);
    const decisions: RuleDecision[] = [];
    const actions: RuleAction[] = [];
    const fired: string[] = [];
    const seen: Map<string, boolean> = new Map<string, boolean>();

    for (let i = 0; i < sorted.length; i++) {
      const rule: Rule = sorted[i];
      const decision: RuleDecision = RuleEngine.evaluate(rule, ctx);
      decisions.push(decision);
      if (!rule.enabled || !decision.matched || decision.blockedByCooldown) {
        continue;
      }
      fired.push(rule.id);
      for (let a = 0; a < rule.actions.length; a++) {
        const action: RuleAction = rule.actions[a];
        const key: string = action.type + '@' + action.deviceId;
        if (seen.has(key)) {
          continue;
        }
        seen.set(key, true);
        actions.push(action);
        if (actions.length >= 16) {
          break;
        }
      }
    }
    return new EngineResult(decisions, actions, fired);
  }

  static dryRun(rule: Rule, ctx: EvalContext): RuleDecision {
    const decision: RuleDecision = RuleEngine.evaluate(rule, ctx);
    return new RuleDecision(rule.id, rule.name, rule.enabled, decision.matched, false,
      decision.results, decision.reason);
  }

  /** 执行动作并返回新设备数组；非法动作跳过而不是抛异常 */
  static apply(actions: RuleAction[], devices: Device[]): ActionOutcome {
    const next: Device[] = devices.map((d: Device): Device => d.copy());
    const applied: string[] = [];
    const skipped: string[] = [];
    for (let i = 0; i < actions.length; i++) {
      const action: RuleAction = actions[i];
      let index: number = -1;
      for (let j = 0; j < next.length; j++) {
        if (next[j].id === action.deviceId) {
          index = j;
          break;
        }
      }
      if (index < 0) {
        skipped.push('设备 ' + action.deviceId + ' 不存在');
        continue;
      }
      const device: Device = next[index];
      if (action.type === ActionType.POWER) {
        next[index] = device.withPower(action.value >= 1);
        applied.push(device.name + (action.value >= 1 ? ' 开启' : ' 关闭'));
      } else if (action.type === ActionType.LEVEL) {
        if (!device.supportsLevel()) {
          skipped.push(device.name + ' 不支持档位调节');
          continue;
        }
        next[index] = device.withLevel(action.value);
        applied.push(device.name + ' 调至 ' + Math.round(action.value).toString() + '%');
      } else if (action.type === ActionType.TARGET_TEMP) {
        if (!device.supportsTemp()) {
          skipped.push(device.name + ' 不支持温度设定');
          continue;
        }
        next[index] = device.withTargetTemp(action.value);
        applied.push(device.name + ' 设为 ' + Math.round(action.value).toString() + '°C');
      } else {
        skipped.push('未知动作类型');
      }
    }
    return new ActionOutcome(next, applied, skipped);
  }
}

