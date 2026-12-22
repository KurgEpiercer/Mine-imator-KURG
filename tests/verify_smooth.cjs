// Execute the GML interpolation and track update routines, not a copied algorithm.
const fs = require('fs'), path = require('path'), vm = require('vm'), assert = require('assert/strict');
const root = path.join(__dirname, '..');
const readOne = name => fs.readFileSync(path.join(root, 'GmProject/scripts', name, name + '.gml'), 'utf8').replace(/\r\n/g,'\n');
// Mine-imator 2.1 split these scripts up, so wiring checks look at all the parts.
const parts = {tab_timeline: ['header', 'background', 'bar', 'keyframes', 'markers', 'list'].map(n => 'tab_timeline_' + n),
  tl_update_values: ['tl_update_values_batch'], view_update_surface: ['view_update_gizmos'], tl_update_matrix: ['tl_update_transform']};
const read = name => [name, ...(parts[name] || [])].map(readOne).join('\n');
// GML compares with a single '=' inside brackets; only 'for (' and 'function (' headers assign there.
function compare(s) {
  let out = '', quote = false; const stack = [];
  for (let i = 0; i < s.length; i++) {
    const c = s[i];
    if (c === '"' && s[i - 1] !== '\\') quote = !quote;
    else if (!quote && c === '(') stack.push(!/(?:\bfor|\bfunction(?:\s+\w+)?)\s*$/.test(out.slice(-80)));
    else if (!quote && c === ')') stack.pop();
    else if (!quote && c === '=' && stack.length && stack[stack.length - 1] && !/[=!<>+\-*\/|&]/.test(s[i - 1]) && s[i + 1] !== '=') { out += '==='; continue; }
    out += c;
  }
  return out;
}
function translate(s) {
  return compare(s.replace(/\btv >= 0/g, 'tv !== -1') // override ids are names in this sandbox
    .replace(/\/\*[^]*?\*\//g, '').replace(/\/\/[^\n]*/g, '').replace(/\[[|?]/g, '[').replace(/\bmod\b/g, '%')
    .replace(/(?<![=!<>])=(?!=)(?=\s*"(?:smooth|spline)")/g, '==='));
}
const names = ['tl_keyframe_index_after', 'tl_loop_time', 'tl_key_trans', 'tl_axis_trans_value', 'ease', 'smooth_curve', 'spline_curve', 'tl_update_values_smooth', 'tl_value_interpolate',
  'tl_update_values_ease', 'tl_update_values_progress', 'tl_update_values'];
const source = names.map(readOne).join('\n');
const enumNames = [...source.matchAll(/e_value\.(\w+)/g)].map(m => m[1]);
// KURG per-axis transitions: override values per position/rotation/scale channel (names stand in for enum numbers)
const axisChannels = ['POS_X','POS_Y','POS_Z','ROT_X','ROT_Y','ROT_Z','SCA_X','SCA_Y','SCA_Z'];
const e_value = Object.fromEntries([...enumNames, 'BEND_ANGLE_X', 'BEND_ANGLE_Y', 'BEND_ANGLE_Z', 'VISIBLE', 'SMEAR_ACTIVE', ...axisChannels, ...axisChannels.map(c => 'AXIS_TRANS_' + c)].map(n => [n,n]));
const ctx = vm.createContext({
  e_value, e_value_type: new Proxy({}, {get: (_,p) => p}),
  e_tl_type: {PATH: 'path', PATH_POINT: 'point', AUDIO_TRACK: 'audio'},
  e_temp_type: {PARTICLE_SPAWNER: 'particle'},
  tl_axis_trans_vid: v => axisChannels.includes(v) ? 'AXIS_TRANS_' + v : -1, string_split_escaped: (s, sep) => s.split(sep), real: Number,
  clamp: (v,a,b) => Math.max(a,Math.min(b,v)), abs: Math.abs, sign: Math.sign, lerp: (a,b,t) => a+(b-a)*t, min: Math.min, max: Math.max, floor: Math.floor,
  ds_list_size: a => a.length, ds_list_find_index: (a,v) => a.indexOf(v),
  merge_color: (a,b,p) => a + (b-a)*p,
  app: {timeline_marker: 0, timeline_length: 30, timeline_seamless_repeat: false,
    timeline_region_start: null, timeline_region_end: null, setting_viewport_optimization: true},
  value_type: {TRANSFORM_POS: true, TRANSFORM_ROT: true, TRANSFORM_SCA: true, TRANSFORM_BEND: true},
  keyframe_current: null, keyframe_next: null, keyframe_current_values: null, keyframe_next_values: null,
  keyframe_prev: null, keyframe_list: [], keyframe_list_index_prev: 0, keyframe_list_index_prev_position: 0,
  keyframe_progress: 0, keyframe_progress_ease: 0, keyframe_transition: '', keyframe_transition_spline: false, keyframe_transition_smooth: false, keyframe_animate: false,
  keyframe_smooth_before: null, keyframe_smooth_after: null,
  keyframe_smooth_h0: 0, keyframe_smooth_h1: 0, keyframe_smooth_h2: 0,
  update_matrix: false, value: {}, value_default: {}, type: 'character', part_of: null, parent: null,
});
ctx.parent = ctx.app; ctx.id = ctx;
Object.assign(ctx, {animated: true, history_resource_update: false, keyframe_value_cache_valid: false, temppose: false,
  e_tl_update: {LOCAL: 1, TRANSFORM: 2, BEND: 4, APPEARANCE: 8, ALL: 15}, update_value_flags: 0, array_push: (a, v) => a.push(v)});
Object.assign(ctx.app, {window_busy: '', timeline_playing: false, history_resource_update: false, editor_pose_sampling: false, timeline_playing_start_time: 0, timeline_marker_previous: 0});
// Enum values are names here, so the engine's numeric channel loops are replaced by these lists.
ctx.tl_update_values_batch = transitions => {
  const list = transitions ? ['TRANSITION', 'EASE_IN_X', 'EASE_IN_Y', 'EASE_OUT_X', 'EASE_OUT_Y', 'SMOOTH_TENSION', 'SMOOTH_BIAS', 'PARENT_TARGET'] : [...new Set([...axisChannels, ...ctx.batch_extra])];
  for (const v of list) ctx.tl_update_values_ease(v);
};
ctx.batch_extra = ['BEND_ANGLE_X', 'BEND_ANGLE_Y', 'BEND_ANGLE_Z', 'VISIBLE', 'SMEAR_ACTIVE', 'ALPHA', 'RGB_MUL', 'IK_TARGET'];
for (const name of names) vm.runInContext(translate(readOne(name)), ctx, {filename: name});
let checks = 0;
function test(name, run) {if(require.main!==module)return;run(); checks++; console.log('PASS ' + name);}
const close = (a,b,tol=1e-7) => assert.ok(Math.abs(a-b)<tol, `${a} != ${b}`);
function keys(times, values, transition='smooth') {
  ctx.keyframe_list = times.map((position,i) => ({position, value: Object.fromEntries(
    Object.values(e_value).map(n => [n, n==='TRANSITION' ? transition : n.startsWith('SMOOTH_') ? 0 : n==='PARENT_TARGET' ? null : n.startsWith('LOOP_') ? 0 : n.startsWith('AXIS_TRANS_') ? '' : values[i]]))}));
  ctx.keyframe_current = null; ctx.keyframe_next = null;
  ctx.keyframe_list_index_prev = 0; ctx.keyframe_list_index_prev_position = 0;
  ctx.value = {}; ctx.app.timeline_seamless_repeat = false; ctx.app.timeline_region_start = null;
}
function sample(time, force=true) {
  ctx.app.timeline_marker = time;
  ctx.tl_update_values(force);
  return ctx.value.POS_X;
}
test('two keys ease in and out while passing exactly through the poses', () => {
  keys([0,10], [0,10]);
  close(sample(0),0); close(sample(2.5),1.5625); close(sample(5),5);
  close(sample(7.5),8.4375); close(sample(10),10);
});
test('interior poses flow through without stopping', () => {
  keys([0,10,20,30], [0,10,20,30]);
  close(sample(12.5),12.5); close(sample(15),15); close(sample(17.5),17.5);
  const eps = 1e-4, middle = sample(10);
  close((middle-sample(10-eps))/eps, (sample(10+eps)-middle)/eps, 1e-4);
});
test('uneven frame spacing has continuous velocity', () => {
  keys([0,3,20,21], [0,2,7,9]);
  const eps = 1e-5, middle = sample(3);
  close((middle-sample(3-eps))/eps, (sample(3+eps)-middle)/eps, 1e-4);
});
test('peaks, plateaus, decreasing values and extreme timing never overshoot', () => {
  for (const values of [[0,10,-20,5],[0,10,10,0],[20,10,3,-20],[0,0.001,10000,10001]]) {
    const times = [0,0.01,20,500]; keys(times,values);
    for (let i=0;i<3;i++) for (let j=0;j<=100;j++) {
      const value = sample(times[i]+(times[i+1]-times[i])*j/100);
      assert.ok(value >= Math.min(values[i],values[i+1])-1e-7);
      assert.ok(value <= Math.max(values[i],values[i+1])+1e-7);
    }
  }
});
test('position, rotation, scale and bend each use their own curve', () => {
  keys([0,10,20,30],[0,10,20,30]);
  ctx.keyframe_list.forEach((k,i) => {
    k.value.ROT_X = [0,45,0,-45][i]; k.value.SCA_X = [1,2,2,1][i];
    k.value.BEND_ANGLE_X = [0,60,30,0][i];
  });
  sample(15); close(ctx.value.POS_X,15); close(ctx.value.SCA_X,2);
  assert.ok(ctx.value.ROT_X > 0 && ctx.value.ROT_X < 45);
  assert.ok(ctx.value.BEND_ANGLE_X > 30 && ctx.value.BEND_ANGLE_X < 60);
});
test('scrubbing and optimized playback agree in either direction', () => {
  keys([0,7,20,30],[0,10,-20,5]);
  const times = [0,1,10,22,29,7,4,25];
  const expected = times.map(t => sample(t));
  times.forEach((t,i) => close(sample(t,false),expected[i]));
});
test('empty and single-key tracks stay stable', () => {
  keys([],[]); ctx.value_default.POS_X=17; close(sample(5),17);
  keys([10],[42]); for (const t of [0,10,20]) close(sample(t),42);
});
test('linear, instant and existing easing keep their existing results', () => {
  for (const [mode,expected] of [['linear',2.5],['instant',0],['easeinquad',0.625]]) {
    keys([0,10],[0,10],mode); close(sample(2.5),expected);
  }
});
test('discrete values and references retain step interpolation', () => {
  keys([0,10],[0,10]); sample(5);
  for (const id of ['TEXT','VISIBLE','IK_TARGET','TRANSITION','EASE_IN_X'])
    assert.equal(ctx.tl_value_interpolate(id,0.5,'first','second',true),'first');
});
test('seamless wrap uses time-shifted neighboring keys', () => {
  keys([2,10,20],[2,10,0]); ctx.app.timeline_seamless_repeat = true;
  for (const t of [0,1,21,25,29]) assert.ok(Number.isFinite(sample(t)));
  sample(25); close(ctx.keyframe_smooth_h1,12);
  close(ctx.keyframe_smooth_h0,10); close(ctx.keyframe_smooth_h2,8);
});
test('loop endpoints at the same instant skip duplicate-time neighbors', () => {
  keys([0,10,20,30],[0,10,-10,0]); ctx.app.timeline_seamless_repeat=true;
  sample(1); close(ctx.keyframe_smooth_h0,10);
  sample(29); close(ctx.keyframe_smooth_h2,10);
  const eps=1e-5;
  close((sample(30-eps)-sample(30-2*eps))/eps, (sample(2*eps)-sample(eps))/eps,1e-4);
});
test('region loops exclude keys outside the active region', () => {
  keys([0,10,15,20,25,40],[100,0,10,-10,0,100]);
  ctx.app.timeline_seamless_repeat=true; ctx.app.timeline_region_start=10; ctx.app.timeline_region_end=25;
  sample(11); assert.equal(ctx.keyframe_smooth_before.position,20);
  sample(24); assert.equal(ctx.keyframe_smooth_after.position,15);
});
test('Smooth is registered, named and displayed without requiring advanced mode', () => {
  assert.ok(read('app_startup_lists').includes('"linear",\n\t\t"smooth",'));
  assert.ok(read('tab_frame_editor_keyframe').includes('"smooth"'));
  assert.ok(read('draw_button_transition').includes('tipname != "smooth"'));
  const language=JSON.parse(fs.readFileSync(path.join(root,'GmProject/datafiles/Data/Languages/english.milanguage'),'utf8'));
  assert.equal(language['transition/'].smooth,'Smooth');
  const project=fs.readFileSync(path.join(root,'GmProject/Mine-imator.yyp'),'utf8');
  for(const name of ['smooth_curve','tl_update_values_smooth']) assert.ok(project.includes('"name":"'+name+'"'));
});
test('the project value serializer saves and reloads the Smooth mode as a string', () => {
  let saved;
  const persistence = vm.createContext({
    e_value: {amount:2, TRANSITION:0}, value_name_list:['transition','pos_x'],
    json_save_object_start() {saved={};}, json_save_object_done() {},
    json_save_var(name,value) {saved[name]=typeof value==='string' ? JSON.parse(value) : value;},
    json_string_encode: JSON.stringify, tl_value_is_bool: () => false, tl_value_is_color: () => false,
    tl_value_is_string: id => id===0, tl_value_get_save_id: (_,v) => v,
    ds_list_find_index: (a,v) => a.indexOf(v), project_load_values_update_name: s => s,
    ds_map_find_first: map => Object.keys(map)[0],
    ds_map_find_next: (map,key) => Object.keys(map)[Object.keys(map).indexOf(key)+1],
    is_undefined: v => v===undefined, value_get_string: (v,d) => typeof v==='string' ? v : d,
  });
  for(const name of ['project_save_values','project_load_values'])
    vm.runInContext(translate(readOne(name)).replace(/\[@\s*/g,'['),persistence);
  persistence.project_save_values('values',['smooth',12],['linear',0]);
  assert.equal(saved.transition,'smooth');
  const restored=['linear',0]; persistence.project_load_values(JSON.parse(JSON.stringify(saved)),restored);
  assert.deepEqual(restored,['smooth',12]);
});
if(require.main===module)console.log(`${checks} Smooth checks passed.`);
module.exports={ctx,keys,sample,close,read,readOne,translate};
