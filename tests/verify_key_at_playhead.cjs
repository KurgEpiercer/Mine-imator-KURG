// KURG: pose edits key the playhead instead of silently editing selected keys elsewhere.
// Executes the real tl_value_set_start keyframe-targeting code (up to history registration).
const assert = require('assert/strict'), fs = require('fs'), path = require('path'), vm = require('vm');
const {read, translate} = require('./verify_smooth.cjs');
let count = 0;
const test = (name, fn) => {fn(); count++; console.log('PASS ' + name);};

const src = read('tl_value_set_start');
const body = src.split('// Register history')[0].split('function tl_value_set_start(script, combine, refreshscene = true)\n{')[1];
const jsBody = translate(body)
  .replace(/if \(ik_pose_edit_start\(script\)\)\n\t\treturn 0/, '')
  .replace(/with \(app\)\n\t\{[\s\S]*?\n\t\}\n/, '')
  .replace(/with \((obj_keyframe|obj_timeline)\)\n\t\{/g, (_, o) => `for (const self of ${o}) with (self) {`)
  .replace(/with \(obj_timeline\)\n\t\t\tif/g, 'for (const tl of obj_timeline) with (tl) if');
const propSrc = translate(read('tl_value_set_is_keyframe_property'));

function scene(marker, tracks, viewport = true) {
  // tracks: [{selected, keys: [{position, selected}]}]
  const keyframes = [], timelines = [];
  for (const t of tracks) {
    const tl = {animated: true, selected: t.selected, keyframe_list: [], keyframe_select: null, keyframe_select_amount: t.keys.filter(k => k.selected).length, created_at: []};
    for (const k of t.keys) { const kf = {position: k.position, selected: !!k.selected, edit: false, created: false, timeline: tl};
      tl.keyframe_list.push(kf); keyframes.push(kf); if (kf.selected) tl.keyframe_select = kf; }
    timelines.push(tl);
  }
  const names = ['action_tl_frame_transition', 'action_tl_frame_ease_all', 'action_tl_frame_ease_set_all', 'action_tl_frame_ease_in',
    'action_tl_frame_ease_in_x', 'action_tl_frame_ease_in_y', 'action_tl_frame_ease_out', 'action_tl_frame_ease_out_x',
    'action_tl_frame_ease_out_y', 'action_tl_frame_smooth_tension', 'action_tl_frame_smooth_bias', 'action_smear_key',
    'action_tl_frame_rot', 'action_tl_frame_pos_xyz', 'action_tl_frame_visible'];
  const ctx = vm.createContext({app: {timeline_marker: marker, viewport_edit: viewport}, obj_keyframe: keyframes, obj_timeline: timelines, null: null,
    ds_list_size: a => a.length, ik_pose_edit_start: () => false, action_tl_play_break() {}, round: Math.round, ...Object.fromEntries(names.map(n => [n, n]))});
  ctx.tl_keyframe_add = function (pos) { const tl = timelines.find(t => t === this.__tl); return null; };
  vm.runInContext(propSrc, ctx);
  // tl_keyframe_add runs in the timeline's scope in GML; emulate by reading the current `with` target.
  vm.runInContext(`function run(script, combine) { var tl_keyframe_add = (pos) => { const kf = {position: pos, selected: false, edit: false, created: false, timeline: self_tl};
      self_tl.keyframe_list.push(kf); self_tl.keyframe_list.sort((a, b) => a.position - b.position); obj_keyframe.push(kf); return kf; }; var self_tl = null;
    ${jsBody.replace(/for \(const self of obj_timeline\) with \(self\) \{/, 'for (const self of obj_timeline) with (self) { self_tl = self;')}
    return combine; }`, ctx);
  return {ctx, keyframes, timelines, run: s => ctx.run(s, true)};
}
const edited = s => s.keyframes.filter(k => k.edit).map(k => k.position);

test('rotating with an old key selected elsewhere creates a new key at the playhead and leaves the old one alone', () => {
  const s = scene(30, [{selected: true, keys: [{position: 10, selected: true}, {position: 50}]}]);
  const combine = s.run('action_tl_frame_rot');
  assert.deepEqual(edited(s), [30]);
  const kf30 = s.keyframes.find(k => k.position === 30);
  assert.ok(kf30 && kf30.created, 'new key created at the playhead');
  assert.equal(s.keyframes.find(k => k.position === 10).edit, false);
  assert.equal(combine, false, 'creating a key starts a new history step');
});
test('a clicked (selected) key under the playhead is edited, not duplicated', () => {
  const s = scene(10, [{selected: true, keys: [{position: 10, selected: true}, {position: 50}]}]);
  s.run('action_tl_frame_rot');
  assert.deepEqual(edited(s), [10]); assert.equal(s.keyframes.length, 2);
});
test('an unselected key under the playhead is edited too (normal Mine-imator behaviour)', () => {
  const s = scene(50, [{selected: true, keys: [{position: 10}, {position: 50}]}]);
  s.run('action_tl_frame_pos_xyz');
  assert.deepEqual(edited(s), [50]); assert.equal(s.keyframes.length, 2);
});
test('several selected tracks each get a key at the playhead; selected keys at other frames stay untouched', () => {
  const s = scene(20, [{selected: true, keys: [{position: 0, selected: true}]}, {selected: true, keys: [{position: 20, selected: true}, {position: 40, selected: true}]}]);
  s.run('action_tl_frame_rot');
  assert.deepEqual(edited(s).sort((a, b) => a - b), [20, 20]);
  assert.equal(s.keyframes.filter(k => k.position === 20).length, 2);
});
test('keyframe-property edits (transition, ease, Tension/Bias, smear switch) still apply to every selected key', () => {
  for (const script of ['action_tl_frame_transition', 'action_tl_frame_ease_in_x', 'action_tl_frame_ease_set_all', 'action_tl_frame_smooth_tension', 'action_tl_frame_smooth_bias', 'action_smear_key']) {
    const s = scene(30, [{selected: true, keys: [{position: 10, selected: true}, {position: 50, selected: true}, {position: 70}]}]);
    s.run(script);
    assert.deepEqual(edited(s), [10, 50], script); assert.equal(s.keyframes.length, 3, script + ' must not create a key');
  }
});
test('panel value edits apply to every selected key when several are selected, wherever the playhead is', () => {
  for (const marker of [10, 30, 90]) {
    const s = scene(marker, [{selected: true, keys: [{position: 10, selected: true}, {position: 50, selected: true}, {position: 70}]},
      {selected: true, keys: [{position: 20, selected: true}]}], false);
    s.run('action_tl_frame_rot');
    assert.deepEqual(edited(s).sort((a, b) => a - b), [10, 20, 50]); assert.equal(s.keyframes.length, 4, 'no new key');
  }
});
test('viewport posing with several keys selected still only touches the playhead', () => {
  const s = scene(30, [{selected: true, keys: [{position: 10, selected: true}, {position: 50, selected: true}]}]);
  s.run('action_tl_frame_rot');
  assert.deepEqual(edited(s), [30]);
});
test('a panel edit with one old key selected still keys the playhead', () => {
  const s = scene(30, [{selected: true, keys: [{position: 10, selected: true}, {position: 50}]}], false);
  s.run('action_tl_frame_rot');
  assert.deepEqual(edited(s), [30]);
});
test('every view draw is marked as viewport editing, and edits of other keys never merge into the previous undo step', () => {
  for (const f of ['view_area_draw', 'window_draw']) assert.match(read(f), /viewport_edit = true\s+(view_draw\(\w+\)\s+)+viewport_edit = false/);
  assert.match(src, /!tl_value_set_same_keys\(history\[0\]\)\)\s+combine = false/);
});
test('with nothing selected, any edit keys the playhead as before', () => {
  const s = scene(15, [{selected: true, keys: [{position: 0}]}]);
  s.run('action_tl_frame_transition');
  assert.deepEqual(edited(s), [15]);
});
test('every gizmo and frame-editor value edit goes through the same targeting', () => {
  for (const f of ['view_control_bend', 'view_control_move_plane', 'view_control_scale_all', 'view_control_rotate'])
    assert.ok(read(f).includes('tl_value_set_start('), f);
  const yyp = fs.readFileSync(path.join(__dirname, '../GmProject/Mine-imator.yyp'), 'utf8');
  assert.ok(yyp.includes('"path":"scripts/tl_value_set_is_keyframe_property/tl_value_set_is_keyframe_property.yy"'));
});
console.log(count + ' key-at-playhead checks passed');
