// KURG per-axis transitions: runs the real playback, graph and override GML on a shared sandbox.
const assert = require('assert/strict'), fs = require('fs'), path = require('path'), vm = require('vm');
const {ctx, keys, sample, close, read, translate} = require('./verify_smooth.cjs');
let count = 0;
const test = (name, fn) => {fn(); count++; console.log('PASS ' + name);};
ctx.array_create = (n, v) => new Array(n).fill(v);
ctx.array_length = a => a.length;
ctx.string_format = (v, a, d) => v.toFixed(d);
for (const n of ['tl_graph_bezier', 'tl_graph_sample', 'tl_axis_trans_encode']) vm.runInContext(translate(read(n)), ctx, {filename: n});
const enc = (tr, ix = 1, iy = 0, ox = 0, oy = 1, t = 0, b = 0) => ctx.tl_axis_trans_encode([tr, ix, iy, ox, oy, t, b]);
const at = (t, vid) => { sample(t); return ctx.value[vid]; };
const graph = (t, vid) => ctx.tl_graph_sample({keyframe_list: ctx.keyframe_list, value: ctx.value}, vid, t, 1, 1)[0];

test('an axis override changes only that axis; the others keep the main transition', () => {
  keys([0, 10], [0, 10], 'linear');
  ctx.keyframe_list[0].value.AXIS_TRANS_POS_Y = enc('instant');
  close(at(5, 'POS_X'), 5); close(at(5, 'POS_Y'), 0); close(at(5, 'POS_Z'), 5); close(at(5, 'ROT_X'), 5);
  close(at(10, 'POS_Y'), 10);
});
test('the override can be the opposite way round: main Instant, one axis Linear', () => {
  keys([0, 10], [0, 10], 'instant');
  ctx.keyframe_list[0].value.AXIS_TRANS_ROT_Z = enc('linear');
  close(at(5, 'ROT_X'), 0); close(at(5, 'ROT_Z'), 5);
});
test('a Smooth axis on a Linear key matches the same curve made with a Smooth main transition', () => {
  const vals = [0, 10, 4, 12];
  keys([0, 10, 20, 30], vals, 'smooth');
  const want = [12, 15, 18].map(t => at(t, 'SCA_X'));
  keys([0, 10, 20, 30], vals, 'linear');
  for (const kf of ctx.keyframe_list) kf.value.AXIS_TRANS_SCA_X = enc('smooth');
  [12, 15, 18].forEach((t, i) => close(at(t, 'SCA_X'), want[i], 1e-9));
  close(at(15, 'SCA_Y'), 7); // still linear
});
test('the graph draws the same per-axis curve that plays back', () => {
  keys([0, 10, 20], [0, 10, 0], 'linear');
  ctx.keyframe_list[0].value.AXIS_TRANS_POS_Y = enc('instant');
  ctx.keyframe_list[1].value.AXIS_TRANS_POS_Y = enc('smooth');
  for (const t of [3, 9, 12, 17]) { close(graph(t, 'POS_Y'), at(t, 'POS_Y'), 1e-9); close(graph(t, 'POS_X'), at(t, 'POS_X'), 1e-9); }
});
test('override strings keep the Bezier handles and tension/bias; empty means main', () => {
  const s = enc('bezier', 0.25, -0.5, 0.75, 1.5, 0.3, -0.2);
  assert.deepEqual([...ctx.tl_key_trans({AXIS_TRANS_POS_X: s}, 'AXIS_TRANS_POS_X')], ['bezier', 0.25, -0.5, 0.75, 1.5, 0.3, -0.2]);
  const main = {AXIS_TRANS_POS_X: '', TRANSITION: 'easeinquad', EASE_IN_X: 1, EASE_IN_Y: 0, EASE_OUT_X: 0, EASE_OUT_Y: 1, SMOOTH_TENSION: 0.1, SMOOTH_BIAS: 0};
  assert.deepEqual([...ctx.tl_key_trans(main, 'AXIS_TRANS_POS_X')], ['easeinquad', 1, 0, 0, 1, 0.1, 0]);
  assert.deepEqual([...ctx.tl_key_trans(main, -1)], ['easeinquad', 1, 0, 0, 1, 0.1, 0]);
});

