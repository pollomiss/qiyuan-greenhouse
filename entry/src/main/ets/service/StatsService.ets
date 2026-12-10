import { CropBatch } from '../model/Crop';
import { Device } from '../model/Device';
import { Environment } from '../model/Environment';
import { Rule } from '../model/Rule';

export class DeviceRank {
  name: string;
  icon: string;
  kwh: number;
  waterL: number;
  pct: number;
  minutes: number;

  constructor(name: string, icon: string, kwh: number, waterL: number, pct: number, minutes: number) {
    this.name = name;
    this.icon = icon;
    this.kwh = kwh;
    this.waterL = waterL;
    this.pct = pct;
    this.minutes = minutes;
  }
}

export class RuleRank {
  name: string;
  count: number;
  priority: number;

  constructor(name: string, count: number, priority: number) {
    this.name = name;
    this.count = count;
    this.priority = priority;
  }
}

export class StatsService {
  static totalKwh(devices: Device[]): number {
    let sum: number = 0;
    for (let i = 0; i < devices.length; i++) {
      sum += devices[i].todayKwh;
    }
    return sum;
  }

  static totalWater(devices: Device[]): number {
    let sum: number = 0;
    for (let i = 0; i < devices.length; i++) {
      sum += devices[i].todayWaterL;
    }
    return sum;
  }

  static activeCount(devices: Device[]): number {
    return devices.filter((d: Device): boolean => d.on).length;
  }

  static rank(devices: Device[], byWater: boolean): DeviceRank[] {
    const total: number = Math.max(0.0001, byWater ? StatsService.totalWater(devices) : StatsService.totalKwh(devices));
    const list: DeviceRank[] = devices.map((d: Device): DeviceRank => {
      const value: number = byWater ? d.todayWaterL : d.todayKwh;
      return new DeviceRank(d.name, d.icon(), d.todayKwh, d.todayWaterL, value / total * 100, d.runtimeMin);
    });
    list.sort((a: DeviceRank, b: DeviceRank): number => (byWater ? b.waterL - a.waterL : b.kwh - a.kwh));
    return list;
  }

  static ruleRank(rules: Rule[]): RuleRank[] {
    const list: RuleRank[] = rules
      .filter((r: Rule): boolean => r.fireCount > 0)
      .map((r: Rule): RuleRank => new RuleRank(r.name, r.fireCount, r.priority));
    list.sort((a: RuleRank, b: RuleRank): number => b.count - a.count);
    return list;
  }

  static enabledCount(rules: Rule[]): number {
    return rules.filter((r: Rule): boolean => r.enabled).length;
  }

  static totalFire(rules: Rule[]): number {
    let sum: number = 0;
    for (let i = 0; i < rules.length; i++) {
      sum += rules[i].fireCount;
    }
    return sum;
  }

  /** 作物适宜度：温度 40、湿度 25、土壤 20、CO₂ 15 */
  static suitability(env: Environment, crop: CropBatch): number {
    let score: number = 0;
    score += Math.max(0, 40 - Math.abs(env.temperature - crop.targetTemp) * 8);
    score += Math.max(0, 25 - Math.abs(env.humidity - crop.targetHumidity) * 1.2);
    if (env.soilMoisture >= 35 && env.soilMoisture <= 60) {
      score += 20;
    } else {
      score += Math.max(0, 20 - Math.abs(env.soilMoisture - 47) * 1.6);
    }
    if (env.co2 >= 400 && env.co2 <= 800) {
      score += 15;
    } else {
      score += Math.max(0, 15 - Math.abs(env.co2 - 600) / 80);
    }
    return Math.round(Math.max(0, Math.min(100, score)));
  }

  static suitabilityLabel(score: number): string {
    if (score >= 88) {
      return '很适宜';
    }
    if (score >= 72) {
      return '适宜';
    }
    if (score >= 55) {
      return '一般';
    }
    return '需调整';
  }

  static insight(devices: Device[], env: Environment, crop: CropBatch): string {
    const kwh: number = StatsService.totalKwh(devices);
    const water: number = StatsService.totalWater(devices);
    if (kwh < 0.05) {
      return '今天还没有明显能耗，温室处于低负荷状态。';
    }
    const rank: DeviceRank[] = StatsService.rank(devices, false);
    const top: DeviceRank = rank[0];
    const pct: number = Math.round(top.pct);
    if (water > 120) {
      return '今日用水 ' + Math.round(water).toString() + 'L 偏多，建议结合土壤含水率延长灌溉间隔。';
    }
    if (env.humidity > 85) {
      return '湿度偏高（' + Math.round(env.humidity).toString() + '%），已接近灰霉风险区，建议加强通风。';
    }
    if (pct >= 55) {
      return top.name + ' 占今日用电 ' + pct.toString() + '%，可结合天气与温度优化运行时段。';
    }
    return '今日水耗与电耗较均衡，' + top.name + ' 占比最高（' + pct.toString() + '%）。';
  }

  static chartMax(values: number[]): number {
    let max: number = 0;
    for (let i = 0; i < values.length; i++) {
      max = Math.max(max, values[i]);
    }
    return Math.max(1, Math.ceil(max * 1.15));
  }
}
