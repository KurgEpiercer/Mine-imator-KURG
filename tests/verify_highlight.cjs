// Run the actual highlight/paste routines and preference expressions in the existing GML harness.
const {translate, fixture} = require('./verify_mirror.cjs');
const fs = require('fs'), path = require('path'), vm = require('vm'), assert = require('assert/strict');
const root = process.argv[2] || path.join(__dirname, '..');
const read = name => fs.readFileSync(path.join(root, 'GmProject/scripts', name, name + '.gml'), 'utf8');
const values = [2,3,4,25,30,-40,1,2,3,0,15,20,-10,0.6];
const green = 80 + 220 * 256 + 150 * 65536;
const amber = 255 + 183 * 256 + 77 * 65536;
let checks = 0;
function test(name, fn) {fn(); checks++; console.log('PASS ' + name);}
for (const flipped of [false,true]) test((flipped ? 'flipped' : 'normal') + ' paste highlights every pasted key after selection, then undo highlights restored keys only', () => {
  const f = fixture(), a = f.key(f.left,2,values), b = f.key(f.right,6,values); f.copy([a,b]);
  const t = flipped ? f.right : f.left;
  const old = f.key(t,40,values.map(v=>v*3),false);
  f.ctx.action_tl_keyframes_paste(40,flipped);
  const pasted = f.frames.filter(k=>k.position>=40);
  assert.equal(pasted.length,2);
  for (const k of pasted) {assert.equal(k.highlight_until,4000);assert.equal(k.highlight_color,green);assert.equal(k.selected,true);}
  f.ctx.current_time=2000;
  f.undo(()=>f.ctx.action_tl_keyframes_paste());
  const restored=t.keyframe_list.find(k=>k.position===40);
  assert.notEqual(restored,old);
  assert.equal(restored.highlight_until,5000);assert.equal(restored.highlight_color,amber);
  assert.equal(a.highlight_until,0);assert.equal(b.highlight_until,0);
  f.ctx.current_time=3000;
  f.redo(()=>f.ctx.action_tl_keyframes_paste());
  for (const k of f.frames.filter(k=>k.position>=40)) {assert.equal(k.highlight_until,6000);assert.equal(k.highlight_color,green);}
});
test('undo replacement still highlights when the original selected key is restored',()=>{
  const f=fixture(),a=f.key(f.left,8,values);f.copy([a]);
  f.ctx.action_tl_keyframes_paste(8,false);
  f.undo(()=>f.ctx.action_tl_keyframes_paste());
  const restored=f.left.keyframe_list[0];assert.equal(restored.selected,true);assert.equal(restored.highlight_color,amber);assert.equal(restored.highlight_until,4000);
});
test('highlight expires at the wall-clock deadline independently of selected state',()=>{
  const f=fixture(),k=f.key(f.left,8,values);f.ctx.tl_keyframe_highlight(k);
  const render=read('tab_timeline_keyframes').match(/var highlighted = .*;/)[0];
  f.ctx.kf=k;
  vm.runInContext(translate(render),f.ctx);assert.equal(f.ctx.highlighted,true);
  f.ctx.current_time=4000;vm.runInContext(translate(render),f.ctx);assert.equal(f.ctx.highlighted,false);
  assert.equal(k.selected,true);
});
test('rendered highlight overrides selection and disabling it restores the normal selection color',()=>{
  const f=fixture(),k=f.key(f.left,8,values);f.ctx.tl_keyframe_highlight(k);
  Object.assign(f.ctx,{kf:k,c_accent:123,framecolor:456});
  const render=read('tab_timeline_keyframes');
  const expression=render.match(/var highlighted = .*;/)[0]+'\n'+render.match(/var keycolor = .*;/)[0];
  vm.runInContext(translate(expression),f.ctx);assert.equal(f.ctx.keycolor,green);
  f.ctx.setting_keyframe_highlight_seconds=0;
  vm.runInContext(translate(expression),f.ctx);assert.equal(f.ctx.keycolor,123);
  k.selected=false;
  vm.runInContext(translate(expression),f.ctx);assert.equal(f.ctx.keycolor,456);
});
test('selecting an already selected key clears its highlight before the early return',()=>{
  const f=fixture(),k=f.key(f.left,8,values);f.ctx.tl_keyframe_highlight(k);
  vm.runInContext(translate(read('tl_keyframe_select')),f.ctx);
  f.ctx.tl_keyframe_select(k);assert.equal(k.highlight_until,0);assert.equal(k.selected,true);
  assert.match(read('tab_timeline_keyframes'),/mousekf\.highlight_until = 0/);
  assert.match(read('action_tl_keyframes_select_area'),/kf\.highlight_until = 0/);
});
const stored={};
const ctx=vm.createContext({setting_keyframe_highlight_seconds:undefined,programmap:{},
  clamp:(x,a,b)=>Math.max(a,Math.min(b,x)),round:Math.round,
  value_get_real:(v,d)=>v==='null'?null:typeof v==='number'?v:d,
  json_save_var:(key,v)=>stored[key]=v});
