// 똥제국 쿠폰 서버 (구글 Apps Script, 무료). 운영 화면과 게임의 쿠폰 확인을 한 곳에서 해요.
// 아래 PASSWORD 줄의 비밀번호만 원하는 걸로 바꿀 수 있어요.
var PASSWORD = "__PASSWORD__";

var ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
var MAX_COINS = 20000, MAX_RUNES = 3, MAX_RUNE_GRADE = 2, MAX_PEOPLE = 500;
var PRESETS = {
  coins1000: { coins: 1000, rn: 0, rg: 0, name: "똥전 1,000" },
  coins5000: { coins: 5000, rn: 0, rg: 0, name: "똥전 5,000" },
  rune: { coins: 0, rn: 1, rg: 1, name: "룬 하나(고급)" }
};

function doGet(e) {
  var p = (e && e.parameter) || {};
  if (p.action === "redeem") return json_(redeem_(p.code, p.dev));
  return HtmlService.createHtmlOutput(ADMIN_HTML)
    .setTitle("똥제국 쿠폰")
    .addMetaTag("viewport", "width=device-width, initial-scale=1");
}

function json_(o) {
  return ContentService.createTextOutput(JSON.stringify(o)).setMimeType(ContentService.MimeType.JSON);
}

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
    return { ok: true, code: code, list: list_(props) };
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
<input id="coins" type="number" min="1" max="20000" value="2000" placeholder="똥전 개수 (최대 20,000)" class="hidden">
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
  pw=$("pw").value;
  google.script.run.withSuccessHandler(function(r){
    if(!r.ok){$("lmsg").textContent=r.msg;return}
    $("login").className="hidden";$("app").className="";render(r.list);
  }).admin(pw,"ping",{});
};
document.querySelectorAll(".opt").forEach(function(b){b.onclick=function(){
  preset=b.dataset.p;document.querySelectorAll(".opt").forEach(function(x){x.className="opt"});b.className="opt sel";$("coins").className=preset==="custom"?"":"hidden"}});
$("make").onclick=function(){
  $("make").disabled=true;$("mmsg").textContent="";
  call("make",{preset:preset,coins:$("coins").value,people:$("people").value},function(r){
    $("make").disabled=false;
    if(!r.ok){$("mmsg").textContent=r.msg;return}
    var text="똥제국의 위기 쿠폰 코드예요! 게임 첫 화면 '쿠폰'에서 넣어 주세요 → "+pretty(r.code);
    $("newbox").innerHTML='<div class="new">'+(preset==="custom"?"똥전 "+Number($("coins").value).toLocaleString():PN[preset])+'<b>'+pretty(r.code)+'</b><button id="cp">복사하기</button></div>';
    $("cp").onclick=function(){
      var t=document.createElement("textarea");t.value=text;document.body.appendChild(t);t.select();
      try{document.execCommand("copy");$("cp").textContent="복사했어요! 카톡에 붙여 넣으세요"}catch(e){$("cp").textContent="길게 눌러 직접 복사해 주세요"}
      document.body.removeChild(t)};
    render(r.list);
  });
};
$("list").onclick=function(e){var c=e.target.dataset&&e.target.dataset.c;if(c)call("toggle",{code:c},function(r){if(r.ok)render(r.list)})};
${"</scr"+"ipt>"}</body></html>`;
