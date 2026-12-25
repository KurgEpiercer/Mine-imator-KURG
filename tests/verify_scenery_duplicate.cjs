// Duplicating a scenery block loaded from a project from before 2.1 crashed: it was taken for a library template
const assert = require('assert/strict');
const {read} = require('./verify_smooth.cjs');
const load = read('project_load_find_save_ids').replace(/\r/g, '');
const at = load.indexOf('if (temp != null && temp.object_index = obj_timeline && type != e_tl_type.TEXT)\n\t\t\thas_temp = false');
assert.ok(at > load.indexOf('temp = save_id_find(save_id_map[?temp])'), 'after the template is found');
assert.ok(at < load.indexOf('tl_update_value_types()'), 'before the value types that depend on it');
// The duplicate only makes its own texture maps without a library template
assert.match(read('tl_update_scenery_part'), /part_of = null && !\(\(type = e_tl_type\.BLOCK \|\| type = e_tl_type\.SPECIAL_BLOCK\) && !has_temp\)/);
console.log('scenery duplicate checks passed');
// Copies get their save IDs in timeline order, which undo and redo keep, unlike the creation order
const dup = read('action_tl_duplicate').replace(/\r/g, '');
assert.equal(dup.split('for (var i = 0; i < ds_list_size(project_timeline_list); i++) with (project_timeline_list[|i])').length, 4);
