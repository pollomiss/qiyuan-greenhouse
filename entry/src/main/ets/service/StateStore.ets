import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { CropBatch, CropSeed, CropStage } from '../model/Crop';
import { Device, DeviceSeed } from '../model/Device';
import { Environment, EnvSample } from '../model/Environment';
import { ActionType, CompareOp, Condition, LogicOp, Rule, RuleAction, RuleSeed, Subject } from '../model/Rule';
import { Scene, SceneDeviceState, SceneSeed } from '../model/Scene';
import { AppEvent, EnergyDay, EventKind, SeedHistory } from '../model/History';
import { ActionOutcome, EvalContext, EngineResult, RuleDecision, RuleEngine } from './RuleEngine';
import { InterlockOutcome, SafetyGuard } from './SafetyGuard';
import { Simulator } from './Simulator';
import { StatsService } from './StatsService';

interface DeviceDTO {
  id: string;
  on: boolean;
  level: number;
  targetTemp: number;
  todayKwh: number;
  todayWaterL: number;
  runtimeMin: number;
}

interface EnvDTO {
  temperature: number;
  humidity: number;
  light: number;
  co2: number;
  soilMoisture: number;
  soilTemp: number;
  outsideTemp: number;
  outsideLight: number;
  weather: string;
  updatedAt: number;
}

interface CropDTO {
  variety: string;
  stage: number;
  plantedAt: number;
  area: number;
  targetTemp: number;
  targetHumidity: number;
  progress: number;
}

interface ConditionDTO {
  subject: string;
  op: string;
  value: number;
}

interface ActionDTO {
  type: string;
  deviceId: string;
  value: number;
}

interface RuleDTO {
  id: string;
  name: string;
  description: string;
  enabled: boolean;
  priority: number;
  logic: string;
  conditions: ConditionDTO[];
  actions: ActionDTO[];
  cooldownSec: number;
  lastFiredAt: number;
  fireCount: number;
}

interface EventDTO {
  id: string;
  ts: number;
  kind: string;
  title: string;
  detail: string;
}

interface EnergyDTO {
  label: string;
  kwh: number;
  waterL: number;
}

interface StateDTO {
  version: number;
  devices: DeviceDTO[];
  env: EnvDTO;
  crop: CropDTO;
  rules: RuleDTO[];
  events: EventDTO[];
  energy: EnergyDTO[];
  activeSceneId: string;
  autoMode: boolean;
  speed: number;
}

function toSubject(v: string): Subject {
  if (v === Subject.TEMPERATURE) {
    return Subject.TEMPERATURE;
  }
  if (v === Subject.HUMIDITY) {
    return Subject.HUMIDITY;
  }
  if (v === Subject.LIGHT) {
    return Subject.LIGHT;
  }
  if (v === Subject.CO2) {
    return Subject.CO2;
  }
  if (v === Subject.SOIL) {
    return Subject.SOIL;
  }
  if (v === Subject.SOIL_TEMP) {
    return Subject.SOIL_TEMP;
  }
  if (v === Subject.STAGE) {
    return Subject.STAGE;
  }
  if (v === Subject.OUTSIDE_TEMP) {
    return Subject.OUTSIDE_TEMP;
  }
  return Subject.HOUR;
}

function toOp(v: string): CompareOp {
  if (v === CompareOp.GT) {
    return CompareOp.GT;
  }
  if (v === CompareOp.GTE) {
    return CompareOp.GTE;
  }
  if (v === CompareOp.LT) {
    return CompareOp.LT;
  }
  if (v === CompareOp.LTE) {
    return CompareOp.LTE;
  }
  return CompareOp.EQ;
}

function toActionType(v: string): ActionType {
  if (v === ActionType.LEVEL) {
    return ActionType.LEVEL;
  }
  if (v === ActionType.TARGET_TEMP) {
    return ActionType.TARGET_TEMP;
  }
  return ActionType.POWER;
}

function toLogic(v: string): LogicOp {
  return v === LogicOp.OR ? LogicOp.OR : LogicOp.AND;
}

