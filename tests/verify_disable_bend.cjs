// KURG disable bend: runs the real tl_bend_disabled in a sandbox and checks every hook is wired.
const fs = require('fs'), path = require('path'), vm = require('vm'), assert = require('assert/strict');
const S = path.join(__dirname, '../GmProject/scripts');
const read = n => fs.readFileSync(path.join(S, n, n + '.gml'), 'utf8').replace(/\r\n/g, '\n');
let count = 0;
const test = (name, fn) => { fn(); count++; console.log('PASS ' + name); };

const obj_timeline = 'obj_timeline', obj_data = 'obj_data';
const app = {object_index: 'app', setting_disable_bend: false};
const ctx = vm.createContext({app, obj_timeline, null: null, instance_exists: o => o != null});
vm.runInContext(read('tl_bend_disabled').replace(/\/\/[^\n]*/g, ''), ctx);
const tl = (parent, disable = false) => ({object_index: obj_timeline, parent, disable_bend: disable});

test('a part follows its own switch and every object above it', () => {
  const steve = tl(app), body = tl(steve), arm = tl(body);
  assert.equal(ctx.tl_bend_disabled(arm), false);
  steve.disable_bend = true;
  assert.equal(ctx.tl_bend_disabled(arm), true, 'character switch reaches its limbs');
  steve.disable_bend = false; arm.disable_bend = true;
  assert.equal(ctx.tl_bend_disabled(arm), true);
  assert.equal(ctx.tl_bend_disabled(body), false, 'a part does not affect its parent');
});
test('the Preferences switch turns bend off for everything', () => {
  app.setting_disable_bend = true;
  assert.equal(ctx.tl_bend_disabled(tl(app)), true);
  app.setting_disable_bend = false;
});
test('stops safely at the temporary object used while dragging in the timeline', () => {
  const mover = {object_index: obj_data, parent: undefined}; // has no disable_bend or parent chain
  assert.equal(ctx.tl_bend_disabled(tl(mover)), false);
});
test('render, panel, gizmo, tool, save/load, copy, settings and text are wired', () => {
  assert.match(read('tl_update_matrix'), /if \(tl_bend_disabled\(id\)\)\n\t+\{\n\t+value_inherit\[e_value.BEND_ANGLE_X\] = 0/);
  assert.match(read('tab_frame_editor_bend'), /\|\| tl_bend_disabled\(tl_edit\)\)\n\t+return 0/);
  assert.match(read('view_update_surface'), /setting_tool_bend && !tl_bend_disabled\(tl_edit\)/);
  assert.match(read('view_toolbar_draw'), /if \(!setting_disable_bend\)\n\t\{\n\t\ttip_set_keybind\(e_keybind.TOOL_BEND\)/);
  assert.ok(read('tl_event_create').includes('disable_bend = false'));
  assert.ok(read('tl_copy').includes('to.disable_bend = disable_bend'));
  assert.ok(read('project_save_timeline').includes('json_save_var_bool("kurg_disable_bend", disable_bend)'));
  assert.ok(read('project_load_timeline').includes('disable_bend = value_get_real(map[?"kurg_disable_bend"], false)'));
  assert.ok(read('settings_save').includes('json_save_var_bool("disable_bend", setting_disable_bend)'));
  assert.ok(read('settings_load').includes('setting_disable_bend = value_get_real(viewportmap[?"disable_bend"], setting_disable_bend)'));
  assert.ok(read('settings_startup').includes('setting_disable_bend = false'));
  assert.ok(read('tab_timeline_editor_hierarchy').includes('draw_switch("timelineeditordisablebend"'));
  assert.ok(read('tab_settings_interface').includes('draw_switch("settingsdisablebend"'));
  const lang = fs.readFileSync(path.join(__dirname, '../GmProject/datafiles/Data/Languages/english.milanguage'), 'utf8');
  for (const k of ['timelineeditordisablebend', 'timelineeditordisablebendtip', 'settingsdisablebend', 'settingsdisablebendtip'])
    assert.ok(lang.includes(`"${k}":`), k);
  const yyp = fs.readFileSync(path.join(__dirname, '../GmProject/Mine-imator.yyp'), 'utf8');
  for (const n of ['tl_bend_disabled', 'action_tl_disable_bend', 'action_setting_disable_bend'])
    assert.ok(yyp.includes(`"path":"scripts/${n}/${n}.yy"`), n);
});
console.log(count + ' disable-bend checks passed');
