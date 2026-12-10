const fs=require('fs'),path=require('path'),vm=require('vm'),assert=require('assert/strict');
const root=path.join(__dirname,'..');
const read=n=>fs.readFileSync(path.join(root,'GmProject/scripts',n,n+'.gml'),'utf8').replace(/\r\n/g,'\n');
function translate(s){return s.replace(/\/\/[^\n]*/g,'').replace(/\[[|?@]/g,'[')
 .replace(/\b(if|while)\s*\(([^\n]*)\)/g,(_,k,c)=>k+'('+c.replace(/(?<![=!<>])=(?!=)/g,'===')+')')
 .replace(/(?<![=!<>])\b(target|item) = track(?= \?)/g,'$1 === track')
 .replace(/setting_transform_space = space \?/g,'setting_transform_space === space ?')
 .replace(/view_transform_space\(tl_edit, true\) = 0/g,'view_transform_space(tl_edit, true) === 0');}
const I=[1,0,0,0,0,1,0,0,0,0,1,0,0,0,0,1];
const mul=(a,b)=>Array.from({length:16},(_,i)=>[0,1,2,3].reduce((v,k)=>v+a[Math.floor(i/4)*4+k]*b[k*4+i%4],0));
const vecmul=(v,m)=>[0,1,2].map(i=>v[0]*m[i]+v[1]*m[i+4]+v[2]*m[i+8]);
function build(x,y,z,rx,ry,rz,sx,sy,sz){
 const [a,b,c]=[rx,ry,rz].map(v=>v*Math.PI/180),[cx,cy,cz]=[Math.cos(a),Math.cos(b),Math.cos(c)],
 [snx,sny,snz]=[Math.sin(a),Math.sin(b),Math.sin(c)];
 const R=mul(mul([cy,0,sny,0,0,1,0,0,-sny,0,cy,0,0,0,0,1],
 [1,0,0,0,0,cx,-snx,0,0,snx,cx,0,0,0,0,1]),[cz,-snz,0,0,snz,cz,0,0,0,0,1,0,0,0,0,1]);
 // Match native (Scale * Rotation).Transpose(), including its scale placement.
 for(let row=0;row<3;row++)for(let col=0;col<3;col++)R[row*4+col]*=[sx,sy,sz][col];
 R[12]=x;R[13]=y;R[14]=z;return R;
}
function inverse(m){
 const a=Array.from({length:4},(_,r)=>[...m.slice(r*4,r*4+4),...I.slice(r*4,r*4+4)]);
 for(let c=0;c<4;c++){
  let p=c;for(let r=c+1;r<4;r++)if(Math.abs(a[r][c])>Math.abs(a[p][c]))p=r;
  [a[c],a[p]]=[a[p],a[c]];assert.ok(Math.abs(a[c][c])>1e-12,'singular matrix');
  const d=a[c][c];a[c]=a[c].map(v=>v/d);
  for(let r=0;r<4;r++)if(r!==c){const d=a[r][c];a[r]=a[r].map((v,k)=>v-d*a[c][k]);}
 }return a.flatMap(row=>row.slice(4));
}
const ev={POS_X:0,ROT_X:3,ROT_Y:4,ROT_Z:5,SCA_X:6,ALPHA:9,VISIBLE:10,ROT_TARGET:11,LOOK_AT_TARGET:12,IK_TARGET:13,POS_TARGET:14};
function fixture(){
 const ctx=vm.createContext({setting_transform_space:0,e_value:ev,app:{project_timeline_list:[]},
  MAT_IDENTITY:I,pi:Math.PI,degtorad:v=>v*Math.PI/180,arcsin:Math.asin,arctan2:Math.atan2,abs:Math.abs,sign:Math.sign,
  round:Math.round,power:Math.pow,clamp:(v,a,b)=>Math.max(a,Math.min(b,v)),
  vec3:(x,y,z)=>[x,y??x,z??x],vec3_length:a=>Math.hypot(...a),vec3_normalize:a=>a.map(v=>v/Math.hypot(...a)),
  vec3_dot:(a,b)=>a.reduce((v,x,i)=>v+x*b[i],0),vec3_mul:(a,b)=>a.map(x=>x*b),vec3_sub:(a,b)=>a.map((v,i)=>v-b[i]),
  vec3_cross:(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]],
  array_copy_1d:a=>[...a],array_length:a=>a.length,ds_list_size:a=>a.length,
  matrix_create:(p,r,s)=>build(...p,...r,...s),matrix_build:build,matrix_multiply:mul,matrix_inverse:inverse,
  vec3_mul_matrix:vecmul,instance_exists:t=>t&&typeof t==='object'&&!t.deleted,
  animation_layer_get_target:t=>ctx.app.project_timeline_list.find(x=>x.save_id===t.animation_layer_target&&!x.deleted)||null,
  tl_value_clamp:(v,n)=>n,action_tl_frame_pos_xyz(){},action_tl_frame_rot_xyz(){},action_tl_frame_rot(){},
  tl_value_set_start(){ctx.edits++;},tl_value_set:(vid,v,add)=>ctx.tl_edit.value[vid]=(add?ctx.tl_edit.value[vid]:0)+v,
  tl_value_set_done(){},view_control_value:[0,0,0],view_control_transform_start:[],axis_edit:0,edits:0});
 vm.runInContext(translate(read('animation_layer_blend')),ctx);
 vm.runInContext(translate(read('view_transform_space')),ctx);
 const target={save_id:'head',value:[0,0,0,0,0,0,1,1,1,1,1,null,null,null,null],
 ik_pose_owner:'',animation_layer_target:'',matrix:I,matrix_parent:I,inherit_position:true};
 ctx.app.project_timeline_list.push(target);ctx.tl_edit=target;
 return {ctx,target};
}
const close=(a,b,eps=1e-7)=>{assert.equal(a.length,b.length);a.forEach((x,i)=>assert.ok(Math.abs(x-b[i])<eps,`${i}: ${x} != ${b[i]}`));};
const rot=r=>build(0,0,0,...r,1,1,1);
let count=0;function test(name,fn){if(require.main!==module)return;fn();count++;console.log('PASS '+name);}
test('matrix-to-Euler round trips ordinary, singular and multi-turn rotations',()=>{
 const c=fixture().ctx;
 for(const r of [[0,0,0],[30,70,15],[90,35,75],[-90,40,-65],[89.99999,12,55],[170,-270,890],[450,720,-450]])
  close(rot(Array.from(c.view_transform_rotation_near(rot(r),r))),rot(r),1e-6);
});
test('equivalent Euler solutions stay close across 90 and 180 degrees',()=>{
 const c=fixture().ctx;
 for(const r of [[91,20,30],[181,-10,30],[0,0,361],[89.9999,5,6]])close(Array.from(c.view_transform_rotation_near(rot(r),r)),r,1e-6);
});
test('global rotation composes around world axes under a rotated parent',()=>{
 const c=fixture().ctx,r=[70,25,40],P=rot([20,80,-35]),W=mul(rot(r),P);
 for(let axis=0;axis<3;axis++){
  const d=[0,0,0];d[axis]=15;const result=c.view_transform_rotation_matrix(r,W,I,axis,15,r);
  close(mul(rot(Array.from(result)),P),mul(W,rot(d)));
 }
});
test('local rotation composes around object axes at the Euler singularity',()=>{
 const c=fixture().ctx,r=[90,35,75],P=rot([0,65,20]),W=mul(rot(r),P);
 for(let axis=0;axis<3;axis++){
  const d=[0,0,0];d[axis]=-20;const result=c.view_transform_rotation_matrix(r,W,W,axis,-20,r);
  close(mul(rot(Array.from(result)),P),mul(rot(d),W),1e-6);
 }
});
test('local gizmo bases stay perpendicular with scale/shear and degenerate scales are safe',()=>{
 const c=fixture().ctx,m=mul(build(0,0,0,35,45,15,2,3,4),rot([20,35,0]));
 const b=Array.from(c.view_transform_basis(m)),rows=[b.slice(0,3),b.slice(4,7),b.slice(8,11)];
 for(let i=0;i<3;i++){assert.ok(Math.abs(Math.hypot(...rows[i])-1)<1e-7);for(let j=i+1;j<3;j++)assert.ok(Math.abs(c.vec3_dot(rows[i],rows[j]))<1e-7);}
 close(Array.from(c.view_transform_basis(Array(16).fill(0))),I);
});
test('world movement converts through parent rotation/scale without altering other channels',()=>{
 const {ctx:c,target:t}=fixture();t.matrix_parent=build(0,0,0,25,40,80,2,3,4);
 t.value.splice(0,3,10,20,30);c.view_control_value=[10,20,30];
 c.view_transform_move([5,-2,7]);
 close(vecmul(t.value.slice(0,3).map((v,i)=>v-c.view_control_value[i]),t.matrix_parent),[5,-2,7]);
 close(t.value.slice(3,9),[0,0,0,1,1,1]);
});
test('movement handles disabled position inheritance and skips singular parent matrices',()=>{
 const {ctx:c,target:t}=fixture();t.inherit_position=false;t.matrix_parent=rot([0,0,90]);
 c.view_transform_move([2,0,0]);close(t.value.slice(0,3),[2,0,0]);
 t.inherit_position=true;t.matrix_parent=Array(16).fill(0);c.view_transform_move([3,0,0]);assert.equal(c.edits,1);
});
function layer(c,t,mode,weight){const root={animation_layer_root:true,animation_layer_mode:mode,value:[...t.value]};root.value[9]=weight;
 const track={...t,save_id:'layer'+c.app.project_timeline_list.length,value:[...t.value],animation_layer_target:t.save_id,keyframe_list:[{}],parent:root};
 c.app.project_timeline_list.push(track);return track;}