function toEventKind(v: string): EventKind {
  if (v === EventKind.RULE) {
    return EventKind.RULE;
  }
  if (v === EventKind.SCENE) {
    return EventKind.SCENE;
  }
  if (v === EventKind.MANUAL) {
    return EventKind.MANUAL;
  }
  if (v === EventKind.ALERT) {
    return EventKind.ALERT;
  }
  return EventKind.SYSTEM;
}

function clamp(v: number, min: number, max: number, fallback: number): number {
  if (typeof v !== 'number' || Number.isNaN(v)) {
    return fallback;
  }
  return Math.max(min, Math.min(max, v));
}

/**
 * 应用唯一状态仓库：
 * - 不可变更新驱动 @Observed，保证 ArkUI 刷新；
 * - 变更后 400ms 防抖写入 Preferences；
 * - 手动操作 120 秒内不被自动化覆盖；
 * - 自动化链路：规则计划 → 应用 → 联锁 → 告警 → 统计 → 落盘。
 */
@Observed
export class StateStore {
  devices: Device[] = DeviceSeed.create();
  env: Environment = new Environment();
  crop: CropBatch = CropSeed.create(Date.now());
  rules: Rule[] = RuleSeed.create();
  scenes: Scene[] = SceneSeed.create();
  events: AppEvent[] = [];
  energy: EnergyDay[] = SeedHistory.energy();
  activeSceneId: string = '';
  autoMode: boolean = true;
  speed: number = 1;
  weather: string = 'sunny';
  loaded: boolean = false;
  todayFired: number = 0;
  alarmCount: number = 0;
  lastSavedAt: number = 0;
  lastAutomationAt: number = 0;
  restoreNote: string = '';

  private pref: preferences.Preferences | null = null;
  private initStarted: boolean = false;
  private saveTimer: number = -1;
  private tickCount: number = 0;
  private seq: number = 0;
  private holds: Map<string, number> = new Map<string, number>();
  private alarmAt: Map<string, number> = new Map<string, number>();
  private dayKey: string = '';
  private readonly tickSeconds: number = 3;

  async init(context: common.Context): Promise<void> {
    if (this.initStarted) {
      return;
    }
    this.initStarted = true;
    try {
      this.pref = await preferences.getPreferences(context, 'qiyuan_store');
    } catch (err) {
      this.pref = null;
      this.restoreNote = '本地存储不可用，本次数据仅保存在内存中';
    }
    await this.load();
  }

  async load(): Promise<void> {
    const now: number = Date.now();
    this.dayKey = this.dateKey(now);
    if (this.pref === null) {
      this.seedDefaults(now);
      this.loaded = true;
      return;
    }
    try {
      const raw: preferences.ValueType = await this.pref.get('state', '');
      if (typeof raw !== 'string' || raw.length === 0) {
        this.seedDefaults(now);
        this.loaded = true;
        await this.persist();
        return;
      }
      const dto: StateDTO = JSON.parse(raw) as StateDTO;
      if (dto.version !== 1) {
        throw new Error('数据版本不兼容: ' + dto.version.toString());
      }
      this.applyDTO(dto, now);
      this.loaded = true;
      this.restoreNote = '已从本地恢复 · ' + this.dateKey(now);
    } catch (err) {
      this.seedDefaults(now);
      this.loaded = true;
      this.restoreNote = '本地数据异常，已回退默认配置';
      this.addEvent(EventKind.ALERT, '数据恢复失败', '检测到损坏的本地数据，已重置为默认配置');
      await this.persist();
    }
  }

  private seedDefaults(now: number): void {
    this.devices = DeviceSeed.create();
    this.env = new Environment();
    this.env.updatedAt = now;
    this.env.samples = [new EnvSample(now, this.env.temperature, this.env.humidity, this.env.co2, this.env.soilMoisture)];
    this.crop = CropSeed.create(now);
    this.rules = RuleSeed.create();
    this.scenes = SceneSeed.create();
    this.energy = SeedHistory.energy();
    this.events = SeedHistory.events(now);
    this.activeSceneId = '';
    this.autoMode = true;
    this.speed = 1;
    this.weather = 'sunny';
    this.todayFired = 0;
    this.alarmCount = 0;
    this.holds.clear();
    this.alarmAt.clear();
  }

