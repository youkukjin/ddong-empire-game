// 똥제국 통계 서버 (구글 Apps Script, 무료). 구글 시트에 날마다 숫자를 모아요.
// 시트에서 [확장 프로그램 → Apps Script]로 열어 이 코드를 붙여 넣어요 (시트에 붙은 스크립트).
// 개인 정보는 없어요: 무작위 기기 번호, 앱 버전, 날짜, 광고·판 횟수만 받아요.
var DAY_SHEET = "일별";
var DEV_SHEET = "기기";
var PLACES = ["ad_revive", "ad_double_coins", "ad_reroll", "ad_raid", "ad_stamina"];
var HEAD = ["날짜", "오늘 켠 사람", "새로 깐 사람", "광고 합계", "이어하기", "똥전 2배", "카드 다시 뽑기", "레이드", "스테미나", "서바이버 판 수"];
var MAXN = 100000;
// 운영 화면(대시보드) 비밀번호. 저장소엔 __PASSWORD__ 로 두고, 시트에 붙일 때만 바꿔요.
var PASSWORD = "__PASSWORD__";

function doGet(e) {
  var p = (e && e.parameter) || {};
  if (p.action === "stats") return json_(record_(p));
  return HtmlService.createHtmlOutput(DASH_HTML)
    .setTitle("똥제국 운영")
    .addMetaTag("viewport", "width=device-width, initial-scale=1");
}

// 운영 화면이 부르는 쪽 (읽기 전용). 비밀번호가 맞아야 숫자를 줘요.
function dashData(pw) {
  if (PASSWORD === "__PASSWORD__" || String(pw) !== PASSWORD) {
    Utilities.sleep(1500);
    return { ok: false };
  }
  var ss = SpreadsheetApp.getActive();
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
  return { ok: true, days: days, ret: ret, vers: vc, total: Object.keys(first).length, last: last };
}

