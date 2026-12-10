export enum EventKind {
  MANUAL = 'manual',
  RULE = 'rule',
  SCENE = 'scene',
  SYSTEM = 'system',
  ALERT = 'alert'
}

export class AppEvent {
  id: string;
  ts: number;
  kind: EventKind;
  title: string;
  detail: string;

  constructor(id: string, ts: number, kind: EventKind, title: string, detail: string) {
    this.id = id;
    this.ts = ts;
    this.kind = kind;
    this.title = title;
    this.detail = detail;
  }

  icon(): string {
    if (this.kind === EventKind.RULE) {
      return '⚡';
    }
    if (this.kind === EventKind.SCENE) {
      return '🌱';
    }
    if (this.kind === EventKind.MANUAL) {
      return '👆';
    }
    if (this.kind === EventKind.ALERT) {
      return '⚠️';
    }
    return '🛠️';
  }

  color(): string {
    if (this.kind === EventKind.RULE) {
      return '#4ADE80';
    }
    if (this.kind === EventKind.SCENE) {
      return '#A78BFA';
    }
    if (this.kind === EventKind.MANUAL) {
      return '#38BDF8';
    }
    if (this.kind === EventKind.ALERT) {
      return '#F87171';
    }
    return '#9BB3A4';
  }

  copy(): AppEvent {
    return new AppEvent(this.id, this.ts, this.kind, this.title, this.detail);
  }
}

export class EnergyDay {
  label: string;
  kwh: number;
  waterL: number;

  constructor(label: string, kwh: number, waterL: number) {
    this.label = label;
    this.kwh = kwh;
    this.waterL = waterL;
  }

  copy(): EnergyDay {
    return new EnergyDay(this.label, this.kwh, this.waterL);
  }
}

export class SeedHistory {
  static events(now: number): AppEvent[] {
    return [
      new AppEvent('e1', now - 3 * 60000, EventKind.RULE, '高温通风降温', '温度 31.2°C，风机 80%、湿帘 60%'),
      new AppEvent('e2', now - 28 * 60000, EventKind.SCENE, '应用场景「开花坐果」', '8 台设备状态已同步'),
      new AppEvent('e3', now - 66 * 60000, EventKind.MANUAL, '手动开启补光灯', '档位 70%'),
      new AppEvent('e4', now - 130 * 60000, EventKind.RULE, '土壤缺水灌溉', '含水率 33%，灌溉 12 分钟，用水 144L'),
      new AppEvent('e5', now - 200 * 60000, EventKind.ALERT, '湿度偏高提醒', '空气湿度 91%，已加强通风')
    ];
  }

  static energy(): EnergyDay[] {
    return [
      new EnergyDay('周四', 1.42, 82),
      new EnergyDay('周五', 1.66, 96),
      new EnergyDay('周六', 1.95, 120),
      new EnergyDay('周日', 1.78, 105),
      new EnergyDay('周一', 1.31, 74),
      new EnergyDay('周二', 1.54, 88),
      new EnergyDay('今天', 1.82, 96)
    ];
  }
}
