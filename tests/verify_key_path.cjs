// KURG key path: the selected object's position path is drawn in the viewport and its keys can be dragged.
const assert = require('assert/strict');
const {read} = require('./verify_smooth.cjs');
const d = read('view_key_path_draw'), s = read('view_key_path_drag_start'), a = read('action_tl_path_key');
assert.ok(d.includes('tl_graph_sample(tl, e_value.POS_X, f0, step, count)'), 'path uses the same evaluator as the graph (loops, smooth, bezier)');
assert.ok(d.includes('tl.type == e_tl_type.MODEL_PART') && d.includes('tl == cam') && d.includes('window_state == "export_movie"'), 'skipped for body parts, the viewing camera and renders');
assert.ok(d.includes('view.control_mouseon_last == null'), 'gizmo handles win over path dots');
assert.ok(d.includes('if (dragging && key_path_view != view)'), 'only the view that started the drag updates it');
assert.ok(d.includes('> 4)') && d.includes('action_tl_keyframe_create(tl, key_path_frame)'), 'line adds a key only once dragged');
assert.ok(d.includes('matrix_inverse(key_path_rmat)') && s.includes('vec3_mul_matrix(point3D_sub(key_path_old, key_path_base_l), key_path_rmat)'), 'drag and drawing use the same local/world mapping');
assert.ok(d.includes('action_tl_path_key(tl, dkf, key_path_old'), 'undo recorded on release');
assert.ok(a.includes('kf.value[e_value.POS_X + i] = p[i]') && a.includes('history_undo ? h.path_old : h.path_new'));
assert.ok(read('view_update_surface').includes('view_key_path_draw(view, cam)'));
assert.ok(read('settings_startup').includes('setting_overlay_key_path = 1') && read('settings_save').includes('"overlay_key_path"') && read('settings_load').includes('"overlay_key_path"'));
assert.ok(read('tab_settings_interface').includes('togglebutton_add("settingskeypathcameras", null, 1') && !read('menu_overlay_settings').includes('key_path'), 'set in Preferences');
assert.ok(d.includes('(setting_overlay_key_path == 1 && tl.type != e_tl_type.CAMERA)'), 'default shows cameras only');
assert.ok(d.indexOf('tl == null') < d.indexOf('tl.type'), 'nothing selected is checked before reading the track (new project crash)');
console.log('PASS key path checks');
