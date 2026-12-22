// Text ids renamed by 2.1 would show as <No text found> in KURG's own panels.
const fs=require('fs'),path=require('path'),assert=require('assert/strict'),root=path.join(__dirname,'../GmProject');
const ids=new Set();
(function walk(m,p){for(const [k,v] of Object.entries(m))typeof v==='object'?walk(v,p+k):ids.add(p+k);})
 (JSON.parse(fs.readFileSync(root+'/datafiles/Data/Languages/english.milanguage','utf8').replace(/^\uFEFF/,'')),'');
const read=n=>fs.readFileSync(`${root}/scripts/${n}/${n}.gml`,'utf8');
const need=[],list=(n,v)=>need.push(...JSON.parse(read(n).match(new RegExp(`var ${v} = (\\[[^\\]]*\\])`))[1]));
list('tab_timeline_graph','groupnames');list('tab_timeline_graph','trtips');
need.push(...['x','y','z'].map(a=>read('tab_animation_layers').match(/"([^"]+)" \+ labels/)[1]+a));
need.push(...['linear','instant','bezier','smooth','spline'].flatMap(t=>['transition'+t,'transition/'+t]));
for(const dir of fs.readdirSync(root+'/scripts')){
 const file=`${root}/scripts/${dir}/${dir}.gml`;if(!fs.existsSync(file))continue;
 for(const m of fs.readFileSync(file,'utf8').replace(/\/\/.*/g,'').matchAll(/\btext_get\("([^"]+)"\s*[,)]/g))need.push(m[1]);
}
const missing=[...new Set(need)].filter(k=>!ids.has(k));
assert.deepEqual(missing,[]);
console.log(`PASS ${new Set(need).size} text ids exist in the language file`);
