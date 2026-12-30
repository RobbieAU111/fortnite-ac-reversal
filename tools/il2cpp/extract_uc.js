const fs = require('fs');
const src = process.argv[2];
const t = fs.readFileSync(src, 'utf8');
const start = t.indexOf('"Game": "Rob Run"');
const open = t.lastIndexOf('{', start);
// find matching close brace by scanning
let depth = 0, inStr = false, esc = false, end = -1;
for (let i = open; i < t.length; i++) {
  const c = t[i];
  if (inStr) { if (esc) esc = false; else if (c === '\\') esc = true; else if (c === '"') inStr = false; continue; }
  if (c === '"') { inStr = true; continue; }
  if (c === '{') depth++;
  else if (c === '}') { depth--; if (depth === 0) { end = i; break; } }
}
let body = t.slice(open, end + 1);
// innerText may have &nbsp etc? replace weird spaces
body = body.replace(/\u00a0/g, ' ').replace(/[\u200b-\u200d\ufeff]/g, '');
let j;
try { j = JSON.parse(body); } catch (e) { console.error('parse fail', e.message); console.error(body.slice(0, 500)); process.exit(1); }
const offs = j.Offsets || {};
const keys = Object.keys(offs);
console.log('total', keys.length, 'meta', JSON.stringify({ ...j, Offsets: undefined }));
fs.writeFileSync(__dirname + '/uc_offsets.json', JSON.stringify(offs, null, 1));
for (const k of keys.slice(0, 12)) console.log(k, offs[k].value, offs[k].note || '');
