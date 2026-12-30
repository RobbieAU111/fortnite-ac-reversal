const m = require('./b27650318/methods.json');
const mode = process.argv[2];
const arg = process.argv[3];
if (mode === 'name') {
  const re = new RegExp(arg);
  let n = 0;
  for (const x of m) if (re.test(x.Name)) { console.log('0x' + x.Address.toString(16), x.Name, '::', x.Signature); if (++n > 60) break; }
} else if (mode === 'exact') {
  for (const x of m) if (x.Name.endsWith(arg)) console.log('0x' + x.Address.toString(16), x.Name, '::', x.Signature);
}
