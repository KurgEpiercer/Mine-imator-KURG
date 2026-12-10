const fs=require('fs'),path=require('path'),vm=require('vm'),assert=require('assert/strict');
const root=path.join(__dirname,'..');
const read=n=>fs.readFileSync(path.join(root,'GmProject/scripts',n,n+'.gml'),'utf8').replace(/\r\n/g,'\n');
function translate(s){
  return s.replace(/\/\/[^\n]*/g,'').replace(/\[[|?@]/g,'[')
    .replace(/\b(if|while)\s*\(([^\n]*)\)/g,(_,k,c)=>k+'('+c.replace(/(?<![=!<>])=(?!=)/g,'===')+')')
    .replace(/\bc = 2\)/g,'c === 2)')
    .replace(/\bwith\s*\(([^)]+)\)/g,'for (const __self of __instances($1)) with (__self)');
}
const e_value={POS_X:0,ROT_X:3,SCA_X:6,BEND_ANGLE_X:9,ALPHA:12,VISIBLE:13,amount:14};
function values(){return [0,0,0,0,0,0,1,1,1,0,0,0,1,1];}
function fixture(){
  let seed=0;const objects=[],history=[];
  const ctx=vm.createContext({e_value,e_value_type:{TRANSFORM_POS:0},obj_timeline:objects,
    e_tl_type:{FOLDER:'folder'},history_undo:false,history_redo:false,history_data:null,
    project_timeline_list:objects,tl_edit:null,onion_dirty:false,render_samples:0,
    clamp:(v,a,b)=>Math.max(a,Math.min(b,v)),array_copy_1d:a=>[...a],array_contains:(a,v)=>a.includes(v),
    is_array:Array.isArray,array:()=>[],array_length:a=>a.length,ds_list_size:a=>a.length,
    instance_exists:o=>o && typeof o==='object' && !o.deleted,
    save_id_find:id=>objects.find(o=>o.save_id===id&&!o.deleted)||null,
    __instances:o=>Array.isArray(o)?[...o].filter(x=>!x.deleted):[o].filter(x=>x&&!x.deleted),
    tl_update_list(){},tl_update_matrix(){},app_update_tl_edit(){},
    history_set(){const h={layer_saved_tree:null,history_save_tl_select(){this.selection=ctx.tl_edit;},history_restore_tl_select(){ctx.tl_edit=this.selection;},
      history_save_tl(layer){return snapshot(layer);}};history.push(h);ctx.last_history=h;return h;},
    history_restore_tl:s=>restore(s),
    instance_destroy(){throw Error('Destroyed objects must provide instance method');},
  });
  ctx.app={project_timeline_list:objects,animation_layers_depth:0,animation_layers_saved_tl:[],animation_layers_saved_value:[]};
  function node(name='node'){
    const o={id:++seed,object_index:objects,save_id:'tl'+seed,name,display_name:name,
      ik_pose_owner:'',animation_layer_root:false,animation_layer_mode:'additive',animation_layer_target:'',animation_layer_target_cached:null,
      type:'folder',value:values(),value_default:values(),value_type:[true],keyframe_list:[],
      parent:ctx.app,children:[],copy:null,hide:false,update_matrix:false,delete_ready:false,
      world_pos:[1,2,3],matrix:[1],matrix_render:[2],matrix_parent:[3],
      tl_set_parent(parent){this.parent=parent;parent.children.push(this);},
      tl_update(){},tl_select_single(){ctx.tl_edit=this;},
      tl_remove_clean(){this.delete_ready=true;this.children.forEach(c=>c.tl_remove_clean());},
      instance_destroy(){this.deleted=true;},
    };objects.push(o);return o;
  }
  ctx.new_tl=()=>node();
  function snapshot(o){return {save_id:o.save_id,name:o.name,animation_layer_root:o.animation_layer_root,
    animation_layer_mode:o.animation_layer_mode,animation_layer_target:o.animation_layer_target,
    value:[...o.value],value_default:[...o.value_default],children:o.children.map(snapshot)};}
  function restore(s,parent=ctx.app){const o=node(s.name);Object.assign(o,{save_id:s.save_id,
    animation_layer_root:s.animation_layer_root,animation_layer_mode:s.animation_layer_mode,
    animation_layer_target:s.animation_layer_target,value:[...s.value],value_default:[...s.value_default],parent});
    for(const child of s.children)o.children.push(restore(child,o));return o;}
  const target=node('Head'),layer=node('Layer'),track=node('Head (layer)');
  layer.animation_layer_root=true;track.parent=layer;track.animation_layer_target=target.save_id;
  track.keyframe_list=[{}];layer.children.push(track);ctx.tl_edit=target;
  for(const n of ['array_add','animation_layer_blend','animation_layer_get_target','animation_layers_begin','animation_layers_end',
    'action_animation_layer_mode','action_animation_layer_add'])vm.runInContext(translate(read(n)),ctx,{filename:n});
  return {ctx,target,layer,track,objects,node,history};
}
let count=0;function test(name,run){run();count++;console.log('PASS '+name);}
const close=(a,b)=>assert.ok(Math.abs(a-b)<1e-8,`${a} != ${b}`);
test('additive position, rotation, bend and scale use the correct identities',()=>{
  const f=fixture();const blend=f.ctx.animation_layer_blend;
  close(blend(10,5,.5,'additive',false),12.5);close(blend(2,1,.5,'additive',true),2);
  close(blend(2,2,.5,'additive',true),3);close(blend(30,-10,1,'additive',false),20);
});
test('override crossfades absolute poses and clamps layer weights',()=>{
  const blend=fixture().ctx.animation_layer_blend;
  close(blend(10,30,.25,'override',false),15);close(blend(10,30,-1,'override',false),10);
  close(blend(10,30,2,'override',false),30);
});
test('composition changes evaluated values but restores base key values without drift',()=>{
  const f=fixture();f.target.value[0]=10;f.track.value[0]=5;
  for(let i=0;i<10;i++){
    f.ctx.animation_layers_begin();close(f.target.value[0],15);
    f.ctx.animation_layers_end();close(f.target.value[0],10);
  }
  assert.equal(f.ctx.app.animation_layers_depth,0);
});
test('all position, rotation, scale and bend axes are composed',()=>{
  const f=fixture();f.track.value=values().map((v,i)=>i<12?(i>=6&&i<9?2:5):v);
  f.ctx.animation_layers_begin();
  for(let i=0;i<12;i++)close(f.target.value[i],i>=6&&i<9?2:5);
  f.ctx.animation_layers_end();assert.deepEqual(Array.from(f.target.value),values());
});

