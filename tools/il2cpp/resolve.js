const fs = require('fs');
const d = JSON.parse(fs.readFileSync(__dirname + '/dump.json', 'utf8'));
const uc = JSON.parse(fs.readFileSync(__dirname + '/uc_commented.json', 'utf8'));

function findClass(name) {
  name = name.replace(/\+/g, '.');
  if (d.classes[name]) return d.classes[name];
  const norm = name.replace(/^global::/, '');
  const hits = [];
  for (const [k, c] of Object.entries(d.classes)) {
    if (k === norm || k.endsWith('.' + norm) || c.name === name) hits.push(k);
  }
  if (hits.length === 1) return d.classes[hits[0]];
  if (hits.length > 1) {
    // prefer exact suffix
    const ex = hits.filter(k => k.endsWith('.' + norm));
    if (ex.length === 1) return d.classes[ex[0]];
  }
  return null;
}
function findClassAll(name) {
  name = name.replace(/\+/g, '.');
  const res = [];
  for (const [k, c] of Object.entries(d.classes)) if (k === name || k.endsWith('.' + name)) res.push(k);
  return res;
}
function findFieldDeep(className, fieldName, depth = 0) {
  if (depth > 8) return null;
  const c = findClass(className);
  if (!c) return null;
  const f = c.fields.find(x => x.name === fieldName);
  if (f) return { cls: className, f };
  // base resolution
  if (c.base) {
    let b = c.base.replace(/<.*$/, '').trim();
    const r = findFieldDeep(b, fieldName, depth + 1);
    if (r) return r;
  }
  return null;
}
function parseFieldDesc(desc) {
  let m = desc.match(/^Field\((.+)\)$/);
  if (!m) return null;
  let inner = m[1];
  let idx = inner.lastIndexOf('::');
  if (idx < 0) idx = inner.lastIndexOf('.');
  if (idx < 0) return { cls: '', field: inner };
  return { cls: inner.slice(0, idx), field: inner.slice(idx + (inner.substr(idx, 2) === '::' ? 2 : 1)) };
}

const out = {};
const unresolved = [];
for (const e of uc) {
  if (e.desc.startsWith('Field(')) {
    const pf = parseFieldDesc(e.desc);
    if (!pf || !pf.cls) { out[e.key] = { status: 'noclass', desc: e.desc, old: e.value }; unresolved.push(e.key); continue; }
    const classes = findClassAll(pf.cls);
    if (!classes.length) { out[e.key] = { status: 'class_missing', cls: pf.cls, field: pf.field, old: e.value }; unresolved.push(e.key); continue; }
    let found = null;
    for (const k of classes) {
      const r = findFieldDeep(k, pf.field);
      if (r) { found = r; break; }
    }
    if (!found) { out[e.key] = { status: 'field_missing', cls: pf.cls, field: pf.field, old: e.value }; unresolved.push(e.key); continue; }
    out[e.key] = { status: 'ok', value: found.f.off, static: found.f.static, cls: found.cls, field: pf.field, old: e.value };
  } else {
    out[e.key] = { status: 'special', desc: e.desc, old: e.value };
  }
}
fs.writeFileSync(__dirname + '/resolved_fields.json', JSON.stringify(out, null, 1));
const ok = Object.entries(out).filter(([k, v]) => v.status === 'ok');
console.log('ok fields', ok.length, 'unresolved', unresolved.length, 'special', Object.values(out).filter(v => v.status === 'special').length);
console.log('--- unresolved:');
for (const k of unresolved) console.log(k, JSON.stringify(out[k]));
console.log('--- changed vs old:');
for (const [k, v] of ok) if (v.value !== v.old) console.log(k, 'old=0x' + v.old.toString(16), 'new=0x' + v.value.toString(16), v.cls + '.' + v.field);
