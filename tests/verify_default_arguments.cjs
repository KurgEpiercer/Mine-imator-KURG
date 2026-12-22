// CppGen drops the default values of a function that also reads argument[] or argument_count, so callers that
// leave an argument out pass 0 instead (this crashed every property edit in the first 2.1 merge).
const fs = require('fs'), path = require('path'), assert = require('assert')
const root = path.join(__dirname, '..', 'GmProject', 'scripts')
const bad = fs.readdirSync(root).filter(d => {
	const file = path.join(root, d, d + '.gml')
	if (!fs.existsSync(file)) return false
	return fs.readFileSync(file, 'utf8').split(/^(?=function )/m).some(f =>
		/^function \w+\([^)\n]*=/.test(f) && /\bargument(\[|_count)/.test(f))
})
assert.deepStrictEqual(bad, [])
console.log('default argument checks passed')
