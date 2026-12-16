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
  return { ok: true, days: days, ret: ret, vers: vc, total: Object.keys(first).length, last: last, sheet: ss.getUrl() };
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
<a class="btn" id="l2" target="_blank"><span class="ic" style="background:#9a5fd0"><svg viewBox="0 0 24 24"><path d="M8 21h8M12 17v4M7 4h10v5a5 5 0 0 1-10 0zM7 6H4v2a3 3 0 0 0 3 3M17 6h3v2a3 3 0 0 1-3 3"/></svg></span><div><b>순위표 서버</b><small>시즌·닉네임 확인</small></div></a>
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
function go(){PW=$("pw").value;try{sessionStorage.setItem("dpw",PW)}catch(e){}load();}
function logout(){PW="";try{sessionStorage.removeItem("dpw")}catch(e){}$("pw").value="";$("login").style.display="block";$("main").style.display="none";$("rf").style.display=$("lo").style.display="none";}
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
 $("l1").href=L.c;$("l2").href=L.r;$("l3").href=L.g;$("l4").href=D.sheet||"#";$("l5").href=L.d;
}
(function(){try{var s=sessionStorage.getItem("dpw");if(s){PW=s;load();}}catch(e){}})();
</script></body></html>
`;
