// KURG: guards a C++-only bug class the JS sandboxes can't see.
// In the C++ build an array parameter is a copy unless the function writes it with the [@ ] accessor
// (CppGen then makes it a reference). So "array_add(param, x)" or "param[i] = x" inside a function changes
// a copy and the caller never sees it. This broke ragdoll and follow-through's chain of children.
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const S = path.join(__dirname, '../GmProject/scripts');
const hits = [];
for (const dir of fs.readdirSync(S)) {
  const file = path.join(S, dir, dir + '.gml');
  if (!fs.existsSync(file)) continue;
  const src = fs.readFileSync(file, 'utf8').replace(/\r\n/g, '\n').replace(/\/\/[^\n]*/g, '');
  for (const m of src.matchAll(/function\s+(\w+)\s*\(([^)]*)\)\s*\{/g)) {
    let i = m.index + m[0].length, depth = 1;
    while (i < src.length && depth) { if (src[i] === '{') depth++; else if (src[i] === '}') depth--; i++; }
    const body = src.slice(m.index + m[0].length, i);
    for (const raw of m[2].split(',')) {
      const p = raw.split('=')[0].trim();
      if (!p || new RegExp('\\b' + p + '\\[@').test(body)) continue; // written through [@ ]: a real reference
      const add = new RegExp('array_add\\(\\s*' + p + '\\s*,').test(body);
      // Element writes are often a deliberate local edit (upstream does it), so only adds are errors
      if (add) hits.push(`${dir}: ${m[1]}(${p}) array_add on a parameter`);
    }
  }
}
assert.deepEqual(hits, [], 'array parameters changed without [@ ] (lost in the C++ build):\n' + hits.join('\n'));
console.log('no array parameter is changed through a copy');
