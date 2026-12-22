const fs=require('fs'),path=require('path'),vm=require('vm'),assert=require('assert/strict');
const math=require('./verify_transform_space.cjs');
const read=n=>fs.readFileSync(path.join(__dirname,'../GmProject/scripts',n,n+'.gml'),'utf8').replace(/\r\n/g,'\n');
function translate(s){return s.replace(/\/\/[^\n]*/g,'').replace(/\[[|?@]/g,'[').replace(/\bmod\b/g,'%')
 .replace(/\breturn ([^\n]*)/g,(_,v)=>'return '+v.replace(/(?<![=!<>])=(?!=)/g,'==='))
 .replace(/\b(if|while)\s*\(([^\n]*)\)/g,(_,k,c)=>k+'('+c.replace(/(?<![=!<>])=(?!=)/g,'===')+')')
 .replace(/(ribbon|style|strand|strand % 2) = ([0-9]+) \?/g,'$1 === $2 ?');}
function fixture(){
 const c=math.fixture().ctx,captures=[],batches=[],textures=[],buffers=new Map(),freed=[],renders=[];
 Object.assign(c,{e_tl_type:{MODEL_PART:'part'},e_vertex_wave:{NONE:0},e_value:{VISIBLE:0,ALPHA:1,SMEAR_ACTIVE:2},
  e_render_mode:new Proxy({},{get:(_,k)=>k}),render_mode:'COLOR',history_undo:false,history_redo:false,tl_edit:null,render_alpha_hash:true,
  make_color_rgb:(r,g,b)=>r+g*256+b*65536,is_array:Array.isArray,value_get_real:(v,d)=>typeof v==='number'||typeof v==='boolean'?v:d,
  ds_list_valid:Array.isArray,ds_list_size:a=>a.length,min:Math.min,max:Math.max,ceil:Math.ceil,floor:Math.floor,power:Math.pow,sin:Math.sin,
  point_lerp:(a,b,t)=>a.map((v,i)=>v+(b[i]-v)*t),c_black:0,
  array_add:(a,v)=>{a.push(v);return a;},array_copy_1d:a=>[...a],array_length:a=>a.length,
  point3D_mul_matrix:(v,m)=>c.vec3_mul_matrix(v,m).map((n,i)=>n+m[12+i]),point3D_distance:(a,b)=>Math.hypot(...a.map((v,i)=>v-b[i])),
  vec3_add:(a,b)=>a.map((v,i)=>v+b[i]),vec2:x=>[x,x],
  history_data:null,history_set:()=>{c.last_history={};c.histories++;return c.last_history;},histories:0,
  save_id_find:id=>c.app.project_timeline_list.find(t=>t.save_id===id&&!t.deleted),
  collapse_map:{smearframes:false},
  vbuffer_current:100,vertex_rgb:0,vertex_alpha:1,vertex_wave:1,vertex_emissive:0,vertex_subsurface:0,
  vbuffer_start:()=>{c.vbuffer_current=100+buffers.size+1;buffers.set(c.vbuffer_current,[]);},
  vertex_add:(p,n,uv)=>buffers.get(c.vbuffer_current).push([p,n,c.vertex_alpha,c.vertex_rgb]),vbuffer_done:()=>c.vbuffer_current,
  vbuffer_destroy:id=>{freed.push(id);buffers.delete(id);},render_world_tl_reset(){},render_set_culling(){},
  render_set_texture:(tex,type)=>textures.push([tex,type,c.shader_texture_surface]),
  c_white:0xffffff,surface_exists:id=>id===42,surface_create:()=>{c.white_creations++;return 42;},white_creations:0,
  surface_set_target(){},surface_reset_target(){},draw_clear_alpha:(color,alpha)=>{assert.equal(color,0xffffff);assert.equal(alpha,1);},
  render_set_uniform(){},render_set_uniform_color(){},render_set_material_textures_none(){},e_uniform:{EMISSIVE:1,ALPHA_HASH:2,REPLACE_COLOR:3},render_set_uniform_int(){},vbuffer_render:b=>renders.push(b),spr_default_material:1,spr_default_normal:2,
 });
 Object.assign(c.app,{project_timeline_list:[],smear_buffers:[],smear_frame:null,smear_dirty:true,timeline_marker:10,
  editor_pose_sampling:false,history_undo:false,history_redo:false,timeline_playing:false,tl_edit:null,smear_white_surface:null});
 for(const n of ['spline_curve','smear_strokes','smear_frames'])vm.runInContext(translate(read(n)),c);
 const track={id:1,save_id:'arm',type:'part',animation_layer_target:'',ik_pose_owner:'',hide:false,render_visible:true,
  model_part:{bounds_start:[-2,-2,-12],bounds_end:[2,2,0]},matrix_render:c.matrix_build(0,10,0,0,0,0,1,1,1),value:[0,0,true],value_inherit:[true,1],smear_config:Array.from(c.smear_defaults())};
 c.app.project_timeline_list.push(track);c.tl_edit=track;track.smear_config[0]=true;
 c.editor_pose_capture=(frame,root)=>{captures.push(frame);assert.equal(root,c.app);return [[track,c.matrix_build(0,frame,0,0,0,0,1,1,1),[0,0,0]]];};
 c.editor_pose_capture_batch=(frames,root)=>{if(frames.length)batches.push([...frames]);return frames.map(frame=>c.editor_pose_capture(frame,root));};
 return {c,track,captures,batches,textures,buffers,freed,renders};
}
let count=0;function test(n,f){if(require.main!==module)return;f();count++;console.log('PASS '+n);}
test('old projects default to disabled and malformed settings are bounded',()=>{
 const {c}=fixture();assert.equal(c.smear_load(null)[0],false);assert.equal(c.smear_load([1])[0],false);
 const v=c.smear_validate([1,1,-5,-8,100,-4,NaN,Infinity]);
 assert.deepEqual(Array.from(v).slice(0,6),[1,1,0,0,8,.1]);assert.equal(v[6],.8);assert.equal(v[7],16777215);assert.equal(v[8],0);
 assert.equal(c.smear_custom(c.smear_defaults()),false);
 const off=Array.from(c.smear_defaults());off[4]=3;assert.equal(c.smear_custom(off),true);
});
test('stationary parts make no geometry even with taper, and moving parts form fading finite strips',()=>{
 const {c,track}=fixture(),I=math.I,P=c.matrix_build(0,-10,0,0,0,0,1,1,1),b=track.model_part;
 assert.equal(c.smear_vertices([I,I],b.bounds_start,b.bounds_end,1,.5).length,0);
 const mesh=c.smear_vertices([I,P],b.bounds_start,b.bounds_end,1,.5);assert.ok(mesh.length>=6);
 assert.ok(mesh.every(v=>v[0].every(Number.isFinite)&&v[1].every(Number.isFinite)&&v[2]>=0&&v[2]<=.5));
 assert.ok(mesh.some(v=>v[2]===0));assert.ok(mesh.some(v=>v[2]===.5));
});
test('rotation about an unmoving pivot still smears, and missing/degenerate samples stay safe',()=>{
 const {c,track}=fixture(),b=track.model_part,I=math.I,R=c.matrix_build(0,0,0,0,0,90,1,1,1);
 assert.ok(c.smear_vertices([I,R],b.bounds_start,b.bounds_end,1,.4).length>0);
 assert.equal(c.smear_vertices([I,null],b.bounds_start,b.bounds_end,1,.4).length,0);
 assert.equal(c.smear_vertices([I,R],[0,0,0],[0,0,0],1,.4).length,0);
});
test('width and opacity change geometry without modifying sampled matrices',()=>{
 const {c,track}=fixture(),b=track.model_part,m=[math.I,c.matrix_build(0,-10,0,0,0,0,1,1,1)],before=JSON.stringify(m);
 const narrow=c.smear_vertices(m,b.bounds_start,b.bounds_end,1,.2),wide=c.smear_vertices(m,b.bounds_start,b.bounds_end,2,.8);
 assert.ok(Math.abs(wide[0][0][2]-(-6))>Math.abs(narrow[0][0][2]-(-6)));assert.equal(wide[0][2],.8);
 assert.equal(JSON.stringify(m),before);
});
test('preparation samples immediately, reuses the frame cache, and restores vertex globals',()=>{
 const f=fixture(),c=f.c;c.smear_prepare();assert.deepEqual(f.captures,[9,8]);assert.equal(f.batches.length,1);
 assert.equal(c.app.smear_buffers.length,1);assert.equal(c.vbuffer_current,100);assert.equal(c.vertex_rgb,0);assert.equal(c.vertex_wave,1);
 c.smear_prepare();assert.equal(f.captures.length,2);c.app.smear_dirty=true;c.smear_prepare();assert.equal(f.captures.length,4);assert.equal(f.freed.length,1);
});
test('frame ranges clamp past sampling and suppress the effect outside the range',()=>{
 const f=fixture(),c=f.c;f.track.smear_config[1]=true;f.track.smear_config[2]=10;f.track.smear_config[3]=20;
 c.app.timeline_marker=9;c.smear_prepare();assert.equal(f.captures.length,0);
 c.app.timeline_marker=10.5;c.smear_prepare();assert.ok(f.captures.every(t=>t>=10));
 c.app.timeline_marker=21;c.smear_prepare();assert.equal(c.app.smear_buffers.length,0);
});
test('disabled/hidden/transparent parts and recursive pose sampling create no buffers',()=>{
 for(const change of [f=>f.track.smear_config[0]=false,f=>f.track.hide=true,f=>f.track.smear_config[6]=0,f=>f.c.app.editor_pose_sampling=true]){
  const f=fixture();change(f);f.c.smear_prepare();assert.equal(f.buffers.size,0);assert.equal(f.captures.length,0);
 }
});
test('multiple enabled parts share capture times and export uses the scene rendering path',()=>{
 const f=fixture(),c=f.c,second={...f.track,id:2,save_id:'other',smear_config:[...f.track.smear_config]};c.app.project_timeline_list.push(second);
 c.editor_pose_capture=(frame)=>{f.captures.push(frame);const m=c.matrix_build(0,frame,0,0,0,0,1,1,1);return [[f.track,m],[second,m]];};
 c.window_state='export_movie';c.smear_prepare();assert.equal(f.captures.length,2);assert.equal(f.batches.length,1);assert.equal(c.app.smear_buffers.length,2);
 for(const mode of ['COLOR','COLOR_FOG','COLOR_FOG_LIGHTS','G_BUFFERS','SCENE_TEST','ALPHA_FIX']){c.render_mode=mode;c.smear_render();}
 assert.equal(f.renders.length,12);for(const mode of ['CLICK','SELECT','PLACE','HIGH_LIGHT_SUN_DEPTH']){c.render_mode=mode;c.smear_render();}
 assert.equal(f.renders.length,12);
 assert.equal(c.white_creations,1);assert.ok(f.textures.some(t=>t[1]===42&&t[2]===true));assert.ok(f.textures.every(t=>t[1]!=null));
});
test('configuration edits create no keyframes and support Undo/Redo on the original part',()=>{
 const {c,track}=fixture(),old=[...track.smear_config];c.action_smear_set(4,4,false);
 assert.equal(track.smear_config[4],4);assert.equal(c.histories,1);c.history_data=c.last_history;c.history_undo=true;c.tl_edit=null;
 c.action_smear_set();assert.deepEqual(Array.from(track.smear_config),old);
 c.history_undo=false;c.history_redo=true;c.action_smear_set();assert.equal(track.smear_config[4],4);
});
test('actual configuration serialization round-trips enabled and disabled settings and copies independently',()=>{
 const {c,track}=fixture();let saved;
 Object.assign(c,{json_save_array_start:()=>saved=[],json_save_array_value:v=>saved.push(v),json_save_array_done(){}});
 const block=read('project_save_timeline').match(/\t\tif \(smear_custom\(smear_config\)\)[\s\S]*?\n\t\t\}/)[0];
 for(const enabled of [true,false]){
  c.smear_config=[enabled,true,4,40,3.5,1.4,.3,0x112233];vm.runInContext(translate(block),c);
  const loaded=c.smear_load(JSON.parse(JSON.stringify(saved)));
  assert.deepEqual(Array.from(loaded),Array.from(c.smear_validate(c.smear_config)));
  c.to={};vm.runInContext(translate(read('tl_copy').match(/^\s*to.smear_config = .*$/m)[0]),c);
  c.to.smear_config[4]=7;assert.equal(c.smear_config[4],3.5);
 }
});
test('save/load hooks and duplicate copies retain the configuration, including disabled custom settings',()=>{
 assert.ok(read('project_save_timeline').includes('if (smear_custom(smear_config))'));
 assert.ok(read('project_save_timeline').includes('json_save_array_start("kurg_smear")'));
 assert.ok(read('project_load_timeline').includes('smear_load(map[?"kurg_smear"])'));
 assert.ok(read('tl_copy').includes('to.smear_config = array_copy_1d(smear_config)'));
 assert.ok(read('render_setup').includes('smear_prepare()'));assert.ok(read('render_world').includes('smear_render()'));
 assert.ok(read('app_startup_collapse').includes('collapse_register("smearframes")'));
});
test('Brush, Slashes and Crescent are distinct deterministic ink meshes with finite normals',()=>{
 const {c,track}=fixture(),b=track.model_part;
 const matrices=[0,30,60,90].map(r=>c.matrix_build(0,0,0,r,0,0,1,1,1));const shapes=[];
 for(const style of [1,2,3]){
  const mesh=c.smear_vertices(matrices,b.bounds_start,b.bounds_end,1,.8,style);
  assert.ok(mesh.length>0);assert.equal(mesh.length%6,0);
  assert.ok(mesh.every(v=>v[0].every(Number.isFinite)&&v[1].every(Number.isFinite)&&v[2]>=0&&v[2]<=.8));
  assert.equal(JSON.stringify(mesh),JSON.stringify(c.smear_vertices(matrices,b.bounds_start,b.bounds_end,1,.8,style)));
  assert.equal(c.smear_vertices([math.I,math.I],b.bounds_start,b.bounds_end,1,.8,style).length,0);
  shapes.push(JSON.stringify(mesh));
 }
 assert.equal(new Set(shapes).size,3);
});
test('existing eight-field settings retain Classic; new smears start with black Brush',()=>{
 const {c}=fixture();const old=c.smear_load([true,false,0,60,2,1,.44,0x123456]);assert.equal(old[8],0);assert.equal(old[7],0x123456);
 assert.equal(c.smear_defaults()[8],1);assert.equal(c.smear_defaults()[7],0);
 const modern=c.smear_load([true,false,0,60,2,1,.8,0,3]);assert.equal(modern[8],3);
});
test('a keyed Off suppresses sampling and trails stop at an earlier Off boundary',()=>{
 const f=fixture(),c=f.c;f.track.value[2]=false;c.smear_prepare();assert.equal(f.captures.length,0);assert.equal(c.app.smear_buffers.length,0);
 f.track.value[2]=true;f.track.smear_config[4]=4;c.app.smear_dirty=true;
 c.editor_pose_capture=(frame)=>[[f.track,c.matrix_build(0,frame,0,0,0,0,1,1,1),[0,0,0],frame>=9]];
 c.smear_prepare();assert.equal(c.app.smear_buffers.length,1);
 assert.equal(c.smear_matrix([[f.track,math.I,[0,0,0],false]],f.track),null);
});
test('the keyframe switch uses the standard keyframe/Undo editing path',()=>{
 const {c}=fixture(),calls=[];
 c.tl_value_set_start=(...a)=>calls.push(['start',...a]);c.tl_value_set=(...a)=>calls.push(['set',...a]);c.tl_value_set_done=()=>calls.push(['done']);
 c.action_smear_key(false);assert.equal(calls[0][1],c.action_smear_key);assert.deepEqual(calls[1],['set',2,false,false]);assert.equal(calls[2][0],'done');
 assert.ok(read('tl_value_is_bool').includes('vid = e_value.SMEAR_ACTIVE'));
 assert.ok(read('tl_value_default').includes('case e_value.SMEAR_ACTIVE: return true'));
});
if(require.main===module)console.log(`${count} smear-frame checks passed`);
module.exports={fixture,translate};
