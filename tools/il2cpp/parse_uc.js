const fs = require('fs');
const p = process.argv[2];
let t = fs.readFileSync(p, 'utf8');
t = t.replace(/\u00c2\u00a0/g, ' ').replace(/\u00a0/g, ' ');
const lines = t.split(/\r?\n/);
const entries = [];
for (const line of lines) {
  const m = line.match(/^\s*inline constexpr uint64_t\s+(\w+)\s*=\s*(0x[0-9A-Fa-f]+|0x[0-9a-f]+)ULL;\s*\/\/\s*\d+\s*\|\s*(.*)$/);
  if (m) entries.push({ key: m[1], value: parseInt(m[2], 16), desc: m[3].trim() });
}
console.log('entries', entries.length);
const kinds = {};
for (const e of entries) {
  const k = e.desc.replace(/\(.*/, '');
  kinds[k] = (kinds[k] || 0) + 1;
}
console.log(kinds);
fs.writeFileSync(__dirname + '/uc_commented.json', JSON.stringify(entries, null, 1));
for (const e of entries) if (!/^Field/.test(e.desc)) console.log(e.key, '0x' + e.value.toString(16), '::', e.desc);