  private applyDTO(dto: StateDTO, now: number): void {
    const seeds: Device[] = DeviceSeed.create();
    const devices: Device[] = [];
    for (let i = 0; i < seeds.length; i++) {
      const base: Device = seeds[i];
      let found: DeviceDTO | null = null;
      for (let j = 0; j < dto.devices.length; j++) {
        if (dto.devices[j].id === base.id) {
          found = dto.devices[j];
        }
      }
      if (found === null) {
        devices.push(base);
      } else {
        devices.push(new Device(base.id, base.name, base.type, base.zone, found.on,
          Math.round(clamp(found.level, 0, 100, base.level)),
          Math.round(clamp(found.targetTemp, 10, 35, base.targetTemp)),
          base.powerW, base.waterLpm, clamp(found.todayKwh, 0, 500, 0),
          clamp(found.todayWaterL, 0, 5000, 0), clamp(found.runtimeMin, 0, 100000, 0)));
      }
    }
    this.devices = devices;

    const env: Environment = new Environment();
    env.temperature = clamp(dto.env.temperature, 5, 50, 26);
    env.humidity = clamp(dto.env.humidity, 20, 99, 70);
    env.light = clamp(dto.env.light, 0, 120000, 30000);
    env.co2 = clamp(dto.env.co2, 350, 2500, 620);
    env.soilMoisture = clamp(dto.env.soilMoisture, 0, 100, 42);
    env.soilTemp = clamp(dto.env.soilTemp, 0, 45, 24);
    env.outsideTemp = clamp(dto.env.outsideTemp, 0, 50, 29);
    env.outsideLight = clamp(dto.env.outsideLight, 0, 120000, 60000);
    env.weather = dto.env.weather;
    env.updatedAt = dto.env.updatedAt > 0 ? dto.env.updatedAt : now;
    env.samples = [new EnvSample(now, env.temperature, env.humidity, env.co2, env.soilMoisture)];
    this.env = env;

    const crop: CropBatch = new CropBatch(
      dto.crop.variety, Math.round(clamp(dto.crop.stage, 0, 3, 1)), dto.crop.plantedAt,
      clamp(dto.crop.area, 1, 10000, 100), clamp(dto.crop.targetTemp, 10, 35, 24),
      clamp(dto.crop.targetHumidity, 30, 95, 65), clamp(dto.crop.progress, 0, 1, 0.5));
    this.crop = crop;

    const rules: Rule[] = [];
    for (let i = 0; i < dto.rules.length; i++) {
      const r: RuleDTO = dto.rules[i];
      const conditions: Condition[] = r.conditions.map((c: ConditionDTO): Condition =>
      new Condition(toSubject(c.subject), toOp(c.op), c.value));
      const actions: RuleAction[] = r.actions.map((a: ActionDTO): RuleAction =>
      new RuleAction(toActionType(a.type), a.deviceId, a.value));
      rules.push(new Rule(r.id, r.name, r.description, r.enabled,
        Math.round(clamp(r.priority, 1, 100, 50)), toLogic(r.logic), conditions, actions,
        clamp(r.cooldownSec, 0, 86400, 60), r.lastFiredAt, Math.max(0, r.fireCount)));
    }
    this.rules = rules.length > 0 ? rules : RuleSeed.create();
    this.scenes = SceneSeed.create();
    this.activeSceneId = dto.activeSceneId;
    this.autoMode = dto.autoMode;
    this.speed = clamp(dto.speed, 0.5, 4, 1);
    this.weather = env.weather;
    this.energy = dto.energy.length === 7
      ? dto.energy.map((e: EnergyDTO): EnergyDay => new EnergyDay(e.label, e.kwh, e.waterL))
      : SeedHistory.energy();
    this.events = dto.events.map((e: EventDTO): AppEvent =>
    new AppEvent(e.id, e.ts, toEventKind(e.kind), e.title, e.detail));
    this.todayFired = 0;
    this.alarmCount = 0;
    this.syncTodayEnergy();
  }

