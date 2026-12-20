/** 作物生育期元数据 */
export class CropStage {
  static readonly stageNames: string[] = ['育苗期', '生长期', '开花坐果', '成熟采收'];
  static readonly shortNames: string[] = ['育苗', '生长', '开花', '成熟'];

  static stageName(stage: number): string {
    const i: number = Math.max(0, Math.min(3, Math.round(stage)));
    return CropStage.stageNames[i];
  }

  static short(stage: number): string {
    const i: number = Math.max(0, Math.min(3, Math.round(stage)));
    return CropStage.shortNames[i];
  }

  static tip(stage: number): string {
    if (stage <= 0) {
      return '保温为主，白天 22—25°C，夜间不低于 18°C；补光 60%，避免高湿。';
    }
    if (stage === 1) {
      return '加强通风，白天 24—26°C；土壤含水率保持在 40—55%，防止徒长。';
    }
    if (stage === 2) {
      return '开花坐果期对湿度敏感，保持 60—70%；每天通风 2 次，CO₂ 可补至 600ppm。';
    }
    return '成熟期适当控水，土壤含水率降至 35—45%，促进果实转色。';
  }

  static targets(stage: number): number[] {
    const temps: number[] = [23, 25, 24, 23];
    const hums: number[] = [70, 65, 65, 60];
    return [temps[Math.max(0, Math.min(3, stage))], hums[Math.max(0, Math.min(3, stage))]];
  }
}

/** 作物批次：品种、定植日期、生育期、目标环境 */
export class CropBatch {
  variety: string;
  stage: number;
  plantedAt: number;
  area: number;
  targetTemp: number;
  targetHumidity: number;
  progress: number;

  constructor(variety: string, stage: number, plantedAt: number, area: number,
    targetTemp: number, targetHumidity: number, progress: number) {
    this.variety = variety;
    this.stage = stage;
    this.plantedAt = plantedAt;
    this.area = area;
    this.targetTemp = targetTemp;
    this.targetHumidity = targetHumidity;
    this.progress = progress;
  }

  stageName(): string {
    return CropStage.stageName(this.stage);
  }

  dayAge(now: number): number {
    const days: number = Math.floor((now - this.plantedAt) / 86400000);
    return Math.max(0, days);
  }

  copy(): CropBatch {
    return new CropBatch(this.variety, this.stage, this.plantedAt, this.area,
      this.targetTemp, this.targetHumidity, this.progress);
  }
}

export class CropSeed {
  static create(now: number): CropBatch {
    return new CropBatch('番茄 · 粉果', 2, now - 46 * 86400000, 120, 24, 65, 0.62);
  }
}



