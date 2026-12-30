const fs = require('fs');
const path = require('path');
const dir = path.join(__dirname, 'b27650318');
const md = JSON.parse(fs.readFileSync(path.join(dir, 'metadata.json'), 'utf8'));
const mode = process.argv[2];
const re = new RegExp(process.argv[3], process.argv[4] === 'i' ? 'i' : '');
if (mode === 'ti') {
  let n = 0;
  for (const e of md) {
    if (re.test(e.Name)) { console.log(`0x${e.Address.toString(16)} ${e.Name} :: ${e.Signature}`); if (++n > 80) break; }
  }
} else if (mode === 'methods') {
  const ms = JSON.parse(fs.readFileSync(path.join(dir, 'methods.json'), 'utf8'));
  let n = 0;
  for (const e of ms) {
    if (re.test(e.Name)) { console.log(`0x${e.Address.toString(16)} ${e.Name} :: ${e.Signature}`); if (++n > 80) break; }
  }
}