test('layer influence accounts for additive/override weights, stacking and muted tracks',()=>{
 const {ctx:c,target:t}=fixture();t.value[3]=10;const a=layer(c,t,'additive',.5);a.value[3]=20;
 const b=layer(c,t,'override',.25);b.value[3]=40;
 close(Array.from(c.view_transform_pose(a)[0]),[25,0,0]);assert.equal(c.view_transform_pose(a)[1],.375);
 assert.equal(c.view_transform_pose(t)[1],.75);b.hide=true;assert.equal(c.view_transform_pose(a)[1],.5);
});
test('weighted layer move and rotation write raw key values with the correct influence',()=>{
 for(const mode of ['additive','override']){
  const {ctx:c,target:t}=fixture();const a=layer(c,t,mode,.5);c.tl_edit=a;
  c.view_transform_move([4,0,0]);close(a.value.slice(0,3),[8,0,0]);close(t.value.slice(0,3),[0,0,0]);
  c.view_transform_rotation_begin();c.axis_edit=0;c.view_transform_rotate(20);
  close(a.value.slice(3,6),[40,0,0]);close(t.value.slice(3,6),[0,0,0]);
 }
});
test('fully overridden or muted tracks do not produce invalid values or edit history',()=>{
 const {ctx:c,target:t}=fixture();layer(c,t,'override',1);c.view_transform_move([4,0,0]);
 c.view_transform_rotation_begin();c.view_transform_rotate(20);assert.equal(c.edits,0);
});
test('first drag on an empty layer can create its initial keys instead of being treated as muted',()=>{
 for(const mode of ['additive','override']){
  const {ctx:c,target:t}=fixture(),a=layer(c,t,mode,.5);a.keyframe_list=[];c.tl_edit=a;
  assert.equal(c.view_transform_pose(a)[1],.5);
  assert.equal(c.view_transform_pose(t)[1],1);
  c.view_transform_move([4,0,0]);close(a.value.slice(0,3),[8,0,0]);assert.equal(c.edits,1);
  t.value.splice(3,3,50,25,30);a.value.splice(3,3,0,0,0);a.matrix=rot(t.value.slice(3,6));
  const prospective=rot(Array.from(c.view_transform_pose(a)[0]));
  c.view_transform_rotation_begin();c.axis_edit=1;c.view_transform_rotate(15);
  a.keyframe_list=[{}];
  close(rot(Array.from(c.view_transform_pose(a)[0])),mul(prospective,rot([0,15,0])),1e-6);
 }
});
test('constraints and deleted targets retain existing controls without changing the saved choice',()=>{
 const {ctx:c,target:t}=fixture();c.setting_transform_space=1;assert.equal(c.view_transform_space(t,true),1);
 for(const key of [11,12,13]){t.value[key]={};assert.equal(c.view_transform_space(t,true),2);t.value[key]=null;}
 t.value[14]={};assert.equal(c.view_transform_space(t,false),2);assert.equal(c.setting_transform_space,1);
 const a=layer(c,t,'additive',1);t.deleted=true;assert.equal(c.view_transform_space(a,true),2);
});
test('space preference is bounded and saved independently of project transforms',()=>{
 const c=fixture().ctx;c.interfacemap={transform_space:99};c.value_get_real=(v,d)=>typeof v==='number'?v:d;
 const line=read('settings_load').split('\n').find(x=>x.includes('setting_transform_space ='));
 vm.runInContext(translate(line),c);assert.equal(c.setting_transform_space,2);
 c.interfacemap={transform_space:-4};vm.runInContext(translate(line),c);assert.equal(c.setting_transform_space,0);
 assert.ok(read('settings_save').includes('json_save_var("transform_space", setting_transform_space)'));
});
function controlFixture(script){
 const f=fixture(),c=f.ctx;
 Object.assign(c,{X:0,Y:1,Z:2,MAT_X:12,MAT_Y:13,MAT_Z:14,view_3d_control_size:1,
  cam_from:[0,0,10],view_control_ratio:1,window_busy:'rendercontrol',view_control_edit_view:{},
  view_control_vec:[1,0],view_control_pos:[0,0],view_control_move_distance:0,view_control_flip:false,
  view_control_length:null,view_control_matrix:null,setting_tool_scale:false,setting_tool_transform:false,
  setting_z_is_up:true,c_control_red:1,c_control_green:2,c_control_blue:3,cr_handpoint:1,
  e_view_control:{POS_X:0,POS_Z:2,POS_XY:3,POS_XZ:4,POS_YZ:5,POS_PAN:6,ROT_X:10,ROT_Y:11,ROT_Z:12},
  mouse_still:false,mouse_left:true,mouse_dx:1,mouse_dy:0,dragger_multiplier:1,dragger_snap:false,
  setting_snap_absolute:false,setting_snap_size_position:1,setting_snap_size_rotation:15,snap_min:.00001,
  render_quality:0,e_view_mode:{RENDER:1},render_view_scaling:false,setting_view_scaling_value:1,
  mouse_x:1,mouse_y:0,mouse_previous_x:0,mouse_previous_y:0,content_x:0,content_y:0,
  point3D_distance:()=>10,matrix_remove_scale:()=>{},point3D:(...v)=>v,
  vec2:(...v)=>v,vec2_length:a=>Math.hypot(...a),vec2_normalize:a=>a.map(x=>x/Math.hypot(...a)),
  vec2_dot:(a,b)=>a[0]*b[0]+a[1]*b[1],negate:b=>b?-1:1,snap:(v,s)=>Math.round(v/s)*s,
  point_direction:()=>0,angle_difference_fix:()=>15,
  view_control_move_axis(){},view_control_move_plane(){},view_control_move_pan(){},view_control_rotate_axis(){},view_control_trackball(){}});
 f.target.world_pos=[0,0,0];f.target.value_inherit=[...f.target.value];
 vm.runInContext(translate(read(script)),c);
 c.control_pos=()=>[0,0,0];return f;
}
test('actual movement drag handler edits keys along the world axis under a rotated folder',()=>{
 const {ctx:c,target:t}=controlFixture('view_control_move');c.view_control_edit=0;
 t.matrix_parent=rot([0,0,90]);c.view_control_move(c.view_control_edit_view);
 close(vecmul(t.value.slice(0,3),t.matrix_parent),[10,0,0]);assert.equal(c.edits,1);
 c.mouse_left=false;c.mouse_still=true;c.view_control_move(c.view_control_edit_view);
 assert.equal(c.window_busy,'');assert.equal(c.view_control_edit,null);
});
test('actual local rotation drag handler rotates through a singular pose and clears drag state',()=>{
 const {ctx:c,target:t}=controlFixture('view_control_rotate');c.setting_transform_space=1;c.view_control_edit=11;
 const initial=[90,35,75];t.value.splice(3,3,...initial);t.matrix=rot(initial);
 c.view_transform_rotation_begin();c.view_control_rotate(c.view_control_edit_view);
 close(rot(t.value.slice(3,6)),mul(rot([0,15,0]),rot(initial)),1e-6);assert.equal(c.edits,1);
 c.mouse_left=false;c.mouse_still=true;c.view_control_rotate(c.view_control_edit_view);
 assert.equal(c.window_busy,'');assert.equal(c.view_control_transform_start.length,0);
});
test('actual Gimbal drag handler keeps the original single Euler channel editing',()=>{
 const {ctx:c,target:t}=controlFixture('view_control_rotate');c.setting_transform_space=2;c.view_control_edit=11;
 t.value.splice(3,3,30,40,50);c.view_control_value=40;
 c.view_control_rotate(c.view_control_edit_view);close(t.value.slice(3,6),[30,55,50]);
});
if(require.main===module)console.log(`${count} transform space checks passed.`);
module.exports={fixture,I,mul,rot,close};
