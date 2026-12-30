// 똥제국 운영 서버 (구글 Apps Script, 무료) — 순위표 + 쿠폰 + 통계 + 운영 화면을 한 곳에 합친 것.
// 순위표 서버의 Apps Script 프로젝트(시트에 붙은 것)에 이 코드를 통째로 붙여 넣어요. 주소는 하나예요.
// 바로 아래 두 줄만 바꾸면 돼요:
//   PASSWORD       : 운영 화면·쿠폰 비밀번호 (저장소엔 __PASSWORD__, 시트에 붙일 때만 바꿔요)
//   STATS_SHEET_ID : 예전 통계 시트 주소의 /d/ 와 /edit 사이 긴 글자. 비워 두면 이 시트에 새로 모아요.
var PASSWORD = "__PASSWORD__";
var STATS_SHEET_ID = "";

function doGet(e) {
  var p = (e && e.parameter) || {};
  try {
    if (p.action === "submit") return json_(Rank.submit(p));
    if (p.action === "top") return json_(Rank.top(p));
    if (p.action === "reward") return json_(Rank.reward(p));
    if (p.action === "redeem") return json_(Coupon.redeem(p.code, p.dev));
    if (p.action === "gifts") return json_(Gift.list(p.dev));
    if (p.action === "gift_ack") return json_(Gift.ack(p.dev, p.gid));
    if (p.action === "stats") return json_(Stats.record(p));
  } catch (err) {
    return json_({ ok: false, msg: "server" });
  }
  if (p.page === "gift") {
    return HtmlService.createHtmlOutput(Gift.html).setTitle("똥제국 선물")
      .addMetaTag("viewport", "width=device-width, initial-scale=1");
  }
  if (p.page === "coupon") {
    return HtmlService.createHtmlOutput(Coupon.html).setTitle("똥제국 쿠폰")
      .addMetaTag("viewport", "width=device-width, initial-scale=1");
  }
  return HtmlService.createHtmlOutput(Stats.html).setTitle("똥제국 운영")
    .addMetaTag("viewport", "width=device-width, initial-scale=1");
}

function json_(o) {
  return ContentService.createTextOutput(JSON.stringify(o)).setMimeType(ContentService.MimeType.JSON);
}

function statsSs_() {
  return STATS_SHEET_ID ? SpreadsheetApp.openById(STATS_SHEET_ID) : SpreadsheetApp.getActive();
}

// 화면(google.script.run)이 부르는 쪽
function dashData(pw) { return Stats.dashData(pw); }
function admin(pw, op, arg) { return Coupon.admin(pw, op, arg); }
function giftAdmin(pw, op, arg) { return Gift.admin(pw, op, arg); }

