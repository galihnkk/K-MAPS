import device from '@system.device'
import brightness from '@system.brightness'
import vibrator from '@system.vibrator'
import storage from '@system.storage'
import { P2pClient, Message, Builder } from '../../common/wearengine'
import CONFIG from '../../common/kmaps-config'

// ============================================================
// K-Maps Watch — Lite Wearable (Huawei Watch GT / Fit / Watch D)
// 5 wajah jam (tema): Aurora, Senja, Hutan, Royal, Monokrom.
// Basis protokol companion: open source.
// ============================================================

// Palet padat: 35 warna hex per wajah (tanpa '#') dalam urutan PK.
// 14 warna inti + 11 warna UI + 10 warna peta.
var PK = ('accent band mapBg cyan blue text street muted amber coral border track divider dark ' +
  'btn dBg dBd iBg s1 s2 pBg pBd rBg rOn alert ' +
  'river park grid casing arterial road done startDot destIn halo').split(' ');
var TH = [
  ['Aurora',
    '2EE6C5 070D18 0B1424 22D3EE 38BDF8 F4F9FF A9C1DE 9DB2CC FFC24B FF616E 2A4566 1A2C44 152840 0A121F ' +
    '0E1A2C 102B3A 2A6F6A 0E1A2C 1C4B5A 244456 0C192B 2A4566 11233A 173550 FFD7DB ' +
    '102A47 0F2B2A 15243A 081120 223752 263E5B 1D5E86 10B981 FFE4E8 123249'],
  ['Senja',
    'FF8A5B 150B12 1B0F18 FFB86B FF5D8F FFF4EC E3BDB4 C49B9A FFD166 FF4D6D 4A2739 2E1828 3A1E2E 1A0B12 ' +
    '2A1522 3A1B2A 8A3F58 2A1522 5A2338 7A3148 24101C 4A2739 301725 432033 FFD1D9 ' +
    '2A1A3D 1E2A20 2A1A27 120811 3D2334 4A2A3B 8A4630 7EE0A1 FFF0F3 4A1F2D'],
  ['Hutan',
    '34D399 05130E 081A13 A3E635 5EEAD4 F0FDF4 A7D7C1 86B8A1 FDE047 FB7185 1F4A3A 0F2A20 143527 04100B ' +
    '0B2119 0E2E22 237A55 0B2119 14503B 1B6349 081B14 1F4A3A 0E281E 15392B FFE4E6 ' +
    '0C3240 11351F 11291F 03100B 1D3B2D 254A38 176B52 FBBF24 FFF1F2 123D2C'],
  ['Royal',
    '8B7CFF 0A091D 0F0D28 60A5FA C4B5FD F5F3FF C4BDE8 A59FD0 FBBF24 FB7185 37326B 1D1A46 241F55 0A091D ' +
    '15123A 1B1648 5B4BD6 15123A 2E2780 3D33A8 141132 37326B 1C1845 28205E FFE4E6 ' +
    '181B52 141F46 1D1B45 08071A 2D2A63 393478 4F46B5 34D399 FFF1F2 2B2470'],
  ['Monokrom',
    'F4F6F8 05080C 0B0F14 C9CFD6 E1E5EA F8FAFC B4BCC6 929BA6 D5DBE2 AEB7C2 2A3441 1A212B 151B23 05080C ' +
    '0E141B 121A23 556474 0E141B 28323E 394554 0B1016 334150 121922 1D2733 D9DEE5 ' +
    '141E29 182028 141C25 03060A 222D3A 2B3847 5A6B7D C9CFD6 05080C 2A3644']
];

function pal(i) {
  var t = TH[i] || TH[0], a = t[1].split(' '), o = {};
  for (var j = 0; j < PK.length; j++) o[PK[j]] = '#' + a[j];
  return o;
}
function ac(i) { return '#' + TH[i][1].slice(0, 6); }

var C = pal(0);

function pad2(n) { return n < 10 ? '0' + n : '' + n; }

function fmtDist(m) {
  if (m === null || m === undefined || isNaN(m)) return '--';
  m = Math.max(0, Math.round(m));
  if (m >= 1000) return (m / 1000).toFixed(1) + ' km';
  if (m >= 100) return (Math.round(m / 10) * 10) + ' m';
  return m + ' m';
}

function fmtEta(sec) {
  if (!sec || isNaN(sec) || sec <= 0) return '--';
  if (sec < 60) return Math.max(1, Math.round(sec)) + ' dtk';
  var mins = Math.max(1, Math.round(sec / 60));
  if (mins >= 60) return Math.floor(mins / 60) + 'j ' + (mins % 60) + 'm';
  return mins + ' mnt';
}

function clockAfter(sec) {
  var d = new Date(Date.now() + Math.max(0, sec) * 1000);
  return pad2(d.getHours()) + ':' + pad2(d.getMinutes());
}

function clamp(v, lo, hi) { return v < lo ? lo : (v > hi ? hi : v); }

// ---------- Rute demo (world meter; +x timur, +y selatan) ----------
var LEGS = [
  { a: [0, 420], b: [0, 60], street: 'Jl. Asia Afrika', turn: 'turn-right', next: 'Jl. Jend. Sudirman' },
  { a: [0, 60], b: [520, 60], street: 'Jl. Jend. Sudirman', turn: 'turn-left', next: 'Jl. M.H. Thamrin' },
  { a: [520, 60], b: [520, -460], street: 'Jl. M.H. Thamrin', turn: 'turn-right', next: 'Jl. Kebon Sirih' },
  { a: [520, -460], b: [900, -460], street: 'Jl. Kebon Sirih', turn: 'turn-left', next: 'Jl. Menteng Raya' },
  { a: [900, -460], b: [900, -820], street: 'Jl. Menteng Raya', turn: 'arrive', next: 'Tujuan' }
];
var LEG_START = [], LEG_LEN = [], ROUTE_PTS = [], ROUTE_CUM = [], TOTAL_LEN = 0;
(function initRoute() {
  ROUTE_PTS.push(LEGS[0].a);
  for (var i = 0; i < LEGS.length; i++) {
    var dx = LEGS[i].b[0] - LEGS[i].a[0];
    var dy = LEGS[i].b[1] - LEGS[i].a[1];
    var len = Math.sqrt(dx * dx + dy * dy);
    LEG_START.push(TOTAL_LEN);
    LEG_LEN.push(len);
    TOTAL_LEN += len;
    ROUTE_PTS.push(LEGS[i].b);
    ROUTE_CUM.push(TOTAL_LEN);
  }
})();

var PROFILES = [
  { key: 'MOTOR', label: 'Motor', speed: 44, limit: 40, scale: 4, trail: false, wp: '', climb: 0, pace: '' },
  { key: 'SEPEDA', label: 'Sepeda', speed: 23, limit: 0, scale: 3, trail: true, wp: 'Pos Puncak', climb: 86, pace: '' },
  { key: 'HIKING', label: 'Hiking', speed: 5, limit: 0, scale: 8, trail: true, wp: 'Pos 2', climb: 64, pace: '12:00/km' }
];

var DEMO_BINS = [
  22, 1, 30, 1, 42, 2, 55, 2, 68, 2, 80, 3, 92, 4, 100, 4,
  86, 3, 72, 2, 58, 1, 46, 1, 34, 1, 26, 1, 18, 1, 12, 1
];

// Jaringan jalan demo untuk peta vektor K-Maps
var RIVER = [
  [-700, -250], [-460, -520], [-240, -470], [-20, -650], [220, -600], [430, -780],
  [680, -750], [900, -950], [1260, -910], [1760, -1200], [1760, -1700], [1100, -1420],
  [800, -1230], [580, -1280], [380, -1080], [160, -1080], [40, -940], [-180, -980],
  [-360, -790], [-560, -760], [-760, -560]
];
var PARKS = [
  [210, -360, 420, -230], [640, -300, 800, -160],
  [-380, -120, -220, 20], [1080, -760, 1280, -600]
];
var MAJOR = [
  [260, -1200, 260, 900], [1160, -1200, 1160, 900],
  [-300, 300, 1500, 300], [-300, -1020, 1500, -1020], [760, 300, 760, -900]
];

function polyDemo(rect) {
  return [[rect[0], rect[1]], [rect[2], rect[1]], [rect[2], rect[3]], [rect[0], rect[3]]];
}

