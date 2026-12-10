// KURG Tension/Bias for Smooth and Spline keys: executes the real GML curve, playback and graph routines.
const assert = require('assert/strict'), fs = require('fs'), path = require('path'), vm = require('vm');
const {ctx, keys, sample, close, read, translate} = require('./verify_smooth.cjs');
let count = 0;
const test = (name, fn) => {fn(); count++; console.log('PASS ' + name);};
ctx.array_create = (n, v) => new Array(n).fill(v);
for (const n of ['tl_graph_bezier', 'tl_graph_sample', 'tl_graph_value']) vm.runInContext(translate(read(n)), ctx, {filename: n});
const graph = (t, vid = 'POS_X') => ctx.tl_graph_value({keyframe_list: ctx.keyframe_list, value: ctx.value}, vid, t);
const setTB = (i, t, b) => Object.assign(ctx.keyframe_list[i].value, {SMOOTH_TENSION: t, SMOOTH_BIAS: b});
const vel = (f, t, e = 1e-5) => (f(t + e) - f(t - e)) / (2 * e);

// Reference copies of the pre-KURG-tension curves, to prove the defaults are unchanged.
const oldSpline = (v0, v1, v2, v3, p) => { p = Math.min(1, Math.max(0, p)); const m1 = (v2 - v0) / 2, m2 = (v3 - v1) / 2, p2 = p * p, p3 = p2 * p;
  return (2*p3 - 3*p2 + 1)*v1 + (p3 - 2*p2 + p)*m1 + (-2*p3 + 3*p2)*v2 + (p3 - p2)*m2; };
const oldSmooth = (v0, v1, v2, v3, h0, h1, h2, p) => { if (h1 <= 0) return v1; p = Math.min(1, Math.max(0, p)); const s = (v2 - v1) / h1; let m1 = 0, m2 = 0;
  if (h0 > 0) { const l = (v1 - v0) / h0; if (l * s > 0) m1 = 3*(h0 + h1) / ((2*h1 + h0)/l + (h1 + 2*h0)/s); }
  if (h2 > 0) { const r = (v3 - v2) / h2; if (s * r > 0) m2 = 3*(h1 + h2) / ((2*h2 + h1)/s + (h2 + 2*h1)/r); }
  const p2 = p*p, p3 = p2*p; return Math.min(Math.max(v1, v2), Math.max(Math.min(v1, v2), (2*p3 - 3*p2 + 1)*v1 + (p3 - 2*p2 + p)*h1*m1 + (-2*p3 + 3*p2)*v2 + (p3 - p2)*h1*m2)); };

