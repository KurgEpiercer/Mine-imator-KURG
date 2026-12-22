const fs=require('fs'),path=require('path'),vm=require('vm'),assert=require('assert/strict');
const source=fs.readFileSync(path.join(__dirname,'../GmProject/scripts/tab_timeline_keyframes/tab_timeline_keyframes.gml'),'utf8');
const start=source.lastIndexOf('switch (kf.value[e_value.TRANSITION])');
const end=source.lastIndexOf('}',source.indexOf('if (mouse && mouseintl && !tl.lock)',start));
assert.ok(start>0&&end>start);
const code=source.slice(start,end).replace(/\bif\s*\(([^\n]*)\)/g,(_,s)=>'if('+s.replace(/(?<![=!<>])=(?!=)/g,'===')+')');
let count=0;
for(const image of [false,true]){
 const calls=[],c=vm.createContext({image,dx:10,dy:20,itemhalf:8,spr_icons:1,keycolor:'yellow',keyalpha:.7,kfspr:0,c_level_top:'top',
  icons:{CIRCLE:2,CIRCLE_OUTLINE:3,KEYFRAME:4,KEYFRAME_FILLED:5,KEYFRAME_INSTANT:6,KEYFRAME_INSTANT_FILLED:7},e_value:{TRANSITION:0},
  kf:{value:['spline']},draw_image:(...args)=>calls.push(args),tl_key_has_axis_trans:()=>false});
 vm.runInContext(code,c);assert.equal(calls.length,3);calls.shift();assert.equal(calls[0][1],3);assert.equal(calls[1][1],2);
 assert.equal(calls[1][4],image?.45:.22);assert.equal(calls[0][6],'yellow');assert.equal(calls[1][7],.7);
 for(const kind of ['smooth','linear','instant']){calls.length=0;c.kf.value[0]=kind;vm.runInContext(code,c);assert.equal(calls.length,2);}
 count++;console.log('PASS distinct Spline ring and center dot, selection='+image);
}
console.log(`${count} keyframe icon checks passed`);
