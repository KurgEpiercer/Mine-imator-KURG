// Run the actual observer/overlay GML with drawing and engine math stubbed.
const fs=require('fs'),path=require('path'),vm=require('vm'),assert=require('assert/strict');
const root=path.join(__dirname,'..');
const read=n=>fs.readFileSync(path.join(root,'GmProject/scripts',n,n+'.gml'),'utf8').replace(/\r\n/g,'\n');
function translate(s) {
  return s.replace(/\/\/[^\n]*/g,'').replace(/\bmod\b/g,'%')
    .replace(/\b(if|while)\s*\(([^\n]*)\)/g,(_,k,c)=>k+'('+c.replace(/(?<![=!<>])=(?!=)/g,'===')+')');
}
function fixture() {
  const draws=[],lines=[];
  const ctx=vm.createContext({
    X:0,Y:1,Z:2, setting_overlay_motion_trails:false, window_state:'project',
    tl_edit:null, history_resource_update:false, timeline_marker:0,
    motion_trail_tl:null,motion_trail_frames:[],motion_trail_times:[],motion_trail_points:[],
    e_tl_type:{MODEL_PART:'limb'},e_value_type:{TRANSFORM_POS:'position'},
    e_value:{BEND_ANGLE_X:'bx',BEND_ANGLE_Y:'by',BEND_ANGLE_Z:'bz'},
    e_part:{UPPER:'upper',LOWER:'lower',RIGHT:'right',LEFT:'left',FRONT:'front',BACK:'back'},
    floor:Math.floor,max:Math.max,array_create:(n,v)=>Array(n).fill(v),
    vec3:(x,y=x,z=x)=>[x,y,z],vec2:(x,y=x)=>[x,y],array_copy_1d:a=>[...a],
    instance_exists:tl=>tl && !tl.deleted, matrix_multiply:(a,b)=>p=>b(a(p)),
    model_part_get_bend_matrix:(part,bend)=>p=>{
      const angle=bend[0]*Math.PI/180;
      return [p[0],p[1]*Math.cos(angle)-p[2]*Math.sin(angle),part.bend_offset+p[1]*Math.sin(angle)+p[2]*Math.cos(angle)];
    },
    point3D_mul_matrix:(p,m)=>m(p),point3D_project_error:false,
    view_shape_project:p=>{ctx.point3D_project_error=p[2]<-100;return [p[0],p[1]];},
    make_color_rgb:(r,g,b)=>[r,g,b].join(','),
    draw_get_color:()=>ctx.color,draw_set_color:c=>ctx.color=c,color:'original',
    draw_get_alpha:()=>ctx.alpha,draw_set_alpha:a=>ctx.alpha=a,alpha:0.75,
    view_shape_line_draw:(a,b)=>lines.push({a:[...a],b:[...b],color:ctx.color}),
    draw_image:(...args)=>draws.push(args),spr_icons:'icons',icons:{CIRCLE:'circle'},
  });
  const names=['action_motion_trail_clear','action_setting_overlay_motion_trails',
    'view_motion_trail_point','view_motion_trail_update','view_motion_trail_draw'];
  names.forEach(n=>vm.runInContext(translate(read(n)),ctx,{filename:n}));
  ctx.action_motion_trail_clear();
  const tl={type:'object',animation_layer_target:'',world_pos:[0,0,0],value_type:{position:true},render_visible:true,hide:false};
  ctx.tl_edit=tl;
  function sample(time,p=[time,0,0]) {ctx.timeline_marker=time;ctx.tl_edit.world_pos=p;ctx.view_motion_trail_update();}
  function enable() {ctx.action_setting_overlay_motion_trails(true);}
  return {ctx,tl,draws,lines,sample,enable};
}
let count=0;function test(name,run) {run();count++;console.log('PASS '+name);}
test('trails are off by default and do not capture until enabled',()=>{
  const f=fixture();f.sample(3);assert.equal(f.ctx.motion_trail_tl,null);
  f.enable();f.sample(3);assert.equal(f.ctx.motion_trail_tl,f.tl);
});
test('capture copies the actual evaluated position and exact fractional time',()=>{
  const f=fixture();f.enable();const pos=[8,9,10];f.sample(3.25,pos);
  pos[0]=999;assert.deepEqual(Array.from(f.ctx.motion_trail_points[3]),[8,9,10]);
  assert.equal(f.ctx.motion_trail_times[3],3.25);assert.equal(f.ctx.timeline_marker,3.25);
});
test('sampling the same frame updates its point without growing the cache',()=>{
  const f=fixture();f.enable();f.sample(5,[1,2,3]);f.sample(5,[4,5,6]);
  assert.deepEqual(Array.from(f.ctx.motion_trail_points[5]),[4,5,6]);
  assert.equal(f.ctx.motion_trail_frames.filter(n=>n>=0).length,1);
});
test('the ring cache stays bounded and rejects overwritten frame slots',()=>{
  const f=fixture();f.enable();for(let i=0;i<1000;i++)f.sample(i);
  assert.equal(f.ctx.motion_trail_frames.length,241);assert.equal(f.ctx.motion_trail_points.length,241);
  f.ctx.timeline_marker=0;f.ctx.view_motion_trail_draw();assert.equal(f.draws.length,0);
});
test('changing selection, editing the project and deselecting clear stale samples',()=>{
  const f=fixture();f.enable();f.sample(1);f.sample(2);
  f.ctx.history_resource_update=true;f.sample(3);f.ctx.history_resource_update=false;
  assert.equal(f.ctx.motion_trail_frames.filter(n=>n>=0).length,1);
  f.ctx.tl_edit={...f.tl};f.sample(4);
  assert.equal(f.ctx.motion_trail_frames.filter(n=>n>=0).length,1);
  f.ctx.tl_edit=null;f.ctx.view_motion_trail_update();assert.equal(f.ctx.motion_trail_tl,null);
});
test('the clear button and disabling remove samples without changing the object',()=>{
  const f=fixture();f.enable();f.sample(2);const before=JSON.stringify(f.tl);
  f.ctx.action_motion_trail_clear();assert.equal(f.ctx.motion_trail_tl,null);
  assert.equal(JSON.stringify(f.tl),before);f.sample(3);
  f.ctx.action_setting_overlay_motion_trails(false);assert.equal(f.ctx.motion_trail_tl,null);
});
test('exports neither capture nor draw trails',()=>{
  const f=fixture();f.enable();f.sample(1);f.ctx.window_state='export_movie';f.sample(2);
  f.ctx.view_motion_trail_draw();assert.equal(f.ctx.motion_trail_frames[2],-1);
  assert.equal(f.draws.length,0);
  const renderHooks=['render_high','render_low','export_movie_update','export_image'];
  for(const name of renderHooks) {
    const p=path.join(root,'GmProject/scripts',name,name+'.gml');
    if(fs.existsSync(p))assert.ok(!fs.readFileSync(p,'utf8').includes('view_motion_trail_draw'));
  }
});
test('hidden, deleted and non-transform tracks are not captured',()=>{
  for(const patch of [{hide:true},{render_visible:false},{deleted:true},{value_type:{}}]) {
    const f=fixture();f.enable();Object.assign(f.tl,patch);f.sample(1);
    assert.equal(f.ctx.motion_trail_frames[1],-1);
  }
});
test('only adjacent observed samples connect; missing frames leave a gap',()=>{
  const f=fixture();f.enable();f.sample(0);f.sample(1);f.sample(3);f.sample(4);
  f.ctx.view_motion_trail_draw();assert.equal(f.draws.length,4);assert.equal(f.lines.length,2);
});
test('past and already-recorded future samples get different colors',()=>{
  const f=fixture();f.enable();f.sample(0);f.sample(1);f.sample(2);f.ctx.timeline_marker=1;
  f.ctx.view_motion_trail_draw();assert.equal(f.draws[0][6],'80,185,255');
  assert.equal(f.draws[2][6],'255,183,77');
  assert.equal(f.ctx.color,'original');assert.equal(f.ctx.alpha,0.75);
});
test('points behind the camera do not draw or connect across the camera plane',()=>{
  const f=fixture();f.enable();f.sample(0);f.sample(1,[0,0,-200]);f.sample(2);
  f.ctx.view_motion_trail_draw();assert.equal(f.draws.length,2);assert.equal(f.lines.length,0);
});
test('body parts follow the bent endpoint through the evaluated world matrix',()=>{
  const f=fixture();f.enable();Object.assign(f.tl,{type:'limb',
    model_part:{bend_part:'lower',bend_end_offset:6,bend_offset:-6},
    value_inherit:{bx:90,by:0,bz:0},matrix:p=>[p[0]+10,p[1]+20,p[2]+30]});
  f.sample(0);const p=f.ctx.motion_trail_points[0];
  [10,26,24].forEach((n,i)=>assert.ok(Math.abs(p[i]-n)<1e-8));
  assert.equal(f.tl.value_inherit.bx,90);
});
test('ordinary and non-bending parts follow the world origin',()=>{
  const f=fixture();f.tl.type='limb';f.tl.model_part={bend_part:null};
  f.tl.world_pos=[3,4,5];assert.deepEqual(Array.from(f.ctx.view_motion_trail_point(f.tl)),[3,4,5]);
});
test('settings persist while sampled positions never enter project serialization',()=>{
  assert.match(read('settings_startup'),/setting_overlay_motion_trails = false/);
  assert.match(read('settings_load'),/kurgmap\[\?"overlay_motion_trails"\]/);
  assert.match(read('settings_save'),/json_save_var_bool\("overlay_motion_trails", setting_overlay_motion_trails\)/);
  assert.match(read('project_reset'),/action_motion_trail_clear\(\)/);
  assert.ok(read('app_update_animate').indexOf('view_motion_trail_update()')<read('app_update_animate').lastIndexOf('history_resource_update = false'));
  for(const n of ['project_save_timeline','project_save_values','keyframes_save'])assert.doesNotMatch(read(n),/motion_trail/);
  assert.ok(read('view_update_gizmos').includes('if (setting_overlay_motion_trails)'));
  assert.ok(read('menu_overlay_settings').includes('viewoverlaysmotiontrails'));
});
test('layer adjustment tracks follow their real target endpoint',()=>{
  const f=fixture();f.tl.world_pos=[11,12,13];f.ctx.animation_layer_get_target=()=>f.tl;
  const controller={animation_layer_target:'head',world_pos:[0,0,0],type:'object'};
  assert.deepEqual(Array.from(f.ctx.view_motion_trail_point(controller)),[11,12,13]);
});
console.log(`${count} live motion trail checks passed.`);