const S = n => read(n);
test('saved, defaulted, copied as strings and never interpolated', () => {
  const ch = ['POS_X','POS_Y','POS_Z','ROT_X','ROT_Y','ROT_Z','SCA_X','SCA_Y','SCA_Z'];
  assert.ok(S('enums').includes('LOOP_END,\n' + ch.map(c => `\t\tAXIS_TRANS_${c},\n`).join('') + '\t\tamount'));
  assert.ok(S('app_startup_lists').includes(ch.map(c => `"AXIS_TRANS_${c}"`).join(',\n\t\t')));
  assert.match(S('tl_value_is_string'), /vid >= e_value\.AXIS_TRANS_POS_X && vid <= e_value\.AXIS_TRANS_SCA_Z/);
  assert.match(S('tl_value_default'), /case e_value\.AXIS_TRANS_SCA_Z:\n\t\t\treturn ""/);
  assert.match(S('tl_value_interpolate'), /case e_value\.AXIS_TRANS_SCA_Z:\n\t\t\treturn valuestart/);
  assert.match(S('tl_value_clamp'), /AXIS_TRANS_SCA_Z\)\n\t\treturn val/);
  const v = S('tl_axis_trans_vid');
  assert.ok(v.includes('AXIS_TRANS_POS_X + (vid - e_value.POS_X)') && v.includes('AXIS_TRANS_ROT_X + (vid - e_value.ROT_X)') && v.includes('AXIS_TRANS_SCA_X + (vid - e_value.SCA_X)'));
});
test('graph, panel and timeline wiring', () => {
  const g = S('tab_timeline_graph');
  assert.ok(g.includes('"timelinegraphall"') && g.includes('tl_graph_draw_all(tl, px, py, pw, ph, startpos, axisoff, axiscolor)'));
  assert.ok(g.includes('action_tl_axis_transition(trnames[b], targetvids)') && g.includes('action_tl_frame_transition(trnames[b])'));
  assert.ok(g.includes('var tv = (timeline_graph_group <= 2 ? tl_axis_trans_vid(vid) : -1);') && g.includes('tl_graph_ease_apply(kf)') && g.includes('if (keyboard_check(vk_alt))\n\t\t\t\t\ttimeline_graph_ease_tvs = [tv]'));
  assert.ok(S('tab_frame_editor_keyframe').includes('action_tl_axis_transition("",') && S('tab_timeline').includes('tl_key_has_axis_trans(kf)'));
  assert.ok(S('tl_update_values_ease').includes('tl_axis_trans_value(vid, p, curval, nextval)'));
  const yyp = fs.readFileSync(path.join(__dirname, '../GmProject/Mine-imator.yyp'), 'utf8');
  for (const n of ['tl_axis_trans_vid', 'tl_key_trans', 'tl_axis_trans_encode', 'tl_axis_trans_value', 'action_tl_axis_transition', 'tl_graph_ease_apply', 'tl_graph_draw_all', 'tl_key_has_axis_trans'])
    assert.ok(yyp.includes(`"path":"scripts/${n}/${n}.yy"`) && fs.existsSync(path.join(__dirname, '../GmProject/scripts', n, n + '.yy')), n);
  const lang = fs.readFileSync(path.join(__dirname, '../GmProject/datafiles/Data/Languages/english.milanguage'), 'utf8');
  assert.ok(lang.includes('"timelinegraphall"') && lang.includes('"frameeditoraxisrevert"'));
});
console.log(`${count} per-axis transition checks passed`);
// Deleting keys deselects their track (tl_keyframes_remove); the graph must keep showing it, but drop a deleted track.
{
  const g = read('tab_timeline_graph');
  assert.ok(g.includes('timeline_graph_tl = tl_edit') && g.includes('!instance_exists(timeline_graph_tl)') && g.includes('var tl = timeline_graph_tl;'));
  assert.ok(!/var tl = tl_edit;/.test(g));
  assert.ok(read('app_startup_interface_timeline').includes('timeline_graph_tl = null'));
  console.log('PASS graph keeps its track after keys are deleted');
}
{
  const r = read('tl_keyframes_remove');
  assert.ok(!r.includes('tl_deselect()') && r.includes('keyframe_select_amount = 0'), 'deleting keys keeps the track selected');
  console.log('PASS deleting keys keeps the part selected');
}
