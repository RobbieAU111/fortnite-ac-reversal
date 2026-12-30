// node meta.js ti <addressHex> | name <TypeInfoName>
const fs = require('fs');
const md = JSON.parse(fs.readFileSync(__dirname + '/b27650318/metadata.json', 'utf8'));
const mode = process.argv[2];
const arg = process.argv[3] || '';
if (mode === 'ti') {
  const a = parseInt(arg, 16);
  const h = md.find(x => x.Address === a);
  console.log(arg, h ? h.Name + ' :: ' + h.Signature : 'missing');
} else if (mode === 'name') {
  for (const x of md) if (x.Name.toLowerCase().includes(arg.toLowerCase())) console.log('0x' + x.Address.toString(16), x.Name, '::', x.Signature);
} else if (mode === 'count') {
  console.log(md.length);
}