// ===================== 순위표 =====================
var Rank = (function () {
// 똥제국 순위표 서버 (구글 Apps Script, 무료). 구글 시트에 기록을 모아요.
// 시트에서 [확장 프로그램 → Apps Script]로 열어 이 코드를 붙여 넣어요 (시트에 붙은 스크립트).
// 일주일이 한 시즌이에요 (한국 시간 기준 매주 월요일 0시에 새 시즌, 시트 탭 이름은 그 주 월요일 날짜 S2026-12-07).
// 옛 한 달 시즌 탭(S2026-12)은 그대로 두면 지난 시즌으로 보상이 나가요.
// 받는 것: 무작위 기기 번호, 닉네임(욕설은 걸러요), 영웅, 나라, 버틴 시간. 그게 전부예요.
var SALT = "ddong-rank-v1";           // scripts/rank.gd 의 SALT 와 같아야 해요
var TZ = "Asia/Seoul";
var STAGES = 10;                      // 무대 0~9. 번호 10 은 무한의 탑 순위표 (점수 = 깬 층수, 난이도는 항상 0)
var TOWER = 10;
var MAX_TOWER = 100000;
var MIN_MS = 5000;                    // 5초보다 짧은 기록은 버려요
var MAX_MS = 3 * 3600 * 1000;         // 3시간보다 긴 기록은 버려요
var TOP_N = 20;
var MIN_BOARD = 5;                    // 이 인원보다 적은 순위표에선 상위 %를 안 쳐줘요(참여 보상만)
var MAX_SUBMITS_PER_MIN = 20;
var HEAD = ["키", "시즌", "무대", "어려움", "기기", "닉네임", "영웅", "나라", "시간(ms)", "갱신"];
var DEFAULT_NICK = "똥 용사";
// 닉네임 금칙어: tests/name_filter_words.gd BAD_WORDS 와 같아야 해요 (tests/rank_test.gd 가 맞는지 확인해요)
var BAD_WORDS = ["씨발","시발","씨빨","시빨","씨바","시바","쉬발","씹","좆","조까","좃","존나","존니","졸라","조낸","병신","븅신","빙신","개새","새끼","색히","쌔끼","개년","년놈","미친놈","미친년","미쳤","지랄","염병","옘병","썅","쌍놈","쌍년","엿먹","꺼져","닥쳐","뒤져","죽어","죽여","뒈","아가리","좆밥","느금","니미","니애미","느그","애미","에미","패드립","앰창","엠창","호로","후레","보지","자지","섹스","섹시","성기","고추맛","빨아","딸딸","딸치","야동","야사","변태","강간","성폭","음란","창녀","걸레","창놈","몸캠","조건만남","장애","찐따","한남","김치녀","된장녀","맘충","틀딱","홍어","쪽바리","짱깨","깜둥","일베","메갈","운지","노무현","fuck","fxxk","shit","bitch","bastard","asshole","dick","cock","pussy","slut","whore","sex","porn","nigg","fag","rape","cunt","damn"];
var LEET = {"0":"o","1":"i","3":"e","4":"a","5":"s","7":"t","8":"b","@":"a","$":"s","!":"i","|":"i","+":"t"};



// ---------- 시즌 ----------
var KST_MS = 9 * 3600 * 1000, DAY_MS = 86400000;
// 이번 주 월요일 0시(한국)의 UTC 시각(ms)
function weekStart_(d) {
  var k = d.getTime() + KST_MS;                         // 한국 시계를 UTC 필드로 읽기
  var dayStart = Math.floor(k / DAY_MS) * DAY_MS;
  var dow = new Date(dayStart).getUTCDay();             // 0=일 ... 6=토
  return dayStart - ((dow + 6) % 7) * DAY_MS - KST_MS;
}
function ym_(d) { return Utilities.formatDate(new Date(weekStart_(d)), TZ, "yyyy-MM-dd"); }
function epoch_(p) { var n = Math.floor(Number(p.ep) || 0); return Math.max(0, Math.min(99, n)); }
function seasonKey_(p, d) { var e = epoch_(p); return "S" + ym_(d || new Date()) + (e > 0 ? "e" + e : ""); }
// 이번 시즌이 끝날 때까지 남은 날 (다음 월요일 0시(한국)까지, 올림. 1~7)
function daysLeft_() {
  var now = new Date();
  var next = weekStart_(now) + 7 * DAY_MS;
  return Math.max(1, Math.ceil((next - now.getTime()) / DAY_MS));
}

function sheet_(name, create) {
  var ss = SpreadsheetApp.getActive();
  var sh = ss.getSheetByName(name);
  if (!sh && create) {
    sh = ss.insertSheet(name);
    if (name.charAt(0) === "S") sh.appendRow(HEAD); else sh.appendRow(["키", "시즌", "기기", "결과", "상위 %", "받은 때"]);
    sh.setFrozenRows(1);
  }
  return sh;
}

// ---------- 닉네임 ----------
function cleanNick_(raw) {
  var s = String(raw || "").replace(/[^A-Za-z0-9가-힣ㄱ-ㅎㅏ-ㅣ _\-]/g, "").replace(/\s+/g, " ").trim().slice(0, 8);
  if (s.length < 1 || isBad_(s)) return DEFAULT_NICK;
  return s;
}
function letters_(s, leet) {
  var out = "";
  for (var i = 0; i < s.length; i++) {
    var c = s.charAt(i);
    if (leet && LEET[c]) c = LEET[c];
    if (/[가-힣a-z]/.test(c)) out += c;
  }
  return out;
}
var BAD_JAMO = ["ㅅㅂ","ㅆㅂ","ㅂㅅ","ㅄ","ㅈㄹ","ㅁㅊ","ㅈㄴ","ㅈㅅ","ㄲㅈ","ㅅㅋ","ㄱㅅㄲ","ㅆㅅㄲ","ㅂㅈ","ㅈㅈ","ㅅㅅ","ㅇㅁ","ㄷㅊ","ㅆㅂㄹㅁ","ㅈㄲ","ㅗ","ㅔㅔ"];
function isBad_(name) {
  var low = name.toLowerCase();
  var jamo = low.replace(/[^ㄱ-ㅣ]/g, "");
  for (var j = 0; j < BAD_JAMO.length; j++) if (jamo.indexOf(BAD_JAMO[j]) >= 0) return true;
  var plain = letters_(low, false), leet = letters_(low, true);
  for (var i = 0; i < BAD_WORDS.length; i++) {
    if (plain.indexOf(BAD_WORDS[i]) >= 0 || leet.indexOf(BAD_WORDS[i]) >= 0) return true;
  }
  return false;
}

// ---------- 올리기 ----------
function sig_(dev, stage, hard, ms) {
  var raw = [SALT, dev, stage, hard, ms].join("|");
  var bytes = Utilities.computeDigest(Utilities.DigestAlgorithm.SHA_256, raw, Utilities.Charset.UTF_8);
  var hex = "";
  for (var i = 0; i < bytes.length; i++) hex += ("0" + (bytes[i] & 255).toString(16)).slice(-2);
  return hex.slice(0, 16);
}
function dev_(p) { return String(p.dev || "").replace(/[^A-Za-z0-9]/g, "").slice(0, 16); }
function code_(s) { return String(s || "").replace(/[^A-Za-z0-9_\-]/g, "").slice(0, 16); }

function submit_(p) {
  var dev = dev_(p);
  var stage = Math.floor(Number(p.stage));
  var hard = p.hard === "2" ? 2 : (p.hard === "1" ? 1 : 0);    // 0 일반, 1 어려움, 2 지옥
  var ms = Math.floor(Number(p.ms));
  var tower = stage === TOWER;
  if (tower) hard = 0;
  var msOk = tower ? (ms >= 1 && ms <= MAX_TOWER) : (ms >= MIN_MS && ms <= MAX_MS);
  if (dev.length < 6 || !(stage >= 0 && stage <= STAGES) || !msOk) return { ok: false, msg: "bad" };
  if (String(p.sig) !== sig_(dev, stage, hard, ms)) return { ok: false, msg: "sig" };
  var cache = CacheService.getScriptCache();
  var ck = "n" + dev;
  var n = Number(cache.get(ck) || 0);
  if (n >= MAX_SUBMITS_PER_MIN) return { ok: false, msg: "slow" };
  cache.put(ck, String(n + 1), 60);
  var lock = LockService.getScriptLock();
  lock.waitLock(15000);
  try {
    var season = seasonKey_(p);
    var sh = sheet_(season, true);
    var key = stage + "|" + hard + "|" + dev;
    var nick = cleanNick_(p.nick), hero = code_(p.hero), country = code_(p.country).slice(0, 4);
    var cell = sh.getRange(2, 1, Math.max(1, sh.getLastRow() - 1), 1).createTextFinder(key).matchEntireCell(true).findNext();
    var now = Utilities.formatDate(new Date(), TZ, "yyyy-MM-dd HH:mm");
    var improved = true;
    if (cell && sh.getLastRow() >= 2) {
      var r = cell.getRow();
      var old = Number(sh.getRange(r, 9).getValue());
      if (ms > old) {
        sh.getRange(r, 6, 1, 5).setValues([[nick, hero, country, ms, now]]);
      } else {
        improved = false;
        sh.getRange(r, 6).setValue(nick);     // 닉네임 바꾼 것만 반영
      }
    } else {
      sh.appendRow([key, season, stage, hard, dev, nick, hero, country, ms, now]);
    }
    cache.remove("t" + season + "|" + stage + "|" + hard);
    return { ok: true, improved: improved, nick: nick };
  } finally {
    lock.releaseLock();
  }
}

// ---------- 순위 보기 ----------
function rows_(season, stage, hard) {
  var sh = sheet_(season, false);
  if (!sh || sh.getLastRow() < 2) return [];
  var vals = sh.getRange(2, 1, sh.getLastRow() - 1, 10).getValues();
  var out = [];
  for (var i = 0; i < vals.length; i++) {
    var v = vals[i];
    if (Number(v[2]) === stage && Number(v[3]) === hard) out.push({ dev: String(v[4]), nick: String(v[5]), hero: String(v[6]), country: String(v[7]), ms: Number(v[8]) });
  }
  out.sort(function (a, b) { return b.ms - a.ms; });
  return out;
}

function top_(p) {
  var stage = Math.floor(Number(p.stage)), hard = p.hard === "2" ? 2 : (p.hard === "1" ? 1 : 0);
  if (!(stage >= 0 && stage <= STAGES)) return { ok: false };
  if (stage === TOWER) hard = 0;
  var season = seasonKey_(p);
  var ck = "t" + season + "|" + stage + "|" + hard;
  var cache = CacheService.getScriptCache();
  var hit = cache.get(ck);
  var all;
  if (hit) {
    all = JSON.parse(hit);
  } else {
    all = rows_(season, stage, hard);
    var slim = all.map(function (r) { return [r.dev, r.nick, r.hero, r.country, r.ms]; });
    var s = JSON.stringify(slim);
    if (s.length < 90000) cache.put(ck, s, 60);   // 1분 동안 같은 순위를 나눠 써요 (호출 한도 아끼기)
    all = slim;
  }
  all = all.map(function (r) { return Array.isArray(r) ? { dev: r[0], nick: r[1], hero: r[2], country: r[3], ms: r[4] } : r; });
  var dev = dev_(p), top = [], me = null, seen = {}, n = 0;
  for (var i = 0; i < all.length; i++) {
    // 같은 닉네임은 가장 좋은 기록 한 줄만 (이미 높은 순으로 정렬돼 있어요). 욕 닉네임은 기본 이름으로 보여요.
    var nick = isBad_(all[i].nick) ? DEFAULT_NICK : all[i].nick;
    var nk = nick.toLowerCase();
    var mineRow = dev && all[i].dev === dev;
    if (nick !== DEFAULT_NICK && seen[nk] !== undefined) {    // 기본 이름(똥 용사)은 여러 명이라 한 줄로 합치지 않아요
      if (mineRow && !me) me = seen[nk];
      continue;
    }
    n++;
    var e = { rank: n, name: nick, score: all[i].ms, hero: all[i].hero, country: all[i].country };
    if (nick !== DEFAULT_NICK) seen[nk] = e;
    if (n <= TOP_N) top.push(e);
    if (mineRow) me = e;
  }
  return { ok: true, season: season, days_left: daysLeft_(), total: n, top: top, me: me };
}

// ---------- 시즌 보상 ----------
// 끝난 시즌(이번 달이 아닌 달, 같은 epoch)에서 아직 안 받은 가장 오래된 것을 하나 알려 줘요.
// 무대·난이도 20개 순위표 중 가장 좋은 상위 %로 등급을 정해요. 받았다고 시트에 적어 두면 두 번 못 받아요.
function tier_(pct) {
  if (pct <= 1) return "top1";
  if (pct <= 10) return "top10";
  if (pct <= 30) return "top30";
  if (pct <= 50) return "top50";
  return "join";
}
function reward_(p) {
  var dev = dev_(p);
  if (dev.length < 6) return { ok: false };
  var e = epoch_(p), cur = seasonKey_(p);
  var ss = SpreadsheetApp.getActive();
  // 주 단위 탭(S2026-12-07)과 옛 월 단위 탭(S2026-12) 둘 다 지난 시즌이면 보상 대상이에요
  var re = new RegExp("^S\\d{4}-\\d{2}(-\\d{2})?" + (e > 0 ? "e" + e : "") + "$");
  var names = ss.getSheets().map(function (s) { return s.getName(); }).filter(function (n) { return re.test(n) && n !== cur && n < cur; });
  names.sort();
  names = names.slice(-3);    // 최근 3시즌까지만
  var lock = LockService.getScriptLock();
  lock.waitLock(15000);
  try {
    var done = sheet_("수령", true);
    for (var i = 0; i < names.length; i++) {
      var season = names[i], key = season + "|" + dev;
      if (done.getLastRow() >= 2 && done.getRange(2, 1, done.getLastRow() - 1, 1).createTextFinder(key).matchEntireCell(true).findNext()) continue;
      var best = 101, played = false;
      for (var stage = 0; stage <= STAGES; stage++) for (var hard = 0; hard < 3; hard++) {
        var rows = rows_(season, stage, hard), idx = -1;
        for (var k = 0; k < rows.length; k++) if (rows[k].dev === dev) { idx = k; break; }
        if (idx < 0) continue;
        played = true;
        if (rows.length >= MIN_BOARD) best = Math.min(best, (idx + 1) / rows.length * 100);
      }
      if (!played) continue;    // 이 시즌엔 안 놀았어요
      var tier = best <= 100 ? tier_(best) : "join";
      done.appendRow([key, season, dev, tier, best <= 100 ? Math.round(best * 10) / 10 : "", Utilities.formatDate(new Date(), TZ, "yyyy-MM-dd HH:mm")]);
      return { ok: true, found: true, season: season.slice(1).replace(/e\d+$/, ""), tier: tier, pct: best <= 100 ? Math.round(best * 10) / 10 : 0 };
    }
    return { ok: true, found: false };
  } finally {
    lock.releaseLock();
  }
}

// 선물 화면에서 닉네임으로 기기 번호를 찾아요 (최근 두 시즌 시트, 운영 화면에서만)
function find_(q) {
  q = String(q || "").toLowerCase().replace(/\s/g, "");
  if (q.length < 1) return [];
  var names = SpreadsheetApp.getActive().getSheets().map(function (x) { return x.getName(); })
    .filter(function (n) { return /^S\d/.test(n); }).sort().reverse().slice(0, 2);
  var seen = {}, out = [];
  names.forEach(function (n) {
    var sh = sheet_(n, false);
    if (!sh || sh.getLastRow() < 2) return;
    sh.getRange(2, 5, sh.getLastRow() - 1, 2).getValues().forEach(function (r) {
      var dev = String(r[0]), nick = String(r[1]);
      if (!seen[dev] && nick.toLowerCase().replace(/\s/g, "").indexOf(q) >= 0 && out.length < 10) { seen[dev] = 1; out.push({ dev: dev, nick: nick }); }
    });
  });
  return out;
}

return { submit: submit_, top: top_, reward: reward_, find: find_ };
})();