  private toDTO(): StateDTO {
    return {
      version: 1,
      devices: this.devices.map((d: Device): DeviceDTO => {
        return {
          id: d.id, on: d.on, level: d.level, targetTemp: d.targetTemp,
          todayKwh: d.todayKwh, todayWaterL: d.todayWaterL, runtimeMin: d.runtimeMin
        };
      }),
      env: {
        temperature: this.env.temperature, humidity: this.env.humidity, light: this.env.light,
        co2: this.env.co2, soilMoisture: this.env.soilMoisture, soilTemp: this.env.soilTemp,
        outsideTemp: this.env.outsideTemp, outsideLight: this.env.outsideLight,
        weather: this.env.weather, updatedAt: this.env.updatedAt
      },
      crop: {
        variety: this.crop.variety, stage: this.crop.stage, plantedAt: this.crop.plantedAt,
        area: this.crop.area, targetTemp: this.crop.targetTemp,
        targetHumidity: this.crop.targetHumidity, progress: this.crop.progress
      },
      rules: this.rules.map((r: Rule): RuleDTO => {
        return {
          id: r.id, name: r.name, description: r.description, enabled: r.enabled,
          priority: r.priority, logic: r.logic,
          conditions: r.conditions.map((c: Condition): ConditionDTO => {
            return { subject: c.subject, op: c.op, value: c.value };
          }),
          actions: r.actions.map((a: RuleAction): ActionDTO => {
            return { type: a.type, deviceId: a.deviceId, value: a.value };
          }),
          cooldownSec: r.cooldownSec, lastFiredAt: r.lastFiredAt, fireCount: r.fireCount
        };
      }),
      events: this.events.map((e: AppEvent): EventDTO => {
        return { id: e.id, ts: e.ts, kind: e.kind, title: e.title, detail: e.detail };
      }),
      energy: this.energy.map((e: EnergyDay): EnergyDTO => {
        return { label: e.label, kwh: e.kwh, waterL: e.waterL };
      }),
      activeSceneId: this.activeSceneId,
      autoMode: this.autoMode,
      speed: this.speed
    };
  }

  async persist(): Promise<void> {
    if (this.pref === null) {
      return;
    }
    try {
      await this.pref.put('state', JSON.stringify(this.toDTO()));
      await this.pref.flush();
      this.lastSavedAt = Date.now();
    } catch (err) {
      this.restoreNote = '保存失败，请检查存储空间';
    }
  }

  scheduleSave(): void {
    if (this.saveTimer >= 0) {
      clearTimeout(this.saveTimer);
    }
    this.saveTimer = setTimeout(() => {
      this.saveTimer = -1;
      this.persist();
    }, 400);
  }

  private dateKey(ts: number): string {
    const d: Date = new Date(ts);
    return d.getFullYear().toString() + '-' + (d.getMonth() + 1).toString() + '-' + d.getDate().toString();
  }

  private nextId(prefix: string): string {
    this.seq++;
    return prefix + '_' + Date.now().toString(36) + '_' + this.seq.toString();
  }

  addEvent(kind: EventKind, title: string, detail: string): void {
    const ev: AppEvent = new AppEvent(this.nextId('ev'), Date.now(), kind, title, detail);
    const list: AppEvent[] = [ev];
    for (let i = 0; i < this.events.length && list.length < 80; i++) {
      list.push(this.events[i]);
    }
    this.events = list;
    if (kind === EventKind.ALERT) {
      this.alarmCount++;
    }
  }

  deviceById(id: string): Device | null {
    for (let i = 0; i < this.devices.length; i++) {
      if (this.devices[i].id === id) {
        return this.devices[i];
      }
    }
    return null;
  }

  ruleById(id: string): Rule | null {
    for (let i = 0; i < this.rules.length; i++) {
      if (this.rules[i].id === id) {
        return this.rules[i];
      }
    }
    return null;
  }

