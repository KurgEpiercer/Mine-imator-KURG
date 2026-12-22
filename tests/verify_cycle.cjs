// KURG loops: selected keys become a cycle or ping-pong section that repeats until the next key.
const assert = require('assert/strict');
const {ctx, keys, sample, close, read} = require('./verify_smooth.cjs');
const mark = (i, field, v) => { ctx.keyframe_list[i].value[field] = v; };

// Linear 0 -> 10 over frames 10..20, then a stop key at 40
keys([10, 20, 40], [0, 10, 3], 'linear');
close(sample(30), 10 - 7 * 10 / 20 * 1, 1e-6); // no loop: eases from 10 toward 3
mark(0, 'LOOP_START', 1); mark(1, 'LOOP_END', true);
close(sample(15), 5); close(sample(25), 5); close(sample(37), 7); close(sample(40), 3); close(sample(45), 3);
close(sample(5), 0); // nothing loops before the start key
console.log('PASS cycle repeats until the next key, then animation continues');
mark(0, 'LOOP_START', 2);
close(sample(23), 7); close(sample(30), 0); close(sample(34), 4);
console.log('PASS ping-pong plays backward then forward');
keys([10, 20], [0, 10], 'linear'); mark(0, 'LOOP_START', 1); mark(1, 'LOOP_END', true);
close(sample(1000 + 5), 5);
console.log('PASS with no stop key it repeats forever');
// The stop key: a key added while looping takes the looped pose (tl_keyframe_add copies the evaluated values)
const add = read('tl_keyframe_add');
assert.ok(add.indexOf('kf.value[e_value.LOOP_START] = 0') > add.indexOf('kf.value[v] = value[v]'), 'new keys never inherit loop marks');
const u = read('tl_update_values');
assert.ok(u.includes('sample_marker = tl_loop_time(id, app.timeline_marker)') && u.includes('tl_keyframe_index_after(keyframe_list, search_marker)') && u.includes('tl_update_values_progress(sample_marker)'));
assert.ok(read('tl_graph_sample').includes('tl_loop_time(tl, t0 + i * dt)'));
assert.ok(read('enums').includes('PARENT_TARGET,\n\t\tLOOP_START,\n\t\tLOOP_END,') && read('app_startup_lists').includes('"LOOP_START",\n\t\t"LOOP_END"'));
const a = read('action_tl_loop');
assert.ok(a.includes('history_save_keyframes()') && a.includes('mode = history_data.save_loop_mode'), 'undo/redo');
assert.ok(read('tab_timeline').includes('tl_loop_draw(tl, tlx, dy, tlw, itemh)') && read('tab_timeline_graph').includes('tl_loop_draw(tl, px, py, pw, ph)'));
assert.ok(read('list_init_context_menu').includes('2, "", null, icons.REPEAT_SEAMLESS, null, action_tl_loop)'));
console.log('PASS loop wiring');
