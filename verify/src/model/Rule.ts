import { CropStage } from './Crop';
import { Device } from './Device';

export enum CompareOp {
  GT = '>',
  GTE = '>=',
  LT = '<',
  LTE = '<=',
  EQ = '=='
}

export enum LogicOp {
  AND = 'AND',
  OR = 'OR'
}

/** 条件主体：环境六项 + 生育期 + 小时 + 室外温度 */
export enum Subject {
  TEMPERATURE = 'temperature',
  HUMIDITY = 'humidity',
  LIGHT = 'light',
  CO2 = 'co2',
  SOIL = 'soil',
  SOIL_TEMP = 'soilTemp',
  STAGE = 'stage',
  HOUR = 'hour',
  OUTSIDE_TEMP = 'outsideTemp'
}

export enum ActionType {
  POWER = 'power',
  LEVEL = 'level',
  TARGET_TEMP = 'targetTemp'
}

export class SubjectMeta {
  static label(s: Subject): string {
    if (s === Subject.TEMPERATURE) {
      return '空气温度';
    }
    if (s === Subject.HUMIDITY) {
      return '空气湿度';
    }
    if (s === Subject.LIGHT) {
      return '光照';
    }
    if (s === Subject.CO2) {
      return 'CO₂ 浓度';
    }
    if (s === Subject.SOIL) {
      return '土壤含水率';
    }
    if (s === Subject.SOIL_TEMP) {
      return '土壤温度';
    }
    if (s === Subject.STAGE) {
      return '作物生育期';
    }
    if (s === Subject.HOUR) {
      return '当前小时';
    }
    return '室外温度';
  }

  static unit(s: Subject): string {
    if (s === Subject.TEMPERATURE || s === Subject.SOIL_TEMP || s === Subject.OUTSIDE_TEMP) {
      return '°C';
    }
    if (s === Subject.HUMIDITY || s === Subject.SOIL) {
      return '%';
    }
    if (s === Subject.LIGHT) {
      return 'lux';
    }
    if (s === Subject.CO2) {
      return 'ppm';
    }
    if (s === Subject.STAGE) {
      return '';
    }
    return ' 点';
  }

  static list(): Subject[] {
    return [Subject.TEMPERATURE, Subject.HUMIDITY, Subject.LIGHT, Subject.CO2, Subject.SOIL,
      Subject.SOIL_TEMP, Subject.STAGE, Subject.OUTSIDE_TEMP, Subject.HOUR];
  }

  static ops(): CompareOp[] {
    return [CompareOp.GT, CompareOp.GTE, CompareOp.LT, CompareOp.LTE, CompareOp.EQ];
  }

  static actionLabel(t: ActionType): string {
    if (t === ActionType.POWER) {
      return '开关';
    }
    if (t === ActionType.LEVEL) {
      return '档位';
    }
    return '目标温度';
  }
}

export class Condition {
  subject: Subject;
  op: CompareOp;
  value: number;

  constructor(subject: Subject, op: CompareOp, value: number) {
    this.subject = subject;
    this.op = op;
    this.value = value;
  }

  describe(): string {
    if (this.subject === Subject.STAGE) {
      return '生育期 ' + this.op + ' ' + CropStage.stageName(this.value);
    }
    const v: number = Math.round(this.value * 10) / 10;
    return SubjectMeta.label(this.subject) + ' ' + this.op + ' ' + v.toString() + SubjectMeta.unit(this.subject);
  }

  copy(): Condition {
    return new Condition(this.subject, this.op, this.value);
  }
}

export class RuleAction {
  type: ActionType;
  deviceId: string;
  value: number;

  constructor(type: ActionType, deviceId: string, value: number) {
    this.type = type;
    this.deviceId = deviceId;
    this.value = value;
  }

  describe(devices: Device[]): string {
    let name: string = this.deviceId;
    for (let i = 0; i < devices.length; i++) {
      if (devices[i].id === this.deviceId) {
        name = devices[i].name;
      }
    }
    if (this.type === ActionType.POWER) {
      return name + (this.value >= 1 ? ' 开启' : ' 关闭');
    }
    if (this.type === ActionType.LEVEL) {
      return name + ' ' + Math.round(this.value).toString() + '%';
    }
    return name + ' ' + Math.round(this.value).toString() + '°C';
  }

  copy(): RuleAction {
    return new RuleAction(this.type, this.deviceId, this.value);
  }
}

export class Rule {
  id: string;
  name: string;
  description: string;
  enabled: boolean;
  priority: number;
  logic: LogicOp;
  conditions: Condition[];
  actions: RuleAction[];
  cooldownSec: number;
  lastFiredAt: number;
  fireCount: number;

  constructor(id: string, name: string, description: string, enabled: boolean, priority: number,
    logic: LogicOp, conditions: Condition[], actions: RuleAction[], cooldownSec: number,
    lastFiredAt: number, fireCount: number) {
    this.id = id;
    this.name = name;
    this.description = description;
    this.enabled = enabled;
    this.priority = priority;
    this.logic = logic;
    this.conditions = conditions;
    this.actions = actions;
    this.cooldownSec = cooldownSec;
    this.lastFiredAt = lastFiredAt;
    this.fireCount = fireCount;
  }

  conditionSummary(): string {
    const parts: string[] = this.conditions.map((c: Condition): string => c.describe());
    return parts.join(this.logic === LogicOp.AND ? '  且  ' : '  或  ');
  }

  copy(): Rule {
    return new Rule(this.id, this.name, this.description, this.enabled, this.priority, this.logic,
      this.conditions.map((c: Condition): Condition => c.copy()),
      this.actions.map((a: RuleAction): RuleAction => a.copy()),
      this.cooldownSec, this.lastFiredAt, this.fireCount);
  }