// ===================== 쿠폰 =====================
var Coupon = (function () {
// 똥제국 쿠폰 서버 (구글 Apps Script, 무료). 운영 화면과 게임의 쿠폰 확인을 한 곳에서 해요.
// 아래 PASSWORD 줄의 비밀번호만 원하는 걸로 바꿀 수 있어요.

var ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
var MAX_COINS = 1000000, MAX_RUNES = 3, MAX_RUNE_GRADE = 2, MAX_PEOPLE = 500;
var PRESETS = {
  coins1000: { coins: 1000, rn: 0, rg: 0, name: "똥전 1,000" },
  coins5000: { coins: 5000, rn: 0, rg: 0, name: "똥전 5,000" },
  rune: { coins: 0, rn: 1, rg: 1, name: "룬 하나(고급)" }
};



function normalize_(raw) {
  var s = String(raw || "").toUpperCase(), out = "";
  for (var i = 0; i < s.length; i++) if (ALPHABET.indexOf(s[i]) >= 0) out += s[i];
  return out;
}

// 게임이 부르는 쪽: 코드 확인 + 한 기기 한 번 + 전체 인원 제한
function redeem_(rawCode, rawDev) {
  var dev = String(rawDev || "").replace(/[^A-Za-z0-9]/g, "").slice(0, 16);
  if (dev.length < 6) return { ok: false, msg: "기기를 확인하지 못했어요" };
  var cache = CacheService.getScriptCache(), fk = "f" + dev;
  if (Number(cache.get(fk) || 0) >= 5) return { ok: false, msg: "여러 번 틀려서 잠깐 쉬어요. 10분 뒤에 다시 해 주세요" };
  var code = normalize_(rawCode);
  var lock = LockService.getScriptLock();
  lock.waitLock(10000);
  try {
    var props = PropertiesService.getScriptProperties();
    var raw = code.length === 12 ? props.getProperty("k:" + code) : null;
    if (!raw) {
      cache.put(fk, String(Number(cache.get(fk) || 0) + 1), 600);
      return { ok: false, bad: true, msg: "없는 코드예요. 다시 확인해 주세요" };
    }
    var c = JSON.parse(raw);
    if (c.off) return { ok: false, msg: "이 쿠폰은 더 쓸 수 없어요" };
    if (c.exp && Utilities.formatDate(new Date(), "Asia/Seoul", "yyyy-MM-dd") > c.exp)
      return { ok: false, msg: "기한이 지난 쿠폰이에요" };
    var devs = (props.getProperty("d:" + code) || "").split(",").filter(String);
    if (devs.indexOf(dev) >= 0) return { ok: false, msg: "이미 쓴 쿠폰이에요" };
    if (c.max > 0 && devs.length >= c.max) return { ok: false, msg: "쿠폰이 모두 나갔어요" };
    devs.push(dev);
    props.setProperty("d:" + code, devs.join(","));
    return { ok: true, coins: c.coins, rune_grade: c.rg, rune_n: c.rn };
  } finally {
    lock.releaseLock();
  }
}

// 운영 화면이 부르는 쪽 (비밀번호 확인)
function admin(pw, op, arg) {
  var cache = CacheService.getScriptCache();
  if (Number(cache.get("adminfail") || 0) >= 10) return { ok: false, msg: "잠깐 쉬었다 하세요 (10분)" };
  if (String(pw) !== PASSWORD) {
    cache.put("adminfail", String(Number(cache.get("adminfail") || 0) + 1), 600);
    return { ok: false, msg: "비밀번호가 달라요" };
  }
  var props = PropertiesService.getScriptProperties();
  if (op === "list" || op === "ping") return { ok: true, list: list_(props) };
  if (op === "make") {
    var pr = PRESETS[arg.preset];
    if (arg.preset === "custom") {
      var cc = Math.floor(Number(arg.coins) || 0);
      if (cc < 1) return { ok: false, msg: "똥전을 1 이상으로 적어 주세요" };
      cc = Math.min(cc, MAX_COINS);
      pr = { coins: cc, rn: 0, rg: 0, name: "똥전 " + String(cc).replace(/\B(?=(\d{3})+(?!\d))/g, ",") };
    }
    if (!pr) return { ok: false, msg: "종류를 골라 주세요" };
    var people = Math.max(0, Math.min(MAX_PEOPLE, Number(arg.people) || 0));
    var code;
    do {
      code = "";
      for (var i = 0; i < 12; i++) code += ALPHABET[Math.floor(Math.random() * ALPHABET.length)];
    } while (props.getProperty("k:" + code));
    var c = { coins: Math.min(pr.coins, MAX_COINS), rn: Math.min(pr.rn, MAX_RUNES), rg: Math.min(pr.rg, MAX_RUNE_GRADE),
              max: people, exp: "", off: false, name: pr.name, t: new Date().getTime() };
    props.setProperty("k:" + code, JSON.stringify(c));
    return { ok: true, code: code, name: c.name, list: list_(props) };
  }
  if (op === "toggle") {
    var key = "k:" + normalize_(arg.code), r = props.getProperty(key);
    if (!r) return { ok: false, msg: "없는 쿠폰이에요" };
    var o = JSON.parse(r);
    o.off = !o.off;
    props.setProperty(key, JSON.stringify(o));
    return { ok: true, list: list_(props) };
  }
  return { ok: false, msg: "알 수 없는 요청" };
}

function list_(props) {
  var all = props.getProperties(), out = [];
  for (var k in all) {
    if (k.indexOf("k:") !== 0) continue;
    var code = k.slice(2), c = JSON.parse(all[k]);
    var used = (all["d:" + code] || "").split(",").filter(String).length;
    out.push({ code: code, name: c.name, max: c.max, used: used, off: c.off, t: c.t });
  }
  out.sort(function (a, b) { return b.t - a.t; });
  return out.slice(0, 50);
}

var ADMIN_HTML = `<!DOCTYPE html><html lang="ko"><head><meta charset="utf-8">
<style>
body{margin:0;background:#fff8ec;color:#4a2e1a;font:18px/1.5 sans-serif}
main{max-width:520px;margin:0 auto;padding:18px}
h1{font-size:26px;margin:6px 0 14px}
input,select{width:100%;padding:14px;font-size:20px;border:2px solid #ead9c0;border-radius:12px;box-sizing:border-box}
button{font:inherit;font-weight:700;border:0;border-radius:14px;padding:16px;background:#e08a1e;color:#fff;cursor:pointer;width:100%}
button.opt{background:#fff;color:#4a2e1a;border:3px solid #ead9c0;margin-bottom:10px}
button.opt.sel{border-color:#e08a1e;background:#fff0d0}
button.big{font-size:24px;padding:20px;margin:14px 0}
button.small{width:auto;padding:6px 12px;font-size:14px;background:#f1e4cf;color:#4a2e1a}
.msg{color:#c0392b;font-weight:700;min-height:26px;margin:8px 0}
.new{background:#fff3d6;border:3px dashed #e08a1e;border-radius:16px;padding:16px;text-align:center;margin:12px 0}
.new b{display:block;font-size:30px;letter-spacing:2px;margin:6px 0 12px}
.card{background:#fff;border-radius:14px;padding:14px;margin:12px 0;border:1px solid #ead9c0}
.row{display:flex;justify-content:space-between;align-items:center;gap:8px;border-bottom:1px solid #ead9c0;padding:8px 0;font-size:16px}
.hint{color:#8a6a50;font-size:14px;margin:4px 0}.hidden{display:none}h2{font-size:20px;margin:18px 0 6px}
</style></head><body><main>
<h1>🪙 똥제국 쿠폰</h1>
<div id="login"><input id="pw" type="password" placeholder="비밀번호"><div class="msg" id="lmsg"></div><button id="go">들어가기</button></div>
<div id="app" class="hidden">
<h2>1. 무엇을 줄까요?</h2>
<button class="opt sel" data-p="coins1000">똥전 1,000</button>
<button class="opt" data-p="coins5000">똥전 5,000</button>
<button class="opt" data-p="rune">룬 하나</button>
<button class="opt" data-p="custom">똥전 직접 정하기</button>
<input id="coins" type="number" min="1" max="1000000" value="2000" placeholder="똥전 개수 (최대 1,000,000)" class="hidden">
<h2>2. 몇 명까지 받을 수 있나요?</h2>
<input id="people" type="number" min="0" max="500" value="100" placeholder="명 수 (비우면 제한 없음)">
<div class="hint">비우거나 0이면 제한 없음 (최대 500명)</div>
<button class="big" id="make">쿠폰 만들기</button>
<div class="msg" id="mmsg"></div>
<div id="newbox"></div>
<h2>만든 쿠폰</h2>
<div class="card" id="list">...</div>
</div>
</main>
${"<scr"+"ipt>"}
var pw="",preset="coins1000",PN={coins1000:"똥전 1,000",coins5000:"똥전 5,000",rune:"룬 하나"};
function $(i){return document.getElementById(i)}
function pretty(c){return c.replace(/(.{4})(?=.)/g,"$1-")}
function call(op,arg,ok){google.script.run.withSuccessHandler(ok).withFailureHandler(function(){$("mmsg").textContent="연결이 안 됐어요. 다시 해 보세요"}).admin(pw,op,arg)}
function render(list){
  var h="";
  list.forEach(function(c){
    h+='<div class="row"><span>'+pretty(c.code)+'<br>'+c.name+' · '+c.used+'/'+(c.max||"∞")+'명'+(c.off?' · 꺼짐':'')+'</span><button class="small" data-c="'+c.code+'">'+(c.off?"켜기":"끄기")+'</button></div>';
  });
  $("list").innerHTML=h||"아직 없어요";
}
$("go").onclick=function(){
  pw=$("pw").value;tryLogin();
};
function tryLogin(){
  google.script.run.withSuccessHandler(function(r){
    if(!r.ok){try{localStorage.removeItem("opw")}catch(e){}$("lmsg").textContent=r.msg;return}
    try{localStorage.setItem("opw",pw)}catch(e){}
    $("login").className="hidden";$("app").className="";render(r.list);
  }).admin(pw,"ping",{});
}
try{var sp=localStorage.getItem("opw");if(sp){pw=sp;tryLogin()}}catch(e){}
document.querySelectorAll(".opt").forEach(function(b){b.onclick=function(){
  preset=b.dataset.p;document.querySelectorAll(".opt").forEach(function(x){x.className="opt"});b.className="opt sel";$("coins").className=preset==="custom"?"":"hidden"}});
$("make").onclick=function(){
  $("make").disabled=true;$("mmsg").textContent="";
  call("make",{preset:preset,coins:$("coins").value,people:$("people").value},function(r){
    $("make").disabled=false;
    if(!r.ok){$("mmsg").textContent=r.msg;return}
    var text="똥제국의 위기 쿠폰 코드예요! 게임 첫 화면 '쿠폰'에서 넣어 주세요 → "+pretty(r.code);
    $("newbox").innerHTML='<div class="new">'+r.name+'<b>'+pretty(r.code)+'</b><button id="cp">복사하기</button></div>';
    $("cp").onclick=function(){
      var t=document.createElement("textarea");t.value=text;document.body.appendChild(t);t.select();
      try{document.execCommand("copy");$("cp").textContent="복사했어요! 카톡에 붙여 넣으세요"}catch(e){$("cp").textContent="길게 눌러 직접 복사해 주세요"}
      document.body.removeChild(t)};
    render(r.list);
  });
};
$("list").onclick=function(e){var c=e.target.dataset&&e.target.dataset.c;if(c)call("toggle",{code:c},function(r){if(r.ok)render(r.list)})};
${"</scr"+"ipt>"}</body></html>`;

return { redeem: redeem_, admin: admin, html: ADMIN_HTML };
})();

