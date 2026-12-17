/* Cable Guide (ch 404, id cableguide; 2026-12-17, Chase): our own take on the classic TV Guide Channel / Prevue Channel.
   While ch 404 is on full screen (mode "tv"), the picture (a loop of biography docs) shrinks into the top of the screen and
   the bottom shows a live, endlessly scrolling listings grid of Cable's own channels: channel number + logo, what's on now
   (with its time slot) and what's on next, plus the current time.
   - Listings come from the app's own schedule (window.__cableProgs, the same data the guide uses); no schedule math here.
   - Light on purpose: a fixed pool of ~10 recycled rows; the scroll is one CSS transform transition per row (no per-frame JS);
     a row is filled only when it enters at the bottom, and the visible rows are refreshed once a minute.
   - Hidden (and idle) on every other channel/screen. Plain ES5. Never changes programming or playback. */
(function (W, D) {
  "use strict";
  if (W.CABLE_GUIDECH) return;
  var CH = "cableguide", STEP = 2600, POOL = 10;
  var css = ""
    + "#screen.cg-on #hls,#screen.cg-on #ytwrap{top:0!important;bottom:auto!important;height:56%!important}"
    + "#screen.cg-on #bug{top:2.5%!important}"
    + "#cguide{position:absolute;left:0;right:0;bottom:0;height:44%;z-index:3;display:none;flex-direction:column;overflow:hidden;"
    + "background:#071a52;color:#fff;font:600 14px/1.15 Arial,Helvetica,sans-serif;pointer-events:none;contain:strict}"
    + "#screen.cg-on #cguide{display:flex}"
    + "#cguide .cg-hd{flex:0 0 auto;height:1.9em;display:flex;align-items:center;gap:.6em;padding:0 .7em;"
    + "background:linear-gradient(#e3262f,#a8121a);border-top:.12em solid #ffd43b;box-shadow:0 .1em .3em rgba(0,0,0,.5);z-index:2}"
    + "#cguide .cg-hd img{height:1.5em;width:auto}"
    + "#cguide .cg-hd b{font-weight:800;letter-spacing:.06em;text-transform:uppercase;font-size:.95em;text-shadow:0 .08em 0 rgba(0,0,0,.45)}"
    + "#cguide .cg-hd .cg-sl{flex:1;display:flex;gap:.4em;justify-content:flex-end;font-size:.85em;opacity:.95}"
    + "#cguide .cg-hd .cg-sl span{min-width:5.2em;text-align:center;background:rgba(0,0,0,.22);border-radius:.25em;padding:.08em .3em}"
    + "#cguide .cg-hd .cg-clk{font-weight:800;font-size:1.05em;min-width:5.5em;text-align:right;color:#ffd43b;text-shadow:0 .08em 0 rgba(0,0,0,.5)}"
    + "#cguide .cg-vp{position:relative;flex:1 1 auto;overflow:hidden}"
    + "#cguide .cg-tr{position:absolute;left:0;right:0;top:0;will-change:transform}"
    + "#cguide .cg-r{display:flex;align-items:stretch;height:var(--rh,2.6em);border-bottom:.1em solid #031036;box-sizing:border-box}"
    + "#cguide .cg-c{flex:0 0 22%;display:flex;align-items:center;gap:.45em;padding:0 .5em;background:linear-gradient(#2a4fb8,#173384);"
    + "border-right:.1em solid #031036;overflow:hidden}"
    + "#cguide .cg-n{font-weight:800;font-size:1.15em;min-width:2.3em;color:#ffd43b;text-shadow:0 .08em 0 rgba(0,0,0,.5)}"
    + "#cguide .cg-c img{height:68%;max-width:58%;object-fit:contain;filter:drop-shadow(0 0 .08em rgba(0,0,0,.6))}"
    + "#cguide .cg-c i{font-style:normal;font-weight:800;font-size:.9em;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}"
    + "#cguide .cg-p{display:flex;flex-direction:column;justify-content:center;padding:0 .6em;overflow:hidden;border-right:.1em solid #031036}"
    + "#cguide .cg-p.now{flex:1 1 48%;background:linear-gradient(#123a9e,#0c2a78)}"
    + "#cguide .cg-p.nx{flex:1 1 30%;background:linear-gradient(#0e2f86,#0a2265)}"
    + "#cguide .cg-p b{display:block;font-weight:700;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}"
    + "#cguide .cg-p small{display:block;font-size:.72em;font-weight:600;color:#9fc0ff;margin-top:.12em;white-space:nowrap}"
    + "#cguide .cg-p.now small:before{content:'NOW  ';color:#ffd43b;font-weight:800}"
    + "#cguide .cg-p.nx small:before{content:'NEXT  ';color:#7fe0ff;font-weight:800}"
    + "html.cg-tvon #toast{bottom:46%!important}";
  var st = D.createElement("style"); st.textContent = css; D.head.appendChild(st);

  var ETF = null, ETD = null;
  try {
    ETF = new Intl.DateTimeFormat("en-US", { timeZone: "America/New_York", hour: "numeric", minute: "2-digit", hour12: true });
    ETD = new Intl.DateTimeFormat("en-US", { timeZone: "America/New_York", weekday: "short" });
  } catch (e) {}
  function now() { return (W.__cableNow ? W.__cableNow() : Date.now()) / 1000; }
  function hm(t) { // same Eastern clock as the app's listings: "9:30p"
    var d = new Date(t * 1000), s = null;
    if (ETF) { try { s = ETF.format(d); } catch (e) {} }
    if (!s) { var h = d.getHours(), m = d.getMinutes(); return (h % 12 || 12) + ":" + (m < 10 ? "0" : "") + m + (h < 12 ? "a" : "p"); }
    return s.replace(/\s*([AP])\.?M\.?$/i, function (x, a) { return a.toLowerCase(); }).replace(/\u202f/g, "");
  }
  function clock(t) {
    var d = new Date(t * 1000), w = "";
    if (ETD) { try { w = ETD.format(d) + " "; } catch (e) {} }
    return w + hm(t).replace(/([ap])$/, function (x, a) { return " " + a.toUpperCase() + "M"; }) + " ET";
  }
  function txt(el, s) { if (el.textContent !== s) el.textContent = s; }

  var root = null, hd = null, vp = null, tr = null, clk = null, sl = null, rows = [], chs = [], nextK = 0, rowH = 0;
  var on = false, stepT = 0, minT = 0, clkT = 0, cache = {}, logoBad = {};

  function here() {
    var C = W.CABLE; if (!C || !C.S || !C.S.started || C.S.vod) return false;
    if (C.S.mode && C.S.mode !== "tv") return false;
    if (C.S.mvOn) return false;
    var c = C.CH && C.CH[C.S.ch]; return !!(c && c.id === CH);
  }
  // lineup: every channel the viewer can tune, in channel order (skip radio/web/hidden/locked, and ourselves)
  function lineup() {
    var C = W.CABLE, out = [], hid = [];
    try { var p = W.CABLE_PROFILES ? W.CABLE_PROFILES.sfx() : ""; hid = JSON.parse(localStorage.getItem("cable_hide_" + p) || "[]") || []; } catch (e) { hid = []; }
    if (!Array.isArray(hid)) hid = [];
    for (var i = 0; i < C.CH.length; i++) {
      var c = C.CH[i];
      if (!c || c.id === CH || c.radio || c.web || hid.indexOf(c.id) >= 0) continue;
      if (!c.hls && !c.seq) continue;
      try { if (C.isLocked && C.isLocked(c)) continue; } catch (e) {}
      try { if (W.cbH && W.cbH("hideCh", c)) continue; } catch (e) {}
      out.push(c);
    }
    return out;
  }
  // now/next from the app's schedule (same source as the guide); cached until the current program ends
  function progs(c, t) {
    var k = c.id, e = cache[k];
    if (e && t < e.until) return e;
    var L = null;
    try { L = W.__cableProgs ? W.__cableProgs(c.id, t - 60, t + 6 * 3600) : null; } catch (x) { L = null; }
    var cur = null, nx = null;
    if (L && L.length) {
      for (var j = 0; j < L.length; j++) {
        var p = L[j];
        if (!cur) { if (p.end > t && p.start <= t + 1) cur = p; }
        else if (p.start >= cur.end - 1 && p.t) { nx = p; break; }
      }
    }
    e = { cur: cur, nx: nx, until: cur ? Math.min(cur.end, t + 1800) : t + 300 };
    cache[k] = e;
    return e;
  }
  function fill(r, c, t) {
    r.c = c;
    txt(r.n, String(c.n));
    if (!logoBad[c.id]) {
      var src = "logos/" + c.id + ".webp";
      if (r.img.getAttribute("src") !== src) { r.img.style.display = ""; r.img.setAttribute("src", src); r.img.alt = c.name; }
      txt(r.cl, "");
    } else { r.img.style.display = "none"; r.img.removeAttribute("src"); txt(r.cl, c.call || c.name); }
    var e = progs(c, t), cur = e.cur;
    var generic = !cur || !cur.t || cur.t === c.name || /^up next\b/i.test(cur.t);
    if (!generic) {
      txt(r.nt, cur.t);
      txt(r.ns, hm(cur.start) + " \u2013 " + hm(cur.end));
      if (e.nx && e.nx.t !== c.name) { txt(r.xt, e.nx.t); txt(r.xs, hm(e.nx.start)); }
      else { txt(r.xt, c.name); txt(r.xs, cur ? hm(cur.end) : ""); }
    } else { // live feed without a published schedule: show what the channel carries
      txt(r.nt, c.tag || c.name); txt(r.ns, c.hls ? "LIVE" : "");
      txt(r.xt, c.hls ? "Continues live" : c.name); txt(r.xs, "");
    }
  }
  function mkRow() {
    var el = D.createElement("div"); el.className = "cg-r";
    el.innerHTML = '<div class="cg-c"><span class="cg-n"></span><img alt="" decoding="async"><i></i></div>'
      + '<div class="cg-p now"><b></b><small></small></div><div class="cg-p nx"><b></b><small></small></div>';
    var r = { el: el, n: el.querySelector(".cg-n"), img: el.querySelector("img"), cl: el.querySelector("i"),
      nt: el.querySelector(".now b"), ns: el.querySelector(".now small"), xt: el.querySelector(".nx b"), xs: el.querySelector(".nx small"), c: null };
    r.img.onerror = function () { if (r.c) { logoBad[r.c.id] = 1; r.img.style.display = "none"; txt(r.cl, r.c.call || r.c.name); } };
    return r;
  }
  function build() {
    var scr = D.getElementById("screen"); if (!scr) return false;
    root = D.createElement("div"); root.id = "cguide"; root.setAttribute("aria-hidden", "true");
    root.innerHTML = '<div class="cg-hd"><img src="logos/cableguide-w.webp" alt="Cable Guide"><b>What\u2019s On Cable</b>'
      + '<div class="cg-sl"><span class="s1"></span><span class="s2"></span></div><span class="cg-clk"></span></div>'
      + '<div class="cg-vp"><div class="cg-tr"></div></div>';
    scr.appendChild(root);
    hd = root.querySelector(".cg-hd"); vp = root.querySelector(".cg-vp"); tr = root.querySelector(".cg-tr");
    clk = root.querySelector(".cg-clk"); sl = [root.querySelector(".s1"), root.querySelector(".s2")];
    for (var i = 0; i < POOL; i++) { var r = mkRow(); rows.push(r); tr.appendChild(r.el); }
    return true;
  }
  function size() {
    if (!root) return;
    var scr = D.getElementById("screen"), h = scr ? scr.clientHeight : 0, w = scr ? scr.clientWidth : 0;
    if (!h) return;
    var fs = Math.max(10, Math.min(h * 0.03, w * 0.022));
    root.style.fontSize = fs.toFixed(1) + "px";
    var vh = vp.clientHeight || h * 0.44 - fs * 1.9;
    rowH = Math.max(fs * 2.2, vh / 5); // about five rows on screen, like the old channel
    root.style.setProperty("--rh", rowH.toFixed(1) + "px");
  }
  function header(t) {
    txt(clk, clock(t));
    var s = Math.floor(t / 1800) * 1800;
    txt(sl[0], hm(s)); txt(sl[1], hm(s + 1800));
  }
  function nextCh() { if (!chs.length) return null; var c = chs[nextK % chs.length]; nextK = (nextK + 1) % chs.length; return c; }
  function step() {
    if (!on) return;
    var t = now();
    // row that just scrolled off the top goes to the bottom with the next channel in the lineup
    tr.style.transition = "none"; tr.style.transform = "translateY(0)";
    var r = rows.shift(); tr.appendChild(r.el); rows.push(r);
    var c = nextCh(); if (c) fill(r, c, t);
    void tr.offsetHeight; // commit the reset before the next slide
    tr.style.transition = "transform " + (STEP - 40) + "ms linear";
    tr.style.transform = "translateY(-" + rowH.toFixed(1) + "px)";
    stepT = setTimeout(step, STEP);
  }
  function refresh() { // once a minute: new programs on the rows that are showing, new clock/time slots
    if (!on) return;
    var t = now(); header(t);
    for (var i = 0; i < rows.length; i++) if (rows[i].c) fill(rows[i], rows[i].c, t);
  }
  function start() {
    if (!root && !build()) return;
    chs = lineup(); if (!chs.length) return;
    on = true;
    var scr = D.getElementById("screen"); scr.classList.add("cg-on"); D.documentElement.classList.add("cg-tvon");
    size(); var t = now(); header(t);
    for (var i = 0; i < rows.length; i++) { var c = nextCh(); if (c) fill(rows[i], c, t); }
    clearTimeout(stepT); stepT = setTimeout(step, 900);
    clearInterval(minT); minT = setInterval(refresh, 60000);
    clearInterval(clkT); clkT = setInterval(function () { if (on) header(now()); }, 15000);
  }
  function stop() {
    on = false; clearTimeout(stepT); clearInterval(minT); clearInterval(clkT);
    var scr = D.getElementById("screen"); if (scr) scr.classList.remove("cg-on");
    D.documentElement.classList.remove("cg-tvon");
    if (tr) { tr.style.transition = "none"; tr.style.transform = "translateY(0)"; }
  }
  function tick() { var h = here(); if (h && !on) start(); else if (!h && on) stop(); }
  setInterval(tick, 1000); tick();
  W.addEventListener("resize", function () { if (on) size(); });
  // test hooks (jsdom check / support)
  W.CABLE_GUIDECH = { here: here, lineup: lineup, progs: progs, start: start, stop: stop, rows: function () { return rows; }, step: step, refresh: refresh };
})(window, document);