  fired(now: number): Rule {
    return new Rule(this.id, this.name, this.description, this.enabled, this.priority, this.logic,
      this.conditions.map((c: Condition): Condition => c.copy()),
      this.actions.map((a: RuleAction): RuleAction => a.copy()),
      this.cooldownSec, now, this.fireCount + 1);
  }
}

export class RuleSeed {
  static create(): Rule[] {
    return [
      new Rule('r_extreme_heat', '高温通风降温', '温度超过 30°C 且室外不热时，风机与湿帘联动降温',
        true, 95, LogicOp.AND,
        [
          new Condition(Subject.TEMPERATURE, CompareOp.GT, 30),
          new Condition(Subject.OUTSIDE_TEMP, CompareOp.LT, 30)
        ],
        [
          new RuleAction(ActionType.LEVEL, 'fan', 80),
          new RuleAction(ActionType.LEVEL, 'wet_curtain', 60),
          new RuleAction(ActionType.POWER, 'heater', 0)
        ], 180, 0, 0),
      new Rule('r_cold', '低温加温', '温度低于 18°C 时加热并关闭通风',
        true, 95, LogicOp.AND,
        [new Condition(Subject.TEMPERATURE, CompareOp.LT, 18)],
        [
          new RuleAction(ActionType.POWER, 'heater', 1),
          new RuleAction(ActionType.TARGET_TEMP, 'heater', 22),
          new RuleAction(ActionType.POWER, 'fan', 0),
          new RuleAction(ActionType.POWER, 'wet_curtain', 0)
        ], 180, 0, 0),
      new Rule('r_irrigate', '土壤缺水灌溉', '土壤含水率低于 35% 且处于白天时按需灌溉',
        true, 90, LogicOp.AND,
        [
          new Condition(Subject.SOIL, CompareOp.LT, 35),
          new Condition(Subject.HOUR, CompareOp.GTE, 6),
          new Condition(Subject.HOUR, CompareOp.LT, 19)
        ],
        [
          new RuleAction(ActionType.POWER, 'irrigation', 1),
          new RuleAction(ActionType.LEVEL, 'irrigation', 60),
          new RuleAction(ActionType.POWER, 'pump', 1)
        ], 1800, 0, 0),
      new Rule('r_irrigate_stop', '灌溉停止', '土壤含水率高于 58% 时停止灌溉',
        true, 88, LogicOp.AND,
        [new Condition(Subject.SOIL, CompareOp.GT, 58)],
        [
          new RuleAction(ActionType.POWER, 'irrigation', 0),
          new RuleAction(ActionType.POWER, 'pump', 0)
        ], 600, 0, 0),
      new Rule('r_dehumid', '高湿除湿', '湿度高于 85% 时通风降湿，并关闭灌溉与湿帘',
        true, 85, LogicOp.AND,
        [new Condition(Subject.HUMIDITY, CompareOp.GT, 85)],
        [
          new RuleAction(ActionType.LEVEL, 'fan', 60),
          new RuleAction(ActionType.POWER, 'irrigation', 0),
          new RuleAction(ActionType.POWER, 'wet_curtain', 0)
        ], 300, 0, 0),
      new Rule('r_bloom_vent', '花期防病', '开花坐果后湿度高于 82% 时加强通风，降低灰霉风险',
        true, 82, LogicOp.AND,
        [
          new Condition(Subject.STAGE, CompareOp.GTE, 2),
          new Condition(Subject.HUMIDITY, CompareOp.GT, 82)
        ],
        [new RuleAction(ActionType.LEVEL, 'fan', 70)], 600, 0, 0),
      new Rule('r_night_warm', '夜间保温', '夜间温度低于 21°C 时加温并放下遮阳帘保温',
        true, 80, LogicOp.AND,
        [
          new Condition(Subject.HOUR, CompareOp.GTE, 20),
          new Condition(Subject.TEMPERATURE, CompareOp.LT, 21)
        ],
        [
          new RuleAction(ActionType.POWER, 'heater', 1),
          new RuleAction(ActionType.TARGET_TEMP, 'heater', 20),
          new RuleAction(ActionType.LEVEL, 'shade', 80),
          new RuleAction(ActionType.POWER, 'fan', 0)
        ], 900, 0, 0),
      new Rule('r_shade', '午间强光', '光照超过 60000lux 且温度偏高时放下遮阳帘',
        true, 75, LogicOp.AND,
        [
          new Condition(Subject.LIGHT, CompareOp.GT, 60000),
          new Condition(Subject.TEMPERATURE, CompareOp.GT, 28)
        ],
        [new RuleAction(ActionType.LEVEL, 'shade', 70)], 600, 0, 0),
      new Rule('r_supplement', '阴天补光', '白天光照不足 8000lux 时开启补光灯',
        true, 70, LogicOp.AND,
        [
          new Condition(Subject.LIGHT, CompareOp.LT, 8000),
          new Condition(Subject.HOUR, CompareOp.GTE, 8),
          new Condition(Subject.HOUR, CompareOp.LT, 17)
        ],
        [new RuleAction(ActionType.LEVEL, 'light_supp', 70)], 600, 0, 0),
      new Rule('r_co2', 'CO₂ 补充', '光照充足且 CO₂ 偏低时补充气肥',
        true, 60, LogicOp.AND,
        [
          new Condition(Subject.CO2, CompareOp.LT, 520),
          new Condition(Subject.LIGHT, CompareOp.GT, 12000)
        ],
        [new RuleAction(ActionType.LEVEL, 'co2_gen', 50)], 900, 0, 0)
    ];
  }
}

