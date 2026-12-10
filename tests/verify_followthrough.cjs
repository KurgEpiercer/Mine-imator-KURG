// KURG follow-through: executes the real GML spring step and chain selection.
// The swing/rotation matrix maths runs natively in --test-keyframes.
const assert = require('assert/strict'), fs = require('fs'), path = require('path'), vm = require('vm');
const {read, translate} = require('./verify_smooth.cjs');
let count = 0;
const test = (name, fn) => {fn(); count++; console.log('PASS ' + name);};

const src = read('followthrough');
const fn = name => { const i = src.indexOf('function ' + name + '('); const j = src.indexOf('\n}\n', i); return src.slice(i, j + 3); };
const ctx = vm.createContext({X: 0, Y: 1, Z: 2, null: null, app: {name: 'app'},
  e_value_type: {TRANSFORM_ROT: 'ROT'}, e_tl_type: {CAMERA: 'camera'},
  e_value: {IK_TARGET: 'IK', LOOK_AT_TARGET: 'LOOK', ROT_TARGET: 'ROTT', POS_TARGET: 'POST', PATH_OBJ: 'PATH', PARENT_TARGET: 'PAR'},
  lerp: (a, b, t) => a + (b - a) * t, sqrt: Math.sqrt,
  point3D: (x, y, z) => [x, y, z], point3D_sub: (a, b) => a.map((v, i) => v - b[i]), point3D_add: (a, b) => a.map((v, i) => v + b[i]),
  point3D_mul: (a, s) => a.map(v => v * s), vec3_length: a => Math.hypot(...a), point3D_distance: (a, b) => Math.hypot(...a.map((v, i) => v - b[i])),
  instance_exists: o => !!o, ds_list_size: a => a.length, array_add: (a, v) => a.push(v), array_length: a => a.length, array_contains: (a, v) => a.includes(v)});
for (const n of ['followthrough_step', 'followthrough_supported', 'followthrough_chain'])
  vm.runInContext(translate(fn(n)), ctx, {filename: n});

// A pendulum segment of length 8 hanging from a pivot, simulated with the real step.
function run(pivotAt, frames, stiffness, damping, gravity = 0) {
  let pivot = pivotAt(0), target = [pivot[0], pivot[1], pivot[2] - 8], tip = target, prev = target; const out = [];
  for (let f = 1; f <= frames; f++) {
    pivot = pivotAt(f); target = [pivot[0], pivot[1], pivot[2] - 8];
    const np = ctx.followthrough_step(tip, prev, pivot, target, stiffness, damping, gravity); prev = tip; tip = np;
    out.push({pivot, target, tip, lag: tip[0] - target[0], len: ctx.point3D_distance(tip, pivot)});
  }
  return out;
}
const move = f => [f < 10 ? f * 2 : 20, 0, 0];  // pivot slides 20 units in 10 frames, then stops

