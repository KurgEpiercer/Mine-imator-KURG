// Runs the real trackball math: dragging must roll the sphere's front toward the mouse move.
const fs = require('fs'), path = require('path'), vm = require('vm'), assert = require('assert/strict');
const S = path.join(__dirname, '../GmProject/scripts');
const read = n => fs.readFileSync(path.join(S, n, n + '.gml'), 'utf8').replace(/\r\n/g, '\n');
const space = read('view_transform_space');
const fn = space.slice(space.indexOf('function view_trackball_matrix'), space.indexOf('// Apply a world rotation'));
const ctx = vm.createContext({
  X: 0, Y: 1, Z: 2, MAT_IDENTITY: [1,0,0,0, 0,1,0,0, 0,0,1,0, 0,0,0,1],
  array_copy_1d: a => a.slice(), cos: Math.cos, degtorad: d => d * Math.PI / 180, sqrt: Math.sqrt, max: Math.max, power: Math.pow,
  vec3_mul: (a, b) => Array.isArray(b) ? a.map((v, i) => v * b[i]) : a.map(v => v * b),
  vec3_cross: (a, b) => [a[1]*b[2]-a[2]*b[1], a[2]*b[0]-a[0]*b[2], a[0]*b[1]-a[1]*b[0]],
  vec3_length: a => Math.hypot(...a), vec3_normalize: a => { const l = Math.hypot(...a); return a.map(v => v / l); },
});
vm.runInContext(read('matrix_create_axis_angle').replace(/\/\/\/[^\n]*/g, '').replace('var sq,', 'var angles = [], sq,') + '\n' + fn, ctx);
const mul = (p, m) => [0,1,2].map(c => p[0]*m[c] + p[1]*m[4+c] + p[2]*m[8+c]); // row vector, like point3D_mul_matrix
for (const [front, move] of [[[0,-1,0],[1,0,0]], [[0,-1,0],[0,0,1]], [[1,0,0],[0,1,0]], [[0.6,0,0.8],[0,-1,0]]]) {
  const r = mul(front, ctx.view_trackball_matrix(front, move, 10));
  const dot = r[0]*move[0] + r[1]*move[1] + r[2]*move[2];
  assert.ok(dot > 0.17 && dot < 0.18, `front ${front} should roll toward ${move}, got ${r}`);
  assert.ok(Math.abs(Math.hypot(...r) - 1) < 1e-9);
}
assert.deepEqual(ctx.view_trackball_matrix([0,-1,0], [1,0,0], 0), ctx.MAT_IDENTITY);
console.log('PASS trackball rolls the front toward the drag');
const tb = read('view_control_trackball'), rot = read('view_control_rotate');
assert.ok(rot.includes('view_control_trackball(view, len)') && rot.indexOf('view_control_trackball(view') < rot.indexOf('// Is dragging'));
assert.ok(tb.includes('view.control_mouseon = null') && tb.includes('view_transform_rotation_begin()') && tb.includes('view_transform_rotate_world('));
assert.ok(fs.readFileSync(path.join(S, '../Mine-imator.yyp'), 'utf8').includes('scripts/view_control_trackball/view_control_trackball.yy'));
console.log('PASS trackball wiring');
// The C++ build types this as a matrix: an empty [] crashes at startup.
assert.match(read('app_startup_interface_views'), /view_control_trackball_mat = array_copy_1d\(MAT_IDENTITY\)/);
console.log('PASS trackball matrix starts as identity');