  sceneById(id: string): Scene | null {
    for (let i = 0; i < this.scenes.length; i++) {
      if (this.scenes[i].id === id) {
        return this.scenes[i];
      }
    }
    return null;
  }

  activeScene(): Scene | null {
    return this.sceneById(this.activeSceneId);
  }

  contextNow(): EvalContext {
    const now: number = Date.now();
    return new EvalContext(this.env, this.devices, this.crop, new Date(now).getHours(), now);
  }

  decisionFor(rule: Rule): RuleDecision {
    return RuleEngine.evaluate(rule, this.contextNow());
  }

  tick(): void {
    if (!this.loaded) {
      return;
    }
    const now: number = Date.now();
    const key: string = this.dateKey(now);
    if (key !== this.dayKey) {
      this.rollDay();
      this.dayKey = key;
    }
    const hour: number = new Date(now).getHours();
    const elapsed: number = this.tickSeconds * this.speed;
    this.devices = Simulator.consume(this.devices, elapsed);
    this.env = Simulator.step(this.env, this.devices, this.crop, elapsed, now, hour);
    if (this.autoMode) {
      this.runAutomation(now);
    }
    this.checkAlarms(now);
    this.syncTodayEnergy();
    this.tickCount++;
    if (this.tickCount % 4 === 0) {
      this.scheduleSave();
    }
  }

  private rollDay(): void {
    const list: EnergyDay[] = this.energy.slice();
    list.push(new EnergyDay('今天', 0, 0));
    while (list.length > 7) {
      list.shift();
    }
    this.energy = list;
    this.devices = this.devices.map((d: Device): Device => new Device(d.id, d.name, d.type, d.zone,
      d.on, d.level, d.targetTemp, d.powerW, d.waterLpm, 0, 0, 0));
    this.todayFired = 0;
    this.alarmCount = 0;
    this.addEvent(EventKind.SYSTEM, '新的一天', '水耗、电耗与运行时长已重新统计');
  }

  private syncTodayEnergy(): void {
    const kwh: number = StatsService.totalKwh(this.devices);
    const water: number = StatsService.totalWater(this.devices);
    const list: EnergyDay[] = this.energy.slice();
    if (list.length === 0) {
      list.push(new EnergyDay('今天', kwh, water));
    } else {
      const last: EnergyDay = list[list.length - 1];
      list[list.length - 1] = new EnergyDay(last.label, kwh, water);
    }
    this.energy = list;
  }

  private isHeld(deviceId: string, now: number): boolean {
    const until: number | undefined = this.holds.get(deviceId);
    return until !== undefined && now < until;
  }

  private holdDevice(deviceId: string, now: number, ms: number): void {
    this.holds.set(deviceId, now + ms);
  }

  /** 自动化：规则计划 → 手动保护 → 动作执行 → 联锁校验 → 事件 */
  runAutomation(now: number): void {
    if (!this.autoMode) {
      return;
    }
    const hour: number = new Date(now).getHours();
    const ctx: EvalContext = new EvalContext(this.env, this.devices, this.crop, hour, now);
    const plan: EngineResult = RuleEngine.plan(this.rules, ctx);
    if (plan.firedRuleIds.length === 0) {
      return;
    }
    const actions: RuleAction[] = plan.actions.filter((a: RuleAction): boolean => !this.isHeld(a.deviceId, now));
    if (actions.length === 0) {
      return;
    }
    const outcome: ActionOutcome = RuleEngine.apply(actions, this.devices);
    const guarded: InterlockOutcome = SafetyGuard.resolve(outcome.devices, this.env);
    this.devices = guarded.devices;
    const firedIds: string[] = plan.firedRuleIds;
    this.rules = this.rules.map((r: Rule): Rule => firedIds.indexOf(r.id) >= 0 ? r.fired(now) : r);
    this.todayFired += firedIds.length;
    this.lastAutomationAt = now;
    const names: string[] = [];
    for (let i = 0; i < firedIds.length; i++) {
      for (let j = 0; j < this.rules.length; j++) {
        if (this.rules[j].id === firedIds[i]) {
          names.push(this.rules[j].name);
        }
      }
    }
    let detail: string = outcome.applied.slice(0, 3).join('，');
    if (outcome.applied.length > 3) {
      detail += ' 等 ' + outcome.applied.length.toString() + ' 项';
    }
    if (guarded.notes.length > 0) {
      detail += '；' + guarded.notes.join('；');
    }
    this.addEvent(EventKind.RULE, '自动化 · ' + names.join('、'), detail);
    this.scheduleSave();
  }