const startup=read('settings_startup').match(/^\s*setting_keyframe_highlight_seconds = .*$/m)[0];
const load=read('settings_load').match(/var highlightsecs = value_get_real\([\s\S]*?setting_keyframe_highlight_seconds = clamp\(round\(highlightsecs\), 0, 30\)/)[0];
const save=read('settings_save').match(/^\s*json_save_var\("keyframe_highlight_seconds".*$/m)[0];
const run=code=>vm.runInContext(translate(code),ctx);
run(read('action_setting_keyframe_highlight_seconds'));
test('duration defaults to 3 seconds, persists, and clamps malformed/old preferences',()=>{
  for (const [v,expected] of [[undefined,3],[NaN,3],['null',3],['bad',3],[-1,0],[999,30],[5.6,6]]) {
    run(startup);ctx.programmap={keyframe_highlight_seconds:v};run(load);assert.equal(ctx.setting_keyframe_highlight_seconds,expected);
  }
  ctx.action_setting_keyframe_highlight_seconds(8,false);run(save);run(startup);
  ctx.programmap=JSON.parse(JSON.stringify(stored));run(load);assert.equal(ctx.setting_keyframe_highlight_seconds,8);
  ctx.action_setting_keyframe_highlight_seconds(1,true);assert.equal(ctx.setting_keyframe_highlight_seconds,9);
});
test('zero duration disables paste, undo and redo feedback without changing pose history',()=>{
  const f=fixture(),a=f.key(f.left,2,values);f.copy([a]);f.key(f.left,40,values,false);
  f.ctx.setting_keyframe_highlight_seconds=0;
  f.ctx.action_tl_keyframes_paste(40,false);f.undo(()=>f.ctx.action_tl_keyframes_paste());f.redo(()=>f.ctx.action_tl_keyframes_paste());
  assert.equal(f.frames.length,2);for(const k of f.frames)assert.equal(k.highlight_until,0);
});
test('highlight data is initialized but never serialized as animation or other undo feedback',()=>{
  const init=fs.readFileSync(path.join(root,'GmProject/objects/obj_keyframe/Create_0.gml'),'utf8');
  assert.match(init,/keyframe_event_create\(\)/);
  assert.match(read('keyframe_event_create'),/highlight_until = 0/);
  const creation=vm.createContext({c_white:0xffffff,highlight_until:999,highlight_color:0});
  vm.runInContext(translate(read('keyframe_event_create')),creation);creation.keyframe_event_create();
  assert.equal(creation.highlight_until,0);assert.equal(creation.highlight_color,0xffffff);
  for(const script of ['project_save_values','tl_keyframe_save','keyframes_save','action_toolbar_undo'])assert.doesNotMatch(read(script),/highlight_/);
  for(const token of ['keycolor, keyalpha'])assert.ok(read('tab_timeline_keyframes').includes(token));
});
console.log(`${checks} temporary highlight checks passed; native appearance and selection still need user verification.`);
