/** 环境采样点，用于趋势图 */
export class EnvSample {
  ts: number;
  temperature: number;
  humidity: number;
  co2: number;
  soil: number;

  constructor(ts: number, temperature: number, humidity: number, co2: number, soil: number) {
    this.ts = ts;
    this.temperature = temperature;
    this.humidity = humidity;
    this.co2 = co2;
    this.soil = soil;
  }

  copy(): EnvSample {
    return new EnvSample(this.ts, this.temperature, this.humidity, this.co2, this.soil);
  }
}

/** 温室环境快照（模拟器生成，等价于传感器上报） */
export class Environment {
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
  samples: EnvSample[];

  constructor() {
    this.temperature = 27.4;
    this.humidity = 71;
    this.light = 32000;
    this.co2 = 620;
    this.soilMoisture = 42;
    this.soilTemp = 24.2;
    this.outsideTemp = 29.5;
    this.outsideLight = 68000;
    this.weather = 'sunny';
    this.updatedAt = 0;
    this.samples = [];
  }

  copy(): Environment {
    const env: Environment = new Environment();
    env.temperature = this.temperature;
    env.humidity = this.humidity;
    env.light = this.light;
    env.co2 = this.co2;
    env.soilMoisture = this.soilMoisture;
    env.soilTemp = this.soilTemp;
    env.outsideTemp = this.outsideTemp;
    env.outsideLight = this.outsideLight;
    env.weather = this.weather;
    env.updatedAt = this.updatedAt;
    env.samples = this.samples.map((s: EnvSample): EnvSample => s.copy());
    return env;
  }
}
