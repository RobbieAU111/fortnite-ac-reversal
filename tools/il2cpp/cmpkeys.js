const fs = require('fs');
const h = fs.readFileSync('C:/Users/taswe/Desktop/vexora robrun/offsets-load/offsets_load.h', 'utf8');
let names = [];
// parse declarations in namespace off
const re = /extern std::uintptr_t\s+(\w+);/g;
let m;
while ((m = re.exec(h))) names.push(m[1]);
console.log('declared', names.length);
const ucNew = JSON.parse(fs.readFileSync(__dirname + '/uc_offsets.json', 'utf8'));
const ucCom = JSON.parse(fs.readFileSync(__dirname + '/uc_commented.json', 'utf8'));
const comMap = Object.fromEntries(ucCom.map(e => [e.key, e]));
const missingInUc = names.filter(n => !ucNew[n]);
const extraInUc = Object.keys(ucNew).filter(n => !names.includes(n));
console.log('not in UC list:', missingInUc);
console.log('UC keys unused by us:', extraInUc);
// show keys where commented(Dec2) vs p243(Dec24 JSON) differ
for (const n of names) {
  const a = comMap[n]; const b = ucNew[n];
  if (a && b) {
    const bv = typeof b.value === 'number' ? b.value : parseInt(b.value, 0);
    if (bv !== a.value) console.log('DIFF p243 vs Dec2:', n, '0x' + a.value.toString(16), '->', b.value, '|', a.desc);
  }
}
fs.writeFileSync(__dirname + '/our_keys.json', JSON.stringify(names));