// ===================== 운영 선물 (익명 기기 번호 앞으로, 한 번만) =====================
// docs/gift-by-id.md. 운영 화면(?page=gift)에서 기기 번호(또는 닉네임으로 찾기) 앞으로 똥전을 '보류'에 넣고,
// 게임이 켜질 때 gifts 로 받아 적용한 뒤 gift_ack 로 '받음' 처리해요. 이름·메일 같은 개인 정보는 안 받아요.
var Gift = (function () {
var MAX_COINS = 100000;      // 선물 한 건 상한 (쿠폰 상한과 따로) — scripts/gift.gd MAX_COINS 와 같아야 해요
var MAX_PENDING = 5;         // 기기 하나에 쌓아 둘 수 있는 선물
var DEFAULT_DAYS = 30;
var ID_CHARS = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";

function dev_(d) { return String(d || "").replace(/[^A-Za-z0-9]/g, "").slice(0, 16); }
function today_() { return Utilities.formatDate(new Date(), "Asia/Seoul", "yyyy-MM-dd"); }
function load_(props, dev) { try { return JSON.parse(props.getProperty("g:" + dev) || "[]"); } catch (e) { return []; } }
function save_(props, dev, arr) { if (arr.length) props.setProperty("g:" + dev, JSON.stringify(arr)); else props.deleteProperty("g:" + dev); }
function live_(arr) { var t = today_(); return arr.filter(function (g) { return !g.exp || g.exp >= t; }); }

function log_(g, dev, status) {
  var ss = SpreadsheetApp.getActive(), sh = ss.getSheetByName("선물 기록");
  if (!sh) { sh = ss.insertSheet("선물 기록"); sh.appendRow(["선물", "기기 앞4", "똥전", "메모", "상태", "바뀐 때"]); sh.setFrozenRows(1); }
  var now = Utilities.formatDate(new Date(), "Asia/Seoul", "yyyy-MM-dd HH:mm");
  var cell = sh.getLastRow() >= 2 ? sh.getRange(2, 1, sh.getLastRow() - 1, 1).createTextFinder(g.id).matchEntireCell(true).findNext() : null;
  if (cell) sh.getRange(cell.getRow(), 5, 1, 2).setValues([[status, now]]);
  else sh.appendRow([g.id, dev.slice(0, 4), g.coins, g.memo || "", status, now]);
}

// 게임이 부르는 쪽: 이 기기 앞으로 온 보류 선물 (지우지 않아요)
function list_(rawDev) {
  var dev = dev_(rawDev);
  if (dev.length < 6) return { ok: false, msg: "bad" };
  var cache = CacheService.getScriptCache(), ck = "gq" + dev, n = Number(cache.get(ck) || 0);
  if (n >= 10) return { ok: false, msg: "slow" };
  cache.put(ck, String(n + 1), 60);
  var arr = live_(load_(PropertiesService.getScriptProperties(), dev));
  return { ok: true, list: arr.map(function (g) { return { id: g.id, coins: Math.min(g.coins, MAX_COINS), memo: g.memo || "" }; }) };
}

// 게임이 부르는 쪽: 받았어요 → 보류에서 빼고 '받음'으로 적어요 (다시 불러도 한 번만)
function ack_(rawDev, rawId) {
  var dev = dev_(rawDev), id = String(rawId || "").replace(/[^A-Z0-9]/g, "").slice(0, 8);
  if (dev.length < 6 || id.length < 4) return { ok: false, msg: "bad" };
  var lock = LockService.getScriptLock();
  lock.waitLock(10000);
  try {
    var props = PropertiesService.getScriptProperties(), arr = load_(props, dev), hit = null;
    var rest = arr.filter(function (g) { if (g.id === id) { hit = g; return false; } return true; });
    if (!hit) return { ok: true, done: false };
    save_(props, dev, rest);
    log_(hit, dev, "받음");
    return { ok: true, done: true };
  } finally { lock.releaseLock(); }
}

// 운영 화면이 부르는 쪽 (비밀번호 확인)
function admin_(pw, op, arg) {
  var cache = CacheService.getScriptCache();
  if (Number(cache.get("adminfail") || 0) >= 10) return { ok: false, msg: "잠깐 쉬었다 하세요 (10분)" };
  if (String(pw) !== PASSWORD) {
    cache.put("adminfail", String(Number(cache.get("adminfail") || 0) + 1), 600);
    return { ok: false, msg: "비밀번호가 달라요" };
  }
  arg = arg || {};
  var props = PropertiesService.getScriptProperties();
  if (op === "ping" || op === "list") return { ok: true, list: pending_(props) };
  if (op === "find") return { ok: true, found: Rank.find(arg.q) };
  var lock = LockService.getScriptLock();
  lock.waitLock(10000);
  try {
    if (op === "add") {
      var dev = dev_(arg.dev), coins = Math.floor(Number(arg.coins) || 0);
      if (dev.length < 6) return { ok: false, msg: "기기 번호를 적어 주세요" };
      if (coins < 1) return { ok: false, msg: "똥전을 1 이상으로 적어 주세요" };
      coins = Math.min(coins, MAX_COINS);
      var days = Math.max(1, Math.min(90, Math.floor(Number(arg.days) || DEFAULT_DAYS)));
      var arr = live_(load_(props, dev));
      if (arr.length >= MAX_PENDING) return { ok: false, msg: "이 기기에 아직 안 받은 선물이 " + MAX_PENDING + "개예요" };
      var id;
      do { id = ""; for (var i = 0; i < 8; i++) id += ID_CHARS[Math.floor(Math.random() * ID_CHARS.length)]; } while (exists_(props, id));
      var exp = Utilities.formatDate(new Date(Date.now() + days * 86400000), "Asia/Seoul", "yyyy-MM-dd");
      var g = { id: id, coins: coins, memo: String(arg.memo || "").replace(/[<>&"]/g, "").slice(0, 40), t: Date.now(), exp: exp };
      arr.push(g);
      save_(props, dev, arr);
      log_(g, dev, "보류");
      return { ok: true, id: id, coins: coins, list: pending_(props) };
    }
    if (op === "cancel") {
      var cid = String(arg.id || ""), all = props.getProperties(), done = false;
      Object.keys(all).forEach(function (k) {
        if (k.indexOf("g:") !== 0) return;
        var d = k.slice(2), a = load_(props, d), hit = null;
        var rest = a.filter(function (x) { if (x.id === cid) { hit = x; return false; } return true; });
        if (hit) { save_(props, d, rest); log_(hit, d, "취소"); done = true; }
      });
      return { ok: done, msg: done ? "" : "이미 받았거나 없는 선물이에요", list: pending_(props) };
    }
  } finally { lock.releaseLock(); }
  return { ok: false, msg: "알 수 없는 요청" };
}

function exists_(props, id) {
  var all = props.getProperties();
  return Object.keys(all).some(function (k) { return k.indexOf("g:") === 0 && all[k].indexOf('"' + id + '"') >= 0; });
}

function pending_(props) {
  var all = props.getProperties(), out = [];
  Object.keys(all).forEach(function (k) {
    if (k.indexOf("g:") !== 0) return;
    live_(load_(props, k.slice(2))).forEach(function (g) { out.push({ id: g.id, dev: k.slice(2), coins: g.coins, memo: g.memo || "", exp: g.exp, t: g.t }); });
  });
  out.sort(function (a, b) { return b.t - a.t; });
  return out.slice(0, 50);
}

var GIFT_HTML = `<!DOCTYPE html><html lang="ko"><head><meta charset="utf-8">
<style>
body{margin:0;background:#fff8ec;color:#4a2e1a;font:18px/1.5 sans-serif}
main{max-width:520px;margin:0 auto;padding:18px}
h1{font-size:26px;margin:6px 0 14px}h2{font-size:20px;margin:18px 0 6px}
input{width:100%;padding:14px;font-size:20px;border:2px solid #ead9c0;border-radius:12px;box-sizing:border-box;margin-bottom:8px}
button{font:inherit;font-weight:700;border:0;border-radius:14px;padding:16px;background:#e08a1e;color:#fff;cursor:pointer;width:100%}
button.small{width:auto;padding:6px 12px;font-size:14px;background:#f1e4cf;color:#4a2e1a}
.msg{color:#c0392b;font-weight:700;min-height:26px;margin:8px 0}.ok{color:#2e8b3a}
.card{background:#fff;border-radius:14px;padding:14px;margin:12px 0;border:1px solid #ead9c0}
.row{display:flex;justify-content:space-between;align-items:center;gap:8px;border-bottom:1px solid #ead9c0;padding:8px 0;font-size:16px}
.hint{color:#8a6a50;font-size:14px;margin:4px 0}.hidden{display:none}
</style></head><body><main>
<h1>🎁 똥제국 선물</h1>
<div id="login"><input id="pw" type="password" placeholder="비밀번호"><div class="msg" id="lmsg"></div><button id="go">들어가기</button></div>
<div id="app" class="hidden">
<h2>1. 누구에게?</h2>
<input id="q" placeholder="닉네임으로 찾기 (이번·지난 주 순위표)"><button class="small" id="fq">찾기</button>
<div id="found"></div>
<input id="dev" placeholder="기기 번호 (게임 설정의 '내 선물 번호')">
<h2>2. 얼마?</h2>
<input id="coins" type="number" min="1" max="100000" placeholder="똥전 (1~100,000)">
<input id="memo" maxlength="40" placeholder="메모 (게임에 보여요, 40자, 개인 정보는 적지 마세요)">
<input id="days" type="number" min="1" max="90" value="30" placeholder="며칠 안에 받아야 해요">
<button id="add">보류 목록에 넣기</button>
<div class="msg" id="mmsg"></div>
<h2>아직 안 받은 선물</h2>
<div class="card" id="list">...</div>
<div class="hint">받으면 목록에서 사라지고 시트 '선물 기록'에 '받음'으로 남아요. 기기를 바꾸면 번호가 달라지니 그땐 새 번호로 다시 넣고 옛 건 취소하세요.</div>
</div>
</main>
${"<scr"+"ipt>"}
var pw="";
function $(i){return document.getElementById(i)}
function esc(s){return String(s).replace(/[&<>"]/g,function(c){return {"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;"}[c]})}
function call(op,arg,ok){google.script.run.withSuccessHandler(ok).withFailureHandler(function(){$("mmsg").textContent="연결이 안 됐어요. 다시 해 보세요"}).giftAdmin(pw,op,arg)}
function render(list){
  var h="";
  list.forEach(function(g){h+='<div class="row"><span>'+esc(g.dev)+'<br>똥전 '+g.coins+(g.memo?' · '+esc(g.memo):'')+' · ~'+g.exp+'</span><button class="small" data-c="'+g.id+'">취소</button></div>'});
  $("list").innerHTML=h||"없어요";
}
function tryLogin(){call("ping",{},function(r){if(!r.ok){try{localStorage.removeItem("opw")}catch(e){}$("lmsg").textContent=r.msg;return}try{localStorage.setItem("opw",pw)}catch(e){}$("login").className="hidden";$("app").className="";render(r.list)})}
$("go").onclick=function(){pw=$("pw").value;tryLogin()};
try{var sp=localStorage.getItem("opw");if(sp){pw=sp;tryLogin()}}catch(e){}
$("fq").onclick=function(){call("find",{q:$("q").value},function(r){
  if(!r.ok){$("mmsg").textContent=r.msg;return}
  var h="";r.found.forEach(function(f){h+='<button class="small" data-d="'+esc(f.dev)+'">'+esc(f.nick)+' · '+esc(f.dev)+'</button> '});
  $("found").innerHTML=h||'<div class="hint">없어요. 기기 번호를 직접 적어 주세요</div>'})};
$("found").onclick=function(e){var d=e.target.dataset&&e.target.dataset.d;if(d)$("dev").value=d};
$("add").onclick=function(){
  $("add").disabled=true;$("mmsg").className="msg";$("mmsg").textContent="";
  call("add",{dev:$("dev").value,coins:$("coins").value,memo:$("memo").value,days:$("days").value},function(r){
    $("add").disabled=false;
    if(!r.ok){$("mmsg").textContent=r.msg;return}
    $("mmsg").className="msg ok";$("mmsg").textContent="넣었어요! 그 기기가 게임을 켜면 받아요 (똥전 "+r.coins+")";render(r.list)})};
$("list").onclick=function(e){var c=e.target.dataset&&e.target.dataset.c;if(c)call("cancel",{id:c},function(r){if(!r.ok)$("mmsg").textContent=r.msg;render(r.list)})};
${"</scr"+"ipt>"}</body></html>`;

return { list: list_, ack: ack_, admin: admin_, html: GIFT_HTML };
})();

// ===================== 통계 + 운영 화면 =====================
var Stats = (function () {
// 똥제국 통계 서버 (구글 Apps Script, 무료). 구글 시트에 날마다 숫자를 모아요.
// 시트에서 [확장 프로그램 → Apps Script]로 열어 이 코드를 붙여 넣어요 (시트에 붙은 스크립트).
// 개인 정보는 없어요: 무작위 기기 번호, 앱 버전, 날짜, 광고·판 횟수만 받아요.
var DAY_SHEET = "일별";
var DEV_SHEET = "기기";
var PLACES = ["ad_revive", "ad_double_coins", "ad_reroll", "ad_raid", "ad_stamina"];
var HEAD = ["날짜", "오늘 켠 사람", "새로 깐 사람", "광고 합계", "이어하기", "똥전 2배", "카드 다시 뽑기", "레이드", "스테미나", "서바이버 판 수"];
var MAXN = 100000;
// 운영 화면(대시보드) 비밀번호. 저장소엔 __PASSWORD__ 로 두고, 시트에 붙일 때만 바꿔요.


// 운영 화면이 부르는 쪽 (읽기 전용). 비밀번호가 맞아야 숫자를 줘요.
function dashData(pw) {
  if (PASSWORD === "__PASSWORD__" || String(pw) !== PASSWORD) {
    Utilities.sleep(1500);
    return { ok: false };
  }
  var ss = statsSs_();
  var ds = ss.getSheetByName(DAY_SHEET), days = [];
  if (ds && ds.getLastRow() > 1) {
    var v = ds.getRange(2, 1, ds.getLastRow() - 1, 10).getDisplayValues();
    for (var i = 0; i < v.length; i++) {
      var r = v[i].map(Number);
      days.push({ d: v[i][0], dau: r[1], fresh: r[2], ads: r[3], ad: r.slice(4, 9), runs: r[9] });
    }
  }
  var dv = ss.getSheetByName(DEV_SHEET), first = {}, seen = {}, vers = {}, last = "";
  if (dv && dv.getLastRow() > 1) {
    var w = dv.getRange(2, 1, dv.getLastRow() - 1, 3).getDisplayValues();
    for (var j = 0; j < w.length; j++) {
      var dd = w[j][0], id = w[j][1];
      if (!first[id] || dd < first[id]) first[id] = dd;
      seen[id + "|" + dd] = 1;
      vers[id] = Number(w[j][2]) || 0;
      if (dd > last) last = dd;
    }
  }
  // 첫날 모임별 다음 날(D1)·7일째(D7) 다시 켠 비율
  var co = {};
  for (var k in first) {
    var f = first[k], c = co[f] || (co[f] = { n: 0, d1: 0, d7: 0 });
    c.n++;
    if (seen[k + "|" + addDay_(f, 1)]) c.d1++;
    if (seen[k + "|" + addDay_(f, 7)]) c.d7++;
  }
  var ret = [];
  Object.keys(co).sort().forEach(function (f) {
    ret.push({ d: f, n: co[f].n, d1: co[f].d1, d7: co[f].d7, ok1: addDay_(f, 1) <= last, ok7: addDay_(f, 7) <= last });
  });
  var vc = {};
  for (var m in vers) vc[vers[m]] = (vc[vers[m]] || 0) + 1;
  return { ok: true, days: days, ret: ret, vers: vc, total: Object.keys(first).length, last: last, sheet: ss.getUrl(), rank: SpreadsheetApp.getActive().getUrl(), coupon: ScriptApp.getService().getUrl() + "?page=coupon", gift: ScriptApp.getService().getUrl() + "?page=gift" };
}

function addDay_(day, n) {
  var t = new Date(day + "T00:00:00Z");
  t.setUTCDate(t.getUTCDate() + n);
  return t.toISOString().slice(0, 10);
}


function num_(v) {
  var n = Math.floor(Number(v) || 0);
  return Math.max(0, Math.min(MAXN, n));
}

function record_(p) {
  var day = String(p.day || "");
  var dev = String(p.dev || "").replace(/[^A-Za-z0-9]/g, "").slice(0, 16);
  if (!/^\d{4}-\d{2}-\d{2}$/.test(day) || dev.length < 6) return { ok: false };
  var lock = LockService.getScriptLock();
  lock.waitLock(10000);
  try {
    var ss = statsSs_();
    var sh = ss.getSheetByName(DAY_SHEET) || ss.insertSheet(DAY_SHEET);
    if (sh.getLastRow() === 0) {
      sh.appendRow(HEAD);
      sh.setFrozenRows(1);
    }
    var row = findRow_(sh, day);
    if (row < 0) {
      sh.appendRow([day, 0, 0, 0, 0, 0, 0, 0, 0, 0]);
      row = sh.getLastRow();
    }
    var r = sh.getRange(row, 1, 1, 10).getValues()[0];
    if (p.dau === "1") {
      r[1] = Number(r[1]) + 1;
      var dv = ss.getSheetByName(DEV_SHEET) || ss.insertSheet(DEV_SHEET);
      if (dv.getLastRow() === 0) dv.appendRow(["날짜", "기기", "앱 버전"]);
      dv.appendRow([day, dev, num_(p.ver)]);
    }
    if (p.fresh === "1") r[2] = Number(r[2]) + 1;
    var total = 0;
    for (var i = 0; i < PLACES.length; i++) {
      var n = num_(p[PLACES[i]]);
      r[4 + i] = Number(r[4 + i]) + n;
      total += n;
    }
    r[3] = Number(r[3]) + total;
    r[9] = Number(r[9]) + num_(p.run);
    sh.getRange(row, 1, 1, 10).setValues([r]);
    return { ok: true };
  } finally {
    lock.releaseLock();
  }
}

function findRow_(sh, day) {
  var last = sh.getLastRow();
  if (last < 2) return -1;
  var vals = sh.getRange(2, 1, last - 1, 1).getDisplayValues();
  for (var i = vals.length - 1; i >= 0; i--) if (vals[i][0] === day) return i + 2;
  return -1;
}

var DASH_HTML = `<!DOCTYPE html><html lang="ko"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1"><base target="_top">
<style>
*{box-sizing:border-box}
body{margin:0;font:15px/1.5 -apple-system,"Noto Sans KR",sans-serif;background:#f1f4ef;color:#26332b}
header{background:#2e7d4f;color:#fff;padding:12px 14px;display:flex;align-items:center;gap:8px;position:sticky;top:0;z-index:5}
header h1{flex:1;font-size:18px;margin:0}
header button{background:rgba(255,255,255,.18);color:#fff;border:0;border-radius:10px;padding:7px 11px;font:inherit;font-size:13px}
.w{max-width:760px;margin:0 auto;padding:12px}
.tabs{display:flex;background:#fff;border-bottom:1px solid #dfe6dc;position:sticky;top:50px;z-index:4}
.tabs button{flex:1;border:0;background:none;padding:12px 4px;font:inherit;font-weight:700;color:#7b8a80;border-bottom:3px solid transparent}
.tabs button.on{color:#2e7d4f;border-color:#2e7d4f}
.card{background:#fff;border-radius:16px;padding:14px;margin:10px 0;box-shadow:0 1px 3px rgba(0,0,0,.07)}
.card h2{font-size:15px;margin:0 0 8px;color:#4a5a50}
.alert{display:flex;gap:10px;align-items:center;border-radius:16px;padding:12px 14px;margin:10px 0;font-weight:700}
.alert.ok{background:#e3f4e8;color:#23683f}.alert.warn{background:#fff1d6;color:#8a5a00}.alert.bad{background:#fde4e1;color:#a3281d}
.alert i{font-style:normal;font-size:22px}
.alert small{display:block;font-weight:400;opacity:.9}
.k{display:grid;grid-template-columns:1fr 1fr;gap:10px}
.k div{border-radius:16px;padding:12px 8px;text-align:center;color:#fff}
.k b{display:block;font-size:28px;line-height:1.2}.k span{font-size:12.5px;opacity:.95}
.c1{background:#2e9d6a}.c2{background:#3f8fe0}.c3{background:#e38a2b}.c4{background:#9a5fd0}.c5{background:#d8567b}.c6{background:#2aa6a6}
table{width:100%;border-collapse:collapse;font-size:14px}
th{font-size:12.5px;color:#7b8a80;font-weight:700}
td,th{padding:7px 4px;text-align:right;border-bottom:1px solid #eef1ec}
td:first-child,th:first-child{text-align:left}
.bar{display:flex;align-items:flex-end;gap:3px;height:96px}.bar i{flex:1;background:#2e9d6a;min-height:2px;border-radius:4px 4px 0 0}
.pill{display:inline-block;border-radius:999px;padding:2px 9px;font-size:12px;font-weight:700;background:#e3f4e8;color:#23683f}
.row{display:flex;align-items:center;gap:8px;margin:6px 0}.row span{width:92px;font-size:13.5px}
.row .t{flex:1;height:12px;background:#eef1ec;border-radius:6px;overflow:hidden}.row .t i{display:block;height:100%;background:#e38a2b;border-radius:6px}
.row em{width:44px;text-align:right;font-style:normal;font-weight:700;font-size:13.5px}
.btn{display:flex;align-items:center;gap:12px;background:#fff;border-radius:16px;padding:16px;margin:10px 0;text-decoration:none;color:#26332b;box-shadow:0 1px 3px rgba(0,0,0,.07)}
.btn .ic{width:46px;height:46px;border-radius:14px;display:flex;align-items:center;justify-content:center;flex:none}
.btn .ic svg{width:26px;height:26px;fill:none;stroke:#fff;stroke-width:2;stroke-linecap:round;stroke-linejoin:round}
.btn b{display:block;font-size:16px}.btn small{color:#7b8a80;font-size:12.5px}
.btn:after{content:"›";margin-left:auto;font-size:26px;color:#b5c0b8}
input{font:inherit;padding:11px;border-radius:10px;border:1px solid #cfd8cf;width:100%}
.login{text-align:center;padding:20px}.login .go{margin-top:10px;width:100%;background:#2e7d4f;color:#fff;border:0;border-radius:12px;padding:12px;font:inherit;font-weight:700}
small.n{color:#7b8a80;font-size:12.5px}
</style></head><body>
<header><h1>💩 똥제국 운영</h1><button id="rf" onclick="load()" style="display:none">새로고침</button><button id="lo" onclick="logout()" style="display:none">로그아웃</button></header>
<div class="w" id="login"><div class="card login"><h2>운영자 로그인</h2><input id="pw" type="password" placeholder="비밀번호" onkeydown="if(event.key==='Enter')go()"><button class="go" onclick="go()">들어가기</button><div id="msg" style="margin-top:8px;color:#a3281d"></div></div></div>
<div id="main" style="display:none">
<div class="tabs"><button class="on" onclick="tab(0)">현황</button><button onclick="tab(1)">광고·수익</button><button onclick="tab(2)">도구</button></div>
<div class="w">
<section id="t0">
<div id="alerts"></div>
<div class="k" id="kpi"></div>
<div class="card"><h2>하루에 켠 사람 (최근 30일)</h2><div class="bar" id="bdau"></div><small class="n" id="rng"></small></div>
<div class="card"><h2>다시 돌아온 비율</h2><div id="retsum"></div><table id="rett"></table><small class="n">D1 = 깐 다음 날 다시 켠 비율, D7 = 7일 뒤. 아직 날이 안 지났으면 -</small></div>
<div class="card"><h2>날짜별</h2><table id="dt"></table></div>
<div class="card"><h2>앱 버전별 기기 수</h2><div id="vers"></div></div>
<div class="card"><h2>나라별·무대별 [제안]</h2><small class="n">아직 안 모아요. 새 빌드에서 게임이 보내도록 바꿔야 해요.</small></div>
</section>
<section id="t1" style="display:none">
<div class="k" id="kpi2"></div>
<div class="card"><h2>광고 종류별 (끝까지 본 횟수)</h2><div id="adbars"></div></div>
<div class="card"><h2>예상 수익 (추정)</h2>광고 1번 <input id="cpm" type="number" value="15" style="width:90px;display:inline-block"> 원<div id="rev" style="margin-top:8px"></div><small class="n">실제 수익은 AdMob에서 확인해요. 여기 값은 추정용이에요.</small></div>
<div class="card"><h2>날짜별 광고</h2><table id="adt"></table></div>
</section>
<section id="t2" style="display:none">
<a class="btn" id="l1" target="_blank"><span class="ic" style="background:#e38a2b"><svg viewBox="0 0 24 24"><path d="M3 9a2 2 0 0 0 0 6v3h18v-3a2 2 0 0 0 0-6V6H3z"/><path d="M13 6v12" stroke-dasharray="2 3"/></svg></span><div><b>쿠폰 운영</b><small>쿠폰 만들기·확인</small></div></a>
<a class="btn" id="lg" target="_blank"><span class="ic" style="background:#e38a2b"><svg viewBox="0 0 24 24"><path d="M3 9a2 2 0 0 0 0 6v3h18v-3a2 2 0 0 0 0-6V6H3z"/><path d="M13 6v12" stroke-dasharray="2 3"/></svg></span><div><b>선물 보내기</b><small>기기 번호로 똥전 선물</small></div></a>
<a class="btn" id="l2" target="_blank"><span class="ic" style="background:#9a5fd0"><svg viewBox="0 0 24 24"><path d="M8 21h8M12 17v4M7 4h10v5a5 5 0 0 1-10 0zM7 6H4v2a3 3 0 0 0 3 3M17 6h3v2a3 3 0 0 1-3 3"/></svg></span><div><b>순위표 시트</b><small>시즌 기록·닉네임 보기</small></div></a>
<a class="btn" id="l3" target="_blank"><span class="ic" style="background:#3f8fe0"><svg viewBox="0 0 24 24"><path d="M4 7h10M18 7h2M4 17h2M10 17h10"/><circle cx="16" cy="7" r="2"/><circle cx="8" cy="17" r="2"/></svg></span><div><b>원격 설정 편집</b><small>스위치·숫자 (GitHub에서 고치면 앱 업데이트 없이 적용)</small></div></a>
<a class="btn" id="l4" target="_blank"><span class="ic" style="background:#2e9d6a"><svg viewBox="0 0 24 24"><rect x="4" y="4" width="16" height="16" rx="2"/><path d="M4 10h16M10 4v16"/></svg></span><div><b>통계 시트</b><small>원본 숫자 보기</small></div></a>
<a class="btn" id="l5" target="_blank"><span class="ic" style="background:#7b8a80"><svg viewBox="0 0 24 24"><path d="M6 3h9l4 4v14H6z"/><path d="M14 3v5h5M9 13h7M9 17h7"/></svg></span><div><b>원격 설정 설명</b><small>어떤 값이 뭔지</small></div></a>
</section>
</div></div>
<script>
var D=null,PW="";
var L={c:"https://script.google.com/macros/s/AKfycby7PDg4Et6xie61ySlCMQ1rhX-LyU-seBAv94jzYtP5FPQdXFVwXpHw8k1nM0zMFBBQDw/exec",r:"https://script.google.com/macros/s/AKfycbzgum5SeJk9D1tP-XgBcw0CqGRrzaWeWWqBO_BR12IsKAfbB4SRZBhOqxZgJG11jI5X-Q/exec",g:"https://github.com/youkukjin/ddong-empire-game/edit/main/config/remote_config.json",d:"https://github.com/youkukjin/ddong-empire-game/blob/main/config/README.md"};
function $(i){return document.getElementById(i)}
function pct(a,b){return b>0?Math.round(a*1000/b)/10+"%":"-"}
function sum(a){return a.reduce(function(x,y){return x+y},0)}
function kp(c,t,v){return '<div class="'+c+'"><b>'+v+'</b><span>'+t+'</span></div>'}
function tab(i){for(var j=0;j<3;j++){$("t"+j).style.display=j===i?"block":"none";document.querySelectorAll(".tabs button")[j].className=j===i?"on":""}}
function load(){$("msg").textContent="확인 중...";
google.script.run.withSuccessHandler(function(r){if(!r||!r.ok){logout();$("msg").textContent="비밀번호가 달라요";return;}
D=r;$("login").style.display="none";$("main").style.display="block";$("rf").style.display=$("lo").style.display="";draw();}).withFailureHandler(function(e){$("msg").textContent="오류: "+e.message}).dashData(PW);}
function go(){PW=$("pw").value;try{localStorage.setItem("dpw",PW)}catch(e){}load();}
function logout(){PW="";try{localStorage.removeItem("dpw")}catch(e){}$("pw").value="";$("login").style.display="block";$("main").style.display="none";$("rf").style.display=$("lo").style.display="none";}
function alerts(){
 var days=D.days,n=days.length,out=[];
 if(n<2){return [["ok","📭","아직 숫자가 적어요","며칠 더 모이면 비교해 드려요"]];}
 var t=days[n-1],y=days[n-2],p7=days.slice(-8,-1),avg=sum(p7.map(function(x){return x.dau}))/p7.length;
 if(D.last&&t.d<D.last)out.push(["warn","⏰","마지막 기록이 "+t.d,"오늘 아직 아무도 안 켰거나 전송이 늦어요"]);
 if(avg>=5&&t.dau<avg*0.5)out.push(["bad","📉","오늘 켠 사람이 평소의 절반 아래","평소 약 "+Math.round(avg)+"명 → 오늘 "+t.dau+"명"]);
 var rr=D.ret.filter(function(r){return r.ok1&&r.n>=5}).slice(-3);
 if(rr.length===3){var a=sum(rr.map(function(r){return r.d1})),b=sum(rr.map(function(r){return r.n}));if(b&&a/b<0.2)out.push(["warn","🔁","다음 날 재방문이 낮아요","최근 3일 D1 "+pct(a,b)+" (20% 아래)"]);}
 if(y.dau>=5&&t.dau>=5&&t.ads===0&&t.runs>0)out.push(["bad","📺","오늘 광고가 0번","판은 "+t.runs+"판 했는데 광고가 없어요. 광고 설정을 확인해 보세요"]);
 if(!out.length)out.push(["ok","😊","오늘은 특별한 낌새가 없어요","재방문·광고 모두 평소 수준이에요"]);
 return out;}
function draw(){
 var days=D.days,n=days.length,l7=days.slice(-7),l30=days.slice(-30);
 var today=days[n-1]||{dau:0,fresh:0,ads:0,runs:0};
 var a1=0,b1=0,a7=0,b7=0;D.ret.forEach(function(r){if(r.ok1){a1+=r.d1;b1+=r.n}if(r.ok7){a7+=r.d7;b7+=r.n}});
 $("alerts").innerHTML=alerts().map(function(a){return '<div class="alert '+a[0]+'"><i>'+a[1]+'</i><div>'+a[2]+'<small>'+a[3]+'</small></div></div>'}).join("");
 $("kpi").innerHTML=kp("c1","오늘 켠 사람",today.dau)+kp("c2","오늘 새로 깐 사람",today.fresh)+kp("c3","지금까지 깐 기기",D.total)+kp("c4","오늘 광고",today.ads)+kp("c5","D1 재방문",pct(a1,b1))+kp("c6","D7 재방문",pct(a7,b7));
 var mx=Math.max.apply(null,l30.map(function(x){return x.dau}).concat([1]));
 $("bdau").innerHTML=l30.map(function(x){return '<i title="'+x.d+' '+x.dau+'명" style="height:'+Math.round(x.dau*96/mx)+'px"></i>'}).join("");
 $("rng").textContent=l30.length?l30[0].d+" ~ "+l30[l30.length-1].d+" (가장 높은 날 "+mx+"명)":"아직 숫자가 없어요";
 $("retsum").innerHTML='<span class="pill">D1 '+pct(a1,b1)+'</span> <span class="pill">D7 '+pct(a7,b7)+'</span> <small class="n">'+a1+'/'+b1+'명 · '+a7+'/'+b7+'명</small>';
 $("rett").innerHTML="<tr><th>첫날</th><th>인원</th><th>D1</th><th>D7</th></tr>"+D.ret.slice(-14).reverse().map(function(r){return "<tr><td>"+r.d+"</td><td>"+r.n+"</td><td>"+(r.ok1?pct(r.d1,r.n):"-")+"</td><td>"+(r.ok7?pct(r.d7,r.n):"-")+"</td></tr>"}).join("");
 $("dt").innerHTML="<tr><th>날짜</th><th>켠</th><th>새로</th><th>광고</th><th>판</th></tr>"+days.slice(-30).reverse().map(function(x){return "<tr><td>"+x.d+"</td><td>"+x.dau+"</td><td>"+x.fresh+"</td><td>"+x.ads+"</td><td>"+x.runs+"</td></tr>"}).join("");
 $("vers").innerHTML=Object.keys(D.vers).sort(function(a,b){return b-a}).map(function(k){return "버전 "+k+': <b>'+D.vers[k]+"명</b>"}).join("<br>")||"-";
 var names=["이어하기","똥전 2배","카드 다시 뽑기","레이드","스테미나"],tot=names.map(function(_,i){return sum(days.map(function(x){return x.ad[i]}))});
 var all=sum(tot),du=sum(days.map(function(x){return x.dau})),mt=Math.max.apply(null,tot.concat([1]));
 $("kpi2").innerHTML=kp("c3","전체 광고",all)+kp("c1","최근 7일",sum(l7.map(function(x){return x.ads})))+kp("c2","켠 사람 1명당",du?Math.round(all*10/du)/10:0)+kp("c4","오늘",today.ads);
 $("adbars").innerHTML=names.map(function(t,i){return '<div class="row"><span>'+t+'</span><div class="t"><i style="width:'+Math.round(tot[i]*100/mt)+'%"></i></div><em>'+tot[i]+'</em></div>'}).join("");
 function rev(){var c=Number($("cpm").value)||0;$("rev").innerHTML="최근 7일 약 <b>"+Math.round(sum(l7.map(function(x){return x.ads}))*c).toLocaleString()+"원</b> · 전체 약 <b>"+Math.round(all*c).toLocaleString()+"원</b>"}
 $("cpm").oninput=rev;rev();
 $("adt").innerHTML="<tr><th>날짜</th><th>합계</th><th>이어</th><th>2배</th><th>뽑기</th><th>레이드</th><th>스태미나</th></tr>"+days.slice(-30).reverse().map(function(x){return "<tr><td>"+x.d.slice(5)+"</td><td>"+x.ads+"</td>"+x.ad.map(function(v){return "<td>"+v+"</td>"}).join("")+"</tr>"}).join("");
 $("l1").href=D.coupon||"#";$("lg").href=D.gift||"#";$("l2").href=D.rank||"#";$("l3").href=L.g;$("l4").href=D.sheet||"#";$("l5").href=L.d;
}
(function(){try{var s=localStorage.getItem("dpw");if(s){PW=s;load();}}catch(e){}})();
</script></body></html>
`;

return { record: record_, dashData: dashData, html: DASH_HTML };
})();
