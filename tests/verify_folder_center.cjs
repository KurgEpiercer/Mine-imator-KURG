const fs=require('fs'),path=require('path'),vm=require('vm'),assert=require('assert/strict');
const {translate}=require('./verify_mirror.cjs');
const read=n=>fs.readFileSync(path.join(__dirname,'../GmProject/scripts',n,n+'.gml'),'utf8').replace(/\r\n/g,'\n').replace(/\[\|/g,'[');
const app={},list=[];
const c=vm.createContext({app,X:0,Y:1,Z:2,e_value_type:{TRANSFORM_POS:0},e_tl_type:{FOLDER:'folder'},project_timeline_list:list,
  ds_list_size:l=>l.length,is_array:Array.isArray,point3D:(x,y,z)=>[x,y,z],point3D_copy:p=>[...p],min:Math.min,max:Math.max});
const source=read('action_tl_folder');
vm.runInContext(translate(source.slice(source.indexOf('/// tl_folder_center()'))),c);
const add=(o={})=>{const t={type:'char',value_type:[true],animation_layer_target:'',tree_list:[],selected:false,parent:app,part_of:null,world_pos:[0,0,0],...o};
  list.push(t);if(t.parent!==app)t.parent.tree_list.push(t);return t;};
const center=()=>c.tl_folder_center();const plain=a=>a&&[...a];
const a=add({world_pos:[10,0,4],selected:true}),b=add({world_pos:[30,-20,8],selected:true});
add({world_pos:[999,0,0]});
assert.deepEqual(plain(center()),[20,-10,6]);
add({world_pos:[-500,0,0],value_type:[false],selected:true}); // e.g. audio has no position
add({world_pos:[-500,0,0],animation_layer_target:'tl1',type:'folder',selected:true});
add({world_pos:[-500,0,0],parent:a,type:'part',part_of:a}); // body parts don't pull the center
assert.deepEqual(plain(center()),[20,-10,6]);
const f=add({type:'folder',selected:true});add({world_pos:[50,0,0],parent:f}); // a full folder counts as its contents
assert.deepEqual(plain(center()),[30,-10,4]);
list.forEach(t=>t.selected=false);assert.equal(center(),null);
add({part_of:a,parent:a,selected:true});assert.equal(center(),null); // body parts can't move into a folder
for(const n of ['action_tl_parent','action_tl_parent_tree'])assert.match(read(n),/tl_old_inherit_rot_point/); // undo puts the setting back
console.log('PASS new folders start at the center of their contents');