  private checkAlarms(now: number): void {
    if (this.env.temperature > 38) {
      this.raiseAlarm('temp_high', '高温告警', '空气温度 ' + this.env.temperature.toFixed(1) + '°C，请检查通风与遮阳', now);
    } else if (this.env.temperature < 10) {
      this.raiseAlarm('temp_low', '低温告警', '空气温度 ' + this.env.temperature.toFixed(1) + '°C，请检查加热设备', now);
    }
    if (this.env.humidity > 92) {
      this.raiseAlarm('hum_high', '高湿告警', '空气湿度 ' + Math.round(this.env.humidity).toString() + '%，灰霉风险升高', now);
    }
    if (this.env.soilMoisture < 18) {
      this.raiseAlarm('soil_low', '缺水告警', '土壤含水率 ' + Math.round(this.env.soilMoisture).toString() + '%，请检查灌溉', now);
    }
    if (this.env.co2 > 1800) {
      this.raiseAlarm('co2_high', 'CO₂ 告警', 'CO₂ 浓度 ' + Math.round(this.env.co2).toString() + 'ppm，请立即通风', now);
    }
  }

  private raiseAlarm(key: string, title: string, detail: string, now: number): void {
    const last: number | undefined = this.alarmAt.get(key);
    if (last !== undefined && now - last < 600000) {
      return;
    }
    this.alarmAt.set(key, now);
    this.addEvent(EventKind.ALERT, title, detail);
  }

  toggleDevice(id: string): void {
    const d: Device | null = this.deviceById(id);
    if (d === null) {
      return;
    }
    const now: number = Date.now();
    const next: Device = d.withPower(!d.on);
    this.devices = this.devices.map((item: Device): Device => item.id === id ? next : item);
    this.activeSceneId = '';
    this.holdDevice(id, now, 120000);
    this.addEvent(EventKind.MANUAL, (next.on ? '开启 ' : '关闭 ') + d.name, next.statusText());
    this.scheduleSave();
  }

  setLevel(id: string, level: number): void {
    const d: Device | null = this.deviceById(id);
    if (d === null) {
      return;
    }
    const next: Device = d.withLevel(level);
    this.devices = this.devices.map((item: Device): Device => item.id === id ? next : item);
    this.holdDevice(id, Date.now(), 120000);
    this.addEvent(EventKind.MANUAL, d.name + ' 调整到 ' + next.level.toString() + '%', '手动调节');
    this.scheduleSave();
  }

  setTargetTemp(id: string, temp: number): void {
    const d: Device | null = this.deviceById(id);
    if (d === null) {
      return;
    }
    const next: Device = d.withTargetTemp(temp);
    this.devices = this.devices.map((item: Device): Device => item.id === id ? next : item);
    this.holdDevice(id, Date.now(), 120000);
    this.addEvent(EventKind.MANUAL, d.name + ' 设定 ' + next.targetTemp.toString() + '°C', '手动调节');
    this.scheduleSave();
  }

  applyScene(id: string): boolean {
    const scene: Scene | null = this.sceneById(id);
    if (scene === null) {
      return false;
    }
    const now: number = Date.now();
    this.devices = this.devices.map((d: Device): Device => {
      let state: SceneDeviceState | null = null;
      for (let i = 0; i < scene.states.length; i++) {
        if (scene.states[i].deviceId === d.id) {
          state = scene.states[i];
        }
      }
      if (state === null) {
        return d;
      }
      return new Device(d.id, d.name, d.type, d.zone, state.on, state.level, state.targetTemp,
        d.powerW, d.waterLpm, d.todayKwh, d.todayWaterL, d.runtimeMin);
    });
    this.activeSceneId = id;
    for (let i = 0; i < scene.states.length; i++) {
      this.holdDevice(scene.states[i].deviceId, now, 120000);
    }
    this.addEvent(EventKind.SCENE, '应用场景「' + scene.name + '」', scene.summary());
    this.scheduleSave();
    return true;
  }

