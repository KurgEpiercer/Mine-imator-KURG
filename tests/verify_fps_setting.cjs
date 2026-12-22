// The app fps limit: setter keeps it in range, and the setting is registered, labelled, saved and loaded.
const {translate} = require('./verify_mirror.cjs');
const fs = require('fs'), path = require('path'), vm = require('vm'), assert = require('assert/strict');
const gm = path.join(__dirname, '../GmProject');
const read = name => fs.readFileSync(path.join(gm, 'scripts', name, name + '.gml'), 'utf8');
let fps = 60;
const ctx = vm.createContext({gamespeed_fps: 0, clamp: (x, a, b) => Math.max(a, Math.min(b, x)), round: Math.round,
  game_get_speed: () => fps, game_set_speed: (type, value) => {fps = value;}});
vm.runInContext(translate(read('action_setting_fps')), ctx);
ctx.action_setting_fps(144, false); assert.equal(fps, 144);
ctx.action_setting_fps(1, true); assert.equal(fps, 145);
ctx.action_setting_fps(5, false); assert.equal(fps, 30);
ctx.action_setting_fps(9999, false); assert.equal(fps, 360);
assert.match(read('settings_save'), /json_save_var\("fps", game_get_speed\(gamespeed_fps\)\)/);
assert.match(read('settings_load'), /programmap\[\?"fps"\]/);
assert.match(read('app_startup_interface_tabs'), /tbx_fps = new_textbox_integer\(\)/);
const lang = JSON.parse(fs.readFileSync(path.join(gm, 'datafiles/Data/Languages/english.milanguage'), 'utf8').replace(/^\uFEFF/, ''));
assert.ok(lang.settingsfps && lang.settingsfpstip);
assert.ok(fs.readFileSync(path.join(gm, 'Mine-imator.yyp'), 'utf8').includes('action_setting_fps.yy'));
console.log('PASS fps setting');
