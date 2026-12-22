const assert=require('assert/strict'),vm=require('vm');
const {ctx:c,keys,sample,read,translate}=require('./verify_smooth.cjs');
let count=0;function test(n,f){f();count++;console.log('PASS '+n);}
test('smear On/Off switches exactly at keys with Linear, Smooth and Spline interpolation',()=>{
 for(const mode of ['linear','smooth','spline']){
  keys([0,10,20],[0,10,20],mode);c.keyframe_list.forEach((k,i)=>k.value.SMEAR_ACTIVE=i===1);
  for(const [time,on] of [[0,false],[9.99,false],[10,true],[15,true],[19.99,true],[20,false],[25,false]]){
   sample(time);assert.equal(c.value.SMEAR_ACTIVE,on,mode+' '+time);
  }
 }
});
test('On and Off survive actual value serialization, with default On for legacy keys',()=>{
 let saved;const p=vm.createContext({e_value:{amount:1,SMEAR_ACTIVE:0},value_name_list:['SMEAR_ACTIVE'],
  json_save_object_start(){saved={};},json_save_object_done(){},json_save_var_bool:(n,v)=>saved[n]=Boolean(v),
  tl_value_is_bool:()=>true,tl_value_is_color:()=>false,tl_value_is_string:()=>false,
  ds_list_find_index:(a,v)=>a.indexOf(v),project_load_values_update_name:s=>s,
  ds_map_find_first:m=>Object.keys(m)[0],ds_map_find_next:(m,k)=>Object.keys(m)[Object.keys(m).indexOf(k)+1],
  is_undefined:v=>v===undefined,value_get_real:(v,d)=>typeof v==='boolean'||typeof v==='number'?v:d});
 for(const n of ['project_save_values','project_load_values'])vm.runInContext(translate(read(n)).replace(/\[@\s*/g,'['),p);
 for(const state of [true,false]){
  p.project_save_values('key',[state],[true]);const restored=[true];p.project_load_values(JSON.parse(JSON.stringify(saved)),restored);
  assert.equal(restored[0],state);
 }
 const old=[true];p.project_load_values({},old);assert.equal(old[0],true);
});
test('the new channel is appended, preserving all existing channel indices',()=>{
 assert.match(read('enums'),/FOG_NOISE_POWER,\s*SMEAR_ACTIVE,\s*SMOOTH_TENSION,\s*SMOOTH_BIAS,\s*PARENT_TARGET,\s*LOOP_START,\s*LOOP_END,/);
 assert.match(read('app_startup_lists'),/"FOG_NOISE_POWER",\s*"SMEAR_ACTIVE"/);
});
console.log(`${count} keyed-smear checks passed`);
