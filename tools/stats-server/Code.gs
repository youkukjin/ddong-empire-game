// 똥제국 통계 서버 (구글 Apps Script, 무료). 구글 시트에 날마다 숫자를 모아요.
// 시트에서 [확장 프로그램 → Apps Script]로 열어 이 코드를 붙여 넣어요 (시트에 붙은 스크립트).
// 개인 정보는 없어요: 무작위 기기 번호, 앱 버전, 날짜, 광고·판 횟수만 받아요.
var DAY_SHEET = "일별";
var DEV_SHEET = "기기";
var PLACES = ["ad_revive", "ad_double_coins", "ad_reroll", "ad_raid", "ad_stamina"];
var HEAD = ["날짜", "오늘 켠 사람", "새로 깐 사람", "광고 합계", "이어하기", "똥전 2배", "카드 다시 뽑기", "레이드", "스테미나", "서바이버 판 수"];
var MAXN = 100000;

function doGet(e) {
  var p = (e && e.parameter) || {};
  if (p.action === "stats") return json_(record_(p));
  return HtmlService.createHtmlOutput("똥제국 통계 서버예요. 숫자는 구글 시트의 '일별' 탭에서 봐요.");
}

function json_(o) {
  return ContentService.createTextOutput(JSON.stringify(o)).setMimeType(ContentService.MimeType.JSON);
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
    var ss = SpreadsheetApp.getActive();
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
