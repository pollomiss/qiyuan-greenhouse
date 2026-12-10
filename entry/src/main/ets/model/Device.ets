import { C } from '../common/Theme';

/** 温室执行器类型 */
export enum DeviceType {
  LIGHT = 'light',
  FAN = 'fan',
  WET_CURTAIN = 'wetCurtain',
  HEATER = 'heater',
  SHADE = 'shade',
  CO2 = 'co2',
  IRRIGATION = 'irrigation',
  PUMP = 'pump'
}

/** 执行器领域模型（不可变更新：withXxx 返回新对象） */
export class Device {
  id: string;
  name: string;
  type: DeviceType;
  zone: string;
  on: boolean;
  level: number;
  targetTemp: number;
  powerW: number;
  waterLpm: number;
  todayKwh: number;
  todayWaterL: number;
  runtimeMin: number;

  constructor(id: string, name: string, type: DeviceType, zone: string, on: boolean, level: number,
    targetTemp: number, powerW: number, waterLpm: number, todayKwh: number, todayWaterL: number,
    runtimeMin: number) {
    this.id = id;
    this.name = name;
    this.type = type;
    this.zone = zone;
    this.on = on;
    this.level = level;
    this.targetTemp = targetTemp;
    this.powerW = powerW;
    this.waterLpm = waterLpm;
    this.todayKwh = todayKwh;
    this.todayWaterL = todayWaterL;
    this.runtimeMin = runtimeMin;
  }

  icon(): string {
    if (this.type === DeviceType.LIGHT) {
      return '💡';
    }
    if (this.type === DeviceType.FAN) {
      return '🌬️';
    }
    if (this.type === DeviceType.WET_CURTAIN) {
      return '💦';
    }
    if (this.type === DeviceType.HEATER) {
      return '🔥';
    }
    if (this.type === DeviceType.SHADE) {
      return '🪟';
    }
    if (this.type === DeviceType.CO2) {
      return '🫧';
    }
    if (this.type === DeviceType.IRRIGATION) {
      return '🚿';
    }
    return '⚙️';
  }

  typeName(): string {
    if (this.type === DeviceType.LIGHT) {
      return '补光灯';
    }
    if (this.type === DeviceType.FAN) {
      return '通风风机';
    }
    if (this.type === DeviceType.WET_CURTAIN) {
      return '湿帘水泵';
    }
    if (this.type === DeviceType.HEATER) {
      return '加热棒';
    }
    if (this.type === DeviceType.SHADE) {
      return '遮阳帘';
    }
    if (this.type === DeviceType.CO2) {
      return 'CO₂ 发生器';
    }
    if (this.type === DeviceType.IRRIGATION) {
      return '灌溉阀';
    }
    return '循环泵';
  }

  accent(): string {
    if (this.type === DeviceType.LIGHT) {
      return C.amber;
    }
    if (this.type === DeviceType.FAN) {
      return C.cyan;
    }
    if (this.type === DeviceType.WET_CURTAIN) {
      return C.blue;
    }
    if (this.type === DeviceType.HEATER) {
      return C.orange;
    }
    if (this.type === DeviceType.SHADE) {
      return C.leaf;
    }
    if (this.type === DeviceType.CO2) {
      return C.green;
    }
    if (this.type === DeviceType.IRRIGATION) {
      return C.cyan;
    }
    return C.violet;
  }

  statusText(): string {
    if (!this.on) {
      return '已关闭';
    }
    if (this.type === DeviceType.HEATER) {
      return this.targetTemp.toString() + '°C · 加温';
    }
    if (this.type === DeviceType.PUMP) {
      return '循环中';
    }
    if (this.type === DeviceType.SHADE) {
      return '开合 ' + this.level.toString() + '%';
    }
    return '档位 ' + this.level.toString() + '%';
  }

  supportsLevel(): boolean {
    return this.type !== DeviceType.HEATER;
  }

  supportsTemp(): boolean {
    return this.type === DeviceType.HEATER;
  }

  withPower(on: boolean): Device {
    return new Device(this.id, this.name, this.type, this.zone, on, this.level, this.targetTemp,
      this.powerW, this.waterLpm, this.todayKwh, this.todayWaterL, this.runtimeMin);
  }

  withLevel(level: number): Device {
    const safe: number = Math.max(0, Math.min(100, Math.round(level)));
    return new Device(this.id, this.name, this.type, this.zone, this.on, safe, this.targetTemp,
      this.powerW, this.waterLpm, this.todayKwh, this.todayWaterL, this.runtimeMin);
  }

  withTargetTemp(temp: number): Device {
    const safe: number = Math.max(10, Math.min(35, Math.round(temp)));
    return new Device(this.id, this.name, this.type, this.zone, this.on, this.level, safe,
      this.powerW, this.waterLpm, this.todayKwh, this.todayWaterL, this.runtimeMin);
  }

  copy(): Device {
    return new Device(this.id, this.name, this.type, this.zone, this.on, this.level, this.targetTemp,
      this.powerW, this.waterLpm, this.todayKwh, this.todayWaterL, this.runtimeMin);
  }
}

export class DeviceSeed {
  static create(): Device[] {
    return [
      new Device('light_supp', '补光灯', DeviceType.LIGHT, 'A 区', true, 70, 22, 400, 0, 0.42, 0, 132),
      new Device('fan', '通风风机', DeviceType.FAN, '公共', true, 80, 22, 750, 0, 0.86, 0, 118),
      new Device('wet_curtain', '湿帘水泵', DeviceType.WET_CURTAIN, '公共', false, 60, 22, 550, 6, 0.18, 9, 36),
      new Device('heater', '加热棒', DeviceType.HEATER, '公共', false, 50, 22, 1500, 0, 0.35, 0, 48),
      new Device('shade', '遮阳帘', DeviceType.SHADE, '公共', true, 60, 22, 90, 0, 0.02, 0, 0),
      new Device('co2_gen', 'CO₂ 发生器', DeviceType.CO2, '公共', false, 50, 22, 120, 0, 0.06, 0, 22),
      new Device('irrigation', '灌溉阀', DeviceType.IRRIGATION, 'A 区', false, 40, 22, 60, 12, 0.01, 96, 26),
      new Device('pump', '循环泵', DeviceType.PUMP, '公共', false, 50, 22, 370, 0, 0.12, 0, 38)
    ];
  }
}