  toggleRule(id: string): void {
    this.rules = this.rules.map((r: Rule): Rule => {
      if (r.id !== id) {
        return r;
      }
      const copy: Rule = r.copy();
      copy.enabled = !r.enabled;
      return copy;
    });
    const rule: Rule | null = this.ruleById(id);
    if (rule !== null) {
      this.addEvent(EventKind.SYSTEM, (rule.enabled ? '启用' : '停用') + '规则「' + rule.name + '」',
        rule.enabled ? '自动化将参与调度' : '该规则不再参与调度');
    }
    this.scheduleSave();
  }

  upsertRule(rule: Rule): void {
    const exists: boolean = this.ruleById(rule.id) !== null;
    this.rules = exists
      ? this.rules.map((r: Rule): Rule => r.id === rule.id ? rule : r)
      : this.rules.concat([rule]);
    this.addEvent(EventKind.SYSTEM, (exists ? '更新规则「' : '新建规则「') + rule.name + '」', rule.conditionSummary());
    this.scheduleSave();
  }

  deleteRule(id: string): void {
    const rule: Rule | null = this.ruleById(id);
    this.rules = this.rules.filter((r: Rule): boolean => r.id !== id);
    if (rule !== null) {
      this.addEvent(EventKind.SYSTEM, '删除规则「' + rule.name + '」', '规则已从自动化中移除');
    }
    this.scheduleSave();
  }

  newRuleTemplate(): Rule {
    return new Rule(this.nextId('r'), '自定义规则', '', true, 50, LogicOp.AND,
      [new Condition(Subject.TEMPERATURE, CompareOp.GT, 30)],
      [new RuleAction(ActionType.LEVEL, 'fan', 60)], 300, 0, 0);
  }

  setStage(stage: number): void {
    const safe: number = Math.round(clamp(stage, 0, 3, 0));
    const targets: number[] = CropStage.targets(safe);
    this.crop = new CropBatch(this.crop.variety, safe, this.crop.plantedAt, this.crop.area,
      targets[0], targets[1], this.crop.progress);
    this.addEvent(EventKind.MANUAL, '生育期切换为「' + CropStage.stageName(safe) + '」',
      '目标温度 ' + targets[0].toString() + '°C，目标湿度 ' + targets[1].toString() + '%');
    const now: number = Date.now();
    this.runAutomation(now);
    this.scheduleSave();
  }

  setWeather(weather: string): void {
    this.weather = weather;
    const env: Environment = this.env.copy();
    env.weather = weather;
    this.env = env;
    const names: string[] = ['晴', '多云', '阴雨'];
    let label: string = '晴';
    if (weather === 'cloudy') {
      label = '多云';
    } else if (weather === 'rainy') {
      label = '阴雨';
    }
    this.addEvent(EventKind.SYSTEM, '天气切换为「' + label + '」', '室外光照与温度将按天气重新生成');
    this.scheduleSave();
  }

  setAutoMode(on: boolean): void {
    this.autoMode = on;
    this.addEvent(EventKind.SYSTEM, on ? '自动模式已开启' : '自动模式已暂停',
      on ? '规则引擎恢复调度' : '仅保留手动控制');
    this.scheduleSave();
  }

  setSpeed(speed: number): void {
    this.speed = speed;
    this.addEvent(EventKind.SYSTEM, '仿真倍速调整为 ' + speed.toString() + '×', '环境变化速度已改变');
    this.scheduleSave();
  }

  resetAll(): void {
    this.seedDefaults(Date.now());
    this.events = [];
    this.addEvent(EventKind.SYSTEM, '已恢复默认配置', '设备、环境、作物、规则与统计均已重置');
    this.persist();
  }
}

export const appStore: StateStore = new StateStore();

