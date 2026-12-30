const fs = require('fs');
let t = fs.readFileSync(__dirname + '/thread245.txt', 'utf8');
t = t.replace(/\u00c2\u00a0/g, ' ').replace(/\u00a0/g, ' ');
const lines = t.split(/\r?\n/);
const out = {};
let ns = null;
for (const line of lines) {
  const l = line.trim();
  let m = l.match(/^namespace\s+(\w+)\s*\{/);
  if (m) { ns = m[1]; out[ns] = out[ns] || {}; continue; }
  if (/^\}\s*\/\/\s*namespace/.test(l)) { ns = null; continue; }
  if (ns) {
    m = l.match(/^inline constexpr .*?(\w+)\s*=\s*(0x[0-9A-Fa-f]+|\d+)(?:ULL|u|ull)?;/);
    if (m) out[ns][m[1]] = m[2];
  }
}
fs.writeFileSync(__dirname + '/sdk245.json', JSON.stringify(out, null, 1));
for (const [k, v] of Object.entries(out)) console.log(k + ': ' + Object.entries(v).map(([a, b]) => a + '=' + b).join(', '));