test('a segment lags behind a moving pivot, overshoots when it stops, then settles', () => {
  const r = run(move, 80, 0.3, 0.15);
  assert.ok(r[5].lag < -0.5, 'trails behind while moving: ' + r[5].lag);
  assert.ok(Math.max(...r.slice(10, 30).map(s => s.lag)) > 0.3, 'swings past after the stop');
  assert.ok(Math.abs(r[79].lag) < 0.01, 'settles at rest: ' + r[79].lag);
});
test('segment length is always kept', () => {
  for (const s of run(move, 60, 0.2, 0.05, 0.3)) assert.ok(Math.abs(s.len - 8) < 1e-9, s.len);
});
test('stiffness and damping shape the motion as labelled', () => {
  const peak = (st, d) => Math.max(...run(move, 60, st, d).slice(10).map(s => s.lag));
  const lagWhileMoving = st => run(move, 60, st, 0.15)[5].lag;
  assert.ok(lagWhileMoving(0.1) < lagWhileMoving(0.6), 'softer trails further behind');
  assert.ok(peak(0.3, 0.6) < peak(0.3, 0.05), 'more damping = less overshoot');
  const r = run(move, 60, 1, 0.15); r.forEach(s => assert.ok(Math.abs(s.lag) < 1e-9)); // 100% stiffness = no follow-through
});
test('gravity pulls a sideways-held segment down; with no motion and no gravity it stays exactly on its pose', () => {
  let pivot = [0, 0, 0], target = [8, 0, 0], tip = target, prev = target;
  for (let f = 0; f < 50; f++) { const np = ctx.followthrough_step(tip, prev, pivot, target, 0.2, 0.2, 0.3); prev = tip; tip = np; }
  assert.ok(tip[2] < -0.5, 'sags under gravity: ' + tip[2]);
  const still = run(() => [3, 4, 5], 30, 0.3, 0.15); still.forEach(s => assert.ok(Math.hypot(...s.tip.map((v, i) => v - s.target[i])) < 1e-9));
});
test('the chain is the part (when it hangs from something) plus its freely rotating children', () => {
  const part = (name, extra = {}) => Object.assign({name, value_type: {ROT: true}, type: 'part', animation_layer_root: false, animation_layer_target: '',
    inherit_rotation: true, value: {IK: null, LOOK: null, ROTT: null, POST: null, PATH: null, PAR: null}, tree_list: []}, extra);
  const body = part('body'), cape = part('cape'), cape2 = part('cape2'), aimed = part('aimed'), behind = part('behind');
  aimed.value.LOOK = {}; body.parent = ctx.app; cape.parent = body; cape2.parent = cape; aimed.parent = cape; behind.parent = aimed;
  body.tree_list = [cape]; cape.tree_list = [cape2, aimed]; aimed.tree_list = [behind];
  assert.deepEqual(Array.from(ctx.followthrough_chain(cape), t => t.name), ['cape', 'cape2'], 'aimed part and its children stay rigid');
  assert.deepEqual(Array.from(ctx.followthrough_chain(body), t => t.name), ['cape', 'cape2'], 'a root object itself does not swing');
});
test('bake writes offsets onto an Additive "Follow-through" layer, replaces the old one and is one Undo step', () => {
  const b = fn('action_followthrough_bake');
  assert.ok(b.includes('layer.animation_layer_mode = "additive"') && b.includes('layer.name = "Follow-through ("'));
  assert.ok(b.indexOf('followthrough_layer_remove(old)') < b.indexOf('followthrough_simulate('), 'old layer removed before sampling, so it is not baked on top of itself');
  assert.ok(b.includes('kf.value[e_value.ROT_X] = o[X]') && b.includes('kf.value[e_value.TRANSITION] = "linear"'));
  assert.ok(b.includes('ft_new_tree = history_save_tl(layer)') && b.includes('history_restore_tl(h.ft_old_tree)'));
  assert.ok(b.includes('timeline_region_start != null'), 'uses the timeline region when set');
  const sim = fn('followthrough_simulate');
  assert.ok(sim.includes('tl_parent_switch_seek(f)') && sim.includes('view_transform_rotation_near(followthrough_unscaled(matrix_multiply(simulated, matrix_inverse(mpsim))), ranim)'));
  assert.ok(!/(^|\n)\s*#macro/.test(src), 'no macros outside macros.gml (CppGen)');
  const rm = fn('followthrough_layer_remove');
  assert.ok(rm.indexOf('tl_update_list()') > rm.indexOf('instance_destroy()'), 're-bake crash: rebuild the timeline list right after deleting the old layer, before sampling frames');
});
test('the Transform panel shows Follow-through settings and the Bake button', () => {
  assert.ok(read('tab_frame_editor_transform').includes('tab_followthrough()'));
  assert.ok(read('app_startup_collapse').includes('collapse_register("followthrough")'));
  const init = read('app_startup_interface_timeline');
  for (const v of ['followthrough_stiffness = 0.3', 'followthrough_damping = 0.15', 'followthrough_gravity = 0']) assert.ok(init.includes(v), v);
  const tabs = read('app_startup_interface_tabs');
  for (const t of ['tbx_ft_stiffness', 'tbx_ft_damping', 'tbx_ft_gravity']) assert.ok(tabs.includes(t + ' = new_textbox_integer()'), t);
  const lang = JSON.parse(fs.readFileSync(path.join(__dirname, '../GmProject/datafiles/Data/Languages/english.milanguage'), 'utf8'));
  for (const k of ['followthroughlabel', 'followthroughtip', 'followthroughstiffness', 'followthroughdamping', 'followthroughgravity', 'followthroughbake']) assert.ok(lang[k], k);
  assert.ok(fs.readFileSync(path.join(__dirname, '../GmProject/Mine-imator.yyp'), 'utf8').includes('"path":"scripts/followthrough/followthrough.yy"'));
  assert.ok(fs.readFileSync(path.join(__dirname, '../CppProject/Gml/KeyframeTests.cpp'), 'utf8').includes('followthrough_rotate_about(c, from, to)'));
});
console.log(count + ' follow-through checks passed');
