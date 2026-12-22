// Tonemapper numbers changed order in 2.1: AgX was 5, which is now Hable. Runs the real GML with the real enums.
const vm = require('vm'), assert = require('assert/strict');
const {read, translate} = require('./verify_smooth.cjs');
const members = name => Object.fromEntries(read('enums').match(new RegExp('enum ' + name + '\\s*\\{([^}]*)\\}'))[1]
  .replace(/\/\/[^\n]*/g, '').split(',').map(s => s.trim()).filter(Boolean).map((s, i) => { const [k, v] = s.split('='); return [k.trim(), v ? Number(v) : i]; }));
const ids = ['CAM_FX_TONEMAPPER', 'CAM_FX_EXPOSURE'];
const no = () => false;
const ctx = vm.createContext({e_project: members('e_project'), e_tonemapper: members('e_tonemapper'), load_format: 0,
  e_value: Object.fromEntries([...ids, 'FOG_TOP_CUTOFF', 'ENV_SUNLIGHT_STRENGTH'].map((n, i) => [n, i])), value_name_list: ids,
  tl_value_is_bool: no, tl_value_is_color: no, tl_value_is_string: no, tl_value_clamp: (i, v) => v, is_undefined: v => v === undefined,
  ds_list_find_index: (a, v) => a.indexOf(v), ds_map_find_first: m => Object.keys(m)[0],
  ds_map_find_next: (m, k) => { const a = Object.keys(m); return a[a.indexOf(k) + 1]; },
  string_pos: (a, s) => s.indexOf(a) + 1, string_delete: (s, i, n) => s.slice(0, i - 1) + s.slice(i - 1 + n)});
vm.runInContext(['project_load_update_tonemapper', 'project_load_values_update_name', 'project_load_values'].map(n => translate(read(n)).replace(/\[@ /g, '[')).join('\n'), ctx);
const t = ctx.e_tonemapper, old = ctx.e_project.FORMAT_210 - 1, now = ctx.e_project.FORMAT_210;
const load = (format, key, v) => { ctx.load_format = format; const a = [-1, -1]; ctx.project_load_values({[key]: v, CAM_EXPOSURE: 5}, a); return a; };
[t.NONE, t.REINHARD, t.ACES, t.HABLE, t.ACES, t.AGX].forEach((want, i) => {
  ctx.load_format = old;
  assert.equal(ctx.project_load_update_tonemapper(i), want, 'project setting ' + i);
  assert.deepEqual([...load(old, 'CAM_TONEMAPPER', i)], [want, 5], 'camera setting ' + i);
});
for (let i = 0; i <= t.AGX_PUNCHY; i++) assert.equal(load(now, 'CAM_FX_TONEMAPPER', i)[0], i, '2.1 projects stay as saved');
assert.match(read('project_load_legacy_render'), /tonemapper = project_load_update_tonemapper\(/);
console.log('PASS legacy tonemapper checks');
