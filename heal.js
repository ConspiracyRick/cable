/* Cable self-healing lineup (Dec 15 2026).
   - Loads dead.json (written nightly by .github/workflows/dead-check.yml) and marks those
     sources bad in app.js's own skip list (CABLE.S.bad). app.js then fills a dead program's
     slot with the next good program in that channel's sequence (cbSub in U/se), so the guide
     and the player both skip it instead of showing "Technical difficulties".
   - Direct-file ov specials whose files are all dead are skipped the same way app.js skips
     a special that failed (S.ovDead), so regular programming plays.
   - Runtime: if snow stays up on a scheduled (non-HLS) channel for ~20 s (the player has
     already retried once), the program is treated as failed and the channel moves on.
   - On Demand: dead titles are hidden from lists, search and Home rows, and won't start.
   ES5 only. Never touches HLS live channels. */
(function () {
  var W = window, D = document, dead = {}, nDead = 0, seeded = 0;
  function C() { return W.CABLE && W.CABLE.S && W.CABLE.CH ? W.CABLE : null; }
  function now() { return (W.__cableNow ? W.__cableNow() : Date.now()) / 1e3; }
  function vidOf(i) { try { var a = W.CABLE.V(i); return a && a.id; } catch (e) { return null; } }
  function isDead(id) { return !!(id && dead[id]); }
  function key(o) { return o.ch + ":" + o.vid + ":" + o.start; }

  // ---- apply dead.json to the running app ----
  function apply() {
    var c = C(); if (!c || !nDead) return;
    var S = c.S, k, ch = c.CH[S.ch], q0 = null, q1 = null, sched = !S.vod && ch && !ch.hls && !ch.web && c.Q;
    try { if (sched) q0 = c.Q(ch, now()); } catch (e) {}
    // app.js skips S.bad sources: seq slots get the next good program (cbSub), and ov specials
    // whose files are all bad are passed over (cbHD) so regular programming plays
    for (k in dead) if (dead.hasOwnProperty(k)) S.bad[k] = 1;
    seeded = 1;
    // if what's on screen right now is dead, move on (only then; good playback is never touched)
    try {
      if (sched && S.started) {
        q1 = c.Q(ch, now());
        var gone = q0 && q0.vid === S.playing && (!q1 || q1.vid !== q0.vid);
        if (gone || isDead(S.playing)) { log("skip-dead", S.playing); S.override = null; c.tune(S.ch, { quiet: true, keepLast: true }); }
      }
    } catch (e) {}
  }
  function log(a, b) { try { (W.CABLE_LOG || []).push(["heal", a, b, Date.now()]); } catch (e) {} }

  function take(j) {
    var L = j && j.v === 1 && j.dead, d = {}, n = 0;
    if (!L || !L.length || L.length > 20000) return;
    for (var i = 0; i < L.length; i++) if (L[i] && typeof L[i] === "string") { d[L[i]] = 1; n++; }
    dead = d; nDead = n; W.CABLE_DEAD = { n: n, checked: j.checked, has: isDead };
    wait();
  }
  function load() {
    var u = "dead.json?t=" + Math.floor(Date.now() / 36e5);
    if (W.fetch) { W.fetch(u).then(function (r) { return r.ok ? r.json() : null; }).then(take)["catch"](function () {}); return; }
    var x;
    try { x = new XMLHttpRequest(); } catch (e) { return; }
    x.open("GET", u, true);
    x.onreadystatechange = function () {
      if (x.readyState !== 4 || x.status !== 200) return;
      try { take(JSON.parse(x.responseText)); } catch (e) {}
    };
    try { x.send(); } catch (e) {}
  }
  function wait(n) {
    n = n || 0;
    if (C()) return apply();
    if (n < 240) setTimeout(function () { wait(n + 1); }, 500);
  }

  // ---- runtime: snow that won't clear on a scheduled channel ----
  var snowSince = 0, snowFor = null, healed = {}, recent = [];
  setInterval(function () {
    var c = C(), sn = D.getElementById("snow");
    if (!c || !sn) return;
    var S = c.S, ch = c.CH[S.ch];
    if (sn.hidden || S.vod || !ch || ch.hls || ch.web || !S.started || S.mode === "home" && !S.playing ||
        (W.navigator && W.navigator.onLine === false)) { snowSince = 0; return; }
    var id = S.ch + "|" + S.playing;
    if (snowFor !== id) { snowFor = id; snowSince = Date.now(); return; }
    if (Date.now() - snowSince < 20000) return;
    snowSince = Date.now();
    var t = Date.now();
    recent = recent.filter(function (r) { return t - r < 120000; });
    if (recent.length >= 4 || healed[id]) return; // don't loop: one heal per program, a few per 2 min
    recent.push(t); healed[id] = 1;
    try {
      var q = c.Q ? c.Q(ch, now()) : null;
      if (q && q.vid === S.playing) {
        S.ovDead[key(q)] = 1;
        if (q.hls && /^ia:/.test(q.vid)) for (var i = 0; i < q.hls.length; i++) S.bad[q.hls[i]] = 1;
      } else if (/^[\w-]{11}$/.test(S.playing || "")) S.bad[S.playing] = 1;
      else return; // bumpers, slates, placeholders: nothing to skip
      log("snow-skip", S.playing);
      S.override = null; S.picOK = false;
      c.tune(S.ch, { quiet: true, keepLast: true });
    } catch (e) {}
  }, 2000);

  // ---- On Demand: hide dead titles ----
  function okItem(it) {
    if (!it || it.hd) return true;
    if (it.vi != null) return !isDead(vidOf(it.vi));
    if (it.showN != null) {
      try {
        var sh = W.CABLE.shows && W.CABLE.shows(), vs = sh && sh[it.showN] && sh[it.showN].vids;
        if (vs && vs.length) { for (var i = 0; i < vs.length; i++) if (!isDead(vidOf(vs[i]))) return true; return false; }
      } catch (e) {}
    }
    return true;
  }
  function filt(items) {
    if (!nDead || !items || !items.filter) return items;
    var out = items.filter(okItem);
    if (out.length === items.length) return items;
    return out.filter(function (it, i) { if (!it.hd) return true; var nx = out[i + 1]; return nx && !nx.hd; });
  }
  function hookCbH() {
    var orig = W.cbH;
    if (!orig || orig.__heal) return !!orig;
    var f = function (name, a) {
      if (name === "vod" && nDead && isDead(vidOf(a))) {
        try { W.CX && W.CX.toast ? W.CX.toast("This program is unavailable") : 0; } catch (e) {}
        return true;
      }
      var r = orig.apply(null, arguments);
      if (name === "odItems") { var base = r || a, o = filt(base); return o !== base ? o : r; }
      return r;
    };
    f.__heal = 1; W.cbH = f; return true;
  }
  if (!hookCbH()) { var hn = 0, ht = setInterval(function () { if (hookCbH() || ++hn > 60) clearInterval(ht); }, 500); }

  // Home rows: drop poster buttons for dead titles as they're drawn
  function sweep(root) {
    if (!nDead || !root || !root.querySelectorAll) return;
    var L = root.querySelectorAll('[data-a="vod"][data-i]');
    for (var i = 0; i < L.length; i++) if (isDead(vidOf(+L[i].getAttribute("data-i")))) {
      var el = L[i];
      if (el === D.activeElement || /\bfocus\b/.test(el.className)) continue;
      if (el.parentNode) el.parentNode.removeChild(el);
    }
  }
  function watchHome() {
    var h = D.getElementById("home");
    if (!h) return setTimeout(watchHome, 1000);
    if (W.MutationObserver) {
      var pend = 0;
      new MutationObserver(function () {
        if (pend) return; pend = 1;
        setTimeout(function () { pend = 0; sweep(h); }, 0);
      }).observe(h, { childList: true, subtree: true });
    }
    sweep(h);
  }

  load();
  setInterval(load, 6 * 36e5);
  if (D.readyState === "loading") D.addEventListener("DOMContentLoaded", watchHome); else watchHome();
  W.CABLE_HEAL = { load: load, apply: apply, isDead: isDead, filt: filt, count: function () { return nDead; } };
})();
