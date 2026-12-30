// Build K-Maps Watch Lite page JS + vendor Wear Engine bridge.
// Sumber mudah dibaca : tools/index.source.js, tools/vendor/wearengine.source.js
// Hasil diminifikasi  : entry/src/main/js/default/pages/index/index.js
//                       entry/src/main/js/default/common/wearengine.js
// Jalankan: node tools/build.mjs
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');

function isWord(c) { return /[A-Za-z0-9_$]/.test(c); }

const PUNCT = [
  '>>>=', '===', '!==', '>>>', '**=', '<<=', '>>=', '&&=', '||=', '??=', '...',
  '=>', '==', '!=', '<=', '>=', '&&', '||', '??', '?.', '++', '--', '+=', '-=', '*=',
  '/=', '%=', '&=', '|=', '^=', '<<', '>>', '**'
];

// Minifier token-based: membuang komentar & spasi, menjaga string apa adanya.
function minify(s) {
  const out = [];
  let i = 0;
  const n = s.length;
  let regexOK = true;

  function push(tok) {
    if (!tok) return;
    if (out.length) {
      const last = out[out.length - 1];
      const a = last[last.length - 1];
      const b = tok[0];
      if (isWord(a) && isWord(b)) out.push(' ');
      else if (a === '/' && (b === '/' || b === '*')) out.push(' ');
    }
    out.push(tok);
  }

  while (i < n) {
    const c = s[i];
    if (c === '\n' || c === '\r' || c === ' ' || c === '\t' || c === '\uFEFF') { i++; continue; }
    if (c === '/' && s[i + 1] === '/') { while (i < n && s[i] !== '\n') i++; continue; }
    if (c === '/' && s[i + 1] === '*') { i += 2; while (i < n && !(s[i] === '*' && s[i + 1] === '/')) i++; i += 2; continue; }
    if (c === "'" || c === '"' || c === '`') {
      let j = i + 1;
      while (j < n) {
        if (s[j] === '\\') { j += 2; continue; }
        if (s[j] === c) { j++; break; }
        j++;
      }
      push(s.slice(i, j));
      i = j;
      regexOK = false;
      continue;
    }
    if (c === '/' && regexOK) {
      let j = i + 1;
      let cls = false;
      while (j < n) {
        const d = s[j];
        if (d === '\\') { j += 2; continue; }
        if (d === '[') cls = true;
        else if (d === ']') cls = false;
        else if (d === '/' && !cls) { j++; break; }
        else if (d === '\n') break;
        j++;
      }
      push(s.slice(i, j));
      i = j;
      regexOK = false;
      continue;
    }
    if (isWord(c) || (c === '.' && /[0-9]/.test(s[i + 1] || ''))) {
      let j = i + 1;
      while (j < n && (isWord(s[j]) || s[j] === '.')) j++;
      const tok = s.slice(i, j);
      push(tok);
      i = j;
      regexOK = /^(return|typeof|case|in|of|new|delete|void|throw|instanceof)$/.test(tok);
      continue;
    }
    let p = c;
    for (let k = 0; k < PUNCT.length; k++) {
      if (s.startsWith(PUNCT[k], i)) { p = PUNCT[k]; break; }
    }
    push(p);
    i += p.length;
    regexOK = p !== ')' && p !== ']' && p !== '}' && p !== '++' && p !== '--';
  }
  return out.join('');
}

function build(srcRel, outRel, addImportSemi) {
  let src = fs.readFileSync(path.join(root, srcRel), 'utf8');
  if (addImportSemi) src = src.replace(/^(import\s[^\n]+?)\s*$/gm, '$1;');
  const min = minify(src);
  const out = path.join(root, outRel);
  fs.writeFileSync(out, min, 'utf8');
  return { src: Buffer.byteLength(src, 'utf8'), min: Buffer.byteLength(min, 'utf8') };
}

const idx = build('tools/index.source.js', 'entry/src/main/js/default/pages/index/index.js', true);
const vendor = build('tools/vendor/wearengine.source.js', 'entry/src/main/js/default/common/wearengine.js');
console.log('index.js    : ' + idx.min + ' bytes (' + idx.src + ' -> ' + idx.min + ')');
console.log('wearengine  : ' + vendor.min + ' bytes (' + vendor.src + ' -> ' + vendor.min + ')');

const jsDir = path.join(root, 'entry', 'src', 'main', 'js', 'default');
function walk(dir) {
  let total = 0;
  for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
    const p = path.join(dir, e.name);
    if (e.isDirectory()) total += walk(p);
    else if (e.name.endsWith('.js')) total += fs.statSync(p).size;
  }
  return total;
}
const total = walk(jsDir);
const limit = 48 * 1024;
const check = fs.readFileSync(path.join(jsDir, 'pages/index/index.js'), 'utf8');
const bad = [];
if (/=>/.test(check)) bad.push('arrow function');
if (/\bconst\s/.test(check)) bad.push('const');
if (/\blet\s/.test(check)) bad.push('let');
if (check.includes('`')) bad.push('template literal');
console.log('total JS    : ' + total + ' bytes / ' + limit + ' limit (' + (total / limit * 100).toFixed(1) + '%)');
if (bad.length) { console.error('ES5 CHECK FAILED: ' + bad.join(', ')); process.exit(1); }
if (total > 47000) { console.error('Total JS terlalu dekat/melebihi batas 48 KB'); process.exit(1); }
console.log('OK: ES5 check lolos, total JS di bawah batas.');
