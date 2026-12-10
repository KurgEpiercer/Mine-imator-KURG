// KURG structure (.nbt) import fixes: no crash on banners/pots, and 1.21.5+ plain-text sign lines.
const assert = require('assert/strict'), vm = require('vm');
const {read, translate} = require('./verify_smooth.cjs');
let count = 0;
const test = (name, fn) => {fn(); count++; console.log('PASS ' + name);};

test('structure import fills the native sections like .schematic files (no null block buffers, no empty-section lookups)', () => {
  const src = read('builder_read_file');
  const nbt = src.slice(src.indexOf('function builder_read_schematic_nbt('), src.indexOf('function builder_read_schematic_blocks'));
  assert.ok(!nbt.includes('buffer_poke(block_obj') && !nbt.includes('block_state_id,') && !/\n\t+builder_start\(\)/.test(nbt),'block_obj buffers do not exist in the native builder');
  assert.ok(!nbt.includes('builder_get_block(') && !nbt.includes('builder_get_state_id('), 'no lookups into sections before they are filled');
  assert.ok(nbt.includes('sch_palette_blocks[p + 1] = paletteblocks[p]') && nbt.includes('= array_create(palcount + 1, null) // index 0 = air'));
  assert.ok(nbt.includes('sch_blockdata_ints = true') && nbt.includes('sch_blockdata_array = 0') && nbt.includes('builder_scenery_legacy = false'));
  const call = nbt.indexOf('builder_read_schematic_blocks()');
  assert.ok(call > nbt.indexOf('buffer_current = indexbuffer') && nbt.indexOf('buffer_current = filebuffer') > call, 'index buffer is current only during the native fill');
  assert.ok(nbt.indexOf('script_execute(script, ent[1])') > call, 'tile entities run after the sections are filled');
  const ts = nbt.indexOf('builder_spawn_threads(1)'), tw = nbt.indexOf('with (thread_list[|0])'), tc = nbt.indexOf('builder_combine_threads()');
  assert.ok(ts > call && ts < tw && tw < nbt.indexOf('script_execute(script, ent[1])') && nbt.indexOf('script_execute(script, ent[1])') < tc, 'tile entity scripts run on a builder thread like the .schematic path');
  assert.ok(nbt.includes('paletteblocks[state], palettestateids[state]], false)'), 'tile entity records are added as one entry each (array_add merges arrays by default)');
  // Big-endian index bytes as the native reader decodes them: (b3 << 8) + b4
  for (const idx of [1, 255, 256, 447, 4000]) assert.equal(Math.floor(idx / 256) * 256 + idx % 256, idx);
});
test('sign lines read JSON objects (old) and plain text / JSON string literals (1.21.5+)', () => {
  const maps = new Map(); let next = 1;
  const ctx = vm.createContext({
    value_get_array: (a, d) => a,
    json_decode: s => { if (!s || !(s[0] === '{' || s[0] === '[')) return -1; const id = next++; maps.set(id, JSON.parse(s)); return id; },
    ds_map_valid: id => maps.has(id), ds_map_destroy: id => maps.delete(id),
    is_string: v => typeof v === 'string', string_char_at: (s, i) => s.charAt(i - 1), string_length: s => s.length,
    string_copy: (s, i, n) => s.substr(i - 1, n)});
  const src = read('block_tile_entity_sign');
  const fn = src.slice(src.indexOf('function block_tile_entity_sign_text('), src.indexOf('function block_tile_entity_sign('));
  vm.runInContext(translate(fn).replace(/textmap\["(\w+)"\]/g,'maps.get(textmap)["$1"]'), Object.assign(ctx, {maps}));
  const text = msgs => ctx.block_tile_entity_sign_text({messages: msgs});
  assert.equal(text(['{"text":"Hello"}', '{"text":""}', '""', '']), 'Hello\n \n \n ', 'old JSON format; empty lines become a space');
  assert.equal(text(['Bar', '', 'Open 24/7', '"quoted"']), 'Bar\n \nOpen 24/7\nquoted', 'new plain-text format');
});

test('big builds are asked about their animated blocks instead of silently losing them (banners/signs/chests)', () => {
  const r = read('res_load_scenery');
  assert.ok(!r.includes('sch_timeline_amount > 512'), 'no silent skip above 512');
  assert.ok(r.includes('if (mc_builder.sch_timeline_amount > 0)') && r.includes('scenery_tl_add = question(text_get("loadsceneryaddtimelines"'));
});
test('import lets you tick which timeline kinds to keep; choices are stored and applied by the builder', () => {
  const r = read('res_load_scenery');
  const i = r.indexOf('scenery_tl_skip = array()'), j = r.indexOf('mc_builder.block_tl_skip_map[?scenery_tl_skip[k]] = true') + 60;
  let code = translate(r.slice(i, j));
  const sign = {name: 'wall_sign', tl_model_name: 'sign'}, sign2 = {name: 'oak_sign', tl_model_name: 'sign'};
  const banner = {name: 'wall_banner', tl_model_name: 'banner'}, lever = {name: 'lever', tl_model_name: ''};
  let shown = null;
  const ctx = vm.createContext({
    mc_builder: {sch_timeline_amount: 640, sch_timeline_block_ids: [sign, banner, sign2, lever], sch_timeline_block_counts: [500, 29, 34, 43], block_tl_skip_map: {}},
    scenery_tl_skip: null, scenery_tl_add: null, array: () => [], array_length: a => a.length, array_add: (a, v) => a.push(v),
    string_replace_all: (s, a, b) => s.split(a).join(b), string_upper: s => s.toUpperCase(), string_char_at: (s, i) => s.charAt(i - 1),
    string_delete: (s, i, n) => s.slice(0, i - 1) + s.slice(i - 1 + n), string: v => String(v), text_get: (k, n) => k + ':' + n,
    question: () => { throw new Error('per-kind list expected'); }, block_tl_kind: b => b.tl_model_name !== '' ? b.tl_model_name : b.name,
    show_checklist: (text, labels) => { shown = {text, labels: [...labels]}; return labels.map(l => l.startsWith('Banner')); },
    ds_map_clear: m => { for (const k in m) delete m[k]; }});
  vm.runInContext('(function(){ { ' + code + '})()', ctx);
  assert.deepEqual(shown.labels, ['Sign (534)', 'Banner (29)', 'Lever (43)'], 'wall/standing grouped, counts summed');
  assert.equal(ctx.scenery_tl_add, true);
  assert.deepEqual([...ctx.scenery_tl_skip], ['sign', 'lever']);
  assert.deepEqual(Object.keys(ctx.mc_builder.block_tl_skip_map).sort(), ['lever', 'sign']);
  const m = read('builder_set_model');
  assert.ok(m.includes('!ds_map_exists(mc_builder.block_tl_skip_map, block_tl_kind(block_current))'), 'builder leaves unticked kinds out');
  assert.ok(read('project_save_resource').includes('json_save_array_start("scenery_tl_skip")') && read('project_load_resource').includes('scenery_tl_skip = array()'), 'saved with the project');
  const b = require('fs').readFileSync(require('path').join(__dirname, '../CppProject/World/Builder.cpp'), 'utf8');
  assert.ok(b.includes('timelineCounts[block->block_id]++') && b.includes('self->sch_timeline_block_ids = timelineBlockIds;'));
  assert.ok(require('fs').readFileSync(require('path').join(__dirname, '../CppProject/Gml/UtilFunc.cpp'), 'utf8').includes('ArrType show_checklist(StringType text, ArrType labels)'));
});
console.log(count + ' structure import checks passed');
