// Executes the preference setter and new-project routine, plus the actual persistence expressions.
const {translate} = require('./verify_mirror.cjs');
const fs = require('fs'), path = require('path'), vm = require('vm'), assert = require('assert/strict');
const root = process.argv[2] || path.join(__dirname, '..');
const scripts = path.join(root, 'GmProject/scripts');
const read = name => fs.readFileSync(path.join(scripts, name, name + '.gml'), 'utf8');
const startup = read('settings_startup').match(/^\s*setting_default_project_tempo = .*$/m)[0];
const load = read('settings_load').match(/var tempo = value_get_real\(programmap\[\?"default_project_tempo"\][\s\S]*?setting_default_project_tempo = clamp\(round\(tempo\), 1, 120\)/)[0];
const save = read('settings_save').match(/^\s*json_save_var\("default_project_tempo".*$/m)[0];
const existingLoad = read('project_load_project').match(/^\s*project_tempo = value_get_real\(.*$/m)[0];
const reset = read('project_reset').match(/^\s*project_tempo = .*$/m)[0];
const stored = {};
const ctx = vm.createContext({
  setting_default_project_tempo: undefined, project_tempo: 24, programmap: {}, map: {},
  clamp: (x,a,b) => Math.max(a, Math.min(b,x)), round: Math.round,
  value_get_real: (v,d) => v === 'null' ? null : typeof v === 'number' || typeof v === 'boolean' ? v : d,
  json_save_var: (key,value) => stored[key] = value,
  log() {}, directory_create_lib() {}, directory_exists_lib: () => true,
  setting_project_folder: '/projects/', popup_current: null, open_url() {}, toast_last: {}, popup_new_project: {folder: 'new', tbx_name: {text: 'New'}, tbx_author: {text: ''}, tbx_description: {text: ''}},
  render_default_file: '', action_load_render_settings() {}, filename_get_valid: x => x,
  popup_close() {}, project_save() {stored.project_tempo = ctx.project_tempo;},
  toast_new() {}, e_toast: {POSITIVE: 1}, text_get: x => x, toast_add_action() {}, popup_open_url() {},
  project_reset() {vm.runInContext(translate(reset), ctx);},
});
vm.runInContext(translate(read('action_setting_default_project_tempo')), ctx);
vm.runInContext(translate(read('project_create')), ctx);
function run(code) {return vm.runInContext(translate(code),ctx);}
let checks = 0;
function test(name, fn) {fn(); checks++; console.log('PASS ' + name);}
test('initial default is 30', () => {run(startup); assert.equal(ctx.setting_default_project_tempo, 30);});
test('preference supports 24/30/60, increments, rounding and bounds without retiming the current project', () => {
  for (const tempo of [24,30,60]) {ctx.action_setting_default_project_tempo(tempo, false); assert.equal(ctx.setting_default_project_tempo, tempo);}
  ctx.action_setting_default_project_tempo(1,true); assert.equal(ctx.setting_default_project_tempo,61);
  ctx.action_setting_default_project_tempo(29.6,false); assert.equal(ctx.setting_default_project_tempo,30);
  ctx.action_setting_default_project_tempo(0,false); assert.equal(ctx.setting_default_project_tempo,1);
  ctx.action_setting_default_project_tempo(999,false); assert.equal(ctx.setting_default_project_tempo,120);
  assert.equal(ctx.project_tempo,24);
});
test('preference saves and reloads independently of project tempo', () => {
  ctx.action_setting_default_project_tempo(60,false); run(save);
  assert.equal(stored.default_project_tempo,60);
  run(startup); ctx.programmap = JSON.parse(JSON.stringify(stored)); run(load);
  assert.equal(ctx.setting_default_project_tempo,60); assert.equal(ctx.project_tempo,24);
});
test('older and malformed settings have a bounded default', () => {
  for (const [value,expected] of [[undefined,30],[null,30],['null',30],['oops',30],[{},30],[NaN,30],[0,1],[-10,1],[999,120],[29.6,30]]) {
    run(startup); ctx.programmap = {default_project_tempo: value}; run(load);
    assert.equal(ctx.setting_default_project_tempo,expected, String(value));
  }
});
test('new project is saved with the chosen default after reset', () => {
  for (const tempo of [24,30,60]) {
    ctx.setting_default_project_tempo = tempo; ctx.project_tempo = 12;
    ctx.project_create(); assert.equal(ctx.project_tempo,tempo); assert.equal(stored.project_tempo,tempo);
  }
});
test('loading existing projects preserves saved tempo and legacy fallback', () => {
  ctx.setting_default_project_tempo = 60;
  for (const [map,expected] of [[{tempo:24},24],[{tempo:30},30],[{tempo:60},60],[{},24]]) {
    run(reset); ctx.map = map; run(existingLoad); assert.equal(ctx.project_tempo,expected);
  }
});
console.log(`${checks} default-tempo checks passed; native preference UI remains untested.`);
