const fs = require('fs');
const s = JSON.parse(fs.readFileSync(__dirname + '/b27650318/script.json', 'utf8'));
fs.writeFileSync(__dirname + '/b27650318/metadata.json', JSON.stringify(s.ScriptMetadata));
fs.writeFileSync(__dirname + '/b27650318/methods.json', JSON.stringify(s.ScriptMethod));
const addr = {};
for (const a of s.Addresses) addr[a.Name] = a.Address;
fs.writeFileSync(__dirname + '/b27650318/addresses.json', JSON.stringify(addr));
console.log('metadata', s.ScriptMetadata.length, 'methods', s.ScriptMethod.length, 'addresses', s.Addresses.length);
