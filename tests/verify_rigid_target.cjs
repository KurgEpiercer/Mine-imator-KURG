const fs=require('fs'),path=require('path'),vm=require('vm'),assert=require('assert/strict');
const source=fs.readFileSync(path.join(__dirname,'../GmProject/scripts/rigid_target/rigid_target.gml'),'utf8').replace(/\r\n/g,'\n');
function translate(s){return s.replace(/\/\/[^\n]*/g,'').replace(/\[[|?@]/g,'[')
 .replace(/\b(if|while)\s*\(([^\n]*)\)/g,(_,k,c)=>k+'('+c.replace(/(?<![=!<>])=(?!=)/g,'===')+')')
 .replace(/track.type = e_tl_type.BODYPART/g,'track.type === e_tl_type.BODYPART')
 .replace(/track.value(\[[^\]]+\]) = null/g,'track.value$1 === null')
 .replace(/\bkey = null/g,'key === null')
 .replace(/\bwith\s*\(([^)]+)\)/g,'for (const __self of __instances($1)) with (__self)');}
const ev={POS_X:0,ROT_X:3,LOOK_AT_TARGET:6,LOOK_AT_OFFSET_X:7,LOOK_AT_OFFSET_Y:8,LOOK_AT_OFFSET_Z:9,
 LOOK_AT_BLEND:10,ROT_TARGET:11,IK_TARGET:12,BEND_ANGLE_X:13,BEND_ANGLE_Y:14,BEND_ANGLE_Z:15,amount:16};
