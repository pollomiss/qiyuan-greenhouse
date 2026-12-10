import { Device } from '../model/Device';
import { Environment } from '../model/Environment';

export class InterlockOutcome {
  devices: Device[];
  notes: string[];
  corrected: number;

  constructor(devices: Device[], notes: string[], corrected: number) {
    this.devices = devices;
    this.notes = notes;
    this.corrected = corrected;
  }
}

/**
 * 联锁保护：规则动作落地前的第二道安全校验，优先级高于普通规则。
 * I-01 加热棒开启 → 关闭风机与湿帘（避免热量被排走）
 * I-02 湿帘开启 → 强制开启风机（湿帘必须配合风机蒸发）
 * I-03 灌溉开启 → 开启循环泵；湿度 > 88% 时禁止灌溉（防灰霉）
 */
export class SafetyGuard {
  static resolve(devices: Device[], env: Environment): InterlockOutcome {
    const next: Device[] = devices.map((d: Device): Device => d.copy());
    const notes: string[] = [];
    let heater: number = -1;
    let fan: number = -1;
    let wet: number = -1;
    let irrigation: number = -1;
    let pump: number = -1;
    for (let i = 0; i < next.length; i++) {
      const id: string = next[i].id;
      if (id === 'heater') {
        heater = i;
      } else if (id === 'fan') {
        fan = i;
      } else if (id === 'wet_curtain') {
        wet = i;
      } else if (id === 'irrigation') {
        irrigation = i;
      } else if (id === 'pump') {
        pump = i;
      }
    }

    if (heater >= 0 && next[heater].on) {
      if (fan >= 0 && next[fan].on) {
        next[fan] = next[fan].withPower(false);
        notes.push('联锁 I-01：加热棒开启，已关闭通风风机');
      }
      if (wet >= 0 && next[wet].on) {
        next[wet] = next[wet].withPower(false);
        notes.push('联锁 I-01：加热棒开启，已关闭湿帘水泵');
      }
    }

    if (wet >= 0 && next[wet].on && fan >= 0 && !next[fan].on) {
      next[fan] = next[fan].withPower(true).withLevel(60);
      notes.push('联锁 I-02：湿帘开启，已同步开启通风风机');
    }

    if (irrigation >= 0 && next[irrigation].on) {
      if (env.humidity > 88) {
        next[irrigation] = next[irrigation].withPower(false);
        notes.push('联锁 I-03：空气湿度 ' + Math.round(env.humidity).toString() + '%，已禁止灌溉');
      } else if (pump >= 0 && !next[pump].on) {
        next[pump] = next[pump].withPower(true);
        notes.push('联锁 I-03：灌溉开启，已同步开启循环泵');
      }
    }

    return new InterlockOutcome(next, notes, notes.length);
  }
}
