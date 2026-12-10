const fs=require('fs'),path=require('path'),vm=require('vm'),assert=require('assert/strict');
const root=path.join(__dirname,'..');
const read=n=>fs.readFileSync(path.join(root,'GmProject/scripts',n,n+'.gml'),'utf8').replace(/\r\n/g,'\n');
function translate(s) {
  return s.replace(/\/\/[^\n]*/g,'').replace(/\[[|?]/g,'[')
    .replace(/\b(if|while)\s*\(([^\n]*)\)/g,(_,k,c)=>k+'('+c.replace(/(?<![=!<>])=(?!=)/g,'===')+')')
    .replace(/\bwith\s*\(([^)]+)\)/g,'for (const __self of __instances($1)) with (__self)');
}
function fixture() {
  const captures=[],draws=[],freed=[],surfaces=[],rendered=[];
  const rig={id:1,animation_layer_target:'',part_of:null,deleted:false};
  const body={id:2,animation_layer_target:'',part_of:rig,deleted:false};
  const shader={shader_use(){},shader_clear(){}};
  const view={surface_onion_previous:null,surface_onion_next:null};
  const shape={vbuffer_default:4,toString(){return 'shape';}};
  const ctx=vm.createContext({
    window_state:'project',timeline_playing:false,timeline_marker:10,timeline_length:100,
    tl_edit:body,onion_previous:[],onion_next:[],onion_marker:-1,onion_root:null,onion_dirty:true,
    setting_overlay_onion_skin:true,render_width:400,render_height:300,
    render_target:10,render_mode:99,render_shader_obj:shader,
    shader_map:{select:shader},render_mode_shader_map:{1:'select'},
    e_render_mode:{SELECT:1},e_tl_type:new Proxy({}, {get:(_,key)=>key}),e_model_format:{MIMODEL:'mimodel'},
    c_white:0xffffff,c_black:0,instance_exists:x=>x && !x.deleted,array_length:a=>a.length,
    array_add:(a,v)=>a.push(v),array_copy_1d:a=>[...a],__instances:x=>Array.isArray(x)?x:[x],obj_view:[view],
    editor_pose_capture:(time,root)=>{captures.push([time,root]);return [];},
    view_onion_render_pose:(pose,surf)=>{rendered.push(pose);return surf||20+rendered.length;},
    surface_exists:s=>typeof s==='number'&&s>0,surface_set_target(){},surface_reset_target(){},
    draw_surface_ext:(...args)=>draws.push(args),make_color_rgb:(r,g,b)=>[r,g,b].join(','),
    surface_free:s=>surfaces.push(s),vbuffer_destroy:b=>freed.push(b),
    ds_map_destroy:m=>{m.destroyed=true;},ds_map_create:()=>({}),
    ds_map_find_first:m=>m.shape===undefined?undefined:shape,
    ds_map_find_next:()=>undefined,is_undefined:x=>x===undefined,
    model_part_fill_shape_vbuffer_map:(part,map,alpha,bend)=>{map[shape]=part.generated; bend[0]=999;},
  });
  for(const name of ['view_onion_free_pose','view_onion_clear','view_onion_prepare_pose','view_onion_draw','action_setting_overlay_onion_skin'])
    vm.runInContext(translate(read(name)),ctx,{filename:name});
  return {ctx,rig,body,view,shape,captures,draws,freed,surfaces,rendered};
}
let count=0;function test(name,run){run();count++;console.log('PASS '+name);}
test('earlier and later poses are sampled immediately without playback or visiting their frames',()=>{
  const f=fixture();f.ctx.view_onion_draw(f.view);
  assert.deepEqual(f.captures.map(c=>c[0]),[5,15]);assert.equal(f.ctx.timeline_marker,10);
  assert.ok(f.captures.every(c=>c[1]===f.rig));
});
test('cached poses are reused across viewports while each camera gets its own surfaces',()=>{
  const f=fixture();f.ctx.view_onion_draw(f.view);
  const second={surface_onion_previous:null,surface_onion_next:null};f.ctx.view_onion_draw(second);
  assert.equal(f.captures.length,2);assert.equal(f.rendered.length,4);assert.ok(second.surface_onion_next);
});
test('moving the playhead, changing selection and editing invalidate poses',()=>{
  const f=fixture();f.ctx.view_onion_draw(f.view);f.ctx.timeline_marker=11;f.ctx.view_onion_draw(f.view);
  assert.deepEqual(f.captures.slice(2).map(c=>c[0]),[6,16]);
  f.ctx.tl_edit={id:3,animation_layer_target:'',part_of:null};f.ctx.view_onion_draw(f.view);assert.equal(f.captures.length,6);
  f.ctx.onion_dirty=true;f.ctx.view_onion_draw(f.view);assert.equal(f.captures.length,8);
});
test('ghosts outside project bounds are omitted rather than clamped onto the current pose',()=>{
  const f=fixture();f.ctx.timeline_marker=2;f.ctx.view_onion_draw(f.view);
  assert.deepEqual(f.captures.map(c=>c[0]),[7]);
  f.ctx.timeline_marker=98;f.ctx.view_onion_draw(f.view);assert.equal(f.captures[1][0],93);
});
test('playback, export and invalid selections do not sample or draw ghosts',()=>{
  for(const patch of [{timeline_playing:true},{window_state:'export_movie'},{tl_edit:null},{tl_edit:{deleted:true}}]){
    const f=fixture();Object.assign(f.ctx,patch);f.ctx.view_onion_draw(f.view);
    assert.equal(f.captures.length,0);assert.equal(f.draws.length,0);
  }
});
test('ghosts use distinct tints and restore the active render mode and shader',()=>{
  const f=fixture(),original=f.ctx.render_shader_obj;f.ctx.view_onion_draw(f.view);
  assert.equal(f.draws[0][6],'80,185,255');assert.equal(f.draws[1][6],'255,183,77');
  assert.equal(f.draws[0][7],0.25);assert.equal(f.ctx.render_mode,99);assert.equal(f.ctx.render_shader_obj,original);
});
test('isolated bend meshes copy the sampled bend and register only newly-owned buffers',()=>{
  const f=fixture(),tl={type:'BODYPART',model_part:{generated:8},model_shape_alpha_map:9};
  const bend=[30,0,0],pose=[[tl,'matrix',bend]];f.ctx.view_onion_prepare_pose(pose);
  assert.deepEqual(bend,[30,0,0]);assert.deepEqual(Array.from(pose[0][4]),[8]);
  f.ctx.view_onion_free_pose(pose);assert.deepEqual(f.freed,[8]);assert.equal(pose[0][3].destroyed,true);
});
test('borrowed default meshes are never destroyed',()=>{
  const f=fixture(),tl={type:'BODYPART',model_part:{generated:4},model_shape_alpha_map:9};
  const pose=[[tl,'matrix',[0,0,0]]];f.ctx.view_onion_prepare_pose(pose);f.ctx.view_onion_free_pose(pose);
  assert.equal(f.freed.length,0);
});
test('clearing releases both pose caches and disabling also frees viewport surfaces',()=>{
  const f=fixture();f.ctx.onion_previous=[[null,0,0,{},[8]]];f.ctx.onion_next=[[null,0,0,{},[9]]];
  f.view.surface_onion_previous=30;f.view.surface_onion_next=31;
  f.ctx.action_setting_overlay_onion_skin(false);
  assert.deepEqual(f.freed,[8,9]);assert.deepEqual(f.surfaces,[30,31]);assert.equal(f.ctx.onion_previous.length,0);
  assert.equal(f.view.surface_onion_next,null);assert.equal(f.ctx.onion_dirty,true);
});
test('temporary silhouette rendering restores live matrices and mesh maps',()=>{
  const f=fixture(),oldMap={},tl={type:'BODYPART',matrix_render:'live',model_shape_vbuffer_map:oldMap};
  tl.render_world_tl_obj=function(){assert.equal(this.matrix_render,'sampled');assert.equal(this.model_shape_vbuffer_map,'ghost');};
  Object.assign(f.ctx,{surface_require:()=>44,draw_clear_alpha(){},render_world_start(){},render_world_done(){},render_world_tl_reset(){},render_set_uniform_color(){}});
  vm.runInContext(translate(read('view_onion_render_pose')),f.ctx);
  assert.equal(f.ctx.view_onion_render_pose([[tl,'sampled',[], 'ghost',[]]],null),44);
  assert.equal(tl.matrix_render,'live');assert.equal(tl.model_shape_vbuffer_map,oldMap);
});
test('sampling guards suppress audio, particles, frame skipping and live resource rebuilds',()=>{
  assert.match(read('tl_update_values'),/if \(!app\.editor_pose_sampling && type = e_tl_type\.AUDIO/);
  assert.match(read('tl_update_values'),/if \(!app\.editor_pose_sampling && type = e_temp_type\.PARTICLE_SPAWNER/);
  assert.match(read('tl_update_matrix'),/if \(!app\.editor_pose_sampling && \(\(curtl\.value\[e_value.MODIFIER_FRAMESKIP/);
  assert.match(read('tl_update_matrix'),/if \(!app\.editor_pose_sampling && lasttex/);
  assert.match(read('tl_update_matrix'),/if \(!app\.editor_pose_sampling && \(value_inherit\[e_value.ALPHA/);
});
test('preferences persist, caches reset with projects, and export renderers have no onion hook',()=>{
  assert.match(read('settings_startup'),/setting_overlay_onion_skin = false/);
  assert.match(read('settings_save'),/json_save_var_bool\("overlay_onion_skin", setting_overlay_onion_skin\)/);
  assert.match(read('settings_load'),/viewportmap\[\?"overlay_onion_skin"\]/);
  assert.match(read('project_reset'),/view_onion_clear\(\)/);
  assert.match(read('view_update_surface'),/view_onion_draw\(view\)/);
  for(const n of ['project_save_timeline','project_save_values','render_high','render_low'])assert.doesNotMatch(read(n),/onion/);
});
test('selecting a layer track previews its target rig rather than the controller folder',()=>{
  const f=fixture();f.ctx.animation_layer_get_target=()=>f.body;
  f.ctx.tl_edit={id:8,animation_layer_target:'head',part_of:null};
  f.ctx.view_onion_draw(f.view);assert.ok(f.captures.every(c=>c[1]===f.rig));
});
console.log(`${count} onion skin checks passed. Native snapshot rollback checks run separately.`);
