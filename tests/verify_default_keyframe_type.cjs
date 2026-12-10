const fs=require('fs'),path=require('path'),vm=require('vm'),assert=require('assert/strict');
const read=n=>fs.readFileSync(path.join(__dirname,'../GmProject/scripts',n,n+'.gml'),'utf8').replace(/\r\n/g,'\n');
function translate(s){return s.replace(/\/\/[^\n]*/g,'').replace(/\[[|?]/g,'[').replace(/kf < 0/g,'kf == null')
 .replace(/\b(if|while)\s*\(([^\n]*)\)/g,(_,k,c)=>k+'('+c.replace(/(?<![=!<>])=(?!=)/g,'===')+')')
 ;}
const stored={},c=vm.createContext({e_value:{TRANSITION:0,POS_X:1,SOUND_OBJ:2,amount:3},obj_keyframe:1,
 app:{timeline_length:0,history_redo:false},id:10,value:['instant',42,null],keyframe_list:[],keyframe_current:null,keyframe_next:null,
 history_redo:false,history_data:null,setting_default_keyframe_type:'linear',programmap:{},
 max:Math.max,ds_list_size:a=>a.length,ds_list_insert:(a,i,v)=>a.splice(i,0,v),new_obj:()=>({value:[]}),
 value_get_string:(v,d)=>typeof v==='string'?v:d,json_string_encode:JSON.stringify,json_save_var:(k,v)=>stored[k]=JSON.parse(v)});
Object.defineProperty(c.app,'setting_default_keyframe_type',{get:()=>c.setting_default_keyframe_type});
vm.runInContext(translate(read('action_setting_default_keyframe_type')),c);
vm.runInContext(translate(read('tl_keyframe_add')),c);
const startup=read('settings_startup').match(/^\s*setting_default_keyframe_type = .*$/m)[0];
const load=read('settings_load').match(/^\s*action_setting_default_keyframe_type\(value_get_string.*$/m)[0];
const save=read('settings_save').match(/^\s*json_save_var\("default_keyframe_type".*$/m)[0];
const snapshot=read('new_history').match(/^\s*save_default_keyframe_type = .*$/m)[0];
const run=s=>vm.runInContext(translate(s),c);
let count=0;function test(n,f){f();count++;console.log('PASS '+n);}
test('legacy and malformed preferences keep the Linear default',()=>{
 for(const v of [undefined,null,123,{},'unknown']){run(startup);c.programmap={default_keyframe_type:v};run(load);assert.equal(c.setting_default_keyframe_type,'linear');}
});
test('all five choices save/reload and apply when there is no earlier key',()=>{
 for(const kind of ['linear','instant','bezier','smooth','spline']){
  c.action_setting_default_keyframe_type(kind);run(save);run(startup);c.programmap=JSON.parse(JSON.stringify(stored));run(load);
  assert.equal(c.setting_default_keyframe_type,kind);const k=c.tl_keyframe_add(10-c.keyframe_list.length);
  assert.equal(k.value[0],kind);assert.equal(k.value[1],42);assert.equal(c.value[0],'instant');
 }
});
test('new keys inherit the nearest earlier key on their own track',()=>{
 c.keyframe_list=[];c.setting_default_keyframe_type='instant';c.tl_keyframe_add(10);
 c.setting_default_keyframe_type='linear';assert.equal(c.tl_keyframe_add(30).value[0],'instant');
 c.tl_keyframe_add(20).value[0]='spline';
 assert.equal(c.tl_keyframe_add(25).value[0],'spline');
 assert.equal(c.tl_keyframe_add(5).value[0],'linear');
});
test('moved or supplied keys retain their own transition',()=>{
 c.setting_default_keyframe_type='smooth';const k={value:['bezier',9,null]};c.tl_keyframe_add(20,k);assert.equal(k.value[0],'bezier');
});
test('preference changes leave existing keys unchanged',()=>{
 const before=c.keyframe_list.map(k=>k.value[0]);c.action_setting_default_keyframe_type('linear');
 assert.deepEqual(c.keyframe_list.map(k=>k.value[0]),before);
});
test('Redo uses the original action preference after the global preference changes',()=>{
 assert.match(snapshot,/app\.setting_default_keyframe_type/);
 c.setting_default_keyframe_type='smooth';run(snapshot);c.history_data={save_default_keyframe_type:c.save_default_keyframe_type};
 c.setting_default_keyframe_type='linear';c.app.history_redo=true;
 assert.equal(c.tl_keyframe_add(0).value[0],'smooth');
 assert.equal(c.tl_keyframe_add(26).value[0],'spline');c.app.history_redo=false;
});
test('a stale track-local Redo flag cannot dereference missing history on normal creation',()=>{
 c.history_redo=true;c.app.history_redo=false;c.history_data=null;
 for(const kind of ['linear','instant','bezier','smooth','spline']){
  c.keyframe_list=[];c.setting_default_keyframe_type=kind;assert.equal(c.tl_keyframe_add(0).value[0],kind);
 }
});
console.log(`${count} default-keyframe-type checks passed`);