test('Tension 0 / Bias 0 reproduce the original Spline and Smooth curves exactly', () => {
  const cases = [[0, 10, 20, 30, 1, 1, 1], [0, 10, 10, 0, 3, 7, 2], [5, -2, 9, 4, 2, 10, 1], [0, 2, 7, 9, 3, 17, 1]];
  for (const [v0, v1, v2, v3, h0, h1, h2] of cases)
    for (let p = 0; p <= 1.0001; p += 0.05) {
      close(ctx.spline_curve(v0, v1, v2, v3, p), oldSpline(v0, v1, v2, v3, p), 1e-12);
      close(ctx.spline_curve(v0, v1, v2, v3, p, 0, 0, 0, 0), oldSpline(v0, v1, v2, v3, p), 1e-12);
      close(ctx.smooth_curve(v0, v1, v2, v3, h0, h1, h2, p, 0, 0, 0, 0), oldSmooth(v0, v1, v2, v3, h0, h1, h2, p), 1e-9);
    }
});
test('Spline tension: +100% stops at the key, negative loosens into a bigger overshoot', () => {
  keys([0, 10, 20, 30], [0, 10, 10, 0], 'spline');
  const base = sample(15);
  setTB(1, 1, 0); setTB(2, 1, 0);
  close(vel(sample, 10), 0, 1e-3); close(vel(sample, 20), 0, 1e-3); close(sample(15), 10);
  setTB(1, -1, 0); setTB(2, -1, 0);
  assert.ok(sample(15) > base + 1, `looser overshoot ${sample(15)} vs ${base}`);
});
test('loose Spline tension overshoots visibly even at a peak or into a hold, and fades in smoothly from 0%', () => {
  const peak = (t, b = 0, vals = [0, 10, 0, 0]) => { keys([0, 10, 20, 30], vals, 'spline'); setTB(1, t, b); let mx = -1e9, mn = 1e9;
    for (let x = 0; x <= 30; x += 0.05) { const v = sample(x); mx = Math.max(mx, v); mn = Math.min(mn, v); } return {mx, mn}; };
  close(peak(0).mx, 10, 1e-9); close(peak(1).mx, 10, 1e-9);           // a symmetric peak used to ignore tension entirely
  assert.ok(peak(-1).mx > 11.5, 'peak overshoot at -100%: ' + peak(-1).mx);
  assert.ok(peak(-0.5).mx > 10.4 && peak(-0.5).mx < peak(-1).mx, 'overshoot grows with looseness');
  const hold = t => peak(t, 0, [0, 10, 10, 10]).mx;
  assert.ok(hold(1) <= 10 + 1e-9 && hold(0) > 10.5 && hold(-1) > 14, `into-hold overshoot ${hold(1)} / ${hold(0)} / ${hold(-1)}`);
  close(peak(-1e-6).mx, peak(0).mx, 1e-3);                              // no jump when crossing 0%
  // Anticipation bias makes loose tension carry the outgoing motion instead: overshoot happens before the peak.
  keys([0, 10, 20, 30], [0, 10, 0, 0], 'spline'); setTB(1, -1, -1);
  assert.ok(sample(8) > 10, 'anticipating overshoot before the key: ' + sample(8));
  for (const t of [0, 10, 20, 30]) close(sample(t), [0, 10, 0, 0][t / 10]);  // still passes through every key
});
test('Spline bias: +100% follows the incoming motion, -100% anticipates the outgoing one', () => {
  keys([0, 10, 20, 30], [0, 10, 30, 30], 'spline');
  setTB(1, 0, 1);  close(vel(sample, 10.0001), (10 - 0) / 10, 2e-3);   // leaves key 1 at the incoming speed
  setTB(1, 0, -1); close(vel(sample, 10.0001), (30 - 10) / 10, 2e-3);  // leaves key 1 at the outgoing speed
  keys([0, 10, 20, 30], [0, 10, 10, 0], 'spline');
  setTB(1, 0, 1); assert.ok(sample(12) > 10, 'follow-through carries past the key');
  setTB(1, 0, -1); assert.ok(Math.abs(sample(12) - 10) < Math.abs(sample(8) - 10) + 1e-9, 'anticipation leans before the key');
});
test('Smooth tension tightens/loosens and Smooth never overshoots for any setting', () => {
  keys([0, 8, 20, 23, 40], [0, 6, 14, 15, 30], 'smooth');
  const loose = [], tight = [];
  setTB(2, 1, 0); close(vel(sample, 20), 0, 1e-3); tight.push(sample(17));
  setTB(2, -1, 0); loose.push(sample(17));
  setTB(2, 0, 0); const mid = sample(17);
  // Approaching a rising key: tight arrives slowly, so it is already nearer the key just before it.
  assert.ok(tight[0] > mid && mid > loose[0], `tension orders the curve ${tight[0]} > ${mid} > ${loose[0]}`);
  let seed = 7; const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647 * 2 - 1;
  for (let trial = 0; trial < 300; trial++) {
    keys([0, 5 + 10 * Math.abs(rnd()), 25, 31, 50], [rnd() * 20, rnd() * 20, rnd() * 20, rnd() * 20, rnd() * 20], 'smooth');
    for (let k = 0; k < 5; k++) setTB(k, rnd(), rnd());
    const kf = ctx.keyframe_list;
    for (let s = 0; s < 4; s++) for (let p = 0; p <= 1; p += 0.05) {
      const t = kf[s].position + p * (kf[s + 1].position - kf[s].position), v = sample(t);
      assert.ok(v >= Math.min(kf[s].value.POS_X, kf[s + 1].value.POS_X) - 1e-9 && v <= Math.max(kf[s].value.POS_X, kf[s + 1].value.POS_X) + 1e-9);
      assert.ok(Number.isFinite(v));
    }
  }
});
test('settings are per key: a key shapes the curve leaving it and the curve arriving at it, nothing else', () => {
  keys([0, 10, 20, 30, 40], [0, 10, 0, 10, 0], 'spline');
  const before = [5, 15, 25, 35].map(sample);
  setTB(2, 0.8, 0.5);
  const after = [5, 15, 25, 35].map(sample);
  close(after[0], before[0]); close(after[3], before[3]);
  assert.ok(Math.abs(after[1] - before[1]) > 1e-3 && Math.abs(after[2] - before[2]) > 1e-3);
  for (const t of [0, 10, 20, 30, 40]) close(sample(t), [0, 10, 0, 10, 0][t / 10]); // still passes through every key
});
test('graph editor draws the same Tension/Bias curve that plays back', () => {
  for (const tr of ['smooth', 'spline']) {
    keys([0, 7, 15, 30, 33], [3, -8, 12, 12, -4], tr);
    [[.6, -.4], [-.9, .3], [0, 1], [1, -1], [-.2, 0]].forEach(([t, b], i) => setTB(i, t, b));
    for (let t = 0; t <= 34; t += 0.25) close(graph(t), sample(t), 1e-9);
  }
});
test('values are stored per key, clamped to ±100%, not interpolated, default 0 and saved by name', () => {
  const enums = read('enums'); assert.match(enums, /SMEAR_ACTIVE,\n\t\tSMOOTH_TENSION,\n\t\tSMOOTH_BIAS,\n/);
  assert.match(read('app_startup_lists'), /"SMEAR_ACTIVE",\n\t\t"SMOOTH_TENSION",\n\t\t"SMOOTH_BIAS"[,\n]/);
  const clampSrc = read('tl_value_clamp');
  assert.ok(clampSrc.indexOf('vid = e_value.SMOOTH_TENSION || vid = e_value.SMOOTH_BIAS') < clampSrc.indexOf('setting_unlimited_values'), 'clamped even with unlimited values');
  assert.equal(ctx.tl_value_interpolate('SMOOTH_TENSION', .5, .2, .9, true), .2);
  assert.equal(ctx.tl_value_interpolate('SMOOTH_BIAS', .5, -1, 1, false), -1);
  assert.ok(!/case e_value\.SMOOTH_/.test(read('tl_value_default')), 'defaults fall through to 0');
  const upd = read('tl_update_values'); assert.ok(upd.includes('tl_update_values_ease(e_value.SMOOTH_TENSION)') && upd.includes('tl_update_values_ease(e_value.SMOOTH_BIAS)'));
});
test('frame editor shows Tension and Bias sliders only for Smooth/Spline keys, with Undo through tl_value_set', () => {
  const tab = read('tab_frame_editor_keyframe');
  assert.match(tab, /if \(tl_edit\.value\[e_value\.TRANSITION\] = "smooth" \|\| tl_edit\.value\[e_value\.TRANSITION\] = "spline"\)/);
  assert.ok(tab.includes('draw_meter("frameeditorsmoothtension", dx, dy, dw, round(tl_edit.value[e_value.SMOOTH_TENSION] * 100), -100, 100, 0, 1, tab.keyframe.tbx_smooth_tension, action_tl_frame_smooth_tension'));
  assert.ok(tab.includes('draw_meter("frameeditorsmoothbias", dx, dy, dw, round(tl_edit.value[e_value.SMOOTH_BIAS] * 100), -100, 100, 0, 1, tab.keyframe.tbx_smooth_bias, action_tl_frame_smooth_bias'));
  const act = read('action_tl_frame_smooth_tension');
  assert.ok(act.includes('tl_value_set(e_value.SMOOTH_TENSION, val / 100, add)') && act.includes('tl_value_set(e_value.SMOOTH_BIAS, val / 100, add)'));
  assert.ok(read('app_startup_interface_tabs').includes('tbx_smooth_tension = new_textbox_ninteger()'));
  const yyp = fs.readFileSync(path.join(__dirname, '../GmProject/Mine-imator.yyp'), 'utf8');
  assert.ok(yyp.includes('"path":"scripts/action_tl_frame_smooth_tension/action_tl_frame_smooth_tension.yy"'));
  const lang = JSON.parse(fs.readFileSync(path.join(__dirname, '../GmProject/datafiles/Data/Languages/english.milanguage'), 'utf8'));
  for (const k of ['frameeditorsmoothtension', 'frameeditorsmoothbias', 'tooltipsmoothtension', 'tooltipsmoothbias']) assert.ok(lang[k], k);
});
console.log(count + ' tension/bias checks passed');
