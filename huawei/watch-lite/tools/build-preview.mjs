// Membangun pratinjau visual K-Maps Watch Lite (self-contained HTML).
// Sumber: entry/.../index.hml, index.css, hasil build index.js, kmaps-config.js
// Jalankan: node tools/build-preview.mjs  ->  tools/preview/preview.html
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const jsDir = path.join(root, 'entry', 'src', 'main', 'js', 'default');
const hml = fs.readFileSync(path.join(jsDir, 'pages', 'index', 'index.hml'), 'utf8');
const css = fs.readFileSync(path.join(jsDir, 'pages', 'index', 'index.css'), 'utf8');
const pageJs = fs.readFileSync(path.join(jsDir, 'pages', 'index', 'index.js'), 'utf8');
const cfgMod = fs.readFileSync(path.join(jsDir, 'common', 'kmaps-config.js'), 'utf8');
const cfg = {};
for (const m of cfgMod.matchAll(/(\w+)\s*:\s*('[^']*'|[0-9]+)/g)) cfg[m[1]] = /^'/.test(m[2]) ? m[2].slice(1, -1) : Number(m[2]);

// Scope CSS jam ke .watch-screen supaya tidak mengganggu halaman pratinjau.
const scopedCss = css.replace(/([^{}]+)\{([^{}]*)\}/g, (all, sel, body) => {
  const s = sel.split(',').map(x => '.watch-screen ' + x.trim()).join(', ');
  return s + ' {' + body + '}';
});

const EXTRA_CSS = `
/* ---- emulasi layout HML di browser ---- */
.watch-screen { position: relative; overflow: hidden; font-family: "Inter", "Segoe UI", Roboto, "Helvetica Neue", Arial, sans-serif; -webkit-font-smoothing: antialiased; user-select: none; }
.watch-screen div, .watch-screen span, .watch-screen button, .watch-screen canvas, .watch-screen img { box-sizing: border-box; margin: 0; padding: 0; }
.watch-screen .hml-abs { position: absolute; }
.watch-screen > .root { left: 0; top: 0; }
.watch-screen div { display: flex; }
.watch-screen span { display: flex; align-items: center; white-space: nowrap; overflow: hidden; line-height: 1.1; }
.watch-screen button { display: flex; align-items: center; justify-content: center; border-style: solid; border-width: 0; font-family: inherit; cursor: pointer; line-height: 1; }
.watch-screen button:focus { outline: none; }
.watch-screen canvas { display: block; }
.watch-screen img { display: block; }
/* pemetaan text-align HML -> perataan flex di pratinjau */
.watch-screen .wordmark, .watch-screen .badge-text, .watch-screen .speed-sign-text,
.watch-screen .metric-val, .watch-screen .metric-lab, .watch-screen .status-line,
.watch-screen .elev-label, .watch-screen .sleep-title, .watch-screen .sleep-sub,
.watch-screen .fp-title, .watch-screen .fp-hint { justify-content: center; }
.watch-screen .trail-total, .watch-screen .trail-clock, .watch-screen .fp-state { justify-content: flex-end; }
.watch-screen .turn-dist, .watch-screen .turn-street, .watch-screen .fp-name, .watch-screen .fp-subrow { justify-content: flex-start; }

/* ---- bingkai pratinjau ---- */
html, body { margin: 0; background: #05080e; color: #e7eef8; font-family: "Inter", "Segoe UI", Roboto, Arial, sans-serif; }
.stage { display: flex; flex-wrap: wrap; gap: 8px 12px; align-items: flex-start; justify-content: center; padding: 18px 10px 18px; }
.head { width: 100%; text-align: center; margin-bottom: 0; }
.head h1 { margin: 0 0 4px; font-size: 20px; letter-spacing: .4px; font-weight: 700; }
.head h1 span { color: #2EE6C5; }
.head p { margin: 0; color: #8fa6c2; font-size: 12px; }
.watch-col { display: flex; flex-direction: column; align-items: center; gap: 8px; zoom: 0.66; }
.watch-label { font-size: 12px; letter-spacing: 1.2px; color: #7f97b3; text-transform: uppercase; }
.bezel { position: relative; padding: 10px; background: linear-gradient(145deg, #2a3442, #0d1219 55%, #1b2530); box-shadow: 0 22px 48px rgba(0,0,0,.6), inset 0 0 0 2px rgba(255,255,255,.06); }
.bezel.round { border-radius: 50%; }
.bezel.rect { border-radius: 42px; }
.bezel .crown { position: absolute; right: -7px; top: 96px; width: 8px; height: 34px; border-radius: 4px; background: linear-gradient(#3b4756, #1a222c); }
.bezel.round .crown { right: 16px; top: -7px; width: 34px; height: 8px; }
.bezel .glass { overflow: hidden; box-shadow: inset 0 0 0 1px rgba(255,255,255,.05); }
.bezel.round .glass { border-radius: 50%; }
.bezel.rect .glass { border-radius: 30px; }
.hint { margin-top: 2px; max-width: 680px; text-align: center; color: #7d93ae; font-size: 12px; line-height: 1.5; }
.hint b { color: #b9cbe2; font-weight: 600; }
`;

const html = `<!doctype html>
<html lang="id">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>K-Maps Watch Lite — Pratinjau</title>
<style>${scopedCss}${EXTRA_CSS}</style>
</head>
<body>
<div class="stage">
  <div class="head">
    <h1><span>K-MAPS</span> Watch · Lite Wearable</h1>
    <p>Pratinjau tampilan HUD (emulasi di browser, bukan rekaman perangkat asli)</p>
  </div>
  <div class="watch-col">
    <div class="bezel round"><div class="crown"></div><div class="glass" id="slot-round"></div></div>
    <div class="watch-label">466 × 466 · Bulat (Watch GT 5)</div>
  </div>
  <div class="watch-col">
    <div class="bezel rect"><div class="crown"></div><div class="glass" id="slot-rect"></div></div>
    <div class="watch-label">408 × 480 · Kotak (Watch Fit)</div>
  </div>
  <div class="hint">Ketuk pil <b>K-MAPS</b> di atas untuk memilih 5 wajah jam: <b>Aurora</b>, <b>Senja</b>, <b>Hutan</b>, <b>Royal</b>, <b>Monokrom</b>. Ketuk <b>badge DEMO</b> untuk berganti profil Motor → Sepeda → Hiking. Ketuk <b>footer</b> untuk metrik/elevasi, <b>N</b> untuk kunci kompas, <b>+ / −</b> untuk zoom. Setelah ±12 dtk tanpa sentuhan layar meredup (mode hemat baterai) — ketuk untuk bangun.</div>
</div>
<script src="page-module.js"></script>
<script>
(function () {
  'use strict';
  var HML = ${JSON.stringify(hml)};
  var PAGE_JS = ${JSON.stringify(pageJs)};
  var CONFIG = ${JSON.stringify(cfg)};

  // Transformasi modul halaman -> badan fungsi (import dibuang, export default -> return)
  var BODY = PAGE_JS
    .replace(/import\\s*(?:\\{[^}]*\\}|[A-Za-z_$][\\w$]*)\\s*from\\s*['"][^'"]+['"];?/g, '')
    .replace(/export\\s+default\\s*/, 'return ');

  var TAG = { stack: 'div', div: 'div', text: 'span', canvas: 'canvas', input: 'button', image: 'img' };
  var watches = [];

  function makeWatch(slotId, g) {
    var slot = document.getElementById(slotId);
    var doc = new DOMParser().parseFromString(HML, 'application/xml');
    var rootHml = doc.documentElement;
    var bindings = [];
    var refs = {};
    var rootEl = convert(rootHml, slot, g, null);
    rootEl.classList.add('hml-abs');

    // rootEl adalah <div class="root watch-screen">; jadikan slot sebagai .watch-screen
    var wrap = document.createElement('div');
    wrap.className = 'watch-screen';
    wrap.style.width = g.w + 'px';
    wrap.style.height = g.h + 'px';
    rootEl.classList.remove('watch-screen');
    slot.appendChild(wrap);
    wrap.appendChild(rootEl);

    function evalExpr(expr, page) {
      var parts = expr.trim().split('.');
      var v = page;
      for (var i = 0; i < parts.length; i++) { if (v === null || v === undefined) return undefined; v = v[parts[i]]; }
      return v;
    }
    function fill(tpl, page) {
      return tpl.replace(/\\{\\{\\s*([\\w.]+)\\s*\\}\\}/g, function (m, k) {
        var v = evalExpr(k, page);
        return v === undefined || v === null ? '' : String(v);
      });
    }

    function convert(h, parentOut, g, parentTag) {
      if (h.nodeType === 3) {
        var raw = h.nodeValue;
        if (!raw || !raw.trim()) return null;
        var tn = document.createTextNode('');
        bindings.push({ kind: 'text', node: tn, tpl: raw });
        parentOut.appendChild(tn);
        return tn;
      }
      if (h.nodeType !== 1) return null;
      var tag = TAG[h.tagName] || 'div';
      var el = document.createElement(tag);
      var cond = h.getAttribute('if');
      var cls = h.getAttribute('class') || '';
      if (parentTag === 'stack') cls = (cls + ' hml-abs').trim();
      if (cls) el.className = cls;
      var st = h.getAttribute('style');
      if (st) bindings.push({ kind: 'style', el: el, tpl: st });
      if (cond) bindings.push({ kind: 'if', el: el, expr: cond.replace(/[{}]/g, '').trim() });
      if (tag === 'button') {
        var val = h.getAttribute('value') || '';
        bindings.push({ kind: 'value', el: el, tpl: val });
        if (!el.style) el.style.borderWidth = '0';
      }
      if (tag === 'img') {
        var src = h.getAttribute('src') || '';
        bindings.push({ kind: 'src', el: el, tpl: src });
        el.alt = '';
      }
      var click = h.getAttribute('onclick');
      if (click) {
        el.addEventListener('click', function (ev) {
          ev.stopPropagation();
          var page = el.__page || (el.__page = wrap.__page);
          if (page && typeof page[click] === 'function') page[click]();
          setTimeout(syncAll, 0);
        });
      }
      if (h.getAttribute('id')) refs[h.getAttribute('id')] = el;
      var kids = h.childNodes;
      for (var i = 0; i < kids.length; i++) convert(kids[i], el, g, h.tagName);
      parentOut.appendChild(el);
      return el;
    }
    // pindahkan rootEl ke wrap: convert menaruh di slot, jadi pindahkan setelah wrap dibuat
    // (lihat pemanggilan convert di atas; rootEl sudah berada di slot lalu dipindah ke wrap)

    var vib = [];
    var sent = [];
    var p2p = {
      version: 'preview', receiver: null,
      setPeerPkgName: function () {}, setPeerFingerPrint: function () {},
      registerReceiver: function (o) { this.receiver = o; if (o.onSuccess) o.onSuccess(); },
      unregisterReceiver: function () {},
      send: function (msg) { sent.push(msg.builder.description); }
    };
    function P2pClient() { return p2p; }
    function Message() { this.builder = null; }
    function Builder() { this.description = ''; this.setDescription = function (d) { this.description = d; }; }
    var device = { getInfo: function (o) { o.success({ windowWidth: g.w, windowHeight: g.h, screenShape: g.shape }); } };
    var brightness = { setKeepScreenOn: function () {} };
    var vibrator = { vibrate: function (o) { vib.push(o.mode); } };
    var memStore = {};
    var storage = {
      get: function (o) {
        var v = Object.prototype.hasOwnProperty.call(memStore, o.key) ? memStore[o.key] : (o['default'] !== undefined ? o['default'] : '');
        if (o.success) o.success(v);
      },
      set: function (o) {
        memStore[o.key] = String(o.value);
        if (o.success) o.success();
      }
    };
    var cfgCopy = JSON.parse(JSON.stringify(CONFIG));

    var def = window.__createKMapsPage(device, brightness, vibrator, storage, P2pClient, Message, Builder, cfgCopy);
    var page = {};
    Object.keys(def).forEach(function (k) { if (k === 'data') Object.assign(page, def.data); else page[k] = def[k]; });
    page.$refs = refs;
    page.$element = function (id) { return refs[id] || null; };
    wrap.__page = page;

    function syncAll() {
      for (var i = 0; i < bindings.length; i++) {
        var b = bindings[i];
        if (b.kind === 'text') {
          var t = fill(b.tpl, page);
          if (b.node.nodeValue !== t) b.node.nodeValue = t;
        } else if (b.kind === 'style') {
          var s = fill(b.tpl, page);
          if (b.el.getAttribute('style') !== s) b.el.setAttribute('style', s);
        } else if (b.kind === 'if') {
          var on = !!evalExpr(b.expr, page);
          var disp = on ? (b.el.tagName === 'SPAN' ? 'flex' : (b.el.tagName === 'BUTTON' ? 'flex' : (b.el.tagName === 'CANVAS' || b.el.tagName === 'IMG' ? 'block' : 'flex'))) : 'none';
          if (b.el.style.display !== disp) b.el.style.display = disp;
        } else if (b.kind === 'value') {
          var v = fill(b.tpl, page);
          if (b.el.textContent !== v) b.el.textContent = v;
        } else if (b.kind === 'src') {
          var srcV = fill(b.tpl, page) || '';
          if (srcV.indexOf('internal://') === 0 || !srcV) {
            if (b.el.getAttribute('src')) b.el.removeAttribute('src');
            b.el.style.background = '#0B1424';
          } else if (b.el.getAttribute('src') !== srcV) {
            b.el.setAttribute('src', srcV);
          }
        }
      }
      // sesuaikan resolusi canvas dengan ukuran style-nya
      ['mapCanvas', 'arrowCanvas', 'elevCanvas'].forEach(function (id) {
        var c = refs[id];
        if (!c) return;
        var w = Math.round(parseFloat(c.style.width) || 0);
        var h = Math.round(parseFloat(c.style.height) || 0);
        if (w > 0 && h > 0 && (c.width !== w || c.height !== h)) { c.width = w; c.height = h; }
      });
    }

    var entry = { page: page, geometry: g, vib: vib, sent: sent, p2p: p2p, sync: syncAll, refs: refs };
    watches.push(entry);

    syncAll();
    page.onInit();
    page.onReady();
    page.onShow();
    syncAll();
    setInterval(syncAll, 50);
    return entry;
  }

  window.__watches = watches;
  window.__send = function (idx, obj) {
    var w = watches[idx];
    if (!w || !w.p2p.receiver) return 'no receiver';
    w.p2p.receiver.onReceiveMessage({ message: JSON.stringify(obj) });
    return 'ok';
  };

  try {
    makeWatch('slot-round', { w: 466, h: 466, shape: 'circle' });
    makeWatch('slot-rect', { w: 408, h: 480, shape: 'rect' });
  } catch (err) {
    var pre = document.createElement('pre');
    pre.style.cssText = 'color:#FF616E;white-space:pre-wrap;padding:20px;width:100%;';
    pre.textContent = 'Gagal memuat pratinjau: ' + (err && err.stack ? err.stack : err);
    document.querySelector('.stage').appendChild(pre);
    throw err;
  }
})();
</script>
</body>
</html>
`;

const outDir = path.join(root, 'tools', 'preview');
fs.mkdirSync(outDir, { recursive: true });
const out = path.join(outDir, 'preview.html');
fs.writeFileSync(out, html, 'utf8');
const BODY_NODE = pageJs
  .replace(/import\s*(?:\{[^}]*\}|[A-Za-z_$][\w$]*)\s*from\s*['"][^'"]+['"];?/g, '')
  .replace(/export\s+default\s*/, 'return ');
const modJs = "// Dibangkitkan oleh tools/build-preview.mjs — jangan diedit manual.\nwindow.__createKMapsPage = function (device, brightness, vibrator, storage, P2pClient, Message, Builder, CONFIG) {\n  'use strict';\n" + BODY_NODE + "\n};\n";
fs.writeFileSync(path.join(outDir, 'page-module.js'), modJs, 'utf8');
console.log('preview.html: ' + html.length + ' bytes, CONFIG=' + JSON.stringify(cfg));
