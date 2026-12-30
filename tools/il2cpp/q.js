// node q.js cls <ClassName> | find <fieldRegex> | rva <methodRegex> | classfind <regex>
const fs = require('fs');
const data = JSON.parse(fs.readFileSync(__dirname + '/dump.json', 'utf8'));
const mode = process.argv[2];
const arg = process.argv[3] || '';
if (mode === 'cls') {
  const keys = data.classes[arg] ? [arg] : (data.byName[arg] || []);
  for (const k of keys) {
    const c = data.classes[k];
    console.log(`=== ${k} (idx ${c.idx}, ${c.kind}, base ${c.base}) fields=${c.fields.length} methods=${c.methods.length}`);
    for (const f of c.fields) console.log(`  +0x${f.off.toString(16)} ${f.static ? 'STATIC ' : ''}${f.name} :: ${f.decl}`);
    if (process.argv[4] === 'm') for (const m of c.methods) console.log(`  0x${m.rva.toString(16)} ${m.name}`);
  }
} else if (mode === 'find') {
  const re = new RegExp(arg, 'i');
  for (const c of Object.values(data.classes)) for (const f of c.fields) if (re.test(f.name) && !re.test('.')) console.log(c.full + ' :: ' + f.name + ' @0x' + f.off.toString(16) + ' :: ' + f.decl);
} else if (mode === 'rva') {
  const re = new RegExp(arg, 'i');
  for (const c of Object.values(data.classes)) for (const m of c.methods) if (re.test(c.full + '.' + m.name)) console.log(c.full + '.' + m.name + ' @0x' + m.rva.toString(16));
} else if (mode === 'classfind') {
  const re = new RegExp(arg, 'i');
  for (const k of Object.keys(data.classes)) if (re.test(k)) console.log(k);
}
