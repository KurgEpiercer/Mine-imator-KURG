const assert=require('assert/strict'),fs=require('fs'),path=require('path'),vm=require('vm');
const {ctx:c,keys,sample,close,read,translate}=require('./verify_smooth.cjs');
let count=0;const test=(name,fn)=>{fn();count++;console.log('PASS '+name);};
test('uniform Catmull-Rom passes through every pose and flows through interior keys',()=>{
 keys([0,10,20,30],[0,10,20,30],'spline');
 for(let i=0;i<4;i++)close(sample(i*10),i*10);
 close(sample(12.5),12.5);close(sample(17.5),17.5);
 const eps=.0001,mid=sample(10);close((mid-sample(10-eps))/eps,(sample(10+eps)-mid)/eps,.0001);
});
test('equal adjacent values can overshoot, even when their current value matches both keys',()=>{
 keys([0,10,20,30],[0,10,10,0],'spline');sample(10);close(sample(15),11.25);close(sample(15),11.25);
 keys([0,10,20,30],[0,10,10,0],'smooth');close(sample(15),10);
});
test('two keys use repeated endpoints and empty/single-key tracks stay stable',()=>{
 keys([0,10],[0,10],'spline');close(sample(2.5),2.03125);close(sample(5),5);close(sample(7.5),7.96875);
 keys([0],[7],'spline');close(sample(0),7);close(sample(100),7);
 keys([],[],'spline');c.value_default.POS_X=4;close(sample(10),4);
});
test('position, rotation, scale and bend use neighboring values; discrete channels stay stepped',()=>{
 keys([0,10,20,30],[0,10,10,0],'spline');sample(15);
 for(const vid of ['POS_X','POS_Y','POS_Z','ROT_X','ROT_Y','ROT_Z','SCA_X','SCA_Y','SCA_Z','BEND_ANGLE_X'])close(c.value[vid],11.25);
 assert.equal(c.value.TRANSITION,'spline');assert.equal(c.value.VISIBLE,10);
 assert.equal(c.tl_value_interpolate(c.e_value.LOOK_AT_TARGET,.5,'left','right',true),'left');
});
test('uneven timing and forward/backward optimized scrubbing remain deterministic',()=>{
 keys([0,3,20,21],[0,2,7,9],'spline');
 const times=[0,1,3,10,19.9,20,20.5,21],expected=times.map(t=>sample(t));
 for(let i=times.length-1;i>=0;i--){assert.ok(Number.isFinite(sample(times[i],false)));close(sample(times[i],false),expected[i]);}
});
test('seamless and region loops reuse wrapped neighboring poses',()=>{
 keys([0,10,20,30],[0,10,-10,0],'spline');c.app.timeline_length=30;c.app.timeline_seamless_repeat=true;
 sample(1);assert.equal(c.keyframe_smooth_before.position,20);sample(29);assert.equal(c.keyframe_smooth_after.position,10);
 keys([0,10,15,20,25,40],[100,0,10,-10,0,100],'spline');
 c.app.timeline_seamless_repeat=true;c.app.timeline_region_start=10;c.app.timeline_region_end=25;
 sample(11);assert.equal(c.keyframe_smooth_before.position,20);sample(24);assert.equal(c.keyframe_smooth_after.position,15);
});
test('the default preference uses a dropdown with all five supported types',()=>{
 const src=read('tab_settings_program');assert.match(src,/draw_button_menu\("settingsdefaultkeyframetype", e_menu.LIST/);
 const items=read('list_init').split('case "settingsdefaultkeyframetype":')[1].split('break')[0];
 for(const kind of ['linear','instant','bezier','smooth','spline'])assert.ok(items.includes('"'+kind+'"'));
 const language=JSON.parse(fs.readFileSync(path.join(__dirname,'../GmProject/datafiles/Data/Languages/english.milanguage'),'utf8'));
 assert.equal(language['transition/'].spline,'Spline (Catmull–Rom)');
 assert.ok(read('app_startup_lists').includes('"spline"'));assert.ok(read('tab_frame_editor_keyframe').includes('trans != "spline"'));
});
test('Spline survives the actual project-value save/load routines',()=>{
 let saved;const p=vm.createContext({e_value:{amount:2,TRANSITION:0},value_name_list:['transition','pos_x'],
  json_save_object_start(){saved={};},json_save_object_done(){},json_save_var:(k,v)=>saved[k]=typeof v==='string'?JSON.parse(v):v,
  json_string_encode:JSON.stringify,tl_value_is_bool:()=>false,tl_value_is_color:()=>false,tl_value_is_string:v=>v===0,
  tl_value_get_save_id:(_,v)=>v,ds_list_find_index:(a,v)=>a.indexOf(v),project_load_values_update_name:s=>s,
  ds_map_find_first:m=>Object.keys(m)[0],ds_map_find_next:(m,k)=>Object.keys(m)[Object.keys(m).indexOf(k)+1],
  is_undefined:v=>v===undefined,value_get_string:(v,d)=>typeof v==='string'?v:d});
 for(const n of ['project_save_values','project_load_values'])vm.runInContext(translate(read(n)).replace(/\[@\s*/g,'['),p);
 p.project_save_values('values',['spline',12],['linear',0]);const result=['linear',0];
 p.project_load_values(JSON.parse(JSON.stringify(saved)),result);assert.deepEqual(result,['spline',12]);
});
console.log(`${count} Spline checks passed`);
