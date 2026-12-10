import { CropBatch } from '../model/Crop';
import { Device } from '../model/Device';
import { Environment, EnvSample } from '../model/Environment';
import { SafetyGuard } from './SafetyGuard';

/**
 * 温室环境模拟器：用简化物理模型把执行器状态映射为六项环境指标。
 * 纯函数，不依赖 UI，便于单元测试边界（极值裁剪、天气切换）。
 */
export class Simulator {
  static clamp(v: number, min: number, max: number): number {
    return Math.max(min, Math.min(max, v));
  }

  static weatherFactor(weather: string): number {
    if (weather === 'cloudy') {
      return 0.45;
    }
    if (weather === 'rainy') {
      return 0.18;
    }
    return 1;
  }

  static step(env: Environment, devices: Device[], crop: CropBatch, seconds: number,
    now: number, hour: number): Environment {
    const next: Environment = env.copy();
    const s: number = Simulator.clamp(seconds, 0.5, 30);
    const safe: InterlockOutcomeLike = Simulator.read(devices);

    // 室外光照与温度：按小时生成日变化，再叠加天气
    const sun: number = Math.max(0, Math.sin((hour - 6) / 12 * Math.PI));
    const factor: number = Simulator.weatherFactor(next.weather);
    next.outsideLight = sun * 95000 * factor;
    next.outsideTemp = 21 + sun * 9 - (next.weather === 'rainy' ? 2.5 : (next.weather === 'cloudy' ? 1.0 : 0));

    // 室内光照 = 室外透射 × 遮阳 + 补光
    const shadeFactor: number = 1 - (safe.shadeOn ? safe.shadeLevel * 0.0075 : 0);
    const growLight: number = safe.lightOn ? safe.lightLevel * 55 : 0;
    next.light = Simulator.clamp(next.outsideLight * 0.55 * shadeFactor + growLight, 0, 120000);

    // 空气温度
    let rate: number = (next.outsideTemp - next.temperature) * 0.0035;
    rate += (next.light / 100000) * 0.075;
    if (safe.fanOn) {
      rate += (next.outsideTemp - next.temperature) * 0.010 * safe.fanLevel / 100;
    }
    if (safe.wetOn) {
      rate -= 0.22 * safe.wetLevel / 100;
    }
    if (safe.shadeOn) {
      rate -= (next.light / 120000) * 0.03 * safe.shadeLevel / 100;
    }
    if (safe.heaterOn) {
      rate += Math.max(0, safe.heaterTarget - next.temperature) * 0.06;
    }
    next.temperature = Simulator.clamp(next.temperature + rate * s, 8, 45);

    // 空气湿度：灌溉与湿帘加湿，通风与升温降湿
    let humDelta: number = 0;
    if (safe.wetOn) {
      humDelta += 0.30 * safe.wetLevel / 100;
    }
    if (safe.irrigationOn) {
      humDelta += 0.10 * safe.irrigationLevel / 100;
    }
    if (safe.fanOn) {
      humDelta -= (next.humidity / 100) * 0.10 * safe.fanLevel / 100;
    }
    humDelta -= (next.temperature - env.temperature) * 1.2;
    humDelta -= (next.humidity - 55) * 0.0006;
    next.humidity = Simulator.clamp(next.humidity + humDelta * s, 25, 98);

    // CO₂：光合消耗、发生器补充、通风交换
    let co2Delta: number = 0;
    if (next.light > 10000 && hour >= 6 && hour <= 18) {
      co2Delta -= 2.2;
    }
    if (safe.co2On) {
      co2Delta += 5.0 * safe.co2Level / 100;
    }
    if (safe.fanOn) {
      co2Delta += (420 - next.co2) * 0.015 * safe.fanLevel / 100;
    }
    next.co2 = Simulator.clamp(next.co2 + co2Delta * s, 380, 2000);

    // 土壤含水率：灌溉补给，蒸发与作物吸收消耗
    let soilDelta: number = 0;
    if (safe.irrigationOn) {
      soilDelta += 0.22 * safe.irrigationLevel / 100;
    }
    soilDelta -= (next.temperature - 20) * 0.0016;
    soilDelta -= (next.light / 100000) * 0.012;
    next.soilMoisture = Simulator.clamp(next.soilMoisture + soilDelta * s, 5, 95);

    // 土壤温度滞后于空气温度
    next.soilTemp = Simulator.clamp(next.soilTemp + (next.temperature - next.soilTemp) * 0.002 * s, 5, 40);

    next.updatedAt = now;
    if (s >= 1) {
      const samples: EnvSample[] = next.samples.slice();
      samples.push(new EnvSample(now, next.temperature, next.humidity, next.co2, next.soilMoisture));
      while (samples.length > 48) {
        samples.shift();
      }
      next.samples = samples;
    }
    return next;
  }

  private static read(devices: Device[]): InterlockOutcomeLike {
    const r: InterlockOutcomeLike = new InterlockOutcomeLike();
    for (let i = 0; i < devices.length; i++) {
      const d: Device = devices[i];
      if (d.id === 'fan') {
        r.fanOn = d.on;
        r.fanLevel = d.level;
      } else if (d.id === 'wet_curtain') {
        r.wetOn = d.on;
        r.wetLevel = d.level;
      } else if (d.id === 'heater') {
        r.heaterOn = d.on;
        r.heaterTarget = d.targetTemp;
      } else if (d.id === 'shade') {
        r.shadeOn = d.on;
        r.shadeLevel = d.level;
      } else if (d.id === 'light_supp') {
        r.lightOn = d.on;
        r.lightLevel = d.level;
      } else if (d.id === 'co2_gen') {
        r.co2On = d.on;
        r.co2Level = d.level;
      } else if (d.id === 'irrigation') {
        r.irrigationOn = d.on;
        r.irrigationLevel = d.level;
      }
    }
    return r;
  }

  /** 累计运行时长、用电与用水 */
  static consume(devices: Device[], seconds: number): Device[] {
    const s: number = Simulator.clamp(seconds, 0, 30);
    return devices.map((d: Device): Device => {
      const copy: Device = d.copy();
      if (d.on && s > 0) {
        copy.runtimeMin = d.runtimeMin + s / 60;
        copy.todayKwh = d.todayKwh + d.powerW * s / 3600 / 1000;
        copy.todayWaterL = d.todayWaterL + d.waterLpm * s / 60;
      }
      return copy;
    });
  }

  /** 应用联锁后的设备快照用于环境计算，避免执行器状态自相矛盾 */
  static normalized(devices: Device[], env: Environment): Device[] {
    return SafetyGuard.resolve(devices, env).devices;
  }
}

class InterlockOutcomeLike {
  fanOn: boolean = false;
  fanLevel: number = 0;
  wetOn: boolean = false;
  wetLevel: number = 0;
  heaterOn: boolean = false;
  heaterTarget: number = 22;
  shadeOn: boolean = false;
  shadeLevel: number = 0;
  lightOn: boolean = false;
  lightLevel: number = 0;
  co2On: boolean = false;
  co2Level: number = 0;
  irrigationOn: boolean = false;
  irrigationLevel: number = 0;
}
