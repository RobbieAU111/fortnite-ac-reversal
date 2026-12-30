const fs = require('fs');
const s = JSON.parse(fs.readFileSync(__dirname + '/b27672270/script.json', 'utf8'));
fs.writeFileSync(__dirname + '/b27672270/metadata.json', JSON.stringify(s.ScriptMetadata));
fs.writeFileSync(__dirname + '/b27672270/methods.json', JSON.stringify(s.ScriptMethod));
console.log('metadata', s.ScriptMetadata.length, 'methods', s.ScriptMethod.length);
