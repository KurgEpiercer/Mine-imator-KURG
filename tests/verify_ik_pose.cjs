const fs=require('fs'),path=require('path'),vm=require('vm'),assert=require('assert/strict');
const {fixture:body}=require('./verify_rigid_body.cjs');
const {close}=require('./verify_transform_space.cjs');
const read=n=>fs.readFileSync(path.join(__dirname,'../GmProject/scripts',n,n+'.gml'),'utf8');
function translate(s){return s.replace(/\r\n/g,'\n').replace(/\/\/[^\n]*/g,'').replace(/\[[|?@]/g,'[')
 .replace(/(hold|app.ik_pose_allow|app.ik_pose_single) = \(([^\n]*)\)/g,(_,k,v)=>k+' = ('+v.replace(/(?<![=!<>])=(?!=)/g,'===')+')')
 .replace(/\b(if|while)\s*\(([^\n]*)\)/g,(_,k,c)=>k+'('+c.replace(/(?<![=!<>])=(?!=)/g,'===')+')')
 .replace(/\b(key|control) = (null|handle) \?/g,'$1 === $2 ?')
 .replace(/key = null\)/g,'key === null)')
 .replace(/\bwith\s*\(([^)]+)\)/g,'for (const __self of __instances($1)) with (__self)');}
