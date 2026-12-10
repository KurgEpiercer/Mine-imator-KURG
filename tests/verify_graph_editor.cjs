// KURG graph editor: the graph's side-effect-free evaluator must draw exactly what playback produces,
// and the editor must be wired into the timeline, project, language file and Undo/Redo.
const assert = require('assert/strict'), fs = require('fs'), path = require('path'), vm = require('vm');
const {ctx, keys, sample, close, read, translate} = require('./verify_smooth.cjs');
let count = 0;
const test = (name, fn) => {fn(); count++; console.log('PASS ' + name);};

// Playback uses the real ease_bezier_curve; the graph uses its allocation-free scalar copy.
ctx.X = 0; ctx.Y = 1; ctx.abs = Math.abs; ctx.array_create = (n, v) => new Array(n).fill(v);
ctx.point_lerp = (a, b, t) => [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t];
for (const n of ['bezier_curve_cubic', 'ease_bezier_curve', 'tl_graph_bezier', 'tl_graph_sample', 'tl_graph_value'])
  vm.runInContext(translate(read(n)), ctx, {filename: n});
const graph = (t, vid = 'POS_X') => ctx.tl_graph_value({keyframe_list: ctx.keyframe_list, value: ctx.value}, vid, t);

const transitions = ['linear', 'instant', 'easeinquad', 'easeoutcubic', 'easeinoutquad', 'smooth', 'spline', 'bezier'];
test('graph curve equals playback for every transition, including before the first and after the last key', () => {
  for (const tr of transitions) {
    keys([4, 10, 13, 25, 30], [2, -6, 9, 9, -1], tr);
    ctx.keyframe_list.forEach((kf, i) => Object.assign(kf.value, {EASE_IN_X: [1, .2, .7, .4, 1][i], EASE_IN_Y: [0, .9, -.3, .1, 0][i], EASE_OUT_X: [0, .8, .3, .5, 0][i], EASE_OUT_Y: [1, .2, 1.4, .9, 1][i]}));
    for (let t = 0; t <= 34; t += 0.25) close(graph(t), sample(t), 1e-9);
  }
});
test('one-pass curve sampling equals per-time evaluation and playback for every sample', () => {
  for (const tr of transitions) {
    keys([4, 10, 13, 25, 30], [2, -6, 9, 9, -1], tr);
    const tl = {keyframe_list: ctx.keyframe_list, value: ctx.value};
    const arr = ctx.tl_graph_sample(tl, 'POS_X', -1.3, 0.37, 110);
    assert.equal(arr.length, 110);
    arr.forEach((v, i) => { const t = -1.3 + i * 0.37; close(v, graph(t), 1e-12); close(v, sample(t), 1e-9); });
  }
  keys([], [], 'linear'); ctx.value.POS_X = 2.5;
  assert.deepEqual(Array.from(ctx.tl_graph_sample({keyframe_list: [], value: ctx.value}, 'POS_X', 0, 1, 4)), [2.5, 2.5, 2.5, 2.5]);
});
test('the graph samples once per frame and draws each curve as a single line strip', () => {
  const g = read('tab_timeline_graph');
  assert.ok(!g.includes('tl_graph_value('), 'no per-point evaluation in the draw loop');
  assert.equal((g.match(/tl_graph_sample\(/g) || []).length, 1);
  assert.ok(!g.includes('draw_line_ext('), 'no per-segment draw calls');
  assert.ok(g.includes('draw_primitive_begin(pr_linestrip)'));
  const code = name => read(name).split('\n').map(l => l.split('//')[0]).join('\n');
  assert.ok(!code('tl_graph_sample').includes('ease_bezier_curve') && !code('tl_graph_bezier').includes('['), 'scalar Bezier, no arrays');
});
test('mixed transitions per key use each segment\'s own type and neighbours', () => {
  keys([0, 8, 16, 24, 32], [0, 10, -5, 20, 3], 'linear');
  const kinds = ['spline', 'smooth', 'easeinoutquad', 'linear', 'instant'];
  ctx.keyframe_list.forEach((kf, i) => kf.value.TRANSITION = kinds[i]);
  for (let t = 0; t <= 34; t += 0.5) close(graph(t), sample(t), 1e-9);
});
test('each axis is evaluated independently', () => {
  keys([0, 10, 20], [0, 0, 0], 'spline');
  ctx.keyframe_list[1].value.POS_Y = 7; ctx.keyframe_list[2].value.ROT_Z = -40;
  for (let t = 0; t <= 20; t += 1) {
    sample(t);
    close(graph(t, 'POS_Y'), ctx.value.POS_Y, 1e-9); close(graph(t, 'ROT_Z'), ctx.value.ROT_Z, 1e-9);
    close(graph(t, 'POS_X'), 0, 1e-9);
  }
});
test('evaluating the graph never changes the track\'s live state', () => {
  keys([0, 10, 20], [0, 10, 0], 'smooth'); sample(5);
  const before = JSON.stringify([ctx.value, ctx.keyframe_current && ctx.keyframe_current.position, ctx.keyframe_progress]);
  for (let t = -3; t < 25; t += 0.3) graph(t, 'SCA_X');
  assert.equal(JSON.stringify([ctx.value, ctx.keyframe_current && ctx.keyframe_current.position, ctx.keyframe_progress]), before);
});
test('empty and single-key tracks draw a flat line', () => {
  keys([], [], 'linear'); ctx.value.POS_X = 3; close(graph(12), 3);
  keys([5], [8], 'spline'); close(graph(0), 8); close(graph(50), 8);
});
test('the timeline toggles the graph, hides keyframe rows and blocks row clicks while it is shown', () => {
  const src = read('tab_timeline');
  assert.match(src, /draw_button_icon\("timelinegraph"[^\n]*icons\.EASE_CUSTOM/);
  assert.match(src, /if \(timeline_graph\)\n\t\{\n\t\ttab_timeline_graph\(tlx, tly, tlw, markerh\)\n\t\tmouseintl = false/);
  assert.ok(src.includes('t < ds_list_size(tree_visible_list) && !timeline_graph; t++'));
  const init = read('app_startup_interface_timeline');
  for (const v of ['timeline_graph = false', 'timeline_graph_axis = [true, true, true]', 'timeline_graph_drag_kf = null']) assert.ok(init.includes(v), v);
});
test('the graph uses the editor\'s axis labels/colours and records drags through history', () => {
  const g = read('tab_timeline_graph');
  assert.ok(g.includes('var axisoff = [0, (setting_z_is_up ? 1 : 2), (setting_z_is_up ? 2 : 1)];'));
  assert.ok(g.includes('[c_axisred, c_axisgreen, c_axisblue]'));
  assert.ok(g.includes('action_tl_graph_key_value(tl, timeline_graph_drag_kfs, timeline_graph_drag_vids, timeline_graph_drag_starts, dnew)'));
  assert.ok(g.includes('tl_value_clamp(timeline_graph_drag_vids[i], timeline_graph_drag_starts[i] + delta)'));
  assert.ok(g.includes('if (!keyboard_check(vk_alt))') && g.includes('if (!skf.selected)'), 'value drag moves every selected key on every shown axis; Alt only the grabbed point');
  assert.ok(!/\blog10\(/.test(g), 'no native log10');
  assert.ok(g.includes('!tl.lock'));
});
test('graph Undo/Redo restores the exact axis value on the key at the recorded time', () => {
  const src = translate(read('action_tl_graph_key_value'));
  const tl = {keyframe_list: [{position: 0, value: {POS_Z: 1}}, {position: 12, value: {POS_Z: 5}}], update_matrix: false};
  let hist = null;
  const h = vm.createContext({history_undo: false, history_redo: false, history_data: null, null: null,
    history_set: () => (hist = {}), save_id_get: () => 'tl1', save_id_find: id => id === 'tl1' ? tl : null,
    instance_exists: () => true, ds_list_size: a => a.length, tl_update_matrix() {}, obj_timeline: [],
    array_length: a => a.length, array_copy_1d: a => a.slice(), e_value: {POS_Z: 'POS_Z'}});
  vm.runInContext(src.replace(/with \(obj_timeline\)\n\t\ttl_update_values\(\)/, ''), h);
  const k = tl.keyframe_list;
  h.action_tl_graph_key_value(tl, [k[1]], ['POS_Z'], [5], [5]); assert.equal(hist, null, 'no-op drag records nothing');
  k[0].value.POS_Z = 3; k[1].value.POS_Z = 7;
  h.action_tl_graph_key_value(tl, [k[1], k[0]], ['POS_Z', 'POS_Z'], [5, 1], [7, 3]);
  assert.deepEqual(JSON.parse(JSON.stringify([hist.graph_pos, hist.graph_old, hist.graph_new])), [[12, 0], [5, 1], [7, 3]]);
  h.history_data = hist; h.history_undo = true; h.action_tl_graph_key_value(); assert.deepEqual([k[0].value.POS_Z, k[1].value.POS_Z], [1, 5]);
  h.history_undo = false; h.history_redo = true; h.action_tl_graph_key_value(); assert.deepEqual([k[0].value.POS_Z, k[1].value.POS_Z], [3, 7]);
});
test('scripts are registered and all graph strings exist', () => {
  const yyp = fs.readFileSync(path.join(__dirname, '../GmProject/Mine-imator.yyp'), 'utf8');
  for (const n of ['tab_timeline_graph', 'action_tl_graph_key_value', 'tl_graph_value']) {
    assert.ok(yyp.includes(`"path":"scripts/${n}/${n}.yy"`), n);
    assert.ok(fs.existsSync(path.join(__dirname, `../GmProject/scripts/${n}/${n}.yy`)), n);
  }
  const lang = JSON.parse(fs.readFileSync(path.join(__dirname, '../GmProject/datafiles/Data/Languages/english.milanguage'), 'utf8'));
  assert.ok(lang.timelinegraphnoselection && lang.timelinegraphnochannels);
  assert.ok(lang['tooltip/']['tl/'].graphenable && lang['tooltip/']['tl/'].graphdisable);
});
// ---- Curve (ease) dragging ----
const realBezier = () => {
  ctx.X = 0; ctx.Y = 1; ctx.abs = Math.abs;
  ctx.point_lerp = (a, b, t) => [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t];
  for (const n of ['bezier_curve_cubic', 'ease_bezier_curve']) vm.runInContext(translate(read(n)), ctx, {filename: n});
  vm.runInContext(translate(read('tl_graph_ease_fit')), ctx, {filename: 'tl_graph_ease_fit'});
};
const toBezier = (kf, fit) => Object.assign(kf.value, {TRANSITION: 'bezier', EASE_IN_X: 1 / 3, EASE_IN_Y: fit[0], EASE_OUT_X: 2 / 3, EASE_OUT_Y: fit[1]});
test('grabbing a segment converts it to a Bezier that matches its current shape (no jump)', () => {
  realBezier();
  for (const tr of ['linear', 'easeinoutquad', 'easeincubic', 'smooth', 'spline']) {
    keys([0, 12, 24, 36], [0, 10, -4, 6], tr);
    const before = []; for (let t = 12; t <= 24; t += 0.5) before.push(graph(t));
    const fit = Array.from(ctx.tl_graph_ease_fit({keyframe_list: ctx.keyframe_list, value: ctx.value}, 1, 'POS_X'));
    toBezier(ctx.keyframe_list[1], fit);
    let worst = 0, i = 0; for (let t = 12; t <= 24; t += 0.5) worst = Math.max(worst, Math.abs(graph(t) - before[i++]));
    assert.ok(worst < (tr === 'linear' ? 0.02 : 0.45), tr + ' max deviation ' + worst);
    for (let t = 12; t <= 24; t += 0.5) close(graph(t), sample(t), 1e-9); // graph still equals playback
  }
});
test('dragging the line moves the grabbed point onto the mouse value and keeps both ends on their keys', () => {
  realBezier();
  keys([0, 20], [0, 10], 'linear');
  const kf = ctx.keyframe_list[0]; toBezier(kf, [1 / 3, 2 / 3]);
  for (const [u, target] of [[0.25, 6], [0.5, 2], [0.8, 12], [0.5, 5]]) {
    toBezier(kf, [1 / 3, 2 / 3]);
    // Same math as tab_timeline_graph: solve x(s)=u, then minimal-norm update of the two control heights.
    let lo = 0, hi = 1, s = .5; for (let i = 0; i < 30; i++) { s = (lo + hi) / 2; const xs = 3*(1-s)*(1-s)*s*kf.value.EASE_IN_X + 3*(1-s)*s*s*kf.value.EASE_OUT_X + s*s*s; if (xs < u) lo = s; else hi = s; }
    const c1 = 3*(1-s)*(1-s)*s, c2 = 3*(1-s)*s*s, e0 = c1*kf.value.EASE_IN_Y + c2*kf.value.EASE_OUT_Y + s*s*s;
    const d = (target - 0) / 10 - e0, nn = c1*c1 + c2*c2;
    kf.value.EASE_IN_Y += d * c1 / nn; kf.value.EASE_OUT_Y += d * c2 / nn;
    close(graph(u * 20), target, 0.05); close(graph(0), 0); close(graph(20), 10);
  }
  const g = read('tab_timeline_graph');
  for (const f of ['var d = (timeline_graph_drag_value - timeline_graph_ease_v1) / timeline_graph_ease_dv - timeline_graph_ease_e0;',
    'clamp(timeline_graph_ease_y1 + d * timeline_graph_ease_c1 / nn, -3, 4)', 'clamp(timeline_graph_ease_y2 + d * timeline_graph_ease_c2 / nn, -3, 4)',
    'var xs = 3 * (1 - s) * (1 - s) * s * bx1 + 3 * (1 - s) * s * s * bx2 + s * s * s;',
    'ep[0] = "bezier"', 'action_tl_graph_key_ease(tl, kf, timeline_graph_ease_old, newvals, easevids)',
    'if (list[|si].value[vid] == list[|si + 1].value[vid])'])
    assert.ok(g.includes(f), f);
  assert.ok(g.indexOf('// Start reshaping') > g.indexOf('if (hoverkf == null && mouseon'), 'key points take priority over the line');
});
test('ease Undo/Redo restores transition and all four ease values together', () => {
  const tl = {keyframe_list: [{position: 3, value: {TRANSITION: 'smooth', EASE_IN_X: 1, EASE_IN_Y: 0, EASE_OUT_X: 0, EASE_OUT_Y: 1}}], update_matrix: false};
  let hist = null;
  const h = vm.createContext({history_undo: false, history_redo: false, history_data: null, null: null,
    history_set: () => (hist = {graph_old: [], graph_new: []}), save_id_get: () => 'a', save_id_find: id => id === 'a' ? tl : null,
    instance_exists: () => true, array_length: a => a.length, array_copy_1d: a => a.slice(), ds_list_size: a => a.length, tl_update_matrix() {}, obj_timeline: [],
    e_value: {TRANSITION: 'TRANSITION', EASE_IN_X: 'EASE_IN_X', EASE_IN_Y: 'EASE_IN_Y', EASE_OUT_X: 'EASE_OUT_X', EASE_OUT_Y: 'EASE_OUT_Y'}});
  vm.runInContext(translate(read('action_tl_graph_key_ease')).replace(/with \(obj_timeline\)\n\t\ttl_update_values\(\)/, ''), h);
  const old = ['smooth', 1, 0, 0, 1], neu = ['bezier', 1 / 3, 0.9, 2 / 3, 1.4];
  h.action_tl_graph_key_ease(tl, tl.keyframe_list[0], old, old); assert.equal(hist, null);
  Object.assign(tl.keyframe_list[0].value, {TRANSITION: 'bezier', EASE_IN_X: 1 / 3, EASE_IN_Y: 0.9, EASE_OUT_X: 2 / 3, EASE_OUT_Y: 1.4});
  h.action_tl_graph_key_ease(tl, tl.keyframe_list[0], old, neu);
  h.history_data = hist; h.history_undo = true; h.action_tl_graph_key_ease();
  assert.deepEqual(Object.values(tl.keyframe_list[0].value), old);
  h.history_undo = false; h.history_redo = true; h.action_tl_graph_key_ease();
  assert.deepEqual(Object.values(tl.keyframe_list[0].value), neu);
  const yyp = fs.readFileSync(path.join(__dirname, '../GmProject/Mine-imator.yyp'), 'utf8');
  for (const n of ['action_tl_graph_key_ease', 'tl_graph_ease_fit']) assert.ok(yyp.includes(`"path":"scripts/${n}/${n}.yy"`), n);
  const lang = JSON.parse(fs.readFileSync(path.join(__dirname, '../GmProject/datafiles/Data/Languages/english.milanguage'), 'utf8'));
  assert.ok(lang.timelinegrapheasebezier);
  assert.ok(read('app_startup_interface_timeline').includes('timeline_graph_ease_kf = null'));
});
test('dragging on empty graph space box-selects keys like the keyframe rows (replace / Shift add / Ctrl remove, undoable)', () => {
  const g = read('tab_timeline_graph');
  const start = g.indexOf('// Start a box selection on empty graph space');
  assert.ok(start > g.indexOf('// Start reshaping') && g.includes('if (hoverkf == null && hoverseg < 0 && mouseon && window_busy == "" && mouse_y >= py && mouse_left_pressed)'), 'only on empty space; keys and lines keep priority');
  assert.ok(g.includes('draw_box_selection(min(sx0, sx1), min(sy0, sy1), abs(sx1 - sx0), abs(sy1 - sy0))'));
  assert.ok(g.includes('var mode = (keyboard_check(vk_control) ? 2 : (keyboard_check(vk_shift) ? 1 : 0));'));
  assert.ok(g.includes('if (kf.position < t0 || kf.position > t1)') && g.includes('if (kv >= v0 && kv <= v1)'), 'inside the box in time and value on any shown axis');
  assert.ok(g.includes('string_pos("timelinegraph", window_busy) == 1'), 'range stays locked while selecting');
  // Run the real action on a small scene
  const src = translate(read('action_tl_graph_select'));
  const keys = [0, 1, 2, 3].map(i => ({id: i, selected: i === 3, highlight_until: 5}));
  const log = [];
  const c = vm.createContext({history_undo: false, history_redo: false, history_data: null, null: null, array_length: a => a.length,
    history_set: () => ({}), history_save_tl_select() { log.push('save'); }, history_save_tl_select_new() { log.push('new'); }, app_update_tl_edit() {},
    instance_exists: () => true, tl_keyframes_deselect_all: () => keys.forEach(k => k.selected = false),
    tl_keyframe_select: k => k.selected = true, tl_keyframe_deselect: k => k.selected = false});
  vm.runInContext(src, c);
  c.action_tl_graph_select([keys[0], keys[1]], 0); assert.deepEqual(keys.map(k => k.selected), [true, true, false, false], 'replace');
  c.action_tl_graph_select([keys[2]], 1); assert.deepEqual(keys.map(k => k.selected), [true, true, true, false], 'Shift adds');
  c.action_tl_graph_select([keys[0]], 2); assert.deepEqual(keys.map(k => k.selected), [false, true, true, false], 'Ctrl removes');
  c.action_tl_graph_select([], 0); assert.deepEqual(keys.map(k => k.selected), [false, false, false, false], 'empty click clears');
  assert.deepEqual(log.slice(0, 2), ['save', 'new'], 'selection before/after saved for Undo');
  assert.ok(fs.readFileSync(path.join(__dirname, '../GmProject/Mine-imator.yyp'), 'utf8').includes('"path":"scripts/action_tl_graph_select/action_tl_graph_select.yy"'));
});
test('graph keys move in time when dragged sideways (hand-off to the timeline key move: snapping, multi-key, Undo)', () => {
  const g = read('tab_timeline_graph');
  const d = g.slice(g.indexOf('if (window_busy == "timelinegraphdrag")' + String.fromCharCode(10)));
  const pick = d.indexOf('if (mdx > mdy)'), start = d.indexOf('action_tl_keyframes_move_start(kf)');
  assert.ok(pick > 0 && start > pick && d.indexOf('timeline_move_kf_mouse_pos = timeline_graph_drag_mouse_pos') > start, 'sideways drag starts a key move from the press frame');
  assert.ok(d.indexOf('if (timeline_graph_drag_mode == 1)') > start, 'value only changes after an up/down drag was picked');
  assert.ok(g.includes('timeline_graph_drag_mouse_pos = timeline_mouse_pos') && g.includes('|| window_busy == "timelinemovekeyframes")'), 'press frame stored; range frozen while moving');
  assert.ok(read('app_startup_interface_timeline').includes('timeline_graph_drag_mode = 0'));
  const t = read('tab_timeline');
  assert.ok(t.indexOf('// Moving keyframes') > t.indexOf('tab_timeline_graph(tlx'), 'timeline move update still runs in graph mode');
  // Direction pick, as the code decides it
  const mode = (dx, dy) => Math.max(Math.abs(dx), Math.abs(dy)) < 4 ? 'none' : (Math.abs(dx) > Math.abs(dy) ? 'time' : 'value');
  assert.deepEqual([mode(2, 1), mode(6, 2), mode(-5, 4), mode(3, -7), mode(4, 4)], ['none', 'time', 'time', 'value', 'value']);
});
test('double-click off the keys adds a key at that frame with the curve value; a click on a curve without dragging changes nothing', () => {
  const g = read('tab_timeline_graph');
  const i = g.indexOf('mouse_left_double_pressed && !tl.lock');
  assert.ok(i > 0 && i < g.indexOf("// Start dragging a key's axis") && i < g.indexOf('// Start reshaping a segment'), 'runs before key drag / ease / box select can take the click');
  const b = g.slice(i, g.indexOf("// Start dragging a key's axis"));
  assert.ok(b.indexOf('timeline_marker = newpos') < b.indexOf('tl_update_values()') && b.indexOf('tl_update_values()') < b.indexOf('action_tl_keyframe_create(tl, newpos)'), 'values evaluated at the new frame before the key copies them');
  assert.ok(b.includes('action_tl_keyframe_select_single(tl, existing)') && b.includes('app_mouse_clear()'), 'existing key is selected instead of shifting a duplicate');
  const e = g.slice(g.indexOf('if (window_busy == "timelinegraphease")'));
  assert.ok(e.indexOf('kf.value[easevids[i]] = timeline_graph_ease_old[i]') < e.indexOf('action_tl_graph_key_ease('), 'untouched curve click restores the old transition, no Undo entry');
  // app_mouse_clear() zeroes mouse_click_count; the first click of a double-click ends in these releases
  assert.equal(g.split('mouse_click_count = clicks').length - 1, 2, 'box-select and curve-click releases keep the click count');
});
console.log(count + ' graph editor checks passed');
