const fs = require('fs');
const src = fs.readFileSync('C:/Users/taswe/Downloads/dump.cs', 'utf8');
const lines = src.split(/\r?\n/);
const classes = {};
const byName = {};
let ns = '';
let cur = null;
let depth = 0;
let classDepth = -1;
let pendingRva = 0;
let inFields = false;
let inMethods = false;

function addClass(full, kind, idx, base) {
  const c = { full, kind, idx, base, fields: [], methods: [] };
  classes[full] = c;
  const short = full.split('.').pop();
  (byName[short] = byName[short] || []).push(full);
  return c;
}

const classRe = /^(?:\[[^\]]*\]\s*)*(?:public|private|protected|internal)\s+(?:sealed\s+|abstract\s+|static\s+|readonly\s+|unsafe\s+)*(class|struct|interface|enum)\s+([^\s:{]+)(?:\s*:\s*([^{]+?))?(?:\s*\/\/\s*TypeDefIndex:\s*(\d+))?\s*$/;

for (let i = 0; i < lines.length; i++) {
  const line = lines[i];
  const t = line.trim();
  if (t.startsWith('// Namespace:')) {
    ns = t.slice('// Namespace:'.length).trim();
    continue;
  }
  const cm = t.match(classRe);
  if (cm && !cur) {
    const kind = cm[1];
    let name = cm[2];
    const base = cm[3] ? cm[3].trim() : '';
    const idx = cm[4] ? parseInt(cm[4], 10) : -1;
    const full = ns ? ns + '.' + name : name;
    // peek to next non-attribute line for '{'
    cur = addClass(full, kind, idx, base);
    classDepth = depth;
    inFields = inMethods = false;
    pendingRva = 0;
    continue;
  }
  if (t === '{') {
    depth++;
    continue;
  }
  if (t === '}') {
    depth--;
    if (cur && depth <= classDepth) {
      cur = null;
      classDepth = -1;
    }
    continue;
  }
  if (!cur) continue;
  if (t === '// Fields') { inFields = true; inMethods = false; continue; }
  if (t === '// Methods') { inFields = false; inMethods = true; continue; }
  if (t === '// Nested types' || t === '// Properties' || t === '// Events') { inFields = false; inMethods = false; continue; }
  if (inFields) {
    const fm = t.match(/^(.*?)\s*(?:=\s*[^;]+)?;\s*\/\/\s*0x([0-9A-Fa-f]+)\s*$/);
    if (fm) {
      let decl = fm[1].trim();
      const off = parseInt(fm[2], 16);
      const isStatic = /\bstatic\b/.test(decl) && !/\breadonly\b/.test(decl.replace(/\bstatic\b/, ''));
      // strip attributes and modifiers
      let name = decl.replace(/\[[^\]]*\]/g, '').trim();
      const isStaticAny = /\bstatic\b/.test(name) || /\bconst\b/.test(name);
      const parts = name.split(/\s+/);
      const last = parts[parts.length - 1] || '';
      cur.fields.push({ name: last, off, static: isStaticAny, decl });
    }
    continue;
  }
  if (inMethods) {
    const rm = t.match(/^\/\/\s*RVA:\s*0x([0-9A-Fa-f]+)/);
    if (rm) { pendingRva = parseInt(rm[1], 16); continue; }
    if (pendingRva) {
      const idx = t.indexOf('(');
      if (idx > 0) {
        const head = t.slice(0, idx).trim();
        const parts = head.split(/\s+/);
        let name = parts[parts.length - 1] || '';
        name = name.replace(/<[^>]*>/g, '');
        if (name) cur.methods.push({ name, rva: pendingRva });
      }
      pendingRva = 0;
    }
  }
}

fs.writeFileSync(__dirname + '/dump.json', JSON.stringify({ classes, byName }));
console.log('classes', Object.keys(classes).length);
