const assert = require('assert/strict');
const {read} = require('./verify_smooth.cjs');
const axes = ['X', 'Y', 'Z'], names = axes.map(a => 'MODIFIER_SHAKE_POSITION_' + a);

// Saved by name and in the same order in both lists; inside the modifier range that is updated every frame
const order = s => [...s.matchAll(/\bMODIFIER_[A-Z_]+/g)].map(m => m[0]);
const list = order(read('enums'));
assert.deepEqual(order(read('app_startup_lists')), list);
assert.deepEqual(list.slice(list.indexOf(names[0]), list.indexOf(names[0]) + 3), names);
assert.ok(list.indexOf('MODIFIER_SHAKE') < list.indexOf(names[0]) && list.indexOf(names[2]) < list.indexOf('MODIFIER_FRAMESKIP_VALUE'));

// Projects saved before the switches keep shaking on every axis
assert.match(read('tl_value_default'), new RegExp(names.map(n => `case e_value\\.${n}:\\s*`).join('') + 'case e_value\\.MODIFIER_SHAKE_OFFSET_AUTOMATIC: return true'));
for (const n of names) {
	assert.ok(read('tl_value_is_bool').includes(`vid = e_value.${n} ||`));
	assert.ok(read('tl_value_interpolate').includes(`case e_value.${n}:`));
}
for (const a of axes)
	assert.ok(read('tl_update_matrix').includes(`matrix[MAT_${a}] += shakepos[${a}] * value[e_value.MODIFIER_SHAKE_POSITION_${a}]`));

// Labels follow the Position fields: Y is up unless "Z is up" is set
const tab = read('tab_frame_editor_modifier');
assert.match(tab, /axisy = \(setting_z_is_up \? Y : Z\)\s*axisz = \(setting_z_is_up \? Z : Y\)/);
assert.match(tab, /position\/y".*shake_position_axis, axisy\)/);
assert.match(tab, /position\/z".*shake_position_axis, axisz\)/);
console.log('shake axis checks passed');
