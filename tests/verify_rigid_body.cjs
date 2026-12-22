const fs=require('fs'),path=require('path'),vm=require('vm'),assert=require('assert/strict');
const math=require('./verify_transform_space.cjs');
const read=n=>fs.readFileSync(path.join(__dirname,'../GmProject/scripts',n,n+'.gml'),'utf8').replace(/\r\n/g,'\n');
function translate(s){return s.replace(/\/\/[^\n]*/g,'').replace(/\[[|?@]/g,'[')
 .replace(/\b(if|while)\s*\(([^\n]*)\)/g,(_,k,c)=>k+'('+c.replace(/(?<![=!<>])=(?!=)/g,'===')+')')
 .replace(/(limb.rigid_body_mode|track.parent|pass) = (2|mode|app|0) \?/g,'$1 === $2 ?')
 .replace(/\bwith\s*\(([^)]+)\)/g,'for (const __self of __instances($1)) with (__self)');}
function fixture(){
 const f=math.fixture(),c=f.ctx,root=f.target,objects=c.app.project_timeline_list;
 Object.assign(c,{e_tl_type:{MODEL_PART:'part',FOLDER:'folder'},obj_timeline:objects,
  array_contains:(a,v)=>a.includes(v),is_array:Array.isArray,array:()=>[],sin:Math.sin,cos:Math.cos,min:Math.min,
  vec3_add:(a,b)=>a.map((v,i)=>v+b[i]),point3D_distance:(a,b)=>Math.hypot(...a.map((v,i)=>v-b[i])),
  point3D_mul_matrix:(v,m)=>c.vec3_add(c.vec3_mul_matrix(v,m),m.slice(12,15)),matrix_position:m=>m.slice(12,15),
  __instances:o=>Array.isArray(o)?o.filter(x=>!x.deleted):[o].filter(x=>x&&!x.deleted),
  timeline_playing:false,history_undo:false,history_redo:false,history_data:null,history_resource_update:false,
  save_id_find:id=>objects.find(o=>o.save_id===id&&!o.deleted)||null,
  history_set(){c.last_history={};c.histories++;return c.last_history;},histories:0,
  value_get_real:(v,d)=>typeof v==='number'?v:d,
 });c.e_value.PATH_OBJ=15;c.e_value.LOOK_AT_BLEND=16;c.app.rigid_body_busy=false;c.app.animation_layers_depth=1;
 root.type='model';root.rigid_body_mode=0;root.rigid_body_rotation=[];root.value[15]=null;root.value[16]=1;
 root.parent=c.app;root.part_of=null;root.rest=[0,0,0];root.rest_rotation=[0,0,0];root.inherit_rotation=true;
 function node(type,parent,rest=[0,0,0]){
  const o={...root,save_id:'node'+objects.length,type,rigid_body_mode:0,rigid_body_rotation:[],
   model_part:type==='part'?{bounds_start:[-2,-2,-12],bounds_end:[2,2,0]}:null,
   part_of:type==='part'?root:null,value:[...root.value],matrix:[...math.I],matrix_parent:[...math.I],
   world_pos:[0,0,0],parent,rest,rest_rotation:[0,0,0]};objects.push(o);return o;
 }
 const torso=node('part',root,[0,0,12]);
 const left=node('part',torso,[5,0,6]),right=node('part',torso,[-5,0,6]);
 const leg1=node('part',root,[2,0,12]),leg2=node('part',root,[-2,0,12]);
 vm.runInContext(translate(read('array_add')),c);vm.runInContext(translate(read('rigid_chain')),c);
 vm.runInContext(translate(read('rigid_body')),c);c.rigid_target_local_endpoint=()=>[0,0,-12];
 function evaluate(){
  const done=new Set();
  function pose(o){
   if(done.has(o))return;if(o.parent!==c.app)pose(o.parent);
   o.matrix_parent=c.matrix_multiply(c.matrix_create(o.rest,o.rest_rotation,[1,1,1]),o.parent===c.app?math.I:o.parent.matrix);
   const rotation=c.app.rigid_body_busy&&o.rigid_body_rotation.length===3?Array.from(o.rigid_body_rotation):o.value.slice(3,6);
   o.matrix=c.matrix_multiply(c.matrix_create(o.value.slice(0,3),rotation,[1,1,1]),o.matrix_parent);
   o.world_pos=o.matrix.slice(12,15);done.add(o);
  }
  objects.filter(o=>!o.deleted&&o.type==='folder').forEach(pose);objects.filter(o=>!o.deleted).forEach(pose);
  for(const o of objects)if(o.type==='part'&&o.value[12]&&!(c.app.rigid_body_busy&&o.rigid_body_rotation.length===3)){
   const pivot=o.world_pos,end=c.point3D_mul_matrix([0,0,-12],o.matrix),goal=o.value[12].world_pos;
   const turn=c.rigid_chain_turn(pivot,[end],[goal],[1],Math.PI);
   const around=c.matrix_multiply(c.matrix_multiply(c.matrix_build(...pivot.map(v=>-v),0,0,0,1,1,1),turn),c.matrix_build(...pivot,0,0,0,1,1,1));
   o.matrix=c.matrix_multiply(o.matrix,around);
  }
 }
 function target(limb,goal,mode=0){const t=node('folder',c.app);t.value.splice(0,3,...goal);
  limb.value[12]=t;limb.rigid_body_mode=mode;return t;}
 c.refreshes=0;c.tl_update_matrix=()=>{assert.equal(c.app.rigid_body_busy,true);c.refreshes++;evaluate();};
 c.tl_edit=root;return {c,root,torso,left,right,leg1,leg2,node,target,evaluate,objects};
}
let count=0;function test(name,fn){if(require.main!==module)return;fn();count++;console.log('PASS '+name);}
const close=math.close;
const endpoint=(f,limb)=>f.c.point3D_mul_matrix([0,0,-12],limb.matrix);
const values=f=>JSON.stringify(f.objects.map(o=>o.value.map(v=>typeof v==='object'&&v?v.save_id:v)));
test('a joint turn aims a point without moving the pivot or changing limb length',()=>{
 const c=fixture().c,d=c.rigid_chain_turn([0,0,0],[[1,0,0]],[[0,1,0]],[1],Math.PI);
 close(c.point3D_mul_matrix([1,0,0],d),[0,1,0]);close(d.slice(12,15),[0,0,0]);
 const opposite=c.rigid_chain_turn([0,0,0],[[1,0,0]],[[-1,0,0]],[1],Math.PI);
 close(c.point3D_mul_matrix([1,0,0],opposite),[-1,0,0]);
});
test('a two-joint chain reaches by rotation while keeping its root fixed',()=>{
 const c=fixture().c,worlds=[math.I,c.matrix_build(0,0,10,0,0,0,1,1,1)],before=JSON.stringify(worlds);
 const solved=c.rigid_chain_solve(worlds,[-1,0],[true,true],[1],[[0,0,10]],[[10,0,10]],[1]);
 close(c.point3D_mul_matrix([0,0,10],solved[1]),[10,0,10],.002);
 close(solved[0].slice(12,15),[0,0,0]);assert.equal(JSON.stringify(worlds),before);
 assert.ok(Math.abs(c.point3D_distance(solved[0].slice(12,15),solved[1].slice(12,15))-10)<1e-7);
});
test('pulling a hand rotates the torso through its parent chain instead of translating the rig',()=>{
 const f=fixture(),goal=[5,14,12];f.target(f.left,goal,1);f.evaluate();
 const before=values(f),torsoBefore=[...f.torso.matrix];f.c.rigid_body_update();
 close(f.root.world_pos,[0,0,0]);close(endpoint(f,f.left),goal,.03);
 assert.ok(f.torso.matrix.some((v,i)=>i<12&&Math.abs(v-torsoBefore[i])>.01),'torso did not turn');
 assert.equal(values(f),before);assert.equal(f.c.app.rigid_body_busy,false);
 assert.ok(f.objects.every(o=>o.rigid_body_rotation.length===0));
});
test('pinned feet constrain joint rotation while a hand turns the torso',()=>{
 const f=fixture(),goal=[5,14,12];f.target(f.left,goal,1);
 f.target(f.leg1,[2,0,0],2);f.target(f.leg2,[-2,0,0],2);f.evaluate();f.c.rigid_body_update();
 close(endpoint(f,f.leg1),[2,0,0],.03);close(endpoint(f,f.leg2),[-2,0,0],.03);
 close(endpoint(f,f.left),goal,.08);close(f.root.world_pos,[0,0,0]);
});
test('unpinned targets and limb orientations follow the rotated parent frame',()=>{
 const f=fixture();f.target(f.left,[5,14,12],1);const follow=f.target(f.right,[-5,0,6]);f.evaluate();
 const parentBefore=[...f.torso.matrix],goalBefore=[...follow.world_pos],endBefore=endpoint(f,f.right),raw=values(f);
 f.c.rigid_body_update();const carry=f.c.matrix_multiply(f.c.matrix_inverse(parentBefore),f.torso.matrix);
 close(follow.world_pos,f.c.point3D_mul_matrix(goalBefore,carry),.0001);
 close(endpoint(f,f.right),f.c.point3D_mul_matrix(endBefore,carry),.0001);assert.equal(values(f),raw);
});
test('repeated evaluation has no rotation drift and Follow releases the chain solve',()=>{
 const f=fixture();f.target(f.left,[5,14,12],1);let first;
 for(let i=0;i<8;i++){f.evaluate();f.c.rigid_body_update();if(!first)first=[...f.torso.matrix];else close(f.torso.matrix,first,.00001);}
 f.left.rigid_body_mode=0;f.evaluate();f.c.rigid_body_update();close(f.torso.matrix.slice(0,12),math.I.slice(0,12));
});
test('unreachable targets leave a finite fixed-length pose with no root teleport',()=>{
 const f=fixture();f.target(f.left,[1000,2000,1000],1);f.evaluate();f.c.rigid_body_update();
 close(f.root.world_pos,[0,0,0]);assert.ok(f.left.matrix.every(Number.isFinite));
 assert.ok(Math.abs(f.c.point3D_distance(endpoint(f,f.left),f.left.world_pos)-12)<.00001);
});
test('missing/cyclic targets, bend IK, constrained ancestors and nonuniform scale are excluded',()=>{
 for(const change of [(f,t)=>t.deleted=true,(f,t)=>t.parent=f.root,
  f=>f.left.value[13]={},f=>f.torso.value[11]={},f=>f.root.value[14]={},
  f=>f.root.matrix=f.c.matrix_build(0,0,0,0,0,0,2,3,4),f=>f.left.inherit_rotation=false]){
  const f=fixture(),t=f.target(f.left,[5,14,12],1);f.evaluate();change(f,t);assert.equal(f.c.rigid_body_enabled(),false);
 }
});
test('targets shared with other rigs remain fixed rather than being carried by a follower',()=>{
 const f=fixture();f.target(f.left,[5,14,12],1);const t=f.target(f.right,[-5,0,6]);
 const outsider=f.node('part',f.root,[0,0,12]);outsider.part_of={};outsider.value[12]=t;
 f.evaluate();f.c.rigid_body_update();close(t.world_pos,[-5,0,6]);
});
test('mode selection resolves a target folder and is Undo/Redo safe',()=>{
 const f=fixture(),t=f.target(f.left,[5,14,12]);f.evaluate();f.c.tl_edit=t;f.c.tl_update_matrix=()=>{};
 f.c.action_rigid_body_mode(99);assert.equal(f.left.rigid_body_mode,2);
 f.c.history_data=f.c.last_history;f.c.history_undo=true;f.c.action_rigid_body_mode();assert.equal(f.left.rigid_body_mode,0);
 f.c.history_undo=false;f.c.history_redo=true;f.c.action_rigid_body_mode();assert.equal(f.left.rigid_body_mode,2);
 assert.equal(f.c.histories,1);
});
test('save/load preserves modes and never persists derived rotation overrides',()=>{
 const c=fixture().c;c.map={kurg_body_response:1};
 const load=read('project_load_timeline').split('\n').find(s=>s.includes('rigid_body_mode ='));
 vm.runInContext(translate(load),c);assert.equal(c.rigid_body_mode,1);
 c.map={};vm.runInContext(translate(load),c);assert.equal(c.rigid_body_mode,0);
 assert.ok(read('tl_copy').includes('to.rigid_body_mode = rigid_body_mode'));
 assert.ok(!read('tl_copy').includes('to.rigid_body_rotation'));
 assert.ok(read('project_save_timeline').includes('json_save_var("kurg_body_response", rigid_body_mode)'));
 assert.ok(!read('project_save_timeline').includes('rigid_body_rotation'));
});
test('matrix evaluation installs solved rotations and bypasses Look At only during the solve',()=>{
 const source=read('tl_update_transform')+read('tl_update_matrix');
 assert.ok(source.includes('transformrot = vec3(rigid_body_rotation[0], rigid_body_rotation[1], rigid_body_rotation[2])'));
 assert.ok(source.includes('&& !(app.rigid_body_busy && array_length(rigid_body_rotation) = 3)'));
 assert.ok(source.indexOf('rigid_body_update()')<source.indexOf('animation_layers_end()'));
});
if(require.main===module)console.log(`${count} joint-chain body checks passed.`);
module.exports={fixture};