export default {
  data: {
    scrW: '466px', scrH: '466px', topH: '124px', botTop: '356px', botH: '110px', mapH: '232px',
    bgColor: C.band, bandColor: C.band, mapBg: C.mapBg, brandColor: C.accent,
    accentColor: C.accent, textColor: C.text, mutedColor: C.muted, trackColor: C.track, btnBg: C.btn,
    wordLeft: '173px', wordTop: '5px', wordW: '120px', wordH: '24px',
    rowLeft: '90px', rowTop: '36px', rowW: '286px', rowH: '64px',
    arrowS: '58px', arrowTop: '3px', textLeft: '70px', textTop: '2px', textH: '60px', textW: '214px',
    distH: '36px', streetH: '24px',
    barLeft: '113px', barTop: '108px', barMaxW: '240px', barH: '6px', turnBarW: '12px', barColor: C.accent,
    showDemoMap: false, hasMap: false, mapSrc: '',
    isDemo: false, showBadge: true, badgeText: 'COBA DEMO',
    badgeBg: C.iBg, badgeBorder: C.border, badgeFg: C.amber,
    badgeTop: '134px', badgeH: '30px', badgeW: '122px', badgeRadius: '15px',
    sideLeft: '24px', trailTop: '172px', trailW: '150px', trailH: '120px', trailLineH: '24px',
    midY: '212px', signS: '56px', signRadius: '28px', signTextH: '30px',
    speedSignBg: C.text, speedSignRing: C.coral, speedSignFg: C.dark, speedSignText: '',
    compassLeft: '394px', compassTop: '136px', compassW: '48px', compassH: '42px', compassRadius: '21px',
    compassBtnText: 'N', compassBorder: C.border, compassFg: C.text,
    rightInfoLeft: '330px', rightInfoTop: '184px', rightInfoTop2: '210px', rightInfoW: '112px', infoH: '24px',
    zoomLeft: '396px', zoomTop: '238px', zoomTop2: '290px', zoomS: '44px', zoomRadius: '22px', btnBorder: C.border,
    footLeft: '83px', footW: '300px', elevTop: '10px', elevH: '54px', elevLabelH: '20px',
    metricsTop: '6px', metricsH: '42px', metricW: '100px', valH: '26px', labH: '14px',
    statusLeft: '103px', statusTop: '50px', statusW: '260px', statusH: '20px',
    fWord: '14px', fDist: '31px', fStreet: '17px', fMetric: '24px', fLabel: '12px', fStatus: '14px',
    fChip: '13px', fTrail: '17px', fTrailSm: '15px', fSign: '24px', fBtn: '20px', fZoom: '22px',
    fInfo: '19px', fElev: '17px', fSleep: '34px', fSleepSub: '18px', sleepTitleColor: C.s1,
    sleepSubColor: C.s2, sleepW: '260px',
    distTurn: 'Siap', streetName: 'K-Maps', distColor: C.text, streetColor: C.street,
    dividerColor: C.divider, etaColor: C.accent, speedColor: C.amber,
    etaText: '--', totalDistText: '--', speedText: '0 km/j', arrivalClock: '--:--',
    statusText: 'Menyiapkan...', statusColor: C.muted,
    hasSpeedLimit: false, speedLimitText: '', overspeed: false,
    showTrailHud: false, paceLabel: '', hasWaypoint: false, wpName: '', wpDistText: '',
    hasWpClimb: false, showTrailClimb: false, wpClimbText: '',
    showElevGraph: false, showRoadFooter: true, elevAheadText: '',
    isSleeping: false, northUpLocked: false, zoom: 16,
    backdropColor: 'rgba(4,7,12,0.88)', panelBg: C.pBg, panelBorder: C.pBd,
    fpOpen: false,
    fpW: '310px', fpH: '304px', fpLeft: '78px', fpTop: '81px', fpRowW: '290px', fpRowH: '46px', fpTextW: '202px',
    fp0Bg: C.rOn, fp0Border: C.accent, fp0State: 'AKTIF', fp0Dot: ac(0),
    fp1Bg: C.rBg, fp1Border: C.pBd, fp1State: '', fp1Dot: ac(1),
    fp2Bg: C.rBg, fp2Border: C.pBd, fp2State: '', fp2Dot: ac(2),
    fp3Bg: C.rBg, fp3Border: C.pBd, fp3State: '', fp3Dot: ac(3),
    fp4Bg: C.rBg, fp4Border: C.pBd, fp4State: '', fp4Dot: ac(4)
  },

  // ---------- state non-reaktif ----------
  g: null,
  p2pClient: null,
  wearInitTimer: null,
  arrowDrawTimer: null,
  elevDrawTimer: null,
  demoStartTimer: null,
  demoTimer: null,
  demoLastTick: 0,
  lastWakeMs: 0,
  lastAlertKey: '',
  lastManeuver: '',
  arrowMode: 'idle',
  lastElevBins: [],
  elevAvail: false,
  preferRoadFooter: false,
  lastOverVibMs: 0,
  demo: { idx: 0, s: 0, arrivedAt: 0, lastPauseKey: '' },
  view: null,
  faceIdx: 0,
  facePicked: false,

  // ============================================================
  // GEOMETRI LAYAR (466 bulat / 408x480 kotak / adaptif)
  // ============================================================
  applyGeom(w, h, isCircle) {
    var sw = (w && w >= 240) ? Math.round(w) : 466;
    var sh = (h && h >= 240) ? Math.round(h) : 466;
    var rect = !isCircle && Math.abs(sw - sh) > 8;
    var k = rect ? Math.min(sw / 408, sh / 480) : sw / 466;
    function r(n) { return Math.round(n * k); }
    function px(n) { return Math.round(n) + 'px'; }
    function fs(n) { return Math.max(10, Math.round(n * k)) + 'px'; }

    var topH, botH, botTop, rowTop, rowH, rowW, rowLeft, arrowS, arrowTop, textLeft, textW;
    var distH, streetH, textTop, textH, barMaxW, barLeft, barTop, barH, wordTop, wordH, wordW, wordLeft;
    var botInnerW, metricsH, metricsTop, metricW, valH, labH, statusTop, statusH, statusW, statusLeft;
    var elevTop, elevH, elevLabelH, sideLeft, badgeTop, badgeW, badgeH, badgeRadius, trailTop, trailW;
    var trailH, trailLineH, midY, signS, signRadius, signTextH;
    var compassW, compassH, compassRadius, compassLeft, compassTop, rightInfoW, rightInfoLeft;
    var rightInfoTop, rightInfoTop2, infoH, zoomS, zoomRadius, zoomLeft, zoomTop, zoomTop2;
    var fpW, fpH, fpLeft, fpTop, fpRadius, fpRowPad, fpRowW, fpRowH, fpRowGap, fpRowsTop, fpTitleTop, fpTitleH, fpSubTop, fpSubH;
    var fpDotS, fpDotR, fpStateW, fpTextW, fpRowTop = [];
    var f = {}, ff = {};

    if (rect) {
      topH = 100; botH = 96; botTop = sh - botH;
      wordTop = 3; wordH = 21; wordW = 120; wordLeft = Math.round((sw - wordW) / 2);
      rowTop = 27; rowH = 56; rowW = sw - 28; rowLeft = 14;
      arrowS = 50; arrowTop = 3; textLeft = 58; textW = rowW - 60; distH = 32; streetH = 22; textTop = Math.round((rowH - distH - streetH) / 2); textH = distH + streetH;
      barTop = 86; barH = 6; barMaxW = sw - 48; barLeft = 24;
      botInnerW = sw - 24; metricsTop = 6; metricsH = 42; metricW = Math.floor(botInnerW / 3);
      valH = 26; labH = 14; statusTop = 52; statusH = 20; statusW = sw - 48; statusLeft = 24;
      elevTop = 6; elevH = 54; elevLabelH = 20;
      sideLeft = 14; badgeTop = topH + 8; badgeW = 126; badgeH = 28; badgeRadius = 14;
      trailTop = badgeTop + 36; trailW = 170; trailH = 118; trailLineH = 24;
      midY = topH + Math.round((botTop - topH) / 2) - 26; signS = 52; signRadius = 26; signTextH = 28;
      compassW = 44; compassH = 38; compassRadius = 19; compassLeft = sw - 14 - compassW; compassTop = topH + 8;
      rightInfoW = 116; rightInfoLeft = sw - 14 - rightInfoW; rightInfoTop = compassTop + 44; rightInfoTop2 = rightInfoTop + 24; infoH = 24;
      zoomS = 42; zoomRadius = 21; zoomLeft = sw - 14 - zoomS; zoomTop = botTop - zoomS * 2 - 10 - 14; zoomTop2 = zoomTop + zoomS + 10;
      f = { word: 13, dist: 28, street: 16, metric: 23, label: 11, status: 14, chip: 12, trail: 17, trailSm: 15, sign: 23, btn: 18, zoom: 21, info: 18, elev: 16, sleep: 32, sleepSub: 17 };
      fpW = r(350); fpH = r(346); fpLeft = Math.round((sw - fpW) / 2); fpTop = Math.round((sh - fpH) / 2); fpRadius = r(24);
      fpRowPad = r(10); fpRowW = fpW - fpRowPad * 2; fpRowH = r(52); fpRowGap = r(5); fpRowsTop = r(58);
      fpTitleTop = r(10); fpTitleH = r(22); fpSubTop = r(32); fpSubH = r(15);
      fpDotS = r(22); fpDotR = r(11); fpStateW = r(48); fpTextW = fpRowW - fpDotS - fpStateW - r(24);
      ff = { title: 15, name: 16, hint: 11, sub: 11, state: 10 };
    } else {
      topH = Math.round(124 * k); botH = Math.round(110 * k); botTop = sh - botH;
      wordTop = Math.round(5 * k); wordH = Math.round(24 * k); wordW = Math.round(120 * k); wordLeft = Math.round((sw - wordW) / 2);
      rowTop = Math.round(36 * k); rowH = Math.round(64 * k); rowW = Math.round(286 * k); rowLeft = Math.round((sw - rowW) / 2);
      arrowS = Math.round(58 * k); arrowTop = Math.round(3 * k); textLeft = Math.round(70 * k); textW = rowW - textLeft - 2;
      distH = Math.round(36 * k); streetH = Math.round(24 * k); arrowTop = Math.round((rowH - arrowS) / 2); textTop = Math.round((rowH - distH - streetH) / 2); textH = distH + streetH;
      barTop = Math.round(108 * k); barH = Math.max(5, Math.round(6 * k)); barMaxW = Math.round(240 * k); barLeft = Math.round((sw - barMaxW) / 2);
      botInnerW = Math.round(300 * k); metricsTop = Math.round(6 * k); metricsH = Math.round(42 * k);
      metricW = Math.floor(botInnerW / 3); valH = Math.round(26 * k); labH = Math.round(14 * k);
      statusTop = Math.round(50 * k); statusH = Math.round(20 * k); statusW = Math.round(260 * k); statusLeft = Math.round((sw - statusW) / 2);
      elevTop = Math.round(10 * k); elevH = Math.round(54 * k); elevLabelH = Math.round(20 * k);
      sideLeft = Math.round(24 * k); badgeTop = topH + Math.round(10 * k); badgeW = Math.round(122 * k); badgeH = Math.round(30 * k); badgeRadius = Math.round(15 * k);
      trailTop = badgeTop + Math.round(38 * k); trailW = Math.round(150 * k); trailH = Math.round(120 * k); trailLineH = Math.round(24 * k);
      midY = Math.round(topH + (botTop - topH) / 2 - 28 * k); signS = Math.round(56 * k); signRadius = Math.round(28 * k); signTextH = Math.round(30 * k);
      compassW = Math.round(48 * k); compassH = Math.round(42 * k); compassRadius = Math.round(21 * k);
      compassLeft = sw - Math.round(24 * k) - compassW; compassTop = topH + Math.round(12 * k);
      rightInfoW = Math.round(112 * k); rightInfoLeft = sw - Math.round(24 * k) - rightInfoW;
      rightInfoTop = compassTop + Math.round(46 * k); rightInfoTop2 = rightInfoTop + Math.round(26 * k); infoH = Math.round(24 * k);
      zoomS = Math.round(44 * k); zoomRadius = Math.round(22 * k); zoomLeft = sw - Math.round(26 * k) - zoomS;
      zoomTop = botTop - zoomS * 2 - Math.round(10 * k) - Math.round(26 * k); zoomTop2 = zoomTop + zoomS + Math.round(10 * k);
      f = { word: 14, dist: 31, street: 17, metric: 24, label: 12, status: 14, chip: 13, trail: 17, trailSm: 15, sign: 24, btn: 20, zoom: 22, info: 19, elev: 17, sleep: 34, sleepSub: 18 };
      fpW = r(310); fpH = r(304); fpLeft = Math.round((sw - fpW) / 2); fpTop = Math.round((sh - fpH) / 2); fpRadius = r(28);
      fpRowPad = r(10); fpRowW = fpW - fpRowPad * 2; fpRowH = r(46); fpRowGap = r(4); fpRowsTop = r(50);
      fpTitleTop = r(8); fpTitleH = r(20); fpSubTop = r(28); fpSubH = r(14);
      fpDotS = r(20); fpDotR = r(10); fpStateW = r(44); fpTextW = fpRowW - fpDotS - fpStateW - r(24);
      ff = { title: 14, name: 15, hint: 11, sub: 11, state: 10 };
    }
    for (var fi = 0; fi < 5; fi++) fpRowTop[fi] = fpRowsTop + fi * (fpRowH + fpRowGap);

    this.g = {
      sw: sw, sh: sh, k: k, rect: rect, topH: topH, botTop: botTop, botH: botH, mapH: botTop - topH,
      arrowS: arrowS, footW: botInnerW, footLeft: Math.round((sw - botInnerW) / 2), elevH: elevH,
      metricW: metricW, metricsH: metricsH
    };

    this.scrW = px(sw); this.scrH = px(sh); this.topH = px(topH); this.botTop = px(botTop);
    this.botH = px(botH); this.mapH = px(botTop - topH);
    this.wordLeft = px(wordLeft); this.wordTop = px(wordTop); this.wordW = px(wordW); this.wordH = px(wordH);
    this.rowLeft = px(rowLeft); this.rowTop = px(rowTop); this.rowW = px(rowW); this.rowH = px(rowH);
    this.arrowS = px(arrowS); this.arrowTop = px(arrowTop); this.textLeft = px(textLeft); this.textW = px(textW);
    this.distH = px(distH); this.streetH = px(streetH); this.textTop = px(textTop); this.textH = px(textH);
    this.barLeft = px(barLeft); this.barTop = px(barTop); this.barMaxW = px(barMaxW); this.barH = px(barH);
    this.badgeTop = px(badgeTop); this.badgeH = px(badgeH); this.badgeW = px(badgeW); this.badgeRadius = px(badgeRadius);
    this.sideLeft = px(sideLeft); this.trailTop = px(trailTop); this.trailW = px(trailW); this.trailH = px(trailH); this.trailLineH = px(trailLineH);
    this.midY = px(midY); this.signS = px(signS); this.signRadius = px(signRadius); this.signTextH = px(signTextH);
    this.compassLeft = px(compassLeft); this.compassTop = px(compassTop); this.compassW = px(compassW); this.compassH = px(compassH); this.compassRadius = px(compassRadius);
    this.rightInfoLeft = px(rightInfoLeft); this.rightInfoTop = px(rightInfoTop); this.rightInfoTop2 = px(rightInfoTop2); this.rightInfoW = px(rightInfoW); this.infoH = px(infoH);
    this.zoomLeft = px(zoomLeft); this.zoomTop = px(zoomTop); this.zoomTop2 = px(zoomTop2); this.zoomS = px(zoomS); this.zoomRadius = px(zoomRadius);
    this.footLeft = px(this.g.footLeft); this.footW = px(botInnerW); this.elevTop = px(elevTop); this.elevH = px(elevH); this.elevLabelH = px(elevLabelH);
    this.metricsTop = px(metricsTop); this.metricsH = px(metricsH); this.metricW = px(metricW); this.valH = px(valH); this.labH = px(labH);
    this.statusLeft = px(statusLeft); this.statusTop = px(statusTop); this.statusW = px(statusW); this.statusH = px(statusH);
    this.sleepW = px(rect ? 300 : 260 * k);
    this.fWord = fs(f.word); this.fDist = fs(f.dist); this.fStreet = fs(f.street); this.fMetric = fs(f.metric);
    this.fLabel = fs(f.label); this.fStatus = fs(f.status); this.fChip = fs(f.chip); this.fTrail = fs(f.trail);
    this.fTrailSm = fs(f.trailSm); this.fSign = fs(f.sign); this.fBtn = fs(f.btn); this.fZoom = fs(f.zoom);
    this.fInfo = fs(f.info); this.fElev = fs(f.elev); this.fSleep = fs(f.sleep); this.fSleepSub = fs(f.sleepSub);
    this.fpW = px(fpW); this.fpH = px(fpH); this.fpLeft = px(fpLeft); this.fpTop = px(fpTop); this.fpRadius = px(fpRadius);
    this.fpRowPad = px(fpRowPad); this.fpRowW = px(fpRowW); this.fpRowH = px(fpRowH);
    this.fpRowTop0 = px(fpRowTop[0]); this.fpRowTop1 = px(fpRowTop[1]); this.fpRowTop2 = px(fpRowTop[2]);
    this.fpRowTop3 = px(fpRowTop[3]); this.fpRowTop4 = px(fpRowTop[4]);
    this.fpTitleTop = px(fpTitleTop); this.fpTitleH = px(fpTitleH); this.fpSubTop = px(fpSubTop); this.fpSubH = px(fpSubH);
    this.fpDotS = px(fpDotS); this.fpDotR = px(fpDotR); this.fpStateW = px(fpStateW); this.fpTextW = px(fpTextW);
    this.fFpTitle = fs(ff.title); this.fFpName = fs(ff.name); this.fFpHint = fs(ff.hint); this.fFpSub = fs(ff.sub); this.fFpState = fs(ff.state);
  },

  // ============================================================
  // SIKLUS HIDUP
  // ============================================================
  onInit() {
    var self = this;
    this.lastWakeMs = Date.now();
    this.applyGeom(466, 466, true);
    try {
      device.getInfo({
        success: function (info) {
          if (info) self.applyGeom(info.windowWidth || 466, info.windowHeight || 466, info.screenShape === 'circle');
        }
      });
    } catch (e) {}
    this.setKeepScreen(true);
    this.initWearEngine();
    this.arrowMode = 'idle';
    this.scheduleArrowDraw();
    this.applyFace(0, true);
    this.loadFace();
    this.demoStartTimer = setTimeout(function () {
      self.demoStartTimer = null;
      if (!self.isDemo) self.startDemo(0);
    }, CONFIG.demoAfterMs || 3200);
  },

  onReady() {
    this.scheduleArrowDraw();
  },

  onShow() {
    this.lastWakeMs = Date.now();
    if (this.isSleeping) this.setSleepMode(false);
    this.scheduleArrowDraw();
    if (this.isDemo && !this.isSleeping) this.drawDemoMap();
  },

  onDestroy() {
    this.clearTimers();
    this.setKeepScreen(false);
    if (this.p2pClient) {
      try { this.p2pClient.unregisterReceiver({ onSuccess: function () {} }); } catch (e) {}
    }
  },

  clearTimers() {
    var names = ['wearInitTimer', 'arrowDrawTimer', 'elevDrawTimer', 'demoStartTimer', 'demoTimer'];
    for (var i = 0; i < names.length; i++) {
      if (this[names[i]]) { clearTimeout(this[names[i]]); this[names[i]] = null; }
    }
  },

  setKeepScreen(keepOn) {
    try { brightness.setKeepScreenOn({ keepScreenOn: keepOn }); } catch (e) {}
  },

  setSleepMode(sleeping) {
    if (this.isSleeping === sleeping) return;
    this.isSleeping = sleeping;
    if (sleeping) {
      this.fpOpen = false;
      this.setKeepScreen(false);
    } else {
      this.lastWakeMs = Date.now();
      this.setKeepScreen(true);
    }
  },

  wakeFromSleep() {
    this.lastWakeMs = Date.now();
    this.setSleepMode(false);
    if (this.isDemo) this.drawDemoMap();
    this.scheduleArrowDraw();
  },

  // ============================================================
  // WEAR ENGINE (kompatibel protokol telemetry JSON + PNG peta)
  // ============================================================
  initWearEngine() {
    var self = this;
    try {
      this.p2pClient = new P2pClient();
      var tries = 0;
      var startWhenReady = function () {
        if (!self.p2pClient) return;
        if (self.p2pClient.version === undefined && tries < 15) {
          tries++;
          self.wearInitTimer = setTimeout(startWhenReady, 80);
          return;
        }
        self.wearInitTimer = null;
        self.registerWearReceiver();
      };
      this.wearInitTimer = setTimeout(startWhenReady, 120);
    } catch (e) {
      this.statusText = 'WearEngine tidak aktif';
    }
  },

  registerWearReceiver() {
    var self = this;
    if (!this.p2pClient) return;
    try {
      this.p2pClient.setPeerPkgName(CONFIG.phonePkgName);
      if (CONFIG.phoneFingerprint && CONFIG.phoneFingerprint.length > 8) {
        this.p2pClient.setPeerFingerPrint(CONFIG.phoneFingerprint);
      }
      this.p2pClient.registerReceiver({
        onSuccess: function () {
          if (!self.isDemo) self.statusText = 'Siap • Menunggu rute HP';
        },
        onFailure: function (data, code) {
          var detail = (data && data.data) ? data.data : (data || (code !== undefined ? 'kode ' + code : 'gagal'));
          self.statusText = 'WearEngine: ' + detail;
        },
        onReceiveMessage: function (data) {
          if (!data) return;
          if (data.isFileType && data.name) {
            self.stopDemo();
            self.hasMap = true;
            self.showDemoMap = false;
            var nm = data.name;
            self.mapSrc = nm.indexOf('internal://') === 0 ? nm : ('internal://app/' + nm);
            return;
          }
          var raw = typeof data === 'string' ? data : (data.message || '');
          if (!raw) return;
          try {
            var nav = JSON.parse(raw);
            self.stopDemo();
            self.applyNavPayload(nav, false);
          } catch (e) {}
        }
      });
    } catch (e) {
      this.statusText = 'WearEngine err: ' + (e && e.message ? e.message : 'gagal');
    }
  },

  sendCmd(obj) {
    if (this.isDemo || !this.p2pClient) return;
    try {
      var builder = new Builder();
      builder.setDescription(JSON.stringify(obj));
      var msg = new Message();
      msg.builder = builder;
      this.p2pClient.send(msg, {
        onSuccess: function () {}, onFailure: function () {}, onSendResult: function () {}, onSendProgress: function () {}
      });
    } catch (e) {}
  },

  // ============================================================
  // INTERAKSI
  // ============================================================
  zoomIn() {
    this.lastWakeMs = Date.now();
    if (this.zoom < 18) {
      this.zoom++;
      if (this.isDemo) { this.drawDemoMap(); } else { this.sendCmd({ cmd: 'zoom', zoom: this.zoom }); }
      this.statusText = 'Zoom ' + this.zoom + 'x';
    }
  },

  zoomOut() {
    this.lastWakeMs = Date.now();
    if (this.zoom > 14) {
      this.zoom--;
      if (this.isDemo) { this.drawDemoMap(); } else { this.sendCmd({ cmd: 'zoom', zoom: this.zoom }); }
      this.statusText = 'Zoom ' + this.zoom + 'x';
    }
  },

  toggleCompassLock() {
    this.lastWakeMs = Date.now();
    var next = !this.northUpLocked;
    this.northUpLocked = next;
    this.compassBorder = next ? C.amber : C.border;
    this.compassFg = next ? C.amber : C.text;
    this.statusText = next ? 'Kompas utara (North-Up)' : 'Kompas ikut arah';
    this.vibrateShort();
    if (this.isDemo) {
      if (!this.isSleeping) this.drawDemoMap();
    } else {
      this.sendCmd({ cmd: 'toggleCompass' });
    }
  },

  toggleFooterMode() {
    this.lastWakeMs = Date.now();
    this.preferRoadFooter = !this.preferRoadFooter;
    if (!this.preferRoadFooter && this.elevAvail && this.lastElevBins.length >= 4) {
      this.showElevGraph = true;
      this.showRoadFooter = false;
      this.scheduleElevDraw();
    } else {
      this.showElevGraph = false;
      this.showRoadFooter = true;
    }
  },

  onBadgeTap() {
    this.lastWakeMs = Date.now();
    if (this.demoStartTimer) { clearTimeout(this.demoStartTimer); this.demoStartTimer = null; }
    if (!this.isDemo) {
      this.startDemo(0);
      return;
    }
    var next = (this.demo.idx + 1) % PROFILES.length;
    this.startDemo(next);
    this.vibrateShort();
  },

  vibrateShort() {
    try { vibrator.vibrate({ mode: 'short' }); } catch (e) {}
  },

  vibrateDouble() {
    var self = this;
    this.vibrateShort();
    setTimeout(function () { self.vibrateShort(); }, 320);
  },

  // ============================================================
  // 5 WAJAH JAM (tema) + PEMILIH + PENYIMPANAN
  // ============================================================
  openFacePicker() {
    this.lastWakeMs = Date.now();
    if (this.isSleeping) this.setSleepMode(false);
    this.fpOpen = true;
    this.refreshFaceRows();
  },

  closeFacePicker() {
    if (!this.fpOpen) return;
    this.fpOpen = false;
    this.lastWakeMs = Date.now();
  },

  refreshFaceRows() {
    for (var i = 0; i < TH.length; i++) {
      var on = i === this.faceIdx;
      this['fp' + i + 'Bg'] = on ? C.rOn : C.rBg;
      this['fp' + i + 'Border'] = on ? C.accent : C.pBd;
      this['fp' + i + 'State'] = on ? 'AKTIF' : '';
    }
  },

  selectFace(idx) {
    this.facePicked = true;
    this.fpOpen = false;
    this.lastWakeMs = Date.now();
    this.applyFace(idx, false);
    this.saveFace(this.faceIdx);
  },

  pickFace0() { this.selectFace(0); },
  pickFace1() { this.selectFace(1); },
  pickFace2() { this.selectFace(2); },
  pickFace3() { this.selectFace(3); },
  pickFace4() { this.selectFace(4); },

  loadFace() {
    var self = this;
    try {
      storage.get({
        key: 'kmaps.face',
        default: '0',
        success: function (data) {
          if (self.facePicked) return;
          var raw = (data && typeof data === 'object') ? data.value : data;
          var idx = parseInt(raw, 10);
          if (isNaN(idx) || idx < 0 || idx >= TH.length) idx = 0;
          if (idx !== self.faceIdx) self.applyFace(idx, true);
        }
      });
    } catch (e) {}
  },

  saveFace(idx) {
    try {
      storage.set({ key: 'kmaps.face', value: '' + idx, success: function () {} });
    } catch (e) {}
  },

  applyFace(idx, silent) {
    idx = parseInt(idx, 10);
    if (isNaN(idx) || idx < 0 || idx >= TH.length) idx = 0;
    C = pal(idx);
    this.faceIdx = idx;
    this.bgColor = C.band;
    this.bandColor = C.band;
    this.mapBg = C.mapBg;
    this.brandColor = C.accent;
    this.accentColor = C.accent;
    this.textColor = C.text;
    this.mutedColor = C.muted;
    this.trackColor = C.track;
    this.btnBg = C.btn;
    this.etaColor = C.accent;
    this.btnBorder = C.border;
    this.sleepTitleColor = C.s1;
    this.sleepSubColor = C.s2;
    this.panelBg = C.pBg;
    this.panelBorder = C.pBd;
    this.compassBorder = this.northUpLocked ? C.amber : C.border;
    this.compassFg = this.northUpLocked ? C.amber : C.text;

    var off = this.arrowMode === 'off';
    var arriving = this.distTurn === 'Tiba';
    var idle = !this.isDemo && this.distTurn === 'Siap';
    this.statusColor = (this.overspeed || off) ? C.coral : C.muted;
    this.speedColor = arriving ? C.muted : (this.overspeed ? C.coral : C.amber);
    this.distColor = idle ? C.text : (off ? C.coral : ((arriving || this.distTurn === 'Balik arah') ? C.amber : C.text));
    this.streetColor = idle ? C.muted : (off ? C.alert : (arriving ? C.text : C.street));
    this.dividerColor = (off || (this.overspeed && !arriving && !idle)) ? C.coral : C.divider;
    this.speedSignBg = this.overspeed ? C.coral : C.text;
    this.speedSignRing = this.overspeed ? C.alert : C.coral;
    this.speedSignFg = C.dark;
    if (this.isDemo) {
      this.badgeBg = C.dBg;
      this.badgeBorder = C.dBd;
      this.badgeFg = C.accent;
    } else {
      this.badgeBg = C.iBg;
      this.badgeBorder = C.border;
      this.badgeFg = C.amber;
    }
    if (off) {
      this.barColor = C.coral;
    } else if (idle || arriving) {
      this.barColor = C.accent;
    } else if (this.distTurn === 'Balik arah') {
      this.barColor = C.amber;
    } else {
      var dm = /^(\d+) m$/.exec(this.distTurn || '');
      this.barColor = (dm && parseInt(dm[1], 10) <= 60) ? C.amber : C.accent;
    }
    this.refreshFaceRows();

    if (!silent) {
      this.lastWakeMs = Date.now();
      this.statusText = 'Wajah ' + TH[idx][0];
      this.statusColor = C.muted;
      this.vibrateShort();
    }
    if (this.isDemo && !this.isSleeping) this.drawDemoMap();
    this.scheduleArrowDraw();
    if (this.showElevGraph && this.elevAvail) this.scheduleElevDraw();
  },

  // ============================================================
  // PAYLOAD NAVIGASI (dipakai mode demo & companion)
  // ============================================================
  applyNavPayload(nav, fromDemo) {
    if (!nav) return;
    var now = Date.now();
    this.autoScreenOff = nav.autoScreenOff !== false;
    if (!fromDemo) {
      this.isDemo = false;
      this.showDemoMap = false;
      this.showBadge = false;
    } else {
      this.showDemoMap = true;
      this.showBadge = true;
      this.badgeBg = C.dBg;
      this.badgeBorder = C.dBd;
      this.badgeFg = C.accent;
    }

    var locked = !!nav.northUp;
    this.northUpLocked = locked;
    this.compassBorder = locked ? C.amber : C.border;
    this.compassFg = locked ? C.amber : C.text;
    if (typeof nav.zoom === 'number' && nav.zoom >= 14 && nav.zoom <= 18) {
      var znew = Math.round(nav.zoom);
      if (znew !== this.zoom && fromDemo) this.zoom = znew;
    }

    var isTrail = !!nav.trailMode;
    var isHeadingBack = !!nav.headingBack;
    var isOff = !!nav.offRoute;
    var isArrive = !!nav.arrived || nav.maneuver === 'arrive';
    var limit = (!isTrail && typeof nav.speedLimit === 'number') ? nav.speedLimit : 0;
    var over = !!(nav.overspeed && limit > 0 && !isArrive);
    this.hasSpeedLimit = limit > 0 && !isArrive;
    this.speedLimitText = limit > 0 ? String(limit) : '';
    this.overspeed = over;
    this.speedSignBg = over ? C.coral : C.text;
    this.speedSignRing = over ? C.alert : C.coral;
    this.speedSignFg = C.dark;

    if (over && now - this.lastOverVibMs > 15000) {
      this.lastOverVibMs = now;
      this.vibrateDouble();
    }

    if (!nav.active && !isArrive) {
      this.setSleepMode(false);
      this.showTrailHud = false;
      this.showTrailClimb = false;
      this.showElevGraph = false;
      this.showRoadFooter = true;
      this.elevAvail = false;
      if (!fromDemo) {
        this.showBadge = true;
        this.badgeBg = C.iBg;
        this.badgeBorder = C.border;
        this.badgeFg = C.amber;
        this.badgeText = 'COBA DEMO';
      }
      this.distTurn = 'Siap';
      this.streetName = 'Pilih tujuan di HP';
      this.distColor = C.text;
      this.streetColor = C.muted;
      this.turnBarW = '12px';
      this.barColor = C.accent;
      this.etaText = '--';
      this.totalDistText = '--';
      this.speedText = (Math.round(nav.speedKmh || 0)) + ' km/j';
      this.speedColor = C.amber;
      this.dividerColor = C.divider;
      this.statusText = (nav.vehicle || 'K-Maps') + ' • Siap';
      this.statusColor = C.muted;
      this.lastManeuver = 'idle';
      this.arrowMode = 'idle';
      this.scheduleArrowDraw();
      return;
    }

    // Auto screen-off & wake-on-turn (hemat baterai AMOLED)
    if (this.autoScreenOff !== false) {
      if (nav.wakeAlert) {
        if (this.isSleeping) this.vibrateShort();
        this.setSleepMode(false);
      } else if (now - this.lastWakeMs > 12000) {
        this.setSleepMode(true);
      }
    } else {
      this.setSleepMode(false);
    }

    var maneuver = isArrive ? 'arrive' : (nav.maneuver || 'straight');
    var nextStreet = nav.nextStreet || '';
    var isHbBanner = isHeadingBack && (nextStreet === 'Heading back' || nextStreet === 'Kembali');
    var arrowMode = isArrive ? 'arrive' : (isTrail ? 'trail' : (isOff ? 'off' : 'road'));
    this.arrowMode = arrowMode;

    if (isArrive) {
      this.distTurn = 'Tiba';
      this.streetName = nextStreet || 'Anda telah tiba';
      this.distColor = C.amber;
      this.streetColor = C.text;
      this.turnBarW = '100%';
      this.barColor = C.accent;
      this.etaText = '--';
      this.totalDistText = '0 m';
      this.arrivalClock = nav.arrivalTime || clockAfter(0);
      this.speedText = '0 km/j';
      this.speedColor = C.muted;
      this.dividerColor = C.divider;
      this.showTrailHud = false;
      this.elevAvail = false;
      this.showElevGraph = false;
      this.showRoadFooter = true;
      this.statusText = (nav.vehicle || 'K-Maps') + ' • Tiba ' + (nav.arrivalTime || this.arrivalClock);
      this.statusColor = C.muted;
    } else {
      var pct = clamp(nav.turnProgress || 20, 5, 100);
      var barMax = this.g ? this.g.footW : 300;
      // barMaxW diambil dari data px
      var barWmax = parseFloat(this.barMaxW) || 240;
      this.turnBarW = Math.max(10, Math.round(barWmax * pct / 100)) + 'px';
      this.etaText = fmtEta(nav.etaSeconds);
      this.totalDistText = fmtDist(nav.totalDistance);
      this.speedText = (Math.round(nav.speedKmh || 0)) + ' km/j';
      this.arrivalClock = nav.arrivalTime || (nav.etaSeconds ? clockAfter(nav.etaSeconds) : '--:--');
      this.speedColor = over ? C.coral : C.amber;

      if (isOff) {
        this.distTurn = 'Keluar Jalur';
        this.streetName = 'Kembali ' + (nav.offRouteDist || 0) + ' m ke rute';
        this.distColor = C.coral;
        this.streetColor = C.alert;
        this.dividerColor = C.coral;
        this.barColor = C.coral;
        if (now - this.lastOverVibMs > 15000) {
          this.lastOverVibMs = now;
          this.vibrateDouble();
        }
      } else {
        this.distTurn = isHbBanner ? 'Balik arah' : fmtDist(nav.distanceToTurn);
        this.streetName = isHbBanner ? 'Kembali ke titik awal' : (nextStreet || nav.streetName || 'Ikuti rute');
        this.distColor = isHbBanner ? C.amber : C.text;
        this.streetColor = C.street;
        this.dividerColor = over ? C.coral : C.divider;
        this.barColor = (nav.distanceToTurn !== undefined && nav.distanceToTurn <= 60) ? C.amber : C.accent;
      }

      // Trail / sepeda / hiking
      var vehicle = nav.vehicle || '';
      this.showTrailHud = isTrail;
      if (isTrail) {
        var isBike = vehicle === 'Sepeda';
        var pace = (nav.paceText && nav.paceText !== '--:--') ? nav.paceText : '';
        this.paceLabel = isBike ? (vehicle + ' ' + Math.round(nav.speedKmh || 0) + ' km/j')
          : ((vehicle ? vehicle + ' ' : '') + (pace || (Math.round(nav.speedKmh || 0) + ' km/j')));
        var wpName = nav.nextWpName || '';
        this.hasWaypoint = wpName.length > 0;
        this.wpName = wpName;
        this.wpDistText = wpName ? fmtDist(nav.nextWpDist) : '';
        this.hasWpClimb = wpName.length > 0 && (nav.nextWpClimb || 0) > 0;
        this.wpClimbText = this.hasWpClimb ? ('Naik ' + nav.nextWpClimb + ' m') : '';
      } else {
        this.hasWaypoint = false;
        this.hasWpClimb = false;
        this.showTrailClimb = false;
        this.paceLabel = '';
      }

      // Footer elevasi atau metrik
      var bins = nav.elevBins || [];
      this.lastElevBins = bins;
      this.elevAvail = !!(nav.hasElevation && bins.length >= 4 && !isOff);
      var wantElev = this.elevAvail && !this.preferRoadFooter;
      this.showElevGraph = wantElev;
      this.showRoadFooter = !wantElev;
      this.showTrailClimb = this.hasWpClimb && !wantElev;
      if (wantElev) {
        var showDesc = isHeadingBack && (nav.descentAhead || 0) > (nav.climbAhead || 0);
        this.elevAheadText = (showDesc ? 'Turun ' : 'Naik ') + (showDesc ? (nav.descentAhead || 0) : (nav.climbAhead || 0)) + ' m';
        this.scheduleElevDraw();
      }

      // Status line
      var vt = vehicle || 'Navigasi';
      if (fromDemo) {
        this.statusText = 'Demo ' + vt + (nav.arrivalTime ? ' • ETA ' + nav.arrivalTime : ' • Aktif');
      } else {
        this.statusText = vt + (nav.arrivalTime ? ' • ETA ' + nav.arrivalTime : ' • Aktif');
      }
      this.statusColor = (over || isOff) ? C.coral : C.muted;

      this.checkTurnVibration(nav, maneuver);
    }

    if (maneuver !== this.lastManeuver) {
      this.lastManeuver = maneuver;
      this.scheduleArrowDraw();
    }
    if (fromDemo && !this.isSleeping) this.drawDemoMap();
  },

  checkTurnVibration(nav, maneuver) {
    if (maneuver === 'straight' || maneuver === 'idle' || maneuver === 'arrive') return;
    var d = nav.distanceToTurn;
    var stepKey = maneuver + '_' + (nav.nextStreet || nav.streetName || '');
    if (d <= 30 && this.lastAlertKey !== stepKey + '_30') {
      this.lastAlertKey = stepKey + '_30';
      this.setSleepMode(false);
      this.vibrateShort();
    } else if (d > 30 && d <= 120 && this.lastAlertKey !== stepKey + '_120' && this.lastAlertKey !== stepKey + '_30') {
      this.lastAlertKey = stepKey + '_120';
      this.setSleepMode(false);
      this.vibrateShort();
    }
  },

  // ============================================================
  // MODE DEMO (tampilan penuh tanpa companion)
  // ============================================================
  startDemo(idx) {
    this.stopDemo();
    this.isDemo = true;
    this.showDemoMap = true;
    this.hasMap = false;
    this.showBadge = true;
    this.demo.idx = idx || 0;
    this.demo.s = 0;
    this.demo.arrivedAt = 0;
    this.demoLastTick = Date.now();
    this.lastAlertKey = '';
    this.lastManeuver = '';
    this.arrowMode = 'idle';
    this.lastElevBins = DEMO_BINS;
    this.elevAvail = true;
    this.preferRoadFooter = false;
    this.northUpLocked = false;
    this.compassBorder = C.border;
    this.compassFg = C.text;
    this.autoScreenOff = true;
    this.lastWakeMs = Date.now();
    this.lastOverVibMs = 0;
    this.setSleepMode(false);
    var p = PROFILES[this.demo.idx];
    this.badgeBg = C.dBg;
    this.badgeBorder = C.dBd;
    this.badgeFg = C.accent;
    this.badgeText = 'DEMO ' + p.key;
    this.statusText = 'Demo ' + p.label;
    this.statusColor = C.muted;
    this.scheduleArrowDraw();
    this.tickDemo();
  },

  stopDemo() {
    if (this.demoTimer) { clearTimeout(this.demoTimer); this.demoTimer = null; }
    if (this.demoStartTimer) { clearTimeout(this.demoStartTimer); this.demoStartTimer = null; }
    this.isDemo = false;
    this.showDemoMap = false;
    this.demo.arrivedAt = 0;
    this.demoLastTick = 0;
  },

  demoSpeed(p, s) {
    var spd = p.speed;
    if (p.limit) spd += Math.round(4 * Math.sin(s / 55));
    return Math.max(1, spd);
  },

  demoPos() {
    var s = clamp(this.demo.s, 0, TOTAL_LEN);
    var i = LEGS.length - 1;
    for (var j = 0; j < LEGS.length; j++) {
      if (s < LEG_START[j] + LEG_LEN[j]) { i = j; break; }
    }
    var leg = LEGS[i];
    var t = clamp((s - LEG_START[i]) / LEG_LEN[i], 0, 1);
    var x = leg.a[0] + (leg.b[0] - leg.a[0]) * t;
    var y = leg.a[1] + (leg.b[1] - leg.a[1]) * t;
    var hd = Math.atan2(leg.b[0] - leg.a[0], -(leg.b[1] - leg.a[1]));
    return { x: x, y: y, hd: hd, legIdx: i, leg: leg, t: t, legStart: LEG_START[i], legEnd: LEG_START[i] + LEG_LEN[i] };
  },

  tickDemo() {
    var self = this;
    if (this.demoTimer) { clearTimeout(this.demoTimer); this.demoTimer = null; }
    if (!this.isDemo) return;
    var now = Date.now();
    var dt = this.demoLastTick > 0 ? (now - this.demoLastTick) / 1000 : 1;
    this.demoLastTick = now;
    if (dt < 0.2) dt = 0.2;
    if (dt > 2.5) dt = 2.5;
    var p = PROFILES[this.demo.idx];
    var d = this.demo;
    if (d.arrivedAt) {
      if (now - d.arrivedAt > 5000) {
        d.s = 0;
        d.arrivedAt = 0;
        this.lastAlertKey = '';
        this.lastManeuver = '';
        this.lastWakeMs = now;
      }
    } else {
      var spd = this.demoSpeed(p, d.s);
      d.s += (spd / 3.6) * p.scale * dt;
      if (d.s >= TOTAL_LEN) {
        d.s = TOTAL_LEN;
        d.arrivedAt = now;
        this.lastWakeMs = now;
        this.vibrateDouble();
      }
    }
    this.applyNavPayload(this.buildDemoPayload(now, p), true);
    this.demoTimer = setTimeout(function () { self.tickDemo(); }, 1000);
  },

  buildDemoPayload(now, p) {
    var arrived = this.demo.s >= TOTAL_LEN && this.demo.arrivedAt > 0;
    var pos = this.demoPos();
    var s = arrived ? TOTAL_LEN : this.demo.s;
    var remaining = Math.max(0, TOTAL_LEN - s);
    var spd = arrived ? 0 : this.demoSpeed(p, s);
    var dTurn = arrived ? 0 : Math.max(0, pos.legEnd - s);
    var etaSec = (arrived || spd <= 0) ? 0 : Math.max(1, Math.round(remaining / (spd / 3.6 * p.scale)));
    var over = !arrived && p.limit > 0 && spd > p.limit;
    return {
      active: !arrived, arrived: arrived, demo: true,
      maneuver: arrived ? 'arrive' : pos.leg.turn,
      distanceToTurn: Math.round(dTurn),
      turnProgress: arrived ? 100 : Math.round(pos.t * 100),
      totalDistance: Math.round(remaining),
      etaSeconds: etaSec,
      speedKmh: spd,
      speedLimit: p.limit || 0,
      overspeed: over,
      streetName: pos.leg.street,
      nextStreet: arrived ? 'Anda telah tiba' : pos.leg.next,
      vehicle: p.label,
      arrivalTime: clockAfter(etaSec),
      zoom: this.zoom,
      heading: Math.round(pos.hd * 180 / Math.PI),
      northUp: this.northUpLocked,
      trailMode: !!(p.trail && !arrived),
      headingBack: false,
      offRoute: false,
      autoScreenOff: true,
      wakeAlert: false,
      paceText: p.pace || '',
      nextWpName: p.trail ? p.wp : '',
      nextWpDist: p.trail ? Math.max(40, Math.round(remaining * 0.55)) : 0,
      nextWpClimb: p.climb || 0,
      climbAhead: p.trail ? Math.max(4, Math.round((p.climb || 0) * Math.min(1, remaining / TOTAL_LEN))) : 14,
      descentAhead: 0,
      hasElevation: true,
      elevBins: DEMO_BINS
    };
  },

  // ============================================================
  // PETA DEMO (canvas vektor ala peta gelap K-Maps)
  // ============================================================
  canvasCtx(id) {
    try {
      var el = (this.$refs && this.$refs[id]) || (typeof this.$element === 'function' ? this.$element(id) : null);
      if (!el || typeof el.getContext !== 'function') return null;
      return el.getContext('2d');
    } catch (e) { return null; }
  },

  proj(wx, wy) {
    var v = this.view;
    var dx = wx - v.cx, dy = wy - v.cy;
    var sn = Math.sin(v.hd), cs = Math.cos(v.hd);
    var f = dx * sn - dy * cs;
    var r = dx * cs + dy * sn;
    return [v.px + r * v.scale, v.py - f * v.scale];
  },

  strokeWorld(ctx, pts, color, width) {
    if (!pts || pts.length < 2) return;
    ctx.beginPath();
    for (var i = 0; i < pts.length; i++) {
      var p = this.proj(pts[i][0], pts[i][1]);
      if (i === 0) ctx.moveTo(p[0], p[1]); else ctx.lineTo(p[0], p[1]);
    }
    ctx.strokeStyle = color;
    ctx.lineWidth = width;
    ctx.stroke();
  },

  seg(ctx, x1, y1, x2, y2, color, width) {
    this.strokeWorld(ctx, [[x1, y1], [x2, y2]], color, width);
  },

  fillWorld(ctx, pts, color) {
    if (!pts || pts.length < 3) return;
    ctx.beginPath();
    for (var i = 0; i < pts.length; i++) {
      var p = this.proj(pts[i][0], pts[i][1]);
      if (i === 0) ctx.moveTo(p[0], p[1]); else ctx.lineTo(p[0], p[1]);
    }
    ctx.closePath();
    ctx.fillStyle = color;
    ctx.fill();
  },

  fillCircle(ctx, x, y, r, color) {
    ctx.beginPath();
    ctx.arc(x, y, r, 0, Math.PI * 2);
    ctx.fillStyle = color;
    ctx.fill();
  },

  drawDemoMap() {
    if (!this.isDemo) return;
    var g = this.g;
    if (!g) return;
    var ctx = this.canvasCtx('mapCanvas');
    if (!ctx) return;
    var pos = this.demoPos();
    var w = g.sw, h = g.mapH;
    var k = g.k;
    var scale = 0.285 * Math.pow(1.38, this.zoom - 16) * k;
    var view = {
      cx: pos.x, cy: pos.y, hd: this.northUpLocked ? 0 : pos.hd,
      scale: scale, px: w / 2, py: h * 0.62, w: w, h: h
    };
    this.view = view;

    ctx.fillStyle = C.mapBg;
    ctx.fillRect(0, 0, w, h);
    try { ctx.lineCap = 'round'; ctx.lineJoin = 'round'; } catch (e) {}

    // Sungai & taman
    this.fillWorld(ctx, RIVER, C.river);
    for (var pk = 0; pk < PARKS.length; pk++) this.fillWorld(ctx, polyDemo(PARKS[pk]), C.park);

    // Jalan lokal (grid)
    var step = 160;
    var gx, gy;
    for (gx = -640; gx <= 1760; gx += step) this.seg(ctx, gx, -1440, gx, 960, C.grid, Math.max(1.5, 2 * k));
    for (gy = -1440; gy <= 960; gy += step) this.seg(ctx, -640, gy, 1760, gy, C.grid, Math.max(1.5, 2 * k));

    // Jalan arteri tambahan
    for (var mi = 0; mi < MAJOR.length; mi++) {
      var m = MAJOR[mi];
      this.seg(ctx, m[0], m[1], m[2], m[3], C.casing, 8.5 * k);
    }
    for (mi = 0; mi < MAJOR.length; mi++) {
      m = MAJOR[mi];
      this.seg(ctx, m[0], m[1], m[2], m[3], C.arterial, 4.8 * k);
    }

    // Jalan rute (badan jalan)
    for (var li = 0; li < LEGS.length; li++) {
      var lg = LEGS[li];
      this.seg(ctx, lg.a[0], lg.a[1], lg.b[0], lg.b[1], C.casing, 10 * k);
    }
    for (li = 0; li < LEGS.length; li++) {
      lg = LEGS[li];
      this.seg(ctx, lg.a[0], lg.a[1], lg.b[0], lg.b[1], C.road, 5.8 * k);
    }

    // Rute: casing, bagian sudah dilalui, bagian sisa
    var i = pos.legIdx;
    var trav = ROUTE_PTS.slice(0, i + 1);
    trav.push([pos.x, pos.y]);
    var rem = [[pos.x, pos.y]];
    for (var j = i + 1; j < ROUTE_PTS.length; j++) rem.push(ROUTE_PTS[j]);
    this.strokeWorld(ctx, trav, C.casing, 9 * k);
    this.strokeWorld(ctx, trav, C.done, 5.4 * k);
    this.strokeWorld(ctx, rem, C.casing, 11 * k);
    this.strokeWorld(ctx, rem, C.blue, 6.4 * k);

    // Penanda start
    var sp = this.proj(ROUTE_PTS[0][0], ROUTE_PTS[0][1]);
    if (sp[0] > -16 && sp[0] < w + 16 && sp[1] > -16 && sp[1] < h + 16) {
      this.fillCircle(ctx, sp[0], sp[1], 7 * k, C.casing);
      this.fillCircle(ctx, sp[0], sp[1], 4.5 * k, C.startDot);
    }

    // Penanda tujuan (pin)
    var last = ROUTE_PTS[ROUTE_PTS.length - 1];
    var dp = this.proj(last[0], last[1]);
    if (dp[0] > -30 && dp[0] < w + 30 && dp[1] > -40 && dp[1] < h + 30) {
      this.seg(ctx, dp[0], dp[1] - 4 * k, dp[0], dp[1] + 7 * k, C.coral, 4.5 * k);
      this.fillCircle(ctx, dp[0], dp[1] - 10 * k, 13 * k, C.casing);
      this.fillCircle(ctx, dp[0], dp[1] - 10 * k, 9.5 * k, C.coral);
      this.fillCircle(ctx, dp[0], dp[1] - 10 * k, 3.4 * k, C.destIn);
    }

    // Puck posisi pengguna (gaya K-Maps: halo, cincin terang, aksen, panah)
    var px = view.px, py = view.py;
    this.fillCircle(ctx, px, py, 19 * k, C.halo);
    this.fillCircle(ctx, px, py, 14 * k, C.text);
    this.fillCircle(ctx, px, py, 11 * k, C.cyan);
    var rel = this.northUpLocked ? pos.hd : 0;
    var tip = [px + Math.sin(rel) * 7.5 * k, py - Math.cos(rel) * 7.5 * k];
    var bl = [px + Math.sin(rel + 2.5) * 6 * k, py - Math.cos(rel + 2.5) * 6 * k];
    var br = [px + Math.sin(rel - 2.5) * 6 * k, py - Math.cos(rel - 2.5) * 6 * k];
    ctx.beginPath();
    ctx.moveTo(tip[0], tip[1]);
    ctx.lineTo(bl[0], bl[1]);
    ctx.lineTo(br[0], br[1]);
    ctx.closePath();
    ctx.fillStyle = C.band;
    ctx.fill();
  },

  // ============================================================
  // PANAH BELOKAN (canvas 52x52 diskalakan)
  // ============================================================
  scheduleArrowDraw() {
    var self = this;
    this.drawManeuverArrow();
    if (this.arrowDrawTimer) clearTimeout(this.arrowDrawTimer);
    this.arrowDrawTimer = setTimeout(function () {
      self.arrowDrawTimer = null;
      self.drawManeuverArrow();
    }, 140);
  },

  drawManeuverArrow() {
    var ctx = this.canvasCtx('arrowCanvas');
    if (!ctx) return;
    var size = this.g ? this.g.arrowS : 58;
    var s = size / 52;
    var mode = this.arrowMode || 'idle';
    var col = mode === 'trail' ? C.text : mode === 'off' ? C.coral : mode === 'arrive' ? C.amber : mode === 'idle' ? C.cyan : C.accent;
    ctx.fillStyle = C.band;
    ctx.fillRect(0, 0, size, size);
    ctx.strokeStyle = col;
    ctx.fillStyle = col;
    ctx.lineWidth = 5 * s;
    try { ctx.lineCap = 'round'; ctx.lineJoin = 'round'; } catch (e) {}

    function L(x1, y1, x2, y2) {
      ctx.beginPath();
      ctx.moveTo(x1 * s, y1 * s);
      ctx.lineTo(x2 * s, y2 * s);
      ctx.stroke();
    }
    function T(pts) {
      ctx.beginPath();
      ctx.moveTo(pts[0][0] * s, pts[0][1] * s);
      ctx.lineTo(pts[1][0] * s, pts[1][1] * s);
      ctx.lineTo(pts[2][0] * s, pts[2][1] * s);
      ctx.closePath();
      ctx.fill();
    }
    function RING(x, y, r) {
      ctx.beginPath();
      ctx.arc(x * s, y * s, r * s, 0, Math.PI * 2);
    }

    var m = this.lastManeuver || 'idle';
    if (m === 'idle') {
      RING(26, 26, 9.5); ctx.stroke();
      RING(26, 26, 3.6); ctx.fill();
      return;
    }
    if (m === 'arrive') {
      L(16, 46, 16, 10);
      T([[17, 7], [45, 17], [17, 27]]);
      return;
    }
    if (m === 'turn-left' || m === 'sharp-left' || m === 'fork-left' || m === 'merge-left' || m === 'ramp-left') {
      L(35, 45, 35, 24);
      L(35, 24, 19, 24);
      T([[5, 24], [20, 12], [20, 36]]);
      return;
    }
    if (m === 'turn-right' || m === 'sharp-right' || m === 'fork-right' || m === 'merge-right' || m === 'ramp-right') {
      L(17, 45, 17, 24);
      L(17, 24, 33, 24);
      T([[47, 24], [32, 12], [32, 36]]);
      return;
    }
    if (m === 'slight-left' || m === 'keep-left') {
      L(35, 45, 35, 32);
      L(35, 32, 19, 16);
      T([[7, 6], [10, 22], [23, 10]]);
      return;
    }
    if (m === 'slight-right' || m === 'keep-right') {
      L(17, 45, 17, 32);
      L(17, 32, 33, 16);
      T([[45, 6], [42, 22], [29, 10]]);
      return;
    }
    if (m === 'uturn' || m === 'u-turn') {
      L(37, 45, 37, 17);
      L(37, 17, 17, 17);
      L(17, 17, 17, 33);
      T([[17, 47], [8, 34], [26, 34]]);
      return;
    }
    if (m === 'roundabout' || m === 'rotary') {
      RING(26, 29, 9.5); ctx.stroke();
      L(26, 45, 26, 39);
      L(26, 19, 26, 16);
      T([[26, 4], [19, 15], [33, 15]]);
      return;
    }
    // straight / default
    L(26, 45, 26, 20);
    T([[26, 5], [14, 21], [38, 21]]);
  },

  // ============================================================
  // PROFIL ELEVASI (footer)
  // ============================================================
  scheduleElevDraw() {
    var self = this;
    if (this.elevDrawTimer) clearTimeout(this.elevDrawTimer);
    this.elevDrawTimer = setTimeout(function () {
      self.elevDrawTimer = null;
      self.drawElevationProfile(self.lastElevBins);
    }, 60);
  },

  drawElevationProfile(bins) {
    var ctx = this.canvasCtx('elevCanvas');
    if (!ctx) return;
    var g = this.g;
    var w = g ? g.footW : 300;
    var h = g ? g.elevH : 54;
    ctx.fillStyle = C.band;
    ctx.fillRect(0, 0, w, h);
    if (!bins || bins.length < 4) return;
    var count = Math.floor(bins.length / 2);
    var padX = 8;
    var baseY = h - 4;
    var maxH = h - 22;
    ctx.strokeStyle = C.divider;
    ctx.lineWidth = 1;
    ctx.beginPath();
    ctx.moveTo(padX, baseY);
    ctx.lineTo(w - padX, baseY);
    ctx.stroke();
    var colW = Math.max(2, Math.floor((w - padX * 2) / count));
    for (var i = 0; i < count; i++) {
      var pct = clamp(bins[i * 2] || 10, 8, 100);
      var grade = bins[i * 2 + 1] || 1;
      var barH = Math.max(3, Math.round(pct / 100 * maxH));
      ctx.fillStyle = grade >= 4 ? C.coral : grade === 3 ? C.amber : grade === 2 ? C.cyan : C.accent;
      ctx.fillRect(padX + i * colW, baseY - barH, Math.max(1, colW - 1), barH);
    }
    var firstPct = clamp(bins[0] || 20, 8, 100);
    var pinTop = baseY - Math.round(firstPct / 100 * maxH) - 4;
    ctx.strokeStyle = C.text;
    ctx.lineWidth = 2;
    ctx.beginPath();
    ctx.moveTo(padX + 1, pinTop);
    ctx.lineTo(padX + 1, baseY);
    ctx.stroke();
    ctx.fillStyle = C.text;
    ctx.beginPath();
    ctx.arc(padX + 1, pinTop, 2.5, 0, Math.PI * 2);
    ctx.fill();
  }
};