function fixture(){
 const f=body(),c=f.c;
 Object.assign(c.e_value,{POS_Y:1,POS_Z:2,LOOK_AT_OFFSET_X:17,LOOK_AT_OFFSET_Y:18,LOOK_AT_OFFSET_Z:19});
 Object.assign(c,{vec3_equals:(a,b)=>a.every((v,i)=>v===b[i]),timeline_marker:5,mouse_left:true,history:[],history_amount:0,render_samples:0,
  action_tl_frame_pos(){},action_tl_play_break(){c.timeline_playing=false;},
  tl_value_find_save_id:(vid,old,v)=>v,tl_update_length(){},app_update_tl_edit(){},
  history_save_tl_select(){},history_restore_tl_select(){},
  history_set(action){const h={action,pose_created_saved:null};c.history.unshift(h);c.history_amount=c.history.length;c.histories++;return h;},
  rigid_target_offset:()=>[0,0,0],rigid_target_endpoint:o=>c.point3D_mul_matrix([0,0,-12],o.matrix),
  rigid_target_available:o=>!!o&&o.type==='part'&&o.model_part!=null&&o.value[12]==null&&o.value[11]==null&&o.value[13]==null,
 });
 Object.assign(c.app,{ik_pose_editing:false,ik_pose_session:null,ik_pose_single:false,ik_pose_capture_ids:[],ik_pose_capture_rotations:[]});
 function prepare(o){o.keyframe_list=[];o.value_default=[...o.value];o.modifier_shake_rot=[0,0,0];o.delete_ready=false;o.display_name=o.save_id;
  o.tl_update=()=>{};o.tl_select_single=()=>{c.tl_edit=o;};o.tl_remove_clean=()=>{o.delete_ready=true;f.objects.splice(f.objects.indexOf(o),1);};o.instance_destroy=()=>{o.deleted=true;};
  o.tl_keyframe_add=pos=>{assert.ok(!o.keyframe_list.some(k=>k.position===pos),'collision');
   const k={position:pos,value:[...o.value],instance_destroy(){o.keyframe_list.splice(o.keyframe_list.indexOf(k),1);k.deleted=true;}};o.keyframe_list.push(k);return k;};
  o.tl_update_values=()=>{o.value=[...o.value_default];const k=o.keyframe_list.find(k=>k.position===c.timeline_marker);if(k)o.value=[...k.value];};return o;}
 f.objects.forEach(prepare);
 c.new_tl=type=>prepare(f.node(type,c.app));c.tl_update_list=()=>{};
 c.history_save_tl=o=>({save_id:o.save_id,ik_pose_owner:o.ik_pose_owner,value_default:[...o.value_default]});
 c.history_restore_tl=s=>{const o=c.new_tl('folder');Object.assign(o,s);o.value=[...s.value_default];return o;};
 const src=read('rigid_target');
 vm.runInContext(translate(src.slice(src.indexOf('function rigid_target_keyframe'),src.indexOf('function action_rigid_target_add'))),c);
 vm.runInContext(translate(read('ik_pose')),c);
 c.tl_update_matrix=()=>{f.evaluate();if(!c.app.rigid_body_busy){c.rigid_body_update();c.ik_pose_sync();}};
 f.evaluate();
 f.handle=limb=>{const h=prepare(f.node('folder',c.app));h.ik_pose_owner=limb.save_id;c.ik_pose_position(h,c.rigid_target_endpoint(limb));h.value_default=[...h.value];return h;};
 f.drag=(h,goal)=>{c.tl_edit=h;assert.equal(c.ik_pose_edit_start(c.action_tl_frame_pos_xyz),true);
  goal.forEach((v,i)=>c.ik_pose_edit_value(i,v,false,false));c.ik_pose_edit_done();return c.history[0];};
 f.replay=(h,undo)=>{c.history_data=h;c.history_undo=undo;c.history_redo=!undo;c.action_ik_pose_keys();c.history_undo=c.history_redo=false;};
 return f;
}
let count=0;function test(name,fn){fn();count++;console.log('PASS '+name);}
test('creating a posing handle never adds a limb constraint or helper key, including Undo/Redo',()=>{
 const f=fixture(),c=f.c;c.tl_edit=f.left;c.action_ik_pose_create();const hist=c.history[0],h=c.ik_pose_handle(f.left);
 assert.ok(h);assert.equal(h.ik_pose_owner,f.left.save_id);assert.equal(f.left.value[12],null);assert.equal(h.keyframe_list.length,0);
 c.history_data=hist;c.history_undo=true;c.action_ik_pose_create();assert.equal(c.ik_pose_handle(f.left),null);
 c.history_undo=false;c.history_redo=true;c.action_ik_pose_create();c.history_redo=false;
 assert.equal(c.ik_pose_handle(f.left).save_id,h.save_id);assert.ok(f.objects.every(o=>o.keyframe_list.length===0));
});
test('a limb-only drag bakes rotation on the limb, leaving helper and ancestors unkeyed',()=>{
 const f=fixture(),h=f.handle(f.left),goal=[5,12,18];f.drag(h,goal);
 assert.equal(f.left.keyframe_list.length,1);assert.equal(h.keyframe_list.length,0);
 assert.equal(f.torso.keyframe_list.length,0);assert.equal(f.root.keyframe_list.length,0);
 close(f.c.rigid_target_endpoint(f.left),goal,.03);assert.equal(f.left.value[12],null);
});
test('pull body bakes the chain and one Undo/Redo restores the whole gesture',()=>{
 const f=fixture(),h=f.handle(f.left);f.left.rigid_body_mode=1;
 const hist=f.drag(h,[5,14,12]);f.drag(h,[6,13,12]);assert.equal(f.c.histories,1);
 const keys=f.objects.filter(o=>o.keyframe_list.length);assert.ok(keys.includes(f.torso));
 const rotations=keys.map(o=>o.keyframe_list[0].value.slice(3,6));
 f.replay(hist,true);assert.ok(f.objects.every(o=>o.keyframe_list.length===0));
 f.replay(hist,false);keys.forEach((o,i)=>close(o.keyframe_list[0].value.slice(3,6),rotations[i]));
 assert.equal(h.keyframe_list.length,0);assert.equal(f.left.value[12],null);
});
test('occupied keys are replaced without shifting adjacent keys, and Undo preserves other channels',()=>{
 const f=fixture(),h=f.handle(f.left),k=f.left.tl_keyframe_add(5),next=f.left.tl_keyframe_add(6);
 k.value[0]=3;f.left.value[0]=3;f.evaluate();f.c.ik_pose_sync();
 const before=[...k.value],hist=f.drag(h,[8,12,18]);assert.equal(f.left.keyframe_list.length,2);
 assert.equal(next.position,6);assert.equal(k.value[0],3);f.replay(hist,true);close(k.value.slice(0,11),before.slice(0,11));
});
test('pins constrain a pull while unpinned limbs follow the body without helper keys',()=>{
 const f=fixture(),hand=f.handle(f.left),foot=f.handle(f.leg1);f.left.rigid_body_mode=1;f.leg1.rigid_body_mode=2;
 const planted=[...foot.world_pos];f.drag(hand,[5,14,12]);close(f.c.rigid_target_endpoint(f.leg1),planted,.08);
 assert.equal(foot.keyframe_list.length,0);assert.equal(hand.keyframe_list.length,0);
 assert.equal(f.leg1.value[12],null);assert.equal(f.leg1.rigid_body_mode,2);
});
test('release and scrubbing realign the helper to the evaluated FK pose',()=>{
 const f=fixture(),h=f.handle(f.left);f.drag(h,[5,12,18]);f.c.mouse_left=false;f.c.ik_pose_tick();
 assert.equal(f.c.app.ik_pose_session,null);f.c.timeline_marker=8;f.objects.forEach(o=>o.tl_update_values());f.c.tl_update_matrix();
 close(h.world_pos,f.c.rigid_target_endpoint(f.left));assert.equal(h.keyframe_list.length,0);
});
test('no motion and unsupported helper transforms create no keys or history',()=>{
 const f=fixture(),h=f.handle(f.left),c=f.c;c.tl_edit=h;c.ik_pose_edit_start(c.action_tl_frame_pos_xyz);c.ik_pose_edit_done();
 c.ik_pose_edit_start(c.action_tl_frame_rot_xyz);c.ik_pose_edit_value(3,30,false,false);c.ik_pose_edit_done();
 assert.equal(c.histories,0);assert.ok(f.objects.every(o=>o.keyframe_list.length===0));
});
test('layer influence and shake are removed when solving the base rotation key',()=>{
 const f=fixture(),h=f.c.ik_pose_session_begin(f.handle(f.left),f.left),i=h.pose_base_ids.indexOf(f.left.save_id);
 h.pose_base_values[i][3]=10;h.pose_base_effective[i]=[30,0,0];h.pose_base_influence[i]=.5;f.left.modifier_shake_rot=[2,0,0];
 f.c.ik_pose_record(h,f.left,[42,0,0]);close(f.left.keyframe_list[0].value.slice(3,6),[30,0,0]);
});
test('returning to the original pose removes a newly created key',()=>{
 const f=fixture(),h=f.c.ik_pose_session_begin(f.handle(f.left),f.left);f.c.ik_pose_record(h,f.left,[20,0,0]);
 f.c.ik_pose_record(h,f.left,[0,0,0]);assert.equal(f.left.keyframe_list.length,0);
 f.replay(h,true);f.replay(h,false);assert.equal(f.left.keyframe_list.length,0);
});
test('existing live constraints stay live and reject posing on their active rig',()=>{
 const f=fixture();f.target(f.left,[5,14,12],1);f.evaluate();assert.equal(f.c.ik_pose_available(f.right),false);
 const target=f.left.value[12];f.c.tl_update_matrix();assert.equal(f.left.value[12],target);
 assert.ok(f.objects.every(o=>o.keyframe_list.length===0));
});
console.log(`${count} IK posing checks passed`);
