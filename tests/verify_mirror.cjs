// Runs the changed GML routines in a small JavaScript test environment.
// This checks behavior; it does not replace compiling and testing Mine-imator itself.
const fs = require('fs');
const path = require('path');
const vm = require('vm');
const assert = require('assert/strict');
const root = process.argv[2] || path.join(__dirname, '..');
const scripts = path.join(root, 'GmProject/scripts');
const names = ['tl_mirror_part_name', 'tl_mirror_timeline', 'tl_keyframe_mirror_values',
  'tl_keyframe_highlight', 'action_tl_keyframes_mirror', 'tl_keyframes_paste', 'action_tl_keyframes_paste'];
function closeParen(s, start) {
  let depth = 0, quote = '';
  for (let i = start; i < s.length; i++) {
    const c = s[i];
    if (quote) { if (c === quote && s[i - 1] !== '\\') quote = ''; continue; }
    if (c === '"' || c === "'") { quote = c; continue; }
    if (c === '(') depth++;
    if (c === ')' && --depth === 0) return i;
  }
  throw Error('Unclosed condition');
}
function translate(s) {
  s = s.replace(/\/\/[^\n]*/g, '').replace(/\[[|?]/g, '[');
  // GML function arguments take precedence over with-instance fields; JS with does the reverse.
  if (/function\s+\w+\(position\b/.test(s))
    s = s.replace(/(?<![.\w])position\b/g, '__arg_position');
  s = s.replace(/\[([^\[\]\n,]+),\s*([^\[\]\n,]+)\]/g, '[($1) + "," + ($2)]');
  // GML uses = for equality within conditions, and in the bend-axis ternary.
  let cursor = 0;
  while (true) {
    const m = /\b(if|while)\s*\(/g;
    m.lastIndex = cursor;
    const match = m.exec(s);
    if (!match) break;
    const open = s.indexOf('(', match.index), end = closeParen(s, open);
    const cond = s.slice(open + 1, end).replace(/(?<![=!<>])=(?!=)/g, '===');
    s = s.slice(0, open + 1) + cond + s.slice(end);
    cursor = open + cond.length + 2;
  }
  s = s.replace(/axis = X \?/g, 'axis === X ?');
  let scope = 0;
  while (true) {
    const match = /\bwith\s*\(/.exec(s);
    if (!match) break;
    const open = s.indexOf('(', match.index), end = closeParen(s, open);
    const expr = s.slice(open + 1, end), name = '__scope' + scope++;
    s = s.slice(0, match.index) + `for (const ${name} of __instances(${expr})) __WITH (${name})` + s.slice(end + 1);
  }
  return s.replace(/__WITH/g, 'with');
}
function fixture() {
  let nextId = 1;
  const timelines = [], frames = [], messages = [];
  const ctx = {
    console, X: 0, Y: 1, Z: 2, history_undo: false, history_redo: false,
    current_time: 1000, setting_keyframe_highlight_seconds: 3, setting_timeline_hide_nonanimated: false,
    make_color_rgb: (r,g,b) => r + g * 256 + b * 65536,
    history: [], history_data: null, copy_kf_amount: 0,
    e_value: Object.fromEntries(['POS_X','POS_Y','POS_Z','ROT_X','ROT_Y','ROT_Z',
      'SCA_X','SCA_Y','SCA_Z','BEND_ANGLE_LEGACY','BEND_ANGLE_X','BEND_ANGLE_Y','BEND_ANGLE_Z','ALPHA']
      .map((v, i) => [v, i])),
    array_copy_1d: a => [...a], array_copy_2d: a => Object.assign([], a),
    array_add: (a, v) => a.push(v), array_length: a => a.length,
    array_contains: (a, v) => a.includes(v), ds_list_size: a => a.length,
    ds_list_delete_value: (a, v) => a.splice(a.indexOf(v), 1),
    string_lower: s => s.toLowerCase(), string_length: s => s.length,
    string_copy: (s, start, len) => s.slice(Math.max(0, start - 1), Math.max(0, start - 1) + len),
    string_delete: (s, start, len) => s.slice(0, start - 1) + s.slice(start - 1 + len),
    instance_exists:x=>x&&typeof x==='object'&&!x.deleted,
    save_id_get: x => x.save_id, save_id_find: id => timelines.find(x => x.save_id === id) || null,
    show_message: m => messages.push(m), text_get: s => s,
    action_tl_play_break() {}, tl_update_values() {}, tl_update_matrix() {}, tl_update_length() {}, project_update_counts() {}, app_update_tl_edit() {},
    __instances: x => Array.isArray(x) ? [...x] : [x],
    history_set() {
      const h = {mirror_from: [], mirror_to: [], mirror_pos: [], mirror_values: [],
        save_kf_amount: 0, save_kf_tl_save_id: [], save_kf_pos: [],
        paste_tl: [], paste_positions: [],
        paste_pos: 0, paste_mirrored: false, copy_kf_amount: 0,
        copy_kf_tl_save_id: [], copy_kf_pos: [], copy_kf_value: [],
        copy_kf_tl_part_of_save_id: [], copy_kf_tl_model_part_name: [],
        history_save_keyframes() {
          this.savedKeys = frames.filter(k => k.selected).map(k => [k.timeline, k.position, [...k.value]]);
          this.save_kf_amount = this.savedKeys.length;
          this.save_kf_tl_save_id = this.savedKeys.map(([t]) => t.save_id);
          this.save_kf_pos = this.savedKeys.map(([,p]) => p);
        },
        history_restore_keyframes() {
          for (const [t, pos, values] of this.savedKeys) {
            const k = t.tl_keyframe_add(pos); k.value = [...values];
          }
        },
        history_save_tl_select() {
          this.selection = timelines.filter(t => t.selected).map(t => [t, t.keyframe_list.filter(k => k.selected).map(k => k.position)]);
        },
        history_restore_tl_select() {
          ctx.tl_keyframes_deselect_all();
          timelines.forEach(t => t.selected = false);
          for (const [t, positions] of this.selection) {
            t.selected = true;
            t.keyframe_list.filter(k => positions.includes(k.position)).forEach(ctx.tl_keyframe_select);
          }
          ctx.tl_edit = this.edit;
          ctx.tl_edit_amount = timelines.filter(t => t.selected).length;
        },
        edit: ctx.tl_edit};
      ctx.history.unshift(h); return h;
    },
    tl_keyframes_deselect_all() {
      frames.forEach(k => k.selected = false);
      timelines.forEach(t => {t.keyframe_select = null; t.keyframe_select_amount = 0;});
    },
    tl_deselect_all() {
      ctx.tl_keyframes_deselect_all();
      timelines.forEach(t => t.selected = false);
      ctx.tl_edit_amount = 0; ctx.tl_edit = null;
    },
    tl_keyframe_select(k) {
      k.highlight_until = 0;
      if (k.selected) return;
      k.selected = true;
      if (!k.timeline.selected) {k.timeline.selected = true; ctx.tl_edit_amount++; ctx.tl_edit = k.timeline;}
      k.timeline.keyframe_select = k; k.timeline.keyframe_select_amount++;
    },
    tl_keyframes_remove() {
      for (const k of [...frames]) if (k.selected) {
        k.timeline.keyframe_list.splice(k.timeline.keyframe_list.indexOf(k), 1);
        frames.splice(frames.indexOf(k), 1);
      }
    },
    tl_value_find_save_id: (v, old, value) => value,
  };
  ctx.e_value.amount = 14;
  ctx.obj_timeline = timelines; ctx.obj_keyframe = frames; ctx.app = ctx;
  function timeline(name, owner = null) {
    const t = {animated: true, ik_pose_owner:'',save_id: nextId++, model_part_name: name, part_of: owner, part_list: null,
      model_part: owner ? {bend_invert: [false, false, false]} : null,
      selected: false, keyframe_list: [], keyframe_select: null, keyframe_select_amount: 0,
      value: Array(14).fill(0),
      tl_part_find(name) { return this.part_list.find(t => t.model_part_name === name) || null; },
      tl_keyframe_add(pos, existing = null) {
        while (this.keyframe_list.some(k => k.position === pos)) pos++;
        const k = existing || {save_id: nextId++, selected: false, value: [...this.value], highlight_until: 0, highlight_undo_values: null};
        k.id = k;
        k.position = pos; k.timeline = this;
        this.keyframe_list.push(k); this.keyframe_list.sort((a,b) => a.position - b.position);
        if (!existing) frames.push(k);
        return k;
      }};
    t.id = t; timelines.push(t); if (owner) owner.part_list.push(t);
    return t;
  }
  const character = timeline(''); character.part_list = [];
  const left = timeline('Left leg', character), right = timeline('Right leg', character), head = timeline('Head', character);
  ctx.tl_edit = left; ctx.tl_edit_amount = 1; left.selected = true;
  vm.createContext(ctx);
  for (const name of names) {
    const code = translate(fs.readFileSync(path.join(scripts, name, name + '.gml'), 'utf8'));
    vm.runInContext(code, ctx, {filename: name + '.gml.js'});
  }
  function key(t, pos, values, selected = true) {
    const k = t.tl_keyframe_add(pos); k.value = [...values];
    if (selected) ctx.tl_keyframe_select(k);
    return k;
  }
  function copy(keys) {
    ctx.copy_kf_amount = keys.length;
    for (const name of ['tl_save_id','pos','value','tl_part_of_save_id','tl_model_part_name']) ctx['copy_kf_' + name] = [];
    const offset = Math.min(...keys.map(k => k.position));
    keys.forEach((k,i) => {
      ctx.copy_kf_tl_save_id[i] = k.timeline.save_id;
      ctx.copy_kf_tl_part_of_save_id[i] = k.timeline.part_of?.save_id || k.timeline.save_id;
      ctx.copy_kf_tl_model_part_name[i] = k.timeline.model_part_name;
      ctx.copy_kf_pos[i] = k.position - offset;
      k.value.forEach((v,j) => ctx.copy_kf_value[i + ',' + j] = v);
    });
  }
  function undo(action) { ctx.history_data = ctx.history[0]; ctx.history_undo = true; action(); ctx.history_undo = false; }
  function redo(action) { ctx.history_redo = true; action(); ctx.history_redo = false; }
  return {ctx, character, left, right, head, timeline, frames, key, copy, undo, redo, messages};
}
const values = [2,3,4,25,30,-40,1,2,3,0,15,20,-10,0.6];
const mirrored = [-2,3,4,25,-30,40,1,2,3,0,15,-20,10,0.6];
let checks = 0;
function test(name, fn) { fn(); checks++; console.log('PASS ' + name); }
test('GML argument position takes precedence over a with-instance field', () => {
  const probe = {captured: null, obj_keyframe: [{position: 10}], __instances: x => x};
  vm.createContext(probe);
  vm.runInContext(translate('function capture(position) { with (obj_keyframe) { captured = position; } }'), probe);
  probe.capture(99);
  assert.equal(probe.captured, 99);
});
test('name matching and non-limb names', () => {
  const {ctx} = fixture();
  for (const [a,b] of [['Left leg','right leg'],['right_arm','left_arm'],['LeftArm','rightarm'],['Hand.L','hand.r'],['foot_r','foot_l'],['Head','head'],['bright','bright']])
    assert.equal(ctx.tl_mirror_part_name(a), b);
});
test('transform reflection preserves scale, X rotation, X bend, appearance and input', () => {
  const {ctx} = fixture();
  assert.deepEqual(Array.from(ctx.tl_keyframe_mirror_values(values, null, null)), mirrored);
  assert.equal(values[0], 2);
  assert.deepEqual(Array.from(ctx.tl_keyframe_mirror_values(mirrored, null, null)), values);
});
test('opposite bend-invert flags cancel correctly on round trip', () => {
  const {ctx, left, right} = fixture(); right.model_part.bend_invert = [true, false, true];
  const m = ctx.tl_keyframe_mirror_values(values, left, right);
  assert.equal(m[10], -15); assert.equal(m[11], -20); assert.equal(m[12], -10);
  assert.deepEqual(Array.from(ctx.tl_keyframe_mirror_values(m, right, left)), values);
});
test('button moves a single limb to an empty opposite track at the same frame', () => {
  const f = fixture(), k = f.key(f.left, 8, values);
  f.ctx.action_tl_keyframes_mirror();
  assert.equal(k.timeline, f.right); assert.equal(k.position, 8);
  assert.equal(f.left.selected, false); assert.equal(f.ctx.tl_edit_amount, 1);
  assert.deepEqual(Array.from(k.value), mirrored);
  f.undo(f.ctx.action_tl_keyframes_mirror); assert.equal(k.timeline, f.left);
  assert.deepEqual(Array.from(k.value), values);
  f.redo(f.ctx.action_tl_keyframes_mirror); assert.equal(k.timeline, f.right);
});
test('button exchanges occupied opposite frames without loss or time shifts', () => {
  const f = fixture(); const a = f.key(f.left, 8, values), b = f.key(f.right, 8, values.map(v => v * 2), false);
  f.ctx.action_tl_keyframes_mirror();
  assert.equal(a.timeline, f.right); assert.equal(b.timeline, f.left);
  assert.equal(a.position, 8); assert.equal(b.position, 8); assert.equal(f.frames.length, 2);
  f.ctx.tl_keyframes_deselect_all(); // Undo must not depend on the current selection.
  f.undo(f.ctx.action_tl_keyframes_mirror);
  assert.equal(a.timeline, f.left); assert.equal(b.timeline, f.right);
  assert.equal(a.selected, true); assert.equal(b.selected, false);
  f.redo(f.ctx.action_tl_keyframes_mirror);
  assert.equal(a.timeline, f.right); assert.equal(b.timeline, f.left);
});
test('full pose, center part and multiple times round-trip through undo', () => {
  const f = fixture();
  const keys = [f.key(f.left, 1, values), f.key(f.right, 1, mirrored), f.key(f.head, 1, values), f.key(f.left, 12, values)];
  const before = keys.map(k => [k.timeline, k.position, [...k.value]]);
  f.ctx.action_tl_keyframes_mirror(); assert.equal(f.frames.length, 4);
  f.undo(f.ctx.action_tl_keyframes_mirror);
  keys.forEach((k,i) => { assert.equal(k.timeline, before[i][0]); assert.equal(k.position, before[i][1]); assert.deepEqual(Array.from(k.value), before[i][2]); });
});
test('missing opposite part aborts without edits or undo entry', () => {
  const f = fixture(); f.right.model_part_name = 'Unpaired';
  const k = f.key(f.left, 5, values); f.ctx.action_tl_keyframes_mirror();
  assert.equal(f.messages.length, 1); assert.equal(f.ctx.history.length, 0);
  assert.equal(k.timeline, f.left); assert.deepEqual(k.value, values);
});
test('empty button and empty clipboard do nothing', () => {
  const f = fixture(); f.ctx.action_tl_keyframes_mirror(); f.ctx.action_tl_keyframes_paste(20, true);
  assert.equal(f.frames.length, 0); assert.equal(f.ctx.history.length, 0);
});
for (const target of ['left','right','character']) test('single-limb mirrored paste into selected ' + target, () => {
  const f = fixture(), k = f.key(f.left, 8, values); f.copy([k]);
  f.ctx.tl_edit = f[target]; f.ctx.obj_timeline.forEach(t => t.selected = t === f[target]);
  f.ctx.action_tl_keyframes_paste(30, true);
  assert.equal(f.right.keyframe_list.length, 1);
  const pasted = f.right.keyframe_list[0]; assert.equal(pasted.position, 30);
  assert.deepEqual(Array.from(pasted.value), mirrored); assert.deepEqual(k.value, values);
  f.ctx.tl_keyframes_deselect_all(); f.ctx.tl_keyframe_select(k);
  f.undo(() => f.ctx.action_tl_keyframes_paste()); assert.equal(f.frames.length, 1);
  f.ctx.tl_edit = f.head;
  f.redo(() => f.ctx.action_tl_keyframes_paste());
  assert.equal(f.right.keyframe_list.length, 1); assert.equal(f.right.keyframe_list[0].position, 30);
  assert.deepEqual(Array.from(f.right.keyframe_list[0].value), mirrored);
});
test('multi-limb mirrored paste preserves relative timing and clipboard', () => {
  const f = fixture(); const a = f.key(f.left, 2, values), b = f.key(f.right, 6, mirrored); f.copy([a,b]);
  const copied = {...f.ctx.copy_kf_value}; f.ctx.action_tl_keyframes_paste(40, true);
  assert.equal(f.right.keyframe_list.find(k => k.position === 40).value[0], -2);
  assert.equal(f.left.keyframe_list.find(k => k.position === 44).value[0], 2);
  assert.deepEqual({...f.ctx.copy_kf_value}, copied);
});
test('normal paste stays on the selected limb and keeps unmirrored transforms', () => {
  const f = fixture(), k = f.key(f.left, 8, values); f.copy([k]);
  f.ctx.tl_edit = f.right; f.ctx.action_tl_keyframes_paste(20);
  assert.deepEqual(Array.from(f.right.keyframe_list[0].value), values);
  assert.equal(f.right.keyframe_list[0].position, 20);
});
test('missing part aborts the entire mirrored paste before creating frames', () => {
  const f = fixture(), a = f.key(f.head, 1, values), b = f.key(f.left, 1, values); f.copy([a,b]);
  f.right.model_part_name = 'Unpaired'; f.ctx.action_tl_keyframes_paste(25, true);
  assert.equal(f.messages.length, 1); assert.equal(f.frames.length, 2); assert.equal(f.ctx.history.length, 0);
});

for (const flipped of [false, true]) {
  const label = flipped ? 'flipped' : 'normal';
  test(label + ' paste replaces an occupied key without shifting neighbors; undo/redo restores full poses', () => {
    const f = fixture(), source = f.key(f.left, 8, values); f.copy([source]);
    const target = flipped ? f.right : f.left;
    const old = values.map(v => v * 3), neighbor = values.map(v => v * 4);
    f.key(target, 30, old, false); f.key(target, 31, neighbor, false);
    const clipboard = {...f.ctx.copy_kf_value};
    f.ctx.action_tl_keyframes_paste(30, flipped);
    assert.equal(f.frames.length, 3);
    assert.deepEqual(Array.from(target.keyframe_list.find(k => k.position === 30).value), flipped ? mirrored : values);
    assert.deepEqual(target.keyframe_list.find(k => k.position === 31).value, neighbor);
    f.ctx.tl_keyframes_deselect_all(); f.ctx.tl_keyframe_select(source);
    f.undo(() => f.ctx.action_tl_keyframes_paste());
    assert.equal(f.frames.length, 3);
    assert.deepEqual(target.keyframe_list.find(k => k.position === 30).value, old);
    f.ctx.tl_edit = f.head;
    f.redo(() => f.ctx.action_tl_keyframes_paste());
    assert.equal(f.frames.length, 3);
    assert.deepEqual(Array.from(target.keyframe_list.find(k => k.position === 30).value), flipped ? mirrored : values);
    assert.deepEqual(target.keyframe_list.find(k => k.position === 31).value, neighbor);
    assert.deepEqual({...f.ctx.copy_kf_value}, clipboard);
  });
  test(label + ' multi-track paste replaces collisions and removes only newly inserted keys on undo', () => {
    const f = fixture(), a = f.key(f.left, 2, values), b = f.key(f.right, 6, mirrored); f.copy([a,b]);
    const targetA = flipped ? f.right : f.left, targetB = flipped ? f.left : f.right;
    const old = values.map(v => v * 5);
    f.key(targetA, 40, old, false);
    f.ctx.action_tl_keyframes_paste(40, flipped);
    assert.equal(f.frames.length, 4);
    assert.deepEqual(Array.from(targetA.keyframe_list.find(k => k.position === 40).value), flipped ? mirrored : values);
    assert.deepEqual(Array.from(targetB.keyframe_list.find(k => k.position === 44).value), flipped ? values : mirrored);
    f.ctx.tl_keyframes_deselect_all();
    f.undo(() => f.ctx.action_tl_keyframes_paste());
    assert.equal(f.frames.length, 3);
    assert.deepEqual(targetA.keyframe_list.find(k => k.position === 40).value, old);
    assert.equal(targetB.keyframe_list.some(k => k.position === 44), false);
    f.redo(() => f.ctx.action_tl_keyframes_paste()); assert.equal(f.frames.length, 4);
  });
  test(label + ' paste at the source time uses the copied values and remains undoable', () => {
    const f = fixture(), source = f.key(f.left, 8, values); f.copy([source]);
    f.ctx.action_tl_keyframes_paste(8, flipped);
    assert.equal(f.frames.length, flipped ? 2 : 1);
    f.undo(() => f.ctx.action_tl_keyframes_paste());
    assert.equal(f.frames.length, 1); assert.deepEqual(Array.from(f.left.keyframe_list[0].value), values);
    f.redo(() => f.ctx.action_tl_keyframes_paste()); assert.equal(f.frames.length, flipped ? 2 : 1);
  });
}
console.log(`${checks} behavioral checks passed. Native compilation and UI testing remain required.`);
module.exports = {translate, fixture};
