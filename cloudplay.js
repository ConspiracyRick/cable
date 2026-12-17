/* Cable cloud-gaming launcher (ch 601 Xbox Cloud Gaming hub).
   xbox.com sends X-Frame-Options SAMEORIGIN, so it can never play inside Cable's channel frame, and TV web views
   (Fire TV / Google TV app, Tizen, webOS, Xbox & PlayStation browsers) are not supported by Microsoft.
   Phone / desktop: open xbox.com/play top-level (new tab, or this tab). TVs: show what actually works on that device. */
(function (W) {
  "use strict";
  var D = document, PLAY = "https://www.xbox.com/play";
  function par() { try { return W.parent && W.parent !== W && W.parent.document ? W.parent : null; } catch (e) { return null; } }
  function env() {
    var ua = navigator.userAgent || "", p = par(), q = "", h = null;
    try { q = (p || W).location.search || ""; } catch (e) {}
    try { h = (p || W).document.documentElement; } catch (e) {}
    var has = function (c) { return !!(h && h.classList && h.classList.contains(c)); };
    var apk = has("app-android") || /[?&]app=android/.test(q) || !!(p && p.CableNative) || !!W.CableNative;
    var fire = /AFT[A-Z]|Fire TV|Silk\/.*TV/i.test(ua);
    var k = fire ? "firetv" : apk ? "googletv" : (/Tizen/i.test(ua) || /[?&]tizen=1/.test(q)) ? "samsung" :
      (/Web0S|webOS|NetCast/i.test(ua) || /[?&]webos=1/.test(q)) ? "lg" : /Xbox/i.test(ua) ? "xbox" :
      /PlayStation/i.test(ua) ? "playstation" : (/GoogleTV|Android TV|BRAVIA/i.test(ua)) ? "googletv" :
      (has("tv") || /[?&]tv=1/.test(q) || /SMART-TV|SmartTV|HbbTV|CrKey/i.test(ua)) ? "tv" :
      (/iPhone|iPad|iPod/.test(ua) || (/Macintosh/.test(ua) && navigator.maxTouchPoints > 1)) ? "ios" : "web";
    return { k: k, tv: !/^(ios|web)$/.test(k), framed: !!p, p: p };
  }
  var TV = {
    firetv: ["Fire TV", "Xbox Cloud Gaming can't run inside the Cable app on Fire TV. Use Microsoft's free Xbox app instead:",
      ["On the Fire TV home screen, open Find (search) and type <b>Xbox</b>.", "Install the <b>Xbox</b> app, open it, and sign in.",
       "Pair your controller: Settings &rarr; Controllers &amp; Bluetooth Devices &rarr; Game Controllers.",
       "Works on Fire TV Stick 4K Max (1st &amp; 2nd Gen), Fire TV Stick 4K (2nd Gen) and Fire TV Cube (3rd Gen)."]],
    googletv: ["Google TV / onn", "Microsoft doesn't offer Xbox Cloud Gaming on Google TV or onn boxes (no Xbox app, no supported browser).",
      ["Play on a phone, tablet or PC instead: scan the code, pair your controller over Bluetooth, and open xbox.com/play.",
       "Or use a Samsung or LG TV, a supported Fire TV, or an Xbox console."]],
    samsung: ["Samsung TV", "Xbox Cloud Gaming can't run inside the Cable app on Samsung. It's built into your TV:",
      ["Press Home and open <b>Gaming Hub</b>.", "Choose <b>Xbox</b> and sign in.",
       "Pair your controller when it asks (Bluetooth). Works on 2020 and newer Samsung smart TVs."]],
    lg: ["LG TV", "Xbox Cloud Gaming can't run inside the Cable app on LG. It's built into your TV:",
      ["Press Home and open the <b>Gaming Portal</b>.", "Choose the <b>Xbox</b> app and sign in.",
       "Pair your controller over Bluetooth. Needs webOS 24 or newer (select 2022&ndash;2023 LG TVs after updating)."]],
    xbox: ["Xbox console", "Your Xbox already plays cloud games natively (the console browser isn't supported for xbox.com/play):",
      ["Press the <b>Xbox</b> button and go to <b>Game Pass</b> or <b>My games &amp; apps</b>.",
       "Pick any game with the cloud icon and choose <b>Play</b>."]],
    playstation: ["PlayStation", "Xbox Cloud Gaming doesn't work on PlayStation (Microsoft doesn't support its browser).",
      ["Play on a phone, tablet or PC: scan the code, pair your controller over Bluetooth, and open xbox.com/play.",
       "PlayStation controllers work with Xbox Cloud Gaming on phones, PCs and supported TVs."]],
    tv: ["this TV", "Xbox Cloud Gaming can't run inside Cable on a TV browser.",
      ["If your TV has an <b>Xbox</b> app (Samsung Gaming Hub, LG Gaming Portal, Fire TV), use that.",
       "Or scan the code to play on a phone, tablet or PC at xbox.com/play."]]
  };
  function qr(el) {
    function draw() { try { var c = W.qrcode(0, "M"); c.addData(PLAY); c.make(); el.innerHTML = c.createSvgTag({ cellSize: 4, margin: 2, scalable: true }); } catch (e) { el.textContent = "xbox.com/play"; } }
    if (W.qrcode) return draw();
    var s = D.createElement("script"); s.src = "qrcode.js"; s.onload = draw; s.onerror = function () { el.textContent = "xbox.com/play"; }; D.head.appendChild(s);
  }
  var css = "#cpx{position:fixed;inset:0;z-index:99;display:flex;align-items:center;justify-content:center;background:rgba(3,8,5,.94);padding:4vh 4vw;font-family:Inter,system-ui,sans-serif;color:#f2fbf4}" +
    "#cpx[hidden]{display:none}#cpx .b{max-width:980px;width:100%;display:flex;gap:4vw;align-items:center;background:#0e1611;border:2px solid #22c55e;border-radius:18px;padding:3.5vh 3.5vw;box-shadow:0 0 50px rgba(34,197,94,.3)}" +
    "#cpx h2{font-size:clamp(20px,3vw,34px);font-weight:900;margin-bottom:1.4vh}#cpx p{font-size:clamp(14px,1.8vw,21px);color:#cfe3d5;margin-bottom:1.4vh;line-height:1.35}" +
    "#cpx ol{margin:0 0 1.6vh 1.3em;font-size:clamp(14px,1.8vw,21px);line-height:1.45}#cpx li{margin-bottom:.8vh}#cpx b{color:#86efac}" +
    "#cpx .q{flex:0 0 auto;width:clamp(130px,20vw,230px);background:#fff;border-radius:12px;padding:8px;color:#000;text-align:center;font-weight:800}#cpx .q svg{width:100%;height:auto;display:block}#cpx .qc{font-size:13px;color:#9fb8a6;text-align:center;margin-top:6px}" +
    "#cpx .a{display:flex;gap:10px;flex-wrap:wrap}#cpx .a a,#cpx .a button{cursor:pointer;padding:12px 20px;border-radius:999px;font:800 clamp(14px,1.6vw,18px)/1 Inter,sans-serif;border:2px solid rgba(255,255,255,.25);background:rgba(255,255,255,.08);color:#fff;text-decoration:none}" +
    "#cpx .a .pri{background:linear-gradient(135deg,#22c55e,#107c10);border-color:#22c55e}#cpx .a .f{outline:3px solid #fff;outline-offset:3px}" +
    "@media (max-width:700px){#cpx .b{flex-direction:column;gap:2vh}#cpx .q{width:150px}}";
  function box() {
    var o = D.getElementById("cpx");
    if (!o) {
      var st = D.createElement("style"); st.textContent = css; D.head.appendChild(st);
      o = D.createElement("div"); o.id = "cpx"; o.hidden = true; o.setAttribute("role", "dialog"); D.body.appendChild(o);
    }
    return o;
  }
  function list(a) { return "<ol>" + a.map(function (x) { return "<li>" + x + "</li>"; }).join("") + "</ol>"; }
  function tvScreen(k) {
    var t = TV[k] || TV.tv, o = box();
    o.innerHTML = '<div class="b"><div><h2>Play Xbox Cloud Gaming on ' + t[0] + '</h2><p>' + t[1] + '</p>' + list(t[2]) + '</div>' +
      '<div><div class="q"></div><div class="qc">Scan to play on your phone<br>xbox.com/play</div></div></div>';
    o.hidden = false; o.dataset.tv = "1"; qr(o.querySelector(".q"));
  }
  var CP = { env: env, PLAY: PLAY, open: open, close: close, key: key };
  function close() { var o = D.getElementById("cpx"); if (o && !o.dataset.tv) o.hidden = true; }
  function goTop(url) { var p = par(); try { (p || W).top.location.href = url; } catch (e) { W.top.location.href = url; } }
  /* Phone / web: show a real top-level link (a real tap/click always opens it) plus "play in this tab". */
  function panel(title, url, viaKey) {
    var E = env(), o = box(), ios = E.k === "ios";
    var steps = ios ? ["Pair your controller first: iPhone <b>Settings &rarr; Bluetooth</b> (hold the controller's pair button).",
      "Tap <b>Open in Safari</b> below and sign in to your Microsoft account.", "When the game page loads, <b>press any button</b> on the controller so the page sees it.",
      "Tip: on xbox.com/play tap Share &rarr; <b>Add to Home Screen</b> for full screen."]
      : ["Connect your controller (USB or Bluetooth) before you start.", "Open Xbox Cloud Gaming and sign in.",
         "When the game page loads, <b>press any button</b> on the controller so the browser sees it."];
    o.innerHTML = '<div class="b"><div><h2>' + title + '</h2><p>Xbox Cloud Gaming opens on xbox.com (Microsoft blocks it inside other sites).</p>' + list(steps) +
      '<div class="a"><a class="pri" id="cpx-go" href="' + url + '" target="_blank" rel="noopener">' + (ios ? "Open in Safari &#8599;" : "Open Xbox Cloud Gaming &#8599;") + '</a>' +
      '<button type="button" id="cpx-here">Play in this tab</button><button type="button" id="cpx-x">Close</button></div></div>' +
      '<div><div class="q"></div><div class="qc">Or scan on your phone</div></div></div>';
    delete o.dataset.tv; o.hidden = false; qr(o.querySelector(".q"));
    o.querySelector("#cpx-go").onclick = function () { setTimeout(close, 300); };
    o.querySelector("#cpx-here").onclick = function () { goTop(url); };
    o.querySelector("#cpx-x").onclick = close;
    var bs = o.querySelectorAll(".a a,.a button"); o._k = viaKey ? 1 : 0; foc(o, bs);
  }
  function foc(o, bs) { for (var i = 0; i < bs.length; i++) bs[i].classList.toggle("f", i === o._k); }
  function open(title, url, viaKey) {
    url = url || PLAY;
    var E = env();
    if (E.tv) { tvScreen(E.k); return false; }
    if (E.k === "ios" || viaKey) { panel(title, url, viaKey); return false; }
    var w = null;
    try { w = W.open(url, "_blank"); } catch (e) {}
    if (w) { try { w.opener = null; } catch (e) {} return true; }
    panel(title, url, viaKey); return false;   // popup blocked: never navigate the channel frame (xbox.com refuses frames)
  }
  /* key handling for the panel; returns true when consumed */
  function key(k) {
    var o = D.getElementById("cpx");
    if (!o || o.hidden || o.dataset.tv) return false;
    var bs = o.querySelectorAll(".a a,.a button");
    if (/Arrow/.test(k)) { o._k = (o._k + (/Right|Down/.test(k) ? 1 : -1) + bs.length) % bs.length; foc(o, bs); return true; }
    if (k === "Enter" || k === " ") { var b = bs[o._k]; if (b && b.id === "cpx-go") goTop(b.href); else if (b) b.click(); return true; }
    if (k === "Escape" || k === "Backspace" || k === "GoBack" || k === "BrowserBack") { close(); return true; }
    return true;
  }
  W.CablePlay = CP;
})(window);
