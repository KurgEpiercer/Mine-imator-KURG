// KURG keyframed parent switch: executes the real playback, smooth-neighbour and graph routines.
// The matrix maths (world pose kept exactly across a switch) is checked natively in --test-keyframes.
const assert = require('assert/strict'), fs = require('fs'), path = require('path'), vm = require('vm');
const {ctx, keys, sample, close, read, translate} = require('./verify_smooth.cjs');
let count = 0;
const test = (name, fn) => {fn(); count++; console.log('PASS ' + name);};
ctx.array_create = (n, v) => new Array(n).fill(v);
ctx.X = 0; ctx.Y = 1; ctx.point_lerp = (a, b, t) => [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t];
for (const n of ['bezier_curve_cubic', 'ease_bezier_curve', 'tl_graph_bezier', 'tl_graph_sample', 'tl_graph_value']) vm.runInContext(translate(read(n)), ctx, {filename: n});
const graph = t => ctx.tl_graph_value({keyframe_list: ctx.keyframe_list, value: ctx.value}, 'POS_X', t);
const parents = list => list.forEach((p, i) => ctx.keyframe_list[i].value.PARENT_TARGET = p);
const HAND = {name: 'hand'}, TABLE = {name: 'table'};

test('the pose holds until a parent switch, then uses the new parent\'s values from the switch key on', () => {
  for (const tr of ['linear', 'easeinoutquad', 'bezier', 'smooth', 'spline']) {
    keys([0, 10, 20, 30], [5, 8, -40, -30], tr); parents([TABLE, TABLE, HAND, HAND]);
    close(sample(5), (() => { keys([0, 10], [5, 8], tr); return sample(5); })(), 1e-9); // same parent: normal motion
    keys([0, 10, 20, 30], [5, 8, -40, -30], tr); parents([TABLE, TABLE, HAND, HAND]);
    for (const t of [10, 12.5, 15, 19.9]) close(sample(t), 8);                         // held across the switch
    close(sample(20), -40); assert.equal(ctx.value.PARENT_TARGET, HAND);
    sample(15); assert.equal(ctx.value.PARENT_TARGET, TABLE, 'still on the old parent before the switch key');
    assert.ok(sample(25) < -30 && sample(25) > -40);                                   // moves again on the new parent
  }
});
test('a neighbour keyed in another parent\'s space does not bend Smooth/Spline segments', () => {
  for (const tr of ['smooth', 'spline']) {
    keys([0, 10, 19], [0, 10, 4], tr); parents([TABLE, TABLE, TABLE]);
    const plain = [2, 5, 8, 12, 15, 18].map(sample);
    keys([0, 10, 19, 20], [0, 10, 4, 500], tr); parents([TABLE, TABLE, TABLE, HAND]);
    [2, 5, 8, 12, 15, 18].map(sample).forEach((v, i) => close(v, plain[i], 1e-9));
    keys([0, 1, 10, 19], [-500, 0, 10, 4], tr); parents([HAND, TABLE, TABLE, TABLE]);
    keys([1, 10, 19], [0, 10, 4], tr); parents([TABLE, TABLE, TABLE]);
    const plain2 = [3, 6, 12, 15].map(sample);
    keys([0, 1, 10, 19], [-500, 0, 10, 4], tr); parents([HAND, TABLE, TABLE, TABLE]);
    [3, 6, 12, 15].map(sample).forEach((v, i) => close(v, plain2[i], 1e-9));
  }
});
test('the graph editor draws the same held/switched curve that plays back', () => {
  for (const tr of ['linear', 'smooth', 'spline', 'bezier']) {
    keys([0, 9, 10, 20, 31], [3, 7, -50, -45, -20], tr); parents([null, null, HAND, HAND, TABLE]);
    for (let t = -2; t <= 34; t += 0.25) close(graph(t), sample(t), 1e-9);
  }
});
test('the parent is a per-key object reference handled like the other constraint targets', () => {
  assert.match(read('enums'), /SMOOTH_BIAS,\n\t\tPARENT_TARGET,\n/);
  assert.match(read('app_startup_lists'), /"SMOOTH_BIAS",\n\t\t"PARENT_TARGET",\n/);
  for (const f of ['tl_value_is_obj', 'tl_value_get_save_id', 'tl_value_find_save_id', 'tl_value_default', 'tl_value_interpolate',
    'project_load_find_save_ids', 'tl_keyframe_save', 'history_save_tl', 'history_restore_tl', 'history_save_part_usage_tl',
    'history_restore_part_usage_tl', 'temp_update_model_timeline_tree', 'tl_update_values', 'tl_update_values_smooth', 'tl_graph_sample'])
    assert.ok(read(f).includes('PARENT_TARGET') || read(f).includes('parent_target'), f);
  assert.equal(ctx.tl_value_interpolate('PARENT_TARGET', .7, HAND, TABLE, true), HAND);
  const clean = read('tl_remove_clean');
  assert.equal((clean.match(/value\[e_value\.PARENT_TARGET\] = null/g) || []).length, 2, 'deleting a target clears it on tracks and keys');
  const save = read('history_save_tl'), restore = read('history_restore_tl');
  for (const k of ['usage_tl_parent_target_amount', 'usage_kf_parent_target_amount']) { assert.ok(save.includes(k + ' = 0'), k); assert.ok(restore.includes(k), k); }
});
test('tl_update_matrix follows the parent target and recomputes attached objects after their targets', () => {
  const m = read('tl_update_matrix');
  assert.ok(m.includes('curtl.value[e_value.SCALE_TARGET] != null || curtl.value[e_value.PARENT_TARGET] != null)'), 'second (copy) pass');
  const i = m.indexOf('matrix_parent = tl_parent_switch_target_matrix(value[e_value.PARENT_TARGET])');
  assert.ok(i > m.indexOf('matrix_parent = MAT_IDENTITY') && i < m.indexOf('// Orient to path object'));
  assert.ok(m.includes('instance_exists(value[e_value.PARENT_TARGET]) && value[e_value.PARENT_TARGET] != id'));
  const h = read('tl_parent_switch');
  assert.ok(h.includes('model_part_get_bend_matrix(target.model_part, bend, point3D(0, 0, 0))'), 'arms/legs follow the bent half');
});
test('switching at the playhead keeps prior motion, converts later keys and is one Undo step', () => {
  const a = read('action_tl_parent_switch');
  assert.ok(a.indexOf('tl_parent_switch_key_at(tl, pos - 1) == null') > 0 && a.includes('prevkf = tl_keyframe_add(pos - 1)'));
  assert.ok(a.includes('if (lk.value[e_value.PARENT_TARGET] != oldtarget)\n\t\t\tbreak'), 'stops at the next switch');
  assert.ok(a.includes('tl_parent_switch_seek(lk.position)'), 'later keys converted at their own frame');
  assert.ok(a.indexOf('h = history_set(action_tl_parent_switch)') > a.indexOf('if (oldtarget == target)'), 'no empty history step');
  assert.ok(a.includes('h.save_default_keyframe_type = setting_default_keyframe_type'), 'Redo can create keys');
  assert.ok(a.includes('!tl_parent_switch_valid_target(tl, target)'));
  const v = read('tl_parent_switch');
  assert.ok(v.includes('tl.type != e_tl_type.BODYPART') && v.includes('if (t = tl)\n\t\t\treturn false'), 'no rig parts, no loops');
});
test('the frame editor offers "Parent from this frame" for movable objects', () => {
  const t = read('tab_frame_editor_transform');
  assert.ok(t.includes('if (tl_parent_switch_allowed(tl_edit))'));
  assert.ok(t.includes('draw_button_menu("frameeditorparentswitch", e_menu.TIMELINE, dx, dy, dw, 24, ptarget, ptext, action_tl_parent_switch'));
  assert.ok(read('draw_button_menu').includes('m.menu_name != "frameeditorparentswitch"'), 'the object itself is not offered');
  const lang = JSON.parse(fs.readFileSync(path.join(__dirname, '../GmProject/datafiles/Data/Languages/english.milanguage'), 'utf8'));
  assert.ok(lang.frameeditorparentswitch && lang.frameeditorparentswitchnone);
  const yyp = fs.readFileSync(path.join(__dirname, '../GmProject/Mine-imator.yyp'), 'utf8');
  for (const n of ['tl_parent_switch', 'action_tl_parent_switch']) assert.ok(yyp.includes(`"path":"scripts/${n}/${n}.yy"`), n);
  assert.ok(fs.readFileSync(path.join(__dirname, '../CppProject/Gml/KeyframeTests.cpp'), 'utf8').includes('tl_parent_switch_local(world, build(newp))'));
});
console.log(count + ' parent switch checks passed');
