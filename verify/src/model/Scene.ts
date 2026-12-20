export class SceneDeviceState {
  deviceId: string;
  on: boolean;
  level: number;
  targetTemp: number;

  constructor(deviceId: string, on: boolean, level: number, targetTemp: number) {
    this.deviceId = deviceId;
    this.on = on;
    this.level = level;
    this.targetTemp = targetTemp;
  }

  copy(): SceneDeviceState {
    return new SceneDeviceState(this.deviceId, this.on, this.level, this.targetTemp);
  }
}

export class Scene {
  id: string;
  name: string;
  icon: string;
  tagline: string;
  color: string;
  states: SceneDeviceState[];

  constructor(id: string, name: string, icon: string, tagline: string, color: string,
    states: SceneDeviceState[]) {
    this.id = id;
    this.name = name;
    this.icon = icon;
    this.tagline = tagline;
    this.color = color;
    this.states = states;
  }

  onCount(): number {
    return this.states.filter((s: SceneDeviceState): boolean => s.on).length;
  }

  summary(): string {
    return this.states.length.toString() + ' 台设备 · ' + this.onCount().toString() + ' 台开启';
  }

  copy(): Scene {
    return new Scene(this.id, this.name, this.icon, this.tagline, this.color,
      this.states.map((s: SceneDeviceState): SceneDeviceState => s.copy()));
  }
}

export class SceneSeed {
  static create(): Scene[] {
    return [
      new Scene('sc_seed', '育苗模式', '🌱', '保温、补光、控湿，护住幼苗', '#4ADE80', [
        new SceneDeviceState('light_supp', true, 60, 22),
        new SceneDeviceState('fan', true, 20, 22),
        new SceneDeviceState('wet_curtain', false, 40, 22),
        new SceneDeviceState('heater', true, 50, 22),
        new SceneDeviceState('shade', true, 40, 22),
        new SceneDeviceState('co2_gen', false, 40, 22),
        new SceneDeviceState('irrigation', true, 30, 22),
        new SceneDeviceState('pump', true, 50, 22)
      ]),
      new Scene('sc_grow', '生长期', '🌿', '通风为主，控温控湿防徒长', '#86EFAC', [
        new SceneDeviceState('light_supp', false, 0, 22),
        new SceneDeviceState('fan', true, 40, 22),
        new SceneDeviceState('wet_curtain', false, 50, 22),
        new SceneDeviceState('heater', false, 50, 22),
        new SceneDeviceState('shade', true, 50, 22),
        new SceneDeviceState('co2_gen', false, 40, 22),
        new SceneDeviceState('irrigation', true, 40, 22),
        new SceneDeviceState('pump', true, 50, 22)
      ]),
      new Scene('sc_bloom', '开花坐果', '🌼', '补气肥、稳湿度，保住花果', '#FBBF24', [
        new SceneDeviceState('light_supp', false, 0, 22),
        new SceneDeviceState('fan', true, 50, 22),
        new SceneDeviceState('wet_curtain', false, 40, 22),
        new SceneDeviceState('heater', false, 50, 22),
        new SceneDeviceState('shade', true, 40, 22),
        new SceneDeviceState('co2_gen', true, 50, 22),
        new SceneDeviceState('irrigation', true, 45, 22),
        new SceneDeviceState('pump', true, 50, 22)
      ]),
      new Scene('sc_night', '夜间保温', '🌙', '少通风、多蓄热，安全过夜', '#A78BFA', [
        new SceneDeviceState('light_supp', false, 0, 22),
        new SceneDeviceState('fan', false, 0, 22),
        new SceneDeviceState('wet_curtain', false, 0, 22),
        new SceneDeviceState('heater', true, 40, 20),
        new SceneDeviceState('shade', true, 80, 22),
        new SceneDeviceState('co2_gen', false, 0, 22),
        new SceneDeviceState('irrigation', false, 0, 22),
        new SceneDeviceState('pump', false, 0, 22)
      ]),
      new Scene('sc_maint', '维护模式', '🧰', '全部停机，方便换盆检修', '#64806F', [
        new SceneDeviceState('light_supp', false, 0, 22),
        new SceneDeviceState('fan', false, 0, 22),
        new SceneDeviceState('wet_curtain', false, 0, 22),
        new SceneDeviceState('heater', false, 0, 22),
        new SceneDeviceState('shade', false, 0, 22),
        new SceneDeviceState('co2_gen', false, 0, 22),
        new SceneDeviceState('irrigation', false, 0, 22),
        new SceneDeviceState('pump', false, 0, 22)
      ])
    ];
  }
}
