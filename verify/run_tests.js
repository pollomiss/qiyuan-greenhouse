const { DeviceSeed } = require('./build/model/Device.js');
const { Environment } = require('./build/model/Environment.js');
const { CropBatch } = require('./build/model/Crop.js');
const { RuleSeed, RuleAction } = require('./build/model/Rule.js');
const { SceneSeed } = require('./build/model/Scene.js');
const { RuleEngine, EvalContext } = require('./build/service/RuleEngine.js');
const { SafetyGuard } = require('./build/service/SafetyGuard.js');

let pass = 0, fail = 0;
function check(name, cond, detail) {
  if (cond) { pass++; console.log('PASS  ' + name + (detail ? ' | ' + detail : '')); }
  else { fail++; console.log('FAIL  ' + name + (detail ? ' | ' + detail : '')); }
}
function hasAction(actions, type, deviceId, value) {
  return actions.some(a => a.type === type && a.deviceId === deviceId &&
    (value === undefined || a.value === value));
}
const now = 1766210000000;
const crop = new CropBatch('番茄·粉果', 2, now - 46 * 86400000, 120, 24, 65, 0.62);
const baseDevices = () => DeviceSeed.create();
const ctxOf = (env, hour, devices) => new EvalContext(env, devices || baseDevices(), crop, hour, now);

// 1 正常：高温规则命中，输出风机/湿帘/关加热
{
  const env = new Environment(); env.temperature = 31.2; env.outsideTemp = 29.0;
  const plan = RuleEngine.plan(RuleSeed.create(), ctxOf(env, 10));
  const d = plan.decisions.find(x => x.ruleId === 'r_extreme_heat');
  check('正常-高温通风降温命中', d && d.matched &&
    hasAction(plan.actions, 'level', 'fan', 80) &&
    hasAction(plan.actions, 'level', 'wet_curtain', 60) &&
    hasAction(plan.actions, 'power', 'heater', 0),
    '温度31.2°C/室外29.0°C → 风机80%、湿帘60%、关加热');
}
// 2 正常：土壤缺水灌溉
{
  const env = new Environment(); env.soilMoisture = 33;
  const plan = RuleEngine.plan(RuleSeed.create(), ctxOf(env, 10));
  const d = plan.decisions.find(x => x.ruleId === 'r_irrigate');
  check('正常-土壤缺水灌溉命中', d && d.matched &&
    hasAction(plan.actions, 'power', 'irrigation', 1) &&
    hasAction(plan.actions, 'power', 'pump', 1),
    '土壤33%、10点 → 灌溉开启、循环泵开启');
}
// 3 正常：场景种子
{
  const scenes = SceneSeed.create();
  check('正常-场景批量数据完整', scenes.length === 5 && scenes.every(s => s.states.length === 8),
    '5 个场景，每个 8 台设备');
}
// 4 边界：温度恰好 30.0 不命中
{
  const env = new Environment(); env.temperature = 30.0; env.outsideTemp = 29;
  const d = RuleEngine.evaluate(RuleSeed.create().find(r => r.id === 'r_extreme_heat'), ctxOf(env, 10));
  check('边界-温度等于30.0不命中', d.matched === false, '条件为 >30，实际30.0');
}
// 5 边界：档位 120 裁剪到 100
{
  const d = DeviceSeed.create().find(x => x.id === 'light_supp').withLevel(120);
  check('边界-档位120裁剪为100', d.level === 100, 'level=' + d.level);
}
// 6 边界：加热目标 40 裁剪到 35
{
  const d = DeviceSeed.create().find(x => x.id === 'heater').withTargetTemp(40);
  check('边界-目标温度40裁剪为35', d.targetTemp === 35, 'targetTemp=' + d.targetTemp);
}
// 7 异常：动作引用不存在的设备
{
  const out = RuleEngine.apply([new RuleAction('level', 'ghost', 50)], baseDevices());
  check('异常-不存在设备被跳过', out.applied.length === 0 && out.skipped.length === 1,
    'skipped=' + out.skipped.join(';'));
}
// 8 异常：加热棒与风机同时开启，联锁关闭风机
{
  const devs = baseDevices().map(d => {
    if (d.id === 'heater' || d.id === 'fan') return d.withPower(true);
    return d;
  });
  const out = SafetyGuard.resolve(devs, new Environment());
  const fan = out.devices.find(x => x.id === 'fan');
  const heater = out.devices.find(x => x.id === 'heater');
  check('异常-加热与风机互斥', fan.on === false && heater.on === true &&
    out.notes.some(n => n.indexOf('I-01') >= 0),
    out.notes.join(';'));
}
// 9 异常：湿度 90% 时灌溉被联锁关闭
{
  const env = new Environment(); env.humidity = 90;
  const devs = baseDevices().map(d => {
    if (d.id === 'irrigation' || d.id === 'pump') return d.withPower(true);
    return d;
  });
  const out = SafetyGuard.resolve(devs, env);
  const irr = out.devices.find(x => x.id === 'irrigation');
  check('异常-高湿禁止灌溉', irr.on === false && out.notes.some(n => n.indexOf('I-03') >= 0),
    out.notes.join(';'));
}
console.log('----------------------------------------');
console.log('TOTAL ' + (pass + fail) + '  PASS ' + pass + '  FAIL ' + fail);
process.exit(fail ? 1 : 0);