function addDay_(day, n) {
  var t = new Date(day + "T00:00:00Z");
  t.setUTCDate(t.getUTCDate() + n);
  return t.toISOString().slice(0, 10);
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

var DASH_HTML = `<!DOCTYPE html><html lang="ko"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1"><base target="_top">
<style>
body{margin:0;font:16px/1.5 sans-serif;background:#2b1d12;color:#fff4dc}
.w{max-width:760px;margin:0 auto;padding:14px}
h1{font-size:22px;margin:6px 0}h2{font-size:17px;margin:22px 0 8px;color:#ffd36b}
.c{background:#4a3220;border-radius:12px;padding:12px;margin:8px 0}
.k{display:flex;flex-wrap:wrap;gap:8px}.k div{flex:1 1 140px;background:#5c4029;border-radius:10px;padding:10px;text-align:center}
.k b{display:block;font-size:24px;color:#ffd36b}.k span{font-size:13px;opacity:.85}
input,button{font:inherit;padding:10px;border-radius:8px;border:0}button{background:#ffb02e;color:#3a2410;font-weight:bold}
table{width:100%;border-collapse:collapse;font-size:14px}td,th{padding:5px 4px;text-align:right;border-bottom:1px solid #6b4c30}td:first-child,th:first-child{text-align:left}
.bar{display:flex;align-items:flex-end;gap:2px;height:90px}.bar i{flex:1;background:#ffb02e;min-height:1px;border-radius:2px 2px 0 0}
a{color:#ffd36b}small{opacity:.8}
</style></head><body><div class="w">
<h1>똥제국 운영 화면</h1>
<div id="login" class="c"><input id="pw" type="password" placeholder="비밀번호" style="width:60%"> <button onclick="go()">들어가기</button><div id="msg"></div></div>
<div id="main" style="display:none">
<div class="k" id="kpi"></div>
<h2>하루에 켠 사람 (최근 30일)</h2><div class="c"><div class="bar" id="bdau"></div><small id="rng"></small></div>
<h2>다시 돌아온 비율 (재방문)</h2><div class="c"><div id="retsum"></div><table id="rett"></table><small>D1 = 깐 다음 날 다시 켠 비율, D7 = 7일 뒤 다시 켠 비율. 아직 날이 안 지난 줄은 - 로 보여요.</small></div>
<h2>광고 (끝까지 본 횟수)</h2><div class="c"><div id="adsum"></div>
<p>광고 1번 예상 수익 <input id="cpm" type="number" value="15" style="width:80px"> 원 <small>(실제 수익은 AdMob에서 확인, 여기 값은 추정용)</small></p><div id="rev"></div></div>
<h2>날짜별</h2><div class="c"><table id="dt"></table></div>
<h2>앱 버전별 기기 수</h2><div class="c" id="vers"></div>
<h2>다른 운영 화면</h2><div class="c" id="links"></div>
</div></div>
<script>
var D=null,PW="";
function go(){PW=document.getElementById("pw").value;document.getElementById("msg").textContent="확인 중...";
google.script.run.withSuccessHandler(function(r){if(!r||!r.ok){document.getElementById("msg").textContent="비밀번호가 달라요";return;}
D=r;document.getElementById("login").style.display="none";document.getElementById("main").style.display="block";draw();}).withFailureHandler(function(e){document.getElementById("msg").textContent="오류: "+e.message}).dashData(PW);}
function $(i){return document.getElementById(i)}
function pct(a,b){return b>0?Math.round(a*1000/b)/10+"%":"-"}
function sum(a){return a.reduce(function(x,y){return x+y},0)}
function kpi(t,v){return "<div><b>"+v+"</b><span>"+t+"</span></div>"}
function draw(){
 var days=D.days,n=days.length,l7=days.slice(-7),l30=days.slice(-30);
 var today=days[n-1]||{dau:0,fresh:0,ads:0,runs:0};
 var a1=0,b1=0,a7=0,b7=0;D.ret.forEach(function(r){if(r.ok1){a1+=r.d1;b1+=r.n}if(r.ok7){a7+=r.d7;b7+=r.n}});
 $("kpi").innerHTML=kpi("지금까지 깐 기기",D.total)+kpi("오늘 켠 사람",today.dau)+kpi("오늘 새로 깐 사람",today.fresh)+kpi("D1 재방문",pct(a1,b1))+kpi("D7 재방문",pct(a7,b7))+kpi("최근 7일 광고",sum(l7.map(function(x){return x.ads})));
 var mx=Math.max.apply(null,l30.map(function(x){return x.dau}).concat([1]));
 $("bdau").innerHTML=l30.map(function(x){return '<i title="'+x.d+' '+x.dau+'명" style="height:'+Math.round(x.dau*90/mx)+'px"></i>'}).join("");
 $("rng").textContent=l30.length?l30[0].d+" ~ "+l30[l30.length-1].d+" (가장 높은 날 "+mx+"명)":"아직 숫자가 없어요";
 $("retsum").innerHTML="전체 D1 "+pct(a1,b1)+" ("+a1+"/"+b1+"명) · D7 "+pct(a7,b7)+" ("+a7+"/"+b7+"명)";
 $("rett").innerHTML="<tr><th>첫날</th><th>인원</th><th>D1</th><th>D7</th></tr>"+D.ret.slice(-14).reverse().map(function(r){return "<tr><td>"+r.d+"</td><td>"+r.n+"</td><td>"+(r.ok1?pct(r.d1,r.n):"-")+"</td><td>"+(r.ok7?pct(r.d7,r.n):"-")+"</td></tr>"}).join("");
 var names=["이어하기","똥전 2배","카드 다시 뽑기","레이드","스테미나"],tot=names.map(function(_,i){return sum(days.map(function(x){return x.ad[i]}))});
 var all=sum(tot),du=sum(days.map(function(x){return x.dau}));
 $("adsum").innerHTML="전체 "+all+"번 · 켠 사람 1명당 "+(du?Math.round(all*10/du)/10:0)+"번<br>"+names.map(function(t,i){return t+" "+tot[i]}).join(" · ");
 function rev(){var c=Number($("cpm").value)||0;$("rev").innerHTML="최근 7일 약 "+Math.round(sum(l7.map(function(x){return x.ads}))*c).toLocaleString()+"원 · 전체 약 "+Math.round(all*c).toLocaleString()+"원 (추정)"}
 $("cpm").oninput=rev;rev();
 $("dt").innerHTML="<tr><th>날짜</th><th>켠</th><th>새로</th><th>광고</th><th>판</th></tr>"+days.slice(-30).reverse().map(function(x){return "<tr><td>"+x.d+"</td><td>"+x.dau+"</td><td>"+x.fresh+"</td><td>"+x.ads+"</td><td>"+x.runs+"</td></tr>"}).join("");
 $("vers").innerHTML=Object.keys(D.vers).sort(function(a,b){return b-a}).map(function(k){return "버전 "+k+": "+D.vers[k]+"명"}).join("<br>")||"-";
 $("links").innerHTML='<a href="'+COUPON+'" target="_blank">쿠폰 발급·확인</a><br><a href="'+RANK+'" target="_blank">순위표 서버</a><br><a href="'+CFG+'" target="_blank">원격 설정 고치기 (스위치·숫자는 GitHub에서, 앱 업데이트 없이 적용)</a><br><a href="'+CFGDOC+'" target="_blank">원격 설정 설명</a>';
}
var COUPON="https://script.google.com/macros/s/AKfycby7PDg4Et6xie61ySlCMQ1rhX-LyU-seBAv94jzYtP5FPQdXFVwXpHw8k1nM0zMFBBQDw/exec",RANK="https://script.google.com/macros/s/AKfycbzgum5SeJk9D1tP-XgBcw0CqGRrzaWeWWqBO_BR12IsKAfbB4SRZBhOqxZgJG11jI5X-Q/exec",CFG="https://github.com/youkukjin/ddong-empire-game/edit/main/config/remote_config.json",CFGDOC="https://github.com/youkukjin/ddong-empire-game/blob/main/config/README.md";
</script></body></html>`;