test('repeated edits preserve separate complete base poses for multiple layer targets',()=>{
  for(const mode of ['additive','override']){
    const f=fixture(),second=f.node('Leg'),track=f.node('Leg (layer)');
    f.layer.animation_layer_mode=mode;
    track.parent=f.layer;track.animation_layer_target=second.save_id;track.keyframe_list=[{}];
    f.target.value[0]=12;second.value[0]=-7;
    const before=[...f.target.value],other=[...second.value];
    for(let step=1;step<=10;step++){
      f.track.value[0]=step;track.value[0]=-step;
      f.ctx.animation_layers_begin();
      assert.equal(f.ctx.app.animation_layers_saved_value.length,2);
      assert.deepEqual(Array.from(f.ctx.app.animation_layers_saved_value[0]),before);
      assert.deepEqual(Array.from(f.ctx.app.animation_layers_saved_value[1]),other);
      close(f.target.value[0],mode==='additive'?12+step:step);
      close(second.value[0],mode==='additive'?-7-step:-step);
      f.ctx.animation_layers_end();
      assert.deepEqual(Array.from(f.target.value),before);assert.deepEqual(Array.from(second.value),other);
    }
  }
});
test('nested IK/constraint matrix passes apply layers only once',()=>{
  const f=fixture();f.track.value[3]=10;f.ctx.animation_layers_begin();f.ctx.animation_layers_begin();
  close(f.target.value[3],10);f.ctx.animation_layers_end();close(f.target.value[3],10);
  f.ctx.animation_layers_end();close(f.target.value[3],0);
});
test('empty tracks, muted tracks/layers, invisible layers and zero weight have no effect',()=>{
  for(const change of [f=>f.track.keyframe_list=[],f=>f.track.hide=true,f=>f.layer.hide=true,
    f=>f.layer.value[13]=0,f=>f.track.value[13]=0,f=>f.layer.value[12]=0]){
    const f=fixture();f.track.value[0]=20;change(f);f.ctx.animation_layers_begin();close(f.target.value[0],0);f.ctx.animation_layers_end();
  }
});
test('stack order matters for override and multiple layers restore a target only once',()=>{
  const f=fixture();f.track.value[0]=5;
  const layer=f.node('Override'),track=f.node('Override track');layer.animation_layer_root=true;layer.animation_layer_mode='override';
  track.parent=layer;track.animation_layer_target=f.target.save_id;track.keyframe_list=[{}];track.value[0]=30;
  f.ctx.animation_layers_begin();close(f.target.value[0],30);assert.equal(f.ctx.app.animation_layers_saved_tl.length,1);
  f.ctx.animation_layers_end();close(f.target.value[0],0);
});
test('target deletion is safe and restoring its save ID reconnects a layer',()=>{
  const f=fixture();f.track.value[0]=9;f.target.deleted=true;f.ctx.animation_layers_begin();f.ctx.animation_layers_end();
  const restored=f.node('Restored');restored.save_id=f.target.save_id;
  f.ctx.animation_layers_begin();close(restored.value[0],9);f.ctx.animation_layers_end();close(restored.value[0],0);
});
test('controller gizmos follow the evaluated target and targets remain dirty after restoration',()=>{
  const f=fixture();f.target.world_pos=[10,20,30];f.ctx.animation_layers_begin();f.ctx.animation_layers_end();
  assert.deepEqual(Array.from(f.track.world_pos),[10,20,30]);assert.equal(f.target.update_matrix,true);
});
test('switching mode is undoable even after selecting a different object',()=>{
  const f=fixture();f.ctx.tl_edit=f.track;f.ctx.action_animation_layer_mode('override');
  assert.equal(f.layer.animation_layer_mode,'override');f.ctx.history_data=f.ctx.last_history;
  f.ctx.tl_edit=f.target;f.ctx.history_undo=true;f.ctx.action_animation_layer_mode();
  assert.equal(f.layer.animation_layer_mode,'additive');f.ctx.history_undo=false;f.ctx.history_redo=true;
  f.ctx.action_animation_layer_mode();assert.equal(f.layer.animation_layer_mode,'override');
});
test('adding a layer creates neutral separate tracks without changing base keyframes',()=>{
  const f=fixture();f.target.keyframe_list=[{position:0,value:values()}];const before=JSON.stringify(f.target.keyframe_list);
  f.ctx.action_animation_layer_add();const added=f.ctx.tl_edit;
  assert.equal(added.animation_layer_root,true);assert.equal(added.children.length,1);
  assert.equal(added.children[0].animation_layer_target,f.target.save_id);
  assert.deepEqual(Array.from(added.children[0].value),values());
  assert.equal(added.children[0].keyframe_list.length,0);assert.equal(JSON.stringify(f.target.keyframe_list),before);
});
test('layer creation Undo/Redo preserves target links and restores original selection',()=>{
  const f=fixture();f.ctx.action_animation_layer_add();const original=f.ctx.tl_edit;f.ctx.history_data=f.ctx.last_history;
  f.ctx.history_undo=true;f.ctx.action_animation_layer_add();assert.equal(original.deleted,true);assert.equal(f.ctx.tl_edit,f.target);
  f.ctx.history_undo=false;f.ctx.history_redo=true;f.ctx.action_animation_layer_add();
  assert.equal(f.ctx.tl_edit.animation_layer_root,true);assert.equal(f.ctx.tl_edit.save_id,original.save_id);
  assert.equal(f.ctx.tl_edit.children[0].animation_layer_target,f.target.save_id);
});
test('save/load metadata and normal duplication/history copying retain modes and links',()=>{
  const save=read('project_save_timeline').match(/\t\tif \(animation_layer_root \|\| animation_layer_target != ""\)[\s\S]*?\n\t\t\}/)[0];
  const data={};const c=vm.createContext({animation_layer_root:true,animation_layer_mode:'override',animation_layer_target:'head',
    json_save_var_bool:(n,v)=>data[n]=v,json_save_var:(n,v)=>data[n]=JSON.parse(v),json_string_encode:JSON.stringify});
  vm.runInContext(translate(save),c);assert.deepEqual(data,{kurg_layer:true,kurg_layer_mode:'override',kurg_layer_target:'head'});
  const load=read('project_load_timeline').split('loaded = true')[1].split('load_id =')[0];
  Object.assign(c,{map:data,clamp:(v,a,b)=>Math.max(a,Math.min(b,v)),round:Math.round,
    smear_load:()=>[],
    value_get_real:(v,d)=>v??d,value_get_string:(v,d)=>typeof v==='string'?v:d});
  vm.runInContext(translate(load),c);assert.equal(c.animation_layer_mode,'override');assert.equal(c.animation_layer_target,'head');
  c.map={kurg_layer_mode:'bad'};vm.runInContext(translate(load),c);assert.equal(c.animation_layer_mode,'additive');
  for(const n of ['animation_layer_root','animation_layer_mode','animation_layer_target'])assert.ok(read('tl_copy').includes('to.'+n+' = '+n));
});
test('project import remaps layer targets when save IDs collide',()=>{
  const line=read('project_load_find_save_ids').match(/^\s*animation_layer_target = value_get_string.*$/m)[0];
  const c=vm.createContext({animation_layer_target:'old-head',save_id_map:{'old-head':'new-head'},
    value_get_string:(v,d)=>typeof v==='string'?v:d});
  vm.runInContext(translate(line),c);assert.equal(c.animation_layer_target,'new-head');
});
test('duplicating a layer alone retains its target, while copying it with a rig remaps to the copy',()=>{
  const f=fixture(),copiedTrack=f.node('Copied controller');f.track.copy=copiedTrack;
  copiedTrack.animation_layer_target=f.target.save_id;
  const block=read('action_tl_duplicate').split('// When a rig and its layer are copied together, bind copied tracks to copied targets.')[1].split('tl_deselect_all()')[0];
  vm.runInContext(translate(block),f.ctx);assert.equal(copiedTrack.animation_layer_target,f.target.save_id);
  f.target.copy=f.node('Copied head');vm.runInContext(translate(block),f.ctx);
  assert.equal(copiedTrack.animation_layer_target,f.target.copy.save_id);
});
function bendFixture(){
  const f=fixture(),drawn=[];
  Object.assign(f.ctx,{X:0,Y:1,Z:2,cam_from:[0,0,10],view_3d_control_size:1,view_control_ratio:1,
    window_busy:'',view_control_edit_view:null,view_control_edit:null,setting_z_is_up:true,
    c_control_cyan:1,c_control_yellow:2,c_control_magenta:3,e_view_control:{BEND_X:10,BEND_Z:12},
    point3D_distance:()=>10,matrix_build:(...args)=>args,matrix_multiply:(a,b)=>[a,b],matrix_remove_scale:()=>{},
    view_control_rotate_axis:(view,control,vid,color,mat,len)=>drawn.push({control,vid,mat,len})});
  f.ctx.e_value.BEND_ANGLE_Z=11;f.ctx.e_value.BEND_ANGLE_Y=10;
  f.track.model_part=null;f.target.model_part={bend_part:1,bend_axis:[true,false,false]};
  f.ctx.tl_edit=f.track;
  vm.runInContext(translate(read('view_control_bend')),f.ctx);
  return {...f,drawn};
}
test('selecting a layer track draws bend controls using its target part',()=>{
  const f=bendFixture();f.ctx.view_control_bend({});
  assert.equal(f.drawn.length,1);assert.equal(f.drawn[0].control,10);
  assert.equal(f.drawn[0].vid,9);
});
test('layer bend controls safely skip deleted targets and targets without bend geometry',()=>{
  for(const change of [f=>f.target.deleted=true,f=>f.target.model_part=null,
    f=>f.target.model_part.bend_part=null]){
    const f=bendFixture();change(f);f.ctx.view_control_bend({});assert.equal(f.drawn.length,0);
  }
});
test('ordinary body part bend controls still draw their supported axes',()=>{
  const f=bendFixture();f.ctx.tl_edit=f.target;f.ctx.view_control_bend({});
  assert.equal(f.drawn.length,1);assert.equal(f.drawn[0].control,10);
});
console.log(`${count} animation layer checks passed.`);
