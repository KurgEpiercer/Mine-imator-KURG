// KURG crash recovery: a backup note is left only by a crash, and startup offers to open that backup.
const assert = require('assert/strict');
const {read} = require('./verify_smooth.cjs');
const b = read('project_backup'), s = read('project_save'), r = read('project_reset'), e = read('app_event_game_end'), st = read('app_startup_interface');
assert.ok(b.indexOf('file_copy_lib(temp_file, recover_file)') > b.indexOf('project_save(fn'), 'note written after the backup is saved');
assert.ok(s.slice(s.indexOf('if (!string_contains(filename_ext(fn), "backup"))')).split('}')[0].includes('file_delete_lib(recover_file)'), 'real saves clear the note, backups do not');
assert.ok(r.includes('file_delete_lib(recover_file)') && e.includes('file_delete_lib(recover_file)'), 'close/new/open and normal exit clear the note');
const i = st.indexOf('file_text_contents(recover_file)');
assert.ok(i > 0 && i < st.indexOf('project_reset()', i) && st.indexOf('question(text_get("questionrecoverbackup"') > st.indexOf('project_reset()', i), 'note read before project_reset deletes it');
assert.ok(st.includes('recovered = project_load(recoverfn)') && st.includes('if (recovered)\n\t\t\tstartup = null'), 'start screen must not cover the recovered project');
assert.ok(read('macros').includes('#macro recover_file'));
console.log('PASS crash recovery checks');
const ftc = read('file_text_contents');
assert.ok(ftc.includes('str += file_text_readln(f)') && !ftc.includes('file_text_read_string'), 'whole lines are read (paths with spaces, native read_string is word-based)');
console.log('PASS file_text_contents reads whole lines');
