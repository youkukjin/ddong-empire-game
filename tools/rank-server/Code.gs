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

function doGet(e) {
  var p = (e && e.parameter) || {};
  try {
    if (p.action === "submit") return json_(submit_(p));
    if (p.action === "top") return json_(top_(p));
    if (p.action === "reward") return json_(reward_(p));
  } catch (err) {
    return json_({ ok: false, msg: "server" });
  }
  return HtmlService.createHtmlOutput("똥제국 순위표 서버예요. 기록은 구글 시트의 S년-월 탭에서 봐요.");
}

function json_(o) {
  return ContentService.createTextOutput(JSON.stringify(o)).setMimeType(ContentService.MimeType.JSON);
}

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
