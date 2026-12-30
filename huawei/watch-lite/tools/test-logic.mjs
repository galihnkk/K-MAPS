// Uji logika halaman K-Maps Watch Lite tanpa perangkat.
// Menjalankan file HASIL BUILD (index.js minimal) dengan modul sistem & canvas tiruan.
// Jalankan: node tools/test-logic.mjs
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const builtPath = path.join(root, 'entry', 'src', 'main', 'js', 'default', 'pages', 'index', 'index.js');
const source = fs.readFileSync(builtPath, 'utf8');

const body = source
  .replace(/import\s*(?:\{[^}]*\}|[A-Za-z_$][\w$]*)\s*from\s*['"][^'"]+['"];?/g, '')
  .replace(/export\s+default\s*/, 'return ');
if (/\bimport\b|\bexport\b/.test(body.replace(/'[^']*'|"[^"]*"/g, "''"))) {
  console.error('GAGAL: sisa kata kunci import/export setelah transformasi tes');
  process.exit(1);
}

let passed = 0, failed = 0;
function ok(cond, msg) {
  if (cond) { passed++; }
  else { failed++; console.error('  FAIL: ' + msg); }
}
function eq(a, b, msg) { ok(a === b, msg + ' (dapat ' + JSON.stringify(a) + ', harusnya ' + JSON.stringify(b) + ')'); }
function section(name) { console.log('- ' + name); }

// ---------- Clock & timer tiruan ----------
function makeClock(start) {
  const timers = new Map();
  let seq = 1;
  let now = start;
  return {
    get now() { return now; },
    setTimeout(fn, ms) { const id = seq++; timers.set(id, { at: now + (ms || 0), fn }); return id; },
    clearTimeout(id) { timers.delete(id); },
    advance(ms) {
      const target = now + ms;
      for (;;) {
        let pick = null;
        for (const [id, t] of timers) {
          if (t.at <= target && (!pick || t.at < pick.t.at || (t.at === pick.t.at && id < pick.id))) pick = { id, t };
        }
        if (!pick) break;
        timers.delete(pick.id);
        now = pick.t.at;
        pick.t.fn();
      }
      now = target;
    }
  };
}

function makeCtx(name, log) {
  const c = { fillStyle: '', strokeStyle: '', lineWidth: 1, lineCap: '', lineJoin: '' };
  ['fillRect', 'beginPath', 'moveTo', 'lineTo', 'stroke', 'fill', 'closePath', 'arc'].forEach(function (fn) {
    c[fn] = function () { log.push([name, fn, arguments.length]); };
  });
  return c;
}

function makePage(deviceInfo, initialStore) {
  const clock = makeClock(Date.UTC(2026, 11, 30, 10, 0, 0));
  const log = [];
  const vib = [];
  const screen = [];
  const sent = [];
  const store = initialStore || {};
  const storage = {
    get(o) {
      const v = Object.prototype.hasOwnProperty.call(store, o.key) ? store[o.key] : (o.default !== undefined ? o.default : '');
      if (o.success) o.success(v);
    },
    set(o) {
      store[o.key] = String(o.value);
      if (o.success) o.success();
    }
  };
  const p2p = {
    version: 'test', peerPkg: null, peerFp: null, receiver: null, unregistered: false,
    setPeerPkgName(v) { this.peerPkg = v; },
    setPeerFingerPrint(v) { this.peerFp = v; },
    registerReceiver(opts) { this.receiver = opts; this.receiver.onSuccess && this.receiver.onSuccess(); },
    unregisterReceiver() { this.unregistered = true; },
    send(msg) { sent.push(msg.builder.description); }
  };
  const device = { getInfo(o) { o.success(deviceInfo || { windowWidth: 466, windowHeight: 466, screenShape: 'circle' }); } };
  const brightness = { setKeepScreenOn(o) { screen.push(o.keepScreenOn); } };
  const vibrator = { vibrate(o) { vib.push(o.mode); } };
  function P2pClient() { return p2p; }
  function Message() { this.builder = null; }
  function Builder() {
    this.description = '';
    this.setDescription = function (d) { this.description = d; };
  }
  const CONFIG = { phonePkgName: 'id.kmaps.companion', phoneFingerprint: '', demoAfterMs: 3200 };

  let def;
  try {
    const factory = new Function('device', 'brightness', 'vibrator', 'storage', 'P2pClient', 'Message', 'Builder', 'CONFIG',
      "'use strict';\n" + body);
    def = factory(device, brightness, vibrator, storage, P2pClient, Message, Builder, CONFIG);
  } catch (err) {
    console.error('GAGAL memuat halaman: ' + err.message);
    process.exit(1);
  }
  const page = {};
  Object.keys(def).forEach(function (k) {
    if (k === 'data') Object.assign(page, def.data); else page[k] = def[k];
  });
  const refs = {};
  ['mapCanvas', 'arrowCanvas', 'elevCanvas'].forEach(function (id) {
    const ctx = makeCtx(id, log);
    refs[id] = { getContext: function () { return ctx; } };
  });
  page.$refs = refs;
  page.$element = function (id) { return refs[id] || null; };

  const env = {
    clock, log, vib, screen, sent, p2p, page, refs, store,
    advance(ms) { clock.advance(ms); },
    ops(name) { return log.filter(function (e) { return e[0] === name; }).length; },
    clearLog() { log.length = 0; }
  };
  return env;
}

const realDateNow = Date.now;
const realSetTimeout = globalThis.setTimeout;
const realClearTimeout = globalThis.clearTimeout;
let activeClock = null;
Date.now = function () { return activeClock ? activeClock.now : realDateNow(); };
globalThis.setTimeout = function (fn, ms) { return activeClock ? activeClock.setTimeout(fn, ms) : realSetTimeout(fn, ms); };
globalThis.clearTimeout = function (id) { if (activeClock) activeClock.clearTimeout(id); else realClearTimeout(id); };

// ---------- 1. Inisialisasi, Wear Engine, auto-demo ----------
section('Inisialisasi + Wear Engine + auto-demo 466x466');
{
  const e = makePage();
  activeClock = e.clock;
  e.page.onInit();
  e.page.onReady();
  e.advance(150);
  eq(e.p2p.peerPkg, 'id.kmaps.companion', 'package companion dikirim ke Wear Engine');
  ok(e.p2p.receiver && typeof e.p2p.receiver.onReceiveMessage === 'function', 'receiver Wear Engine terdaftar');
  eq(e.page.isDemo, false, 'belum demo sebelum 3.2s');
  eq(e.page.showBadge, true, 'badge menunggu tampil');
  eq(e.screen[0], true, 'layar tetap menyala saat mulai');
  ok(e.page.arrowMode === 'idle' || e.page.arrowMode === undefined, 'mode panah awal idle');
  e.advance(3300);
  eq(e.page.isDemo, true, 'demo otomatis mulai setelah ~3.2s');
  eq(e.page.showDemoMap, true, 'peta vektor demo aktif');
  eq(e.page.badgeText, 'DEMO MOTOR', 'badge demo motor');
  eq(e.page.streetName, 'Jl. Jend. Sudirman', 'jalan tujuan pertama (nextStreet)');
  ok(/^\d+ m$/.test(e.page.distTurn), 'jarak belokan terformat: ' + e.page.distTurn);
  ok(e.ops('mapCanvas') > 30, 'canvas peta menggambar puluhan operasi (' + e.ops('mapCanvas') + ')');
  ok(e.ops('arrowCanvas') > 0, 'canvas panah menggambar');
  e.advance(120);
  ok(e.ops('elevCanvas') > 0, 'profil elevasi digambar di footer');
  eq(e.page.showElevGraph, true, 'footer elevasi tampil default');
  eq(e.page.hasSpeedLimit, true, 'batas kecepatan motor tampil');
  eq(e.page.speedLimitText, '40', 'batas 40');
  e.page.onDestroy();
  ok(e.p2p.unregistered, 'onDestroy melepas receiver');
  eq(e.screen[e.screen.length - 1], false, 'onDestroy mematikan keep screen');
  ok(e.page.demoTimer === null, 'timer demo dibersihkan');
}

// ---------- 2. Siklus demo penuh (Motor) ----------
section('Siklus demo penuh: belokan, overspeed, tiba, ulang');
{
  const e = makePage();
  activeClock = e.clock;
  e.page.onInit();
  e.advance(3300);
  const turns = {};
  const streets = {};
  let sawOverspeed = false, sawSleep = false, sawVib = 0, arriveAt = -1, restartAt = -1, maxRemain = 0;
  const start = e.clock.now;
  for (let i = 0; i < 160; i++) {
    e.advance(500);
    const p = e.page;
    if (p.lastManeuver) turns[p.lastManeuver] = true;
    if (p.streetName) streets[p.streetName] = true;
    if (p.overspeed) sawOverspeed = true;
    if (p.isSleeping) sawSleep = true;
    if (p.isSleeping) e.page.wakeFromSleep();
    if (p.distTurn === 'Tiba' && arriveAt < 0) arriveAt = e.clock.now - start;
    if (arriveAt >= 0 && restartAt < 0 && p.distTurn !== 'Tiba' && p.isDemo) restartAt = e.clock.now - start;
    if (p.totalDistText.endsWith('km')) maxRemain++;
    sawVib = e.vib.length;
  }
  ok(turns['turn-right'] && turns['turn-left'] && turns['arrive'], 'semua jenis belokan muncul: ' + Object.keys(turns).join(','));
  ok(streets['Jl. Jend. Sudirman'] && streets['Jl. M.H. Thamrin'] && streets['Jl. Kebon Sirih'] && streets['Jl. Menteng Raya'], 'nama jalan berganti: ' + Object.keys(streets).join(' | '));
  ok(sawOverspeed, 'overspeed terdeteksi di motor');
  ok(maxRemain > 0, 'sisa jarak format km muncul');
  ok(sawVib > 0, 'getaran terjadi (' + sawVib + ')');
  ok(arriveAt > 0, 'tiba dalam siklus (' + arriveAt + ' ms)');
  ok(restartAt > arriveAt, 'demo mengulang setelah tiba (' + restartAt + ' ms)');
  ok(sawSleep, 'hemat baterai (sleep) aktif saat diam');
  // Cek tidak ada nilai "undefined"/"NaN" pada teks HUD
  const p = e.page;
  Object.keys(p).forEach(function (k) {
    if (typeof p[k] === 'string' && /undefined|NaN/.test(p[k])) { failed++; console.error('  FAIL: field ' + k + ' = ' + p[k]); }
  });
}

// ---------- 3. Badge tap: profil & footer elevasi ----------
section('Badge tap: Motor -> Sepeda -> Hiking -> Motor, footer');
{
  const e = makePage();
  activeClock = e.clock;
  e.page.onInit();
  e.advance(3300);
  const p = e.page;
  e.page.onBadgeTap();
  eq(p.badgeText, 'DEMO SEPEDA', 'profil sepeda');
  eq(p.showTrailHud, true, 'HUD trail tampil untuk sepeda');
  ok(p.paceLabel.indexOf('Sepeda') === 0, 'pace label sepeda: ' + p.paceLabel);
  eq(p.hasWaypoint, true, 'waypoint tampil');
  eq(p.wpName, 'Pos Puncak', 'nama waypoint');
  ok(/m$/.test(p.wpDistText), 'jarak waypoint: ' + p.wpDistText);
  eq(p.hasWpClimb, true, 'tanjakan waypoint');
  ok(p.wpClimbText.indexOf('Naik') === 0, 'teks tanjakan: ' + p.wpClimbText);
  eq(p.hasSpeedLimit, false, 'sepeda tanpa rambu kecepatan');
  ok(p.showElevGraph && !p.showRoadFooter, 'footer elevasi');
  ok(p.elevAheadText.indexOf('Naik') === 0, 'teks elevasi: ' + p.elevAheadText);
  p.toggleFooterMode();
  eq(p.showRoadFooter, true, 'tap footer -> metrik');
  eq(p.showElevGraph, false, 'grafik elevasi disembunyikan');
  p.toggleFooterMode();
  eq(p.showElevGraph, true, 'tap footer lagi -> elevasi');
  e.advance(100);
  ok(e.ops('elevCanvas') > 20, 'canvas elevasi menggambar bar');
  e.page.onBadgeTap();
  eq(p.badgeText, 'DEMO HIKING', 'profil hiking');
  ok(p.paceLabel.indexOf('Hiking') === 0 && p.paceLabel.indexOf('12:00/km') > 0, 'pace hiking: ' + p.paceLabel);
  eq(p.wpName, 'Pos 2', 'waypoint hiking');
  e.page.onBadgeTap();
  eq(p.badgeText, 'DEMO MOTOR', 'kembali ke motor');
  eq(p.showTrailHud, false, 'HUD trail hilang di motor');
}

// ---------- 4. Mode companion (live) ----------
section('Mode companion: telemetry, file peta, perintah, fallback');
{
  const e = makePage();
  activeClock = e.clock;
  e.page.onInit();
  e.advance(400);
  const p = e.page;
  const rec = function (data) { e.p2p.receiver.onReceiveMessage(data); };
  const base = {
    active: true, arrived: false, maneuver: 'turn-left', distanceToTurn: 200, turnProgress: 40,
    totalDistance: 5200, etaSeconds: 300, speedKmh: 42, speedLimit: 40, overspeed: true,
    streetName: 'Jl. Jend. Sudirman', nextStreet: 'Jl. Merdeka', vehicle: 'Motor', arrivalTime: '10:15',
    zoom: 16, heading: 90, northUp: false, trailMode: false, headingBack: false, offRoute: false,
    autoScreenOff: true, wakeAlert: false, nextWpName: '', nextWpDist: 0, nextWpClimb: 0,
    climbAhead: 12, descentAhead: 0, hasElevation: true,
    elevBins: [20, 1, 35, 2, 50, 2, 70, 3, 90, 4, 100, 4, 80, 3, 55, 2, 30, 1, 15, 1]
  };
  rec({ message: JSON.stringify(base) });
  eq(p.isDemo, false, 'payload companion menghentikan demo');
  eq(p.showDemoMap, false, 'peta canvas demo disembunyikan');
  eq(p.showBadge, false, 'badge demo hilang di mode live');
  eq(p.distTurn, '200 m', 'jarak belokan');
  eq(p.streetName, 'Jl. Merdeka', 'nama jalan berikutnya');
  eq(p.etaText, '5 mnt', 'ETA');
  eq(p.totalDistText, '5.2 km', 'sisa jarak');
  eq(p.speedText, '42 km/j', 'kecepatan');
  eq(p.overspeed, true, 'overspeed');
  eq(p.hasSpeedLimit, true, 'rambu tampil');
  eq(p.speedLimitText, '40', 'angka rambu');
  eq(p.arrowMode, 'road', 'mode panah jalan');
  eq(p.showElevGraph, true, 'elevasi dari companion');
  eq(p.elevAheadText, 'Naik 12 m', 'teks elevasi');
  eq(p.statusText, 'Motor • ETA 10:15', 'status line');
  eq(e.vib.length, 1, 'getar pertama overspeed langsung');
  e.advance(400);
  eq(e.vib.length, 2, 'overspeed memicu getar ganda');

  // File peta PNG dari companion
  rec({ isFileType: true, name: 'huawei_map_1.png' });
  eq(p.hasMap, true, 'file peta diterima');
  eq(p.mapSrc, 'internal://app/huawei_map_1.png', 'path internal peta');
  rec({ isFileType: true, name: 'internal://app/huawei_map_0.png' });
  eq(p.mapSrc, 'internal://app/huawei_map_0.png', 'path internal tidak digandakan');

  // Perintah zoom & kompas
  p.zoomIn();
  p.zoomIn();
  p.zoomIn();
  p.zoomOut();
  eq(e.sent[0], '{"cmd":"zoom","zoom":17}', 'perintah zoom 17');
  eq(e.sent[e.sent.length - 1], '{"cmd":"zoom","zoom":17}', 'zoom dibatasi 18');
  p.toggleCompassLock();
  ok(e.sent[e.sent.length - 1] === '{"cmd":"toggleCompass"}', 'perintah toggleCompass');
  eq(p.northUpLocked, true, 'kunci utara aktif lokal');
  ok(p.compassBorder === '#FFC24B', 'border kompas amber saat terkunci');

  // Pembaruan payload mereset kompas sesuai companion
  rec(JSON.stringify(base));
  eq(p.northUpLocked, false, 'northUp mengikuti payload');
  eq(p.hasMap, true, 'peta PNG tetap');

  // Trail / hiking
  const trail = Object.assign({}, base, {
    vehicle: 'Hiking', trailMode: true, speedKmh: 5, speedLimit: 0, overspeed: false,
    paceText: '12:00/km', nextWpName: 'Pos 2', nextWpDist: 1500, nextWpClimb: 64, etaSeconds: 3600
  });
  rec({ message: JSON.stringify(trail) });
  eq(p.showTrailHud, true, 'HUD trail live');
  eq(p.paceLabel, 'Hiking 12:00/km', 'pace hiking live');
  eq(p.wpName, 'Pos 2', 'waypoint live');
  eq(p.wpDistText, '1.5 km', 'jarak waypoint live');
  eq(p.wpClimbText, 'Naik 64 m', 'tanjakan live');
  eq(p.hasSpeedLimit, false, 'tanpa rambu saat trail');
  eq(p.etaText, '1j 0m', 'ETA >= 1 jam');
  eq(p.arrowMode, 'trail', 'mode panah trail');

  // Off-route
  const off = Object.assign({}, base, { active: true, offRoute: true, offRouteDist: 35, autoScreenOff: false });
  rec(JSON.stringify(off));
  eq(p.distTurn, 'Keluar Jalur', 'judul keluar jalur');
  eq(p.streetName, 'Kembali 35 m ke rute', 'arah kembali ke rute');
  eq(p.arrowMode, 'off', 'mode panah off');
  eq(p.showElevGraph, false, 'elevasi disembunyikan saat off-route');
  eq(p.showRoadFooter, true, 'footer metrik saat off-route');
  ok(p.statusColor === '#FF616E', 'status coral saat off-route');

  // Heading back
  const hb = Object.assign({}, base, { headingBack: true, nextStreet: 'Heading back', descentAhead: 40, climbAhead: 5 });
  rec(JSON.stringify(hb));
  eq(p.distTurn, 'Balik arah', 'banner balik arah');
  eq(p.streetName, 'Kembali ke titik awal', 'teks balik arah');
  eq(p.arrowMode, 'road', 'mode panah jalan saat heading back');
  eq(p.elevAheadText, 'Turun 40 m', 'teks turun saat heading back');

  // Tiba
  const arrive = Object.assign({}, base, { active: false, arrived: true, maneuver: 'arrive', nextStreet: 'Taman Menteng', arrivalTime: '10:16' });
  rec(JSON.stringify(arrive));
  eq(p.distTurn, 'Tiba', 'judul tiba');
  eq(p.streetName, 'Taman Menteng', 'nama tujuan');
  eq(p.totalDistText, '0 m', 'sisa 0 m');
  eq(p.hasSpeedLimit, false, 'rambu hilang saat tiba');
  eq(p.showTrailHud, false, 'trail hilang saat tiba');
  eq(p.showRoadFooter, true, 'footer metrik saat tiba');
  eq(p.showElevGraph, false, 'elevasi hilang saat tiba');
  ok(p.statusText.indexOf('Tiba 10:16') > 0, 'status tiba: ' + p.statusText);

  // Tidak aktif -> badge COBA DEMO -> tap mulai demo
  rec(JSON.stringify({ active: false, vehicle: 'Motor', speedKmh: 0 }));
  eq(p.distTurn, 'Siap', 'status siap');
  eq(p.streetName, 'Pilih tujuan di HP', 'arahan saat idle');
  eq(p.showBadge, true, 'badge coba demo tampil');
  eq(p.badgeText, 'COBA DEMO', 'teks badge');
  eq(p.hasSpeedLimit, false, 'tanpa rambu saat idle');
  eq(p.arrowMode, 'idle', 'panah idle');
  p.onBadgeTap();
  eq(p.isDemo, true, 'tap badge memulai demo');
  eq(p.showBadge, true, 'badge demo tampil');
  eq(p.badgeText, 'DEMO MOTOR', 'mulai dari motor');
}

// ---------- 5. Auto screen-off & wake alert ----------
section('Hemat baterai live: tidur 12 dtk, bangun saat wakeAlert');
{
  const e = makePage();
  activeClock = e.clock;
  e.page.onInit();
  e.advance(400);
  const p = e.page;
  const nav = {
    active: true, maneuver: 'straight', distanceToTurn: 300, turnProgress: 50, totalDistance: 900,
    etaSeconds: 90, speedKmh: 30, speedLimit: 0, overspeed: false, streetName: 'Jl. Thamrin',
    nextStreet: 'Jl. Thamrin', vehicle: 'Motor', arrivalTime: '10:05', zoom: 16, northUp: false,
    trailMode: false, autoScreenOff: true, wakeAlert: false, hasElevation: false, elevBins: []
  };
  const rec = function (o) { e.p2p.receiver.onReceiveMessage(JSON.stringify(o)); };
  rec(nav);
  eq(p.isSleeping, false, 'terjaga di awal');
  eq(p.showRoadFooter, true, 'metrik tanpa data elevasi');
  e.advance(5000);
  rec(nav);
  eq(p.isSleeping, false, 'masih terjaga < 12 dtk');
  e.advance(8000);
  rec(nav);
  eq(p.isSleeping, true, 'tidur setelah > 12 dtk tanpa sentuhan');
  eq(p.keepScreenOn, undefined, 'properti tak terpakai tidak bocor');
  e.advance(1000);
  rec(Object.assign({}, nav, { wakeAlert: true }));
  eq(p.isSleeping, false, 'wakeAlert membangunkan');
  ok(e.vib.length >= 1, 'getar saat bangun oleh wakeAlert');
  e.advance(1000);
  rec(Object.assign({}, nav, { autoScreenOff: false }));
  e.advance(20000);
  rec(Object.assign({}, nav, { autoScreenOff: false }));
  eq(p.isSleeping, false, 'autoScreenOff=false tidak pernah tidur');
  p.setSleepMode(true);
  eq(p.isSleeping, true, 'bisa tidur manual');
  p.onShow();
  eq(p.isSleeping, false, 'onShow membangunkan');
  e.page.onDestroy();
}

// ---------- 6. Geometri kotak 408x480 ----------
section('Geometri kotak 408x480 (Watch Fit / layar kotak)');
{
  const e = makePage({ windowWidth: 408, windowHeight: 480, screenShape: 'rect' });
  activeClock = e.clock;
  e.page.onInit();
  const p = e.page;
  eq(p.scrW, '408px', 'lebar 408');
  eq(p.scrH, '480px', 'tinggi 480');
  eq(p.topH, '100px', 'tinggi top band kotak');
  eq(p.botTop, '384px', 'awal bottom band kotak');
  eq(p.footW, '384px', 'lebar footer kotak');
  eq(p.footLeft, '12px', 'kiri footer kotak');
  eq(p.compassLeft, '350px', 'posisi kompas kotak');
  eq(p.zoomLeft, '352px', 'posisi zoom kotak');
  const num = function (s) { return parseFloat(s); };
  ok(num(p.zoomTop2) + num(p.zoomS) <= num(p.botTop), 'tombol zoom tidak menabrak footer');
  ok(num(p.trailTop) + num(p.trailH) <= num(p.botTop), 'panel trail tidak menabrak footer');
  ok(num(p.midY) + num(p.signS) <= num(p.botTop), 'rambu tidak menabrak footer');
  ok(num(p.rowTop) + num(p.rowH) <= num(p.barTop), 'baris belokan di atas progress bar');
  ok(num(p.barTop) + num(p.barH) <= num(p.topH), 'progress bar di dalam top band');
  // Panel pemilih wajah jam di layar kotak
  p.openFacePicker();
  eq(p.fpOpen, true, 'panel wajah bisa dibuka di layar kotak');
  ok(num(p.fpLeft) >= 0 && num(p.fpLeft) + num(p.fpW) <= 408, 'panel wajah horizontal di dalam layar kotak');
  ok(num(p.fpTop) >= 0 && num(p.fpTop) + num(p.fpH) <= 480, 'panel wajah vertikal di dalam layar kotak');
  ok(num(p.fpRowTop0) >= num(p.fpSubTop) + num(p.fpSubH), 'baris pertama di bawah judul panel');
  ok(num(p.fpRowTop4) + num(p.fpRowH) <= num(p.fpH), 'baris kelima di dalam panel kotak');
  ok(num(p.fpRowPad) * 2 + num(p.fpRowW) === num(p.fpW), 'lebar baris pas di dalam panel kotak');
  p.closeFacePicker();
  eq(p.fpOpen, false, 'panel wajah bisa ditutup di layar kotak');
  eq(p.fp4State, '', 'baris Monokrom tidak aktif secara default');
  e.advance(3300);
  eq(p.isDemo, true, 'demo jalan di layar kotak');
  ok(e.ops('mapCanvas') > 20, 'peta kotak menggambar');
  e.page.onBadgeTap();
  e.advance(1000);
  eq(p.badgeText, 'DEMO SEPEDA', 'profil trail di layar kotak');
  e.page.onBadgeTap();
  eq(p.badgeText, 'DEMO HIKING', 'hiking di layar kotak');
  e.advance(120);
  ok(e.ops('elevCanvas') > 0, 'elevasi kotak menggambar');
  Object.keys(p).forEach(function (k) {
    if (typeof p[k] === 'string' && /undefined|NaN/.test(p[k])) { failed++; console.error('  FAIL: field kotak ' + k + ' = ' + p[k]); }
  });
  e.page.onDestroy();
}

// ---------- 7. Semua mode panah & format ----------
section('Semua glyph panah + format jarak/ETA');
{
  const e = makePage();
  activeClock = e.clock;
  e.page.onInit();
  e.advance(3300);
  const p = e.page;
  const modes = ['straight', 'turn-left', 'turn-right', 'sharp-left', 'sharp-right', 'slight-left', 'slight-right',
    'keep-left', 'keep-right', 'fork-left', 'fork-right', 'merge-left', 'merge-right', 'ramp-left', 'ramp-right',
    'uturn', 'u-turn', 'roundabout', 'rotary', 'arrive', 'idle', 'maneuver-aneh'];
  modes.forEach(function (m) {
    e.clearLog();
    p.lastManeuver = m;
    p.drawManeuverArrow();
    ok(e.ops('arrowCanvas') > 3, 'panah ' + m + ' menggambar');
  });
  const base = { active: true, maneuver: 'straight', distanceToTurn: 50, turnProgress: 10, totalDistance: 950, etaSeconds: 45, speedKmh: 20, streetName: 'A', nextStreet: 'B', vehicle: 'Motor' };
  p.applyNavPayload(base, false);
  eq(p.distTurn, '50 m', 'format 50 m');
  eq(p.etaText, '45 dtk', 'format ETA detik');
  p.applyNavPayload(Object.assign({}, base, { distanceToTurn: 950, totalDistance: 1234, etaSeconds: 5000 }), false);
  eq(p.distTurn, '950 m', 'format 950 m');
  eq(p.totalDistText, '1.2 km', 'format 1.2 km');
  eq(p.etaText, '1j 23m', 'format ETA jam');
  p.applyNavPayload(Object.assign({}, base, { distanceToTurn: 0, totalDistance: 0, etaSeconds: 0 }), false);
  eq(p.distTurn, '0 m', 'format 0 m');
  eq(p.totalDistText, '0 m', 'sisa 0 m');
  eq(p.etaText, '--', 'ETA kosong');
  p.applyNavPayload(null, false);
  ok(true, 'payload null aman');
  p.toggleCompassLock();
  eq(p.northUpLocked, true, 'kompas toggle di demo');
  ok(p.statusText.indexOf('utara') > 0, 'status kompas: ' + p.statusText);
  e.page.onDestroy();
}

// ---------- 8. 5 wajah jam: pemilih, warna, penyimpanan, auto-tutup ----------
section('5 wajah jam: pemilih, tema, penyimpanan, auto-tutup 12 dtk');
{
  const shared = {};
  const e = makePage(undefined, shared);
  activeClock = e.clock;
  e.page.onInit();
  const p = e.page;
  eq(p.faceIdx, 0, 'wajah default Aurora');
  eq(p.bandColor, '#070D18', 'warna band Aurora');
  eq(p.brandColor, '#2EE6C5', 'aksen Aurora');
  eq(p.fp0State, 'AKTIF', 'baris Aurora aktif');
  eq(p.fp1State, '', 'baris Senja belum aktif');
  eq(p.fp0Dot, '#2EE6C5', 'titik warna Aurora');
  eq(p.fp4Dot, '#F4F6F8', 'titik warna Monokrom');
  eq(p.fpOpen, false, 'panel wajah awalnya tertutup');
  eq(shared['kmaps.face'], undefined, 'belum ada pilihan tersimpan');
  e.advance(3300);
  eq(p.isDemo, true, 'demo mulai sebelum buka panel');
  p.openFacePicker();
  eq(p.fpOpen, true, 'panel wajah terbuka lewat pil K-MAPS');
  eq(p.isSleeping, false, 'membuka panel tidak menidurkan layar');
  const vibBefore = e.vib.length;
  p.pickFace1();
  eq(p.faceIdx, 1, 'pilih Senja');
  eq(p.fpOpen, false, 'panel tertutup setelah memilih');
  eq(p.brandColor, '#FF8A5B', 'aksen Senja');
  eq(p.bandColor, '#150B12', 'band Senja');
  eq(p.mapBg, '#1B0F18', 'latar peta Senja');
  eq(p.bgColor, '#150B12', 'latar root Senja');
  eq(p.btnBg, '#2A1522', 'tombol Senja');
  eq(p.trackColor, '#2E1828', 'track progres Senja');
  eq(p.dividerColor, '#FF4D6D', 'divider Senja saat overspeed awal demo');
  eq(p.etaColor, '#FF8A5B', 'ETA Senja');
  eq(p.badgeBg, '#3A1B2A', 'badge demo Senja');
  eq(p.badgeBorder, '#8A3F58', 'border badge demo Senja');
  eq(p.badgeFg, '#FF8A5B', 'teks badge demo Senja');
  eq(p.fp1State, 'AKTIF', 'baris Senja aktif');
  eq(p.fp0State, '', 'baris Aurora tidak aktif');
  eq(p.fp1Bg, '#432033', 'baris aktif memakai rowOn');
  eq(p.fp0Bg, '#301725', 'baris lain memakai rowBg');
  eq(p.fp1Border, '#FF8A5B', 'border baris aktif = aksen');
  eq(p.fp0Border, '#4A2739', 'border baris lain = panel');
  eq(p.panelBg, '#24101C', 'panel Senja');
  eq(p.backdropColor, 'rgba(4,7,12,0.88)', 'backdrop netral panel');
  eq(p.sleepTitleColor, '#5A2338', 'judul tidur Senja');
  eq(p.sleepSubColor, '#7A3148', 'sub tidur Senja');
  eq(p.statusText, 'Wajah Senja', 'status wajah Senja');
  eq(shared['kmaps.face'], '1', 'pilihan Senja tersimpan');
  eq(e.vib.length, vibBefore + 1, 'getar saat memilih wajah');
  eq(p.isDemo, true, 'demo tetap berjalan setelah ganti wajah');
  eq(p.badgeText, 'DEMO MOTOR', 'badge demo tidak hilang');
  p.applyNavPayload(p.buildDemoPayload(e.clock.now, { label: 'Motor', speed: 44, limit: 40, scale: 4, trail: false, wp: '', climb: 0, pace: '' }), true);
  eq(p.badgeBg, '#3A1B2A', 'tick demo mempertahankan badge Senja');
  eq(p.brandColor, '#FF8A5B', 'tick demo tidak mereset tema');
  e.clearLog();
  p.drawDemoMap();
  ok(e.ops('mapCanvas') > 20, 'peta demo digambar ulang dengan tema Senja');
  e.advance(100);
  ok(e.ops('elevCanvas') > 0, 'profil elevasi digambar ulang dengan tema Senja');

  // Tema Hutan, Royal, Monokrom
  p.openFacePicker();
  p.pickFace2();
  eq(p.faceIdx, 2, 'pilih Hutan');
  eq(p.brandColor, '#34D399', 'aksen Hutan');
  eq(p.bandColor, '#05130E', 'band Hutan');
  eq(p.mapBg, '#081A13', 'peta Hutan');
  eq(p.btnBg, '#0B2119', 'tombol Hutan');
  eq(p.fp2State, 'AKTIF', 'baris Hutan aktif');
  eq(p.fp1State, '', 'baris Senja nonaktif');
  eq(p.statusText, 'Wajah Hutan', 'status Hutan');
  eq(shared['kmaps.face'], '2', 'pilihan Hutan tersimpan');
  p.openFacePicker();
  p.pickFace3();
  eq(p.faceIdx, 3, 'pilih Royal');
  eq(p.brandColor, '#8B7CFF', 'aksen Royal');
  eq(p.bandColor, '#0A091D', 'band Royal');
  eq(p.mapBg, '#0F0D28', 'peta Royal');
  eq(p.fp3State, 'AKTIF', 'baris Royal aktif');
  eq(p.statusText, 'Wajah Royal', 'status Royal');
  p.openFacePicker();
  p.pickFace4();
  eq(p.faceIdx, 4, 'pilih Monokrom');
  eq(p.brandColor, '#F4F6F8', 'aksen Monokrom');
  eq(p.bandColor, '#05080C', 'band Monokrom');
  eq(p.fp4State, 'AKTIF', 'baris Monokrom aktif');
  eq(p.statusText, 'Wajah Monokrom', 'status Monokrom');
  eq(shared['kmaps.face'], '4', 'pilihan Monokrom tersimpan');

  // Recolor saat live overspeed di Monokrom lalu kembali ke Aurora
  p.applyNavPayload({
    active: true, maneuver: 'straight', distanceToTurn: 80, turnProgress: 50, totalDistance: 800,
    etaSeconds: 60, speedKmh: 55, speedLimit: 40, overspeed: true, streetName: 'Jl. Thamrin',
    nextStreet: 'Jl. Merdeka', vehicle: 'Motor', arrivalTime: '10:10', zoom: 16, northUp: false,
    trailMode: false, headingBack: false, offRoute: false, autoScreenOff: true, wakeAlert: false,
    hasElevation: false, elevBins: []
  }, false);
  eq(p.isDemo, false, 'payload live menghentikan demo');
  eq(p.hasSpeedLimit, true, 'rambu live tampil');
  eq(p.overspeed, true, 'overspeed live');
  eq(p.speedSignBg, '#AEB7C2', 'latar rambu overspeed Monokrom');
  eq(p.speedSignRing, '#D9DEE5', 'cincin rambu overspeed Monokrom');
  eq(p.speedSignFg, '#05080C', 'teks rambu overspeed Monokrom');
  eq(p.speedColor, '#AEB7C2', 'laju overspeed Monokrom');
  eq(p.dividerColor, '#AEB7C2', 'divider overspeed Monokrom');
  p.openFacePicker();
  p.pickFace0();
  eq(p.faceIdx, 0, 'pilih Aurora lagi');
  eq(p.brandColor, '#2EE6C5', 'aksen Aurora kembali');
  eq(p.speedSignBg, '#FF616E', 'rambu overspeed Aurora coral saat recolor');
  eq(p.speedSignRing, '#FFD7DB', 'cincin rambu overspeed Aurora');
  eq(p.speedSignFg, '#0A121F', 'teks rambu Aurora gelap');
  eq(p.speedColor, '#FF616E', 'laju overspeed Aurora coral');
  eq(p.dividerColor, '#FF616E', 'divider overspeed Aurora coral');
  eq(p.statusText, 'Wajah Aurora', 'status Aurora');
  eq(shared['kmaps.face'], '0', 'pilihan Aurora tersimpan');
  e.page.onDestroy();
}
{
  // Pemulihan dari storage saat halaman dibuka ulang
  const store = { 'kmaps.face': '2' };
  const e2 = makePage(undefined, store);
  activeClock = e2.clock;
  e2.page.onInit();
  const p2 = e2.page;
  eq(p2.faceIdx, 2, 'pilihan tersimpan dipulihkan saat buka ulang');
  eq(p2.brandColor, '#34D399', 'warna Hutan dipulihkan');
  eq(p2.fp2State, 'AKTIF', 'baris aktif dipulihkan');
  eq(p2.statusText, 'Menyiapkan...', 'pemulihan senyap tidak menimpa status');
  e2.advance(3300);
  eq(p2.badgeText, 'DEMO MOTOR', 'demo setelah pemulihan');
  eq(p2.badgeBg, '#0E2E22', 'badge demo memakai palet Hutan');
  eq(p2.brandColor, '#34D399', 'demo mempertahankan Hutan');
  e2.page.onDestroy();

  const w = makePage(undefined, { 'kmaps.face': { value: '3' } });
  activeClock = w.clock; w.page.onInit();
  eq(w.page.faceIdx, 3, 'format {value} dari storage diterima');
  eq(w.page.brandColor, '#8B7CFF', 'Royal dari {value}');
  w.page.onDestroy();

  const bad = makePage(undefined, { 'kmaps.face': '99' });
  activeClock = bad.clock; bad.page.onInit();
  eq(bad.page.faceIdx, 0, 'nilai tidak valid fallback ke Aurora');
  eq(bad.page.brandColor, '#2EE6C5', 'warna fallback Aurora');
  bad.page.onDestroy();

  const bad2 = makePage(undefined, { 'kmaps.face': 'abc' });
  activeClock = bad2.clock; bad2.page.onInit();
  eq(bad2.page.faceIdx, 0, 'nilai bukan angka fallback ke Aurora');
  bad2.page.onDestroy();
}
{
  // Panel terbuka menunda tidur; auto-tutup + tidur setelah > 12 dtk; tutup manual reset timer
  const e = makePage();
  activeClock = e.clock;
  e.page.onInit();
  const p = e.page;
  e.advance(3300);
  p.openFacePicker();
  eq(p.fpOpen, true, 'panel terbuka');
  e.advance(11000);
  eq(p.fpOpen, true, 'panel tetap terbuka setelah 11 dtk');
  eq(p.isSleeping, false, 'tidur ditunda selama panel terbuka');
  eq(p.brandColor, '#2EE6C5', 'wajah tidak berubah saat panel terbuka');
  e.advance(1500);
  eq(p.fpOpen, true, 'panel masih terbuka tepat 12 dtk setelah dibuka');
  eq(p.isSleeping, false, 'belum tidur pada batas 12 dtk');
  e.advance(1000);
  eq(p.fpOpen, false, 'panel menutup sendiri setelah lewat 12 dtk');
  eq(p.isSleeping, true, 'layar tidur setelah panel menutup sendiri');
  p.wakeFromSleep();
  eq(p.isSleeping, false, 'ketuk membangunkan');
  eq(p.fpOpen, false, 'panel tetap tertutup setelah bangun');

  p.openFacePicker();
  e.advance(3000);
  p.closeFacePicker();
  eq(p.fpOpen, false, 'panel bisa ditutup dengan ketuk latar');
  e.advance(11000);
  eq(p.isSleeping, false, 'menutup manual mereset hitungan 12 dtk');
  e.advance(2000);
  eq(p.isSleeping, true, 'tidur 12 dtk setelah panel ditutup');
  e.page.onDestroy();

  const e2 = makePage();
  activeClock = e2.clock;
  e2.page.onInit();
  const p2 = e2.page;
  e2.advance(3300);
  p2.setSleepMode(true);
  eq(p2.isSleeping, true, 'masuk tirai tidur');
  p2.openFacePicker();
  eq(p2.isSleeping, false, 'membuka panel dari tirai tidur membangunkan layar');
  eq(p2.fpOpen, true, 'panel terbuka setelah bangun');
  p2.pickFace4();
  eq(p2.faceIdx, 4, 'pilih wajah setelah bangun');
  eq(p2.fpOpen, false, 'panel tertutup setelah memilih dari bangun');
  e2.page.onDestroy();
}

Date.now = realDateNow;
globalThis.setTimeout = realSetTimeout;
globalThis.clearTimeout = realClearTimeout;

console.log('');
console.log('HASIL: ' + passed + ' lulus, ' + failed + ' gagal');
if (failed > 0) process.exit(1);
