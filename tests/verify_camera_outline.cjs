// KURG outline effect: lists that must stay in step with enums, project conversion names, saved id and labels.
const fs=require('fs'),path=require('path'),assert=require('assert/strict'),root=path.join(__dirname,'../GmProject');
const read=n=>fs.readFileSync(`${root}/scripts/${n}/${n}.gml`,'utf8').replace(/\r\n/g,'\n').replace(/\/\/.*/g,'');
const enums=read('enums'),lists=read('app_startup_lists');
const members=n=>enums.match(new RegExp(`enum ${n}\\s*\\{([^}]*)\\}`))[1].match(/[A-Z][A-Z0-9_]*(?=\s*[,=\n\s])/g);
const list=n=>lists.match(new RegExp(`ds_list_add\\(${n},([\\s\\S]*?)\\n\\t\\)`))[1];
const strings=s=>[...s.matchAll(/"([^"]*)"/g)].map(m=>m[1]);
const fx=members('e_cam_fx'),names=strings(list('camera_effect_name_list')),legacy=strings(list('camera_effect_legacy_name_list'));
const ranges=[...list('camera_effect_value_range_list').matchAll(/e_value\.(\w+), e_value\.(\w+)/g)].map(m=>m.slice(1));
assert.equal(names.length,fx.length);assert.equal(legacy.length,fx.length);assert.equal(ranges.length,fx.length);
const at=fx.indexOf('OUTLINE');
assert.equal(names[at],'outline');assert.equal(legacy[at],'CAM_OUTLINE');
const uniforms=members('e_uniform'),uniformNames=strings(read('shader_startup_uniforms'));
assert.equal(uniforms.length,uniformNames.length);
const norm=s=>s.replace(/_/g,'').toLowerCase();
for(const u of uniforms.filter(u=>u.startsWith('OUTLINE_')))assert.equal(norm('u'+u),norm(uniformNames[uniforms.indexOf(u)]));
const fsh=fs.readFileSync(`${root}/shaders/shader_high_outline/shader_high_outline.fsh`,'utf8');
const startup=read('shader_startup').match(/with \(shader_map\[\?shader_high_outline\]\)\s*\{([^}]*)\}/)[1];
const used=[...startup.matchAll(/e_uniform\.(\w+)/g)].map(m=>uniformNames[uniforms.indexOf(m[1])]).sort();
assert.deepEqual(used,[...fsh.matchAll(/^uniform (?!sampler)\w+ (\w+);/gm)].map(m=>m[1]).sort());
// Every setting the 2.0 version saved has a 2.1 counterpart, so the loader's CAM_ -> CAM_FX_ rename keeps it
const values=members('e_value'),range=values.slice(values.indexOf(ranges[at][0]),values.indexOf(ranges[at][1])+1);
assert.deepEqual(range,['COLOR','RADIUS','STRENGTH','DEPTH_THRESHOLD','DEPTH_THRESHOLD_FADE','NORMAL','NORMAL_THRESHOLD','NORMAL_THRESHOLD_FADE','BLEND_MODE'].map(n=>'CAM_FX_OUTLINE_'+n));
for(const v of range){assert.ok(lists.includes(`"${v}"`),v);assert.match(read('tl_value_default'),new RegExp(`e_value\\.${v}: return`));}
assert.match(read('project_save_timeline'),/e_cam_fx\.OUTLINE \? cam_fx_outline_save_id/);
assert.match(read('project_load_timeline'),/= cam_fx_outline_save_id\)\s*camera_effect_type = e_cam_fx\.OUTLINE/);
const text=JSON.parse(fs.readFileSync(root+'/datafiles/Data/Languages/english.milanguage','utf8').replace(/^\uFEFF/,''));
const flat={};(function walk(m,p){for(const [k,v] of Object.entries(m))typeof v==='object'?walk(v,p+k):k.includes('/')||(flat[p+k]=v); })(text,''); // The app does not find keys with a slash inside
const ui=read('tab_frame_editor_camera_effect_type').split('case e_cam_fx.OUTLINE:')[1];
for(const m of ui.matchAll(/nameprefix \+ "(outline[^"]*[^"/])"/g))assert.ok(flat['frame_editor/camera_effect/'+m[1]],m[1]);
for(const mode of strings(lists.match(/outline_blend_mode_list, .*\)/)[0]))assert.ok(flat['frame_editor/camera_effect/outline/blend_mode/'+mode],mode);
// 2.1 loads precompiled shaders: run the 'shaders' stage of build_kurg21.py after changing one
for(const [,s] of read('shader_startup').matchAll(/new_shader\("(\w+)"\)/g))for(const e of ['vsh','fsh'])
 assert.ok(fs.existsSync(`${root}/../CppProject/Asset/Shaders/Compiled/${s}.${e}.d3d`),`${s}.${e} is not compiled`);
console.log('PASS camera outline lists, project conversion, saved id and labels');