const initial=()=>[0,0,0,11,22,33,null,1,2,3,.25,null,null,20,30,40];
const I=[1,0,0,0,0,1,0,0,0,0,1,0,0,0,0,1];
function fixture(){
 let seed=0;const objects=[],histories=[];
 const c=vm.createContext({e_value:ev,e_tl_type:{BODYPART:'part',FOLDER:'folder'},obj_timeline:objects,
  timeline_marker:10,timeline_playing:false,history_undo:false,history_redo:false,history_data:null,
  history_resource_update:false,render_samples:0,round:Math.round,abs:Math.abs,max:Math.max,
  array_length:a=>a.length,ds_list_size:a=>a.length,
  vec3:(x,y,z)=>[x,y??x,z??x],vec3_add:(a,b)=>a.map((v,i)=>v+b[i]),vec3_mul:(a,n)=>a.map(v=>v*n),
  point3D_mul_matrix:(v,m)=>[0,1,2].map(i=>v[0]*m[i]+v[1]*m[i+4]+v[2]*m[i+8]+m[i+12]),
  point3D_add:(a,b)=>a.map((v,i)=>v+b[i]),point3D_distance:(a,b)=>Math.hypot(...a.map((v,i)=>v-b[i])),
  instance_exists:o=>o&&typeof o==='object'&&!o.deleted,
  __instances:o=>Array.isArray(o)?o.filter(x=>!x.deleted):[o].filter(x=>x&&!x.deleted),
  save_id_find:id=>objects.find(o=>o.save_id===id&&!o.deleted)||null,
  tl_value_get_save_id:(vid,v)=>vid===6?v?.save_id??null:v,
  tl_value_find_save_id:(vid,old,v)=>vid===6?c.save_id_find(v):v,
  ik_pose_handle:()=>null,ik_pose_available:()=>false,action_ik_pose_create(){},action_ik_pose_select(){},
  tab_rigid_body(){},action_tl_play_break(){},tl_update_matrix(){},tl_update_list(){},tl_update_length(){},app_update_tl_edit(){},
  history_set(){const h={rigid_target_saved:null,history_save_tl_select(){this.selection=c.tl_edit;},history_restore_tl_select(){c.tl_edit=this.selection;},
    history_save_tl:node=>({save_id:node.save_id,name:node.name,value:[...node.value],value_default:[...node.value_default],
      keys:node.keyframe_list.map(k=>({position:k.position,value:[...k.value]}))})};histories.push(h);c.last_history=h;return h;},
  history_restore_tl(s){const node=make('folder');Object.assign(node,{save_id:s.save_id,name:s.name,value:[...s.value],value_default:[...s.value_default]});
    for(const k of s.keys){const created=node.tl_keyframe_add(k.position);created.value=[...k.value];}return node;},
 });
 function make(type='part'){
  const node={id:++seed,save_id:'t'+seed,type,display_name:'Left leg',name:'Left leg',delete_ready:false,
   value:initial(),value_default:initial(),keyframe_list:[],world_pos:[10,20,30],matrix:[...I],
   model_part:{bounds_start:[-2,-2,-12],bounds_end:[2,2,0],ik_supported:false},
   tl_keyframe_add(pos){while(this.keyframe_list.some(k=>k.position===pos))pos++;
    const key={id:++seed,position:pos,value:[...this.value],timeline:this,instance_destroy(){this.deleted=true;node.keyframe_list=node.keyframe_list.filter(k=>k!==this);}};
    this.keyframe_list.push(key);this.keyframe_list.sort((a,b)=>a.position-b.position);return key;},
   tl_update(){},tl_select_single(){c.tl_edit=this;},tl_remove_clean(){this.delete_ready=true;},
   tl_update_values(){const keys=this.keyframe_list.filter(k=>k.position<=c.timeline_marker);this.value=[...(keys.at(-1)?.value??this.value_default)];},
   instance_destroy(){this.deleted=true;for(const other of objects){if(other.value[6]===this)other.value[6]=null;
     for(const k of other.keyframe_list)if(k.value[6]===this)k.value[6]=null;}},
  };node.matrix[12]=10;node.matrix[13]=20;node.matrix[14]=30;objects.push(node);return node;
 }
 c.new_tl=()=>make('folder');const limb=make();c.tl_edit=limb;
 vm.runInContext(translate(source),c);
 // Native tests exercise actual matrix calibration; action tests keep this result explicit.
 c.rigid_target_offset=()=>[5,10,15];return {c,limb,objects,histories,make};
}
let count=0;function test(name,fn){fn();count++;console.log('PASS '+name);}
const arr=a=>Array.from(a);
test('rigid targets are available without bend or native IK support',()=>{
 const f=fixture();assert.equal(f.c.rigid_target_available(f.limb),true);
 f.limb.type='folder';assert.equal(f.c.rigid_target_available(f.limb),false);
 f.limb.type='part';f.limb.model_part=null;assert.equal(f.c.rigid_target_available(f.limb),false);
});
test('existing orientation constraints and playback prevent setup without recording history',()=>{
 for(const vid of [6,11,12]){const f=fixture();f.limb.value[vid]=f.make();f.c.action_rigid_target_add();assert.equal(f.histories.length,0);}
 const f=fixture();f.c.timeline_playing=true;f.c.action_rigid_target_add();assert.equal(f.histories.length,0);
});
test('endpoint uses straight geometry and ignores all bend values',()=>{
 const f=fixture();assert.deepEqual(arr(f.c.rigid_target_endpoint(f.limb)),[10,20,18]);
 f.limb.value[13]=-90;assert.deepEqual(arr(f.c.rigid_target_endpoint(f.limb)),[10,20,18]);
 f.limb.model_part.bounds_start=[0,0,0];f.limb.model_part.bounds_end=[12,0,0];
 assert.deepEqual(arr(f.c.rigid_target_endpoint(f.limb)),[22,20,30]);
});
test('zero size and collapsed transforms produce a distinct safe target',()=>{
 const f=fixture();f.limb.model_part.bounds_start=[0,0,0];f.limb.model_part.bounds_end=[0,0,0];
 assert.deepEqual(arr(f.c.rigid_target_endpoint(f.limb)),[10,20,22]);
 f.limb.matrix.fill(0);f.limb.matrix.splice(12,3,10,20,30);
 assert.deepEqual(arr(f.c.rigid_target_endpoint(f.limb)),[10,20,22]);
});
test('creation links a root target while preserving rotation, bend and unrelated channels',()=>{
 const f=fixture();const before=[...f.limb.value];f.c.action_rigid_target_add();const target=f.c.tl_edit;
 assert.notEqual(target,f.limb);assert.equal(target.type,'folder');assert.equal(target.name,'Left leg target');
 assert.deepEqual(target.value_default.slice(0,3),[10,20,18]);assert.equal(target.keyframe_list[0].position,0);
 const key=f.limb.keyframe_list[0];assert.equal(key.position,10);assert.equal(key.value[6],target);
 assert.deepEqual(key.value.slice(7,11),[5,10,15,1]);
 for(const i of [0,1,2,3,4,5,11,12,13,14,15])assert.equal(key.value[i],before[i]);
 assert.equal(f.histories.length,1);
});
test('setup updates an occupied key without shifting it or touching neighboring keys',()=>{
 const f=fixture();const keys=[0,10,11].map(p=>f.limb.tl_keyframe_add(p));const neighbor=JSON.stringify(keys[2].value);
 f.c.action_rigid_target_add();assert.deepEqual(f.limb.keyframe_list.map(k=>k.position),[0,10,11]);
 assert.equal(JSON.stringify(keys[2].value),neighbor);assert.equal(f.limb.keyframe_list[1],keys[1]);
});
function undo(f){f.c.history_data=f.c.last_history;f.c.history_undo=true;f.c.action_rigid_target_add();f.c.history_undo=false;}
function redo(f){f.c.history_redo=true;f.c.action_rigid_target_add();f.c.history_redo=false;}
test('Undo removes only the new target and inserted key, then restores selection',()=>{
 const f=fixture();const neighbor=f.limb.tl_keyframe_add(0);f.c.action_rigid_target_add();const target=f.c.tl_edit;
 undo(f);assert.equal(target.deleted,true);assert.deepEqual(f.limb.keyframe_list,[neighbor]);assert.equal(f.c.tl_edit,f.limb);
 assert.deepEqual(f.limb.value,initial());
});
test('Undo restores all existing key values exactly when setup replaced constraint fields',()=>{
 const f=fixture();const key=f.limb.tl_keyframe_add(10),before=[...key.value];f.c.action_rigid_target_add();undo(f);
 assert.equal(f.limb.keyframe_list.length,1);assert.deepEqual(key.value,before);
});
test('Redo restores stable controller references and remains undoable repeatedly',()=>{
 const f=fixture();f.limb.tl_keyframe_add(10);f.c.action_rigid_target_add();const id=f.c.tl_edit.save_id;
 for(let i=0;i<3;i++){
  undo(f);redo(f);assert.equal(f.c.tl_edit.save_id,id);assert.equal(f.limb.keyframe_list[0].value[6],f.c.tl_edit);
  assert.equal(f.objects.filter(o=>!o.deleted&&o.type==='folder').length,1);
  assert.equal(f.limb.keyframe_list.length,1);
 }
});
test('select target action handles live and missing targets safely',()=>{
 const f=fixture();f.c.action_rigid_target_add();const target=f.c.tl_edit;f.c.tl_edit=f.limb;f.c.action_rigid_target_select();
 assert.equal(f.c.tl_edit,target);f.c.tl_edit=f.limb;f.limb.value[6]=null;f.c.action_rigid_target_select();assert.equal(f.c.tl_edit,f.limb);
});
test('UI offers setup for unsupported IK limbs and selects existing aim targets',()=>{
 const f=fixture(),drawn=[];Object.assign(f.c,{tab_control(){},tab_next(){},dx:0,dy:0,dw:280,
 e_button:{SECONDARY:1},e_anchor:{LEFT:0},draw_button_label:(...args)=>drawn.push(args)});
 f.c.tab_rigid_target();const live=drawn.find(row=>row[0]==='rigidtargetcreate');assert.ok(live);assert.equal(live[8],false);
 f.limb.value[6]=f.make();f.c.tab_rigid_target();assert.equal(drawn.at(-1)[0],'rigidtargetselect');
});
test('IK refresh preserves Look At on a supported limb even when its IK target is unset',()=>{
 const f=fixture(),target=f.make('folder');f.limb.value[6]=target;f.limb.value[12]=null;
 f.limb.update_matrix=false;f.limb.aimed=true;let refreshes=0;
 f.c.do_ik=limb=>{limb.update_matrix=true;};
 f.limb.tl_update_matrix=function(paths,ik,pose,constraints,modifiers){
  assert.equal(ik,false,'IK refresh must not recursively solve IK');
  this.aimed=constraints&&this.value[6]===target;this.update_matrix=false;refreshes++;
 };
 const root=path.join(__dirname,'../GmProject/scripts/tl_update_ik/tl_update_ik.gml');
 const refresh=fs.readFileSync(root,'utf8').split('// Calculates FABRIK')[0]
  .replace(/repeat\s*\(2\)/,'for (var pass = 0; pass < 2; pass++)');
 vm.runInContext(translate(refresh),f.c);f.c.tl_update_ik([f.limb]);
 assert.equal(refreshes,2);assert.equal(f.limb.aimed,true,'IK refresh erased the Look At pose');
});
console.log(`${count} rigid target checks passed.`);
