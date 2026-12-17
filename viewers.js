/* Live viewer counts per channel (2026-11-30, Chase). Supabase Realtime presence on the shared project, publishable key only, no table.
   Each open, visible Cable screen tracks the channel it is on; counts show small in the info banner and the guide's channel column.
   2026-12-14 telemetry v2 (for the private Cable Viewership dashboard): presence also carries channel number/name, device class + platform
   (from the user agent only), browser, installed-app flag, player state, what's on, session/channel start, timezone and app version.
   Playback problems (snow fallback, HLS/video/YouTube errors, stalls, tune timeouts) and recoveries go out as "cv" broadcasts on the same
   channel. No personal data: no IP lookups, no account info; the device id is a random string kept in localStorage.
   Everything here only READS the player (DOM, CABLE.S, CABLE_LOG); it never changes playback. */
(function () {
  var W = window, SB = "https://cubbuiahnhgfpdeubldu.supabase.co", SBK = "sb_publishable_Sj8SNl5Zi0AwjxsIrNGNtQ_B--yHhYi";
  var id = "v" + Math.random().toString(36).slice(2, 10), cli = null, chan = null, ready = false, sent = null, N = {};
  var libP = null, libFail = 0, libNext = 0;
  function lib() {
    if (W.supabase && W.supabase.createClient) return Promise.resolve();
    if (libP) return libP;
    if (libFail >= 3 || Date.now() < libNext) return Promise.reject();
    libP = new Promise(function (res, rej) { var s = document.createElement("script"); s.src = "supabase.min.js?v=1";
      s.onload = function () { libP = null; if (W.supabase && W.supabase.createClient) res(); else { libFail++; libNext = Date.now() + 60000; rej(); } };
      s.onerror = function () { libP = null; libFail++; libNext = Date.now() + 60000; if (s.parentNode) s.parentNode.removeChild(s); rej(); }; document.head.appendChild(s); });
    return libP;
  }

  /* ---------- device (user agent only) ---------- */
  var UA = navigator.userAgent || "";
  function device(ua) {
    var d = "computer", p = "Computer", md = "", b = "Browser", m;
    var FT = { AFTMM: "Fire TV Stick 4K", AFTKA: "Fire TV Stick 4K Max", AFTKM: "Fire TV Stick 4K (2023)", AFTKRT: "Fire TV Stick 4K Max (2023)", AFTSSS: "Fire TV Stick (3rd gen)", AFTSS: "Fire TV Stick Lite", AFTT: "Fire TV Stick (2nd gen)", AFTMA: "Fire TV Cube", AFTGAZL: "Fire TV Cube (3rd gen)", AFTR: "Fire TV Cube (2nd gen)", AFTN: "Fire TV (3rd gen)" };
    if ((m = ua.match(/\b(AFT[A-Z0-9]+)/))) { d = "tv"; p = "Fire TV"; md = FT[m[1]] || m[1]; }
    else if (/AppleTV|tvOS/i.test(ua)) { d = "tv"; p = "Apple TV"; }
    else if (/Roku/i.test(ua)) { d = "tv"; p = "Roku"; }
    else if (/Tizen|SMART-TV.*Samsung|SamsungBrowser.*TV/i.test(ua)) { d = "tv"; p = "Samsung TV"; }
    else if (/Web0S|webOS|NetCast/i.test(ua)) { d = "tv"; p = "LG TV"; }
    else if (/VIZIO|SmartCast/i.test(ua)) { d = "tv"; p = "Vizio TV"; }
    else if (/VIDAA|Hisense/i.test(ua)) { d = "tv"; p = "Hisense TV"; }
    else if (/Xbox/i.test(ua)) { d = "tv"; p = "Xbox"; }
    else if (/PlayStation/i.test(ua)) { d = "tv"; p = "PlayStation"; md = (ua.match(/PlayStation ?\d/i) || [""])[0]; }
    else if (/CrKey/i.test(ua)) { d = "tv"; p = "Chromecast"; }
    else if (/GoogleTV|Android TV|BRAVIA|AndroidTV|\bonn\b|; ?(SHIELD|MiBOX|Chromecast)/i.test(ua) || /Android/.test(ua) && /\bTV\b|Large Screen|CableApp/i.test(ua)) { d = "tv"; p = "Google TV / Android TV"; md = ((ua.match(/Android [\d.]+; ?([^;)]+)/) || [])[1] || "").replace(/ Build.*/, "").slice(0, 30); }
    else if (/iPhone|iPod/.test(ua)) { d = "phone"; p = "iPhone"; }
    else if (/iPad/.test(ua) || /Macintosh/.test(ua) && navigator.maxTouchPoints > 1) { d = "tablet"; p = "iPad"; }
    else if (/Android/.test(ua)) { d = /Mobile/.test(ua) ? "phone" : "tablet"; p = d === "phone" ? "Android phone" : "Android tablet"; }
    else if (/CrOS/.test(ua)) p = "Chromebook";
    else if (/Macintosh|Mac OS X/.test(ua)) p = "Mac";
    else if (/Windows/.test(ua)) p = "Windows";
    else if (/Linux/.test(ua)) p = "Linux";
    if (d === "computer" && W.CABLE_TVMODE) d = "tv";
    if (/CableApp/.test(ua)) b = "Cable app";
    else if (/Silk/.test(ua)) b = "Silk";
    else if (/SamsungBrowser/.test(ua)) b = "Samsung Internet";
    else if (/Edg\//.test(ua)) b = "Edge";
    else if (/OPR\/|Opera/.test(ua)) b = "Opera";
    else if (/Firefox|FxiOS/.test(ua)) b = "Firefox";
    else if (/; wv\)/.test(ua)) b = "WebView";
    else if (/Chrome|CriOS|Chromium/.test(ua)) b = "Chrome";
    else if (/Safari/.test(ua)) b = "Safari";
    return { d: d, p: p, md: md, b: b };
  }
  var DEV = device(UA);
  if (DEV.d === "computer" && document.documentElement.classList.contains("tv")) { DEV.d = "tv"; if (DEV.p === "Computer" || DEV.p === "Linux") DEV.p = "TV (other)"; }
  function installed() { try { return !!(navigator.standalone || W.matchMedia && (W.matchMedia("(display-mode: standalone)").matches || W.matchMedia("(display-mode: fullscreen)").matches)); } catch (e) { return false; } }
  var DV = (function () { try { var k = localStorage.getItem("cable_dv"); if (!k) { k = "d" + Math.random().toString(36).slice(2, 10); localStorage.setItem("cable_dv", k); } return k; } catch (e) { return id; } })();
  var TZ = ""; try { TZ = Intl.DateTimeFormat().resolvedOptions().timeZone || ""; } catch (e) {}
  var VER = (function () { var s = document.querySelector('script[src*="app.js?v="]'); return s ? (s.getAttribute("src").match(/v=([0-9a-z]+)/) || [])[1] || "" : ""; })(), SWV = "";
  try { if (W.caches && caches.keys) caches.keys().then(function (ks) { ks.forEach(function (k) { if (/^cable-plus-v/.test(k)) SWV = k.replace("cable-plus-", ""); }); }).catch(function () {}); } catch (e) {}
  var SS = Date.now();

  /* ---------- player state (read-only) ---------- */
  function vis(sel) { var e = document.querySelector(sel); return !!(e && !e.hidden); }
  var hv = null, hvWait = 0, hvErr = null;
  function hookVideo() {
    if (hv) return; hv = document.getElementById("hls"); if (!hv) return;
    hv.addEventListener("waiting", function () { hvWait = Date.now(); });
    hv.addEventListener("playing", function () { hvWait = 0; hvErr = null; });
    hv.addEventListener("error", function () { var e = hv.error; if (!e || e.code === 1 || !hv.getAttribute("src") && !hv.currentSrc) return; hvErr = { code: e.code, at: Date.now() };
      report("video-" + (["", "aborted", "network", "decode", "unsupported"][e.code] || "error"), "MediaError " + e.code + (e.code === 4 ? " (format not supported or blocked by CORS)" : "")); });
  }
  function pstate() { // returns [state, kind]
    var C = W.CABLE, S = C.S, pl = S.playing || "", k = "yt";
    if (vis("#snow")) return ["snow", ""];
    if (/^lock:/.test(pl)) return ["locked", ""];
    if (/^bump:/.test(pl)) return ["intermission", ""];
    if (vis("#ovslate")) return ["slate", ""];
    if (vis("#cover")) return ["tuning", ""];
    if (/^web:/.test(pl) || vis("#web")) return ["playing", "web"];
    if (vis(".rmbp") || vis(".rmbi")) return [S.picOK ? "playing" : "tuning", "rumble"];
    var ra = document.getElementById("radio-audio"), v = ra && !ra.hidden ? ra : hv && !hv.hidden ? hv : null;
    if (v) { k = v === ra ? "radio" : "hls";
      if (v.error && hvErr) return ["error", k]; if (v.paused) return [v.readyState ? "paused" : "tuning", k];
      if (v.readyState < 3 || hvWait) return ["buffering", k]; return [v === ra || v.style.opacity === "1" ? "playing" : "tuning", k]; }
    var P = C.YTP && C.YTP(), st = -9; try { st = P && P.getPlayerState ? P.getPlayerState() : -9; } catch (e) {}
    if (st === 1) return [S.picOK ? "playing" : "tuning", k]; if (st === 3) return ["buffering", k]; if (st === 2) return ["paused", k];
    return [S.picOK ? "playing" : "tuning", k];
  }
  function want() { // channel id this screen is watching, or "" when not watching a channel
    var C = W.CABLE; if (!C || !C.S || !C.S.started || document.hidden || C.S.vod || C.S.asleep || W.__cxTS) return "";
    var c = C.CH[C.S.ch]; return c ? c.id : "";
  }
  function odTitle() { var C = W.CABLE, v = C && C.S && C.S.vod; if (!v || document.hidden) return ""; try { if (v.lr) return "Recording: " + (v.lr.name || v.lr.id || ""); if (v.i >= 0 && C.V) return String(C.V(v.i).t || "On Demand").slice(0, 80); } catch (e) {} return "On Demand"; }
  function prog(cid) { try { var r = W.__cableProgAt && W.__cableProgAt(cid, (W.__cableNow ? W.__cableNow() : Date.now()) / 1e3); return r && r.t ? String(r.t).slice(0, 90) : ""; } catch (e) { return ""; } }

  /* ---------- telemetry state ---------- */
  var T = { c: "", cs: 0, st: "", sa: 0, kind: "", e: "", et: 0, ec: 0, errSince: 0, played: false, buf0: 0, tune0: 0, stallSent: 0, toSent: 0, pg: "", pgAt: 0 };
  var q = [], sentAt = {}, minute = [], logIdx = 0;
  function base() { var C = W.CABLE, c = C && C.CH[C.S.ch]; return { c: T.c, n: c ? String(c.n) : "", nm: c ? c.name : "", d: DEV.d, p: DEV.p, b: DEV.b, dv: DV, sid: id }; }
  function bcast(k, extra) {
    var m = base(); m.k = k; m.t = Date.now(); for (var x in extra) m[x] = extra[x];
    if (ready && chan) { try { chan.send({ type: "broadcast", event: "cv", payload: m }); } catch (e) {} } else { q.push(m); if (q.length > 10) q.shift(); }
  }
  function report(ty, det) { // an error on the current channel, throttled: same channel+type once per 20 s, at most 12 a minute
    if (!T.c || document.hidden) return; var now = Date.now(), key = T.c + "|" + ty;
    T.e = ty; T.et = now; T.ec++; if (!T.errSince) T.errSince = now; T.dirty = 1;
    if (sentAt[key] && now - sentAt[key] < 20000) return;
    minute = minute.filter(function (t) { return now - t < 60000; }); if (minute.length >= 12) return;
    sentAt[key] = now; minute.push(now); bcast("err", { ty: ty, det: String(det || "").slice(0, 120), s: T.st });
  }
  function readLog() { // new CABLE_LOG entries since last tick (read by index; the array is never modified)
    var L = W.CABLE_LOG; if (!L) return; if (logIdx > L.length) logIdx = 0;
    for (; logIdx < L.length; logIdx++) { var e = L[logIdx]; if (!e) continue;
      if (e[0] === "hlserr") report(/manifest|level/i.test(e[2]) ? "hls-manifest" : /frag/i.test(e[2]) ? "hls-segment" : /media|codec|buffer/i.test(e[2]) ? "hls-decode" : "hls-error", e[2] + (e[3] ? " " + e[3] : e[3] === 0 ? " (no response: CORS/network)" : "") + (e[4] ? " fatal" : ""));
      else if (e[0] === "error") report("youtube-" + e[1], "YouTube error " + e[1]);
      else if (e[0] === "bad" && e[2]) report("bad-" + e[2], "video marked bad: " + e[2]);
      else if (e[0] === "lrec-master-fail") {}
    }
  }
  function tick() {
    var C = W.CABLE, now = Date.now(); hookVideo(); readLog();
    var w = want(), od = w ? "" : odTitle();
    if (w !== T.c) { // channel change (or stopped watching)
      if (T.c && T.errSince && !T.played) bcast("leave-bad", { ty: T.e, dn: now - T.errSince });
      T.c = w; T.cs = w ? now : 0; T.e = ""; T.et = 0; T.ec = 0; T.errSince = 0; T.played = false; T.buf0 = 0; T.tune0 = now; T.stallSent = 0; T.toSent = 0; T.pg = ""; T.pgAt = 0; T.st = ""; T.dirty = 1;
    }
    if (!w) { T.st = od ? "on-demand" : ""; T.od = od; return; }
    var ps = pstate(), st = ps[0];
    if (st !== T.st) { var was = T.st; T.st = st; T.sa = now; T.kind = ps[1]; T.dirty = 1;
      if (st === "snow") report("snow", "Technical difficulties screen (all sources failed)");
      if (st === "buffering") T.buf0 = now; else T.buf0 = 0;
      if (st === "tuning") T.tune0 = now;
      if (st !== "tuning" && st !== "buffering") T.stallSent = T.toSent = 0;
      void was;
    }
    if (st === "buffering" && T.buf0 && now - T.buf0 > 20000 && !T.stallSent) { T.stallSent = 1; report("stall", "buffering for 20 s+"); }
    if (st === "tuning" && now - T.tune0 > 45000 && !T.toSent) { T.toSent = 1; report("timeout", "no picture after 45 s"); }
    if (st === "playing" && now - T.sa >= 3000) {
      if (T.errSince) { bcast("rec", { ty: T.e, dn: now - T.errSince, ec: T.ec }); T.errSince = 0; T.e = ""; T.dirty = 1; }
      if (!T.played) { T.played = true; bcast("play", { ttff: T.sa - T.cs }); }
    }
    if (now - T.pgAt > 60000) { T.pgAt = now; var pg = prog(w); if (pg !== T.pg) { T.pg = pg; T.dirty = 1; } }
  }
  function payload() {
    var C = W.CABLE, c = C && C.CH[C.S.ch], m;
    if (T.c) m = { c: T.c, n: c ? String(c.n) : "", nm: c ? String(c.name).slice(0, 60) : "", pg: T.pg, s: T.st || "tuning", sa: T.sa, k: T.kind, cs: T.cs, e: T.e, et: T.et, ec: T.ec };
    else if (T.od) m = { c: "", od: T.od, s: "on-demand", sa: T.sa };
    else return null;
    m.pv = 2; m.d = DEV.d; m.p = DEV.p; m.md = DEV.md; m.b = DEV.b; m.pwa = installed() ? 1 : 0; m.ss = SS; m.tz = TZ; m.v = VER; m.sw = SWV; m.dv = DV;
    try { m.m = C.S.mode || ""; } catch (e) {}
    return m;
  }

  function sync() {
    if (!chan) return; var st = chan.presenceState(), n = {};
    Object.keys(st).forEach(function (k) { var m = st[k] && st[k][0]; if (m && m.c) n[m.c] = (n[m.c] || 0) + 1; });
    N = n; paint();
  }
  var lastTrack = 0, lastKey = null;
  function push() { // track on change: channel changes go out within ~1 s, other changes at most every 4 s
    if (!ready) return; var m = payload(), now = Date.now();
    if (!m) { if (sent !== "") { sent = ""; lastKey = null; try { chan.untrack(); } catch (e) {} } return; }
    var key = JSON.stringify([m.c, m.od, m.s, m.e, m.ec, m.pg, m.pwa, m.sw, m.m]);
    if (key === lastKey) return;
    var chChange = sent !== m.c + "|" + (m.od || "");
    if (!chChange && now - lastTrack < 4000) return;
    lastKey = key; lastTrack = now; sent = m.c + "|" + (m.od || ""); T.dirty = 0;
    try { chan.track(m); } catch (e) {}
  }
  // 2026-12-16: free-plan Realtime was full ("Too many connected users", HTTP 429). Free a connection when the screen
  // is hidden or asleep for 90 s, and back off 2-6 min after repeated join errors instead of retrying every few seconds.
  var hidAt = 0, errN = 0, nextTry = 0;
  function stop() {
    var c = cli; cli = null; chan = null; ready = false;
    try { if (c) { c.removeAllChannels(); c.realtime && c.realtime.disconnect(); } } catch (e) {}
  }
  function idle() { var C = W.CABLE; return document.hidden || !!(C && C.S && C.S.asleep); }
  function start() {
    if (chan || idle() || Date.now() < nextTry) return;
    lib().then(function () {
      if (chan) return;
      try { cli = W.supabase.createClient(SB, SBK, { auth: { persistSession: false, autoRefreshToken: false } }); } catch (e) { libFail = 3; return; }
      chan = cli.channel("cable-viewers", { config: { presence: { key: id }, broadcast: { self: false } } });
      chan.on("presence", { event: "sync" }, sync).subscribe(function (s, err) {
        if (s === "SUBSCRIBED") { errN = 0; ready = true; sent = null; lastKey = null; push(); while (q.length) { try { chan.send({ type: "broadcast", event: "cv", payload: q.shift() }); } catch (e) {} } }
        else if (s === "CLOSED" || s === "CHANNEL_ERROR" || s === "TIMED_OUT") { ready = false;
          if (s !== "CLOSED" && ++errN >= 2) { errN = 0; nextTry = Date.now() + 120000 + Math.random() * 240000; stop(); } } });
    }).catch(function () {});
  }
  W.__cableViewers = function () { return N; }; // 2026-12-01: Home "Popular now"
  W.__cableTelemetry = function () { return { dev: DEV, payload: payload(), state: T }; }; // debugging
  function fmt(n) { return n >= 1000 ? (n / 1000).toFixed(n >= 10000 ? 0 : 1).replace(/\.0$/, "") + "K" : String(n); }
  function paint() {
    var C = W.CABLE; if (!C) return;
    var bt = document.querySelector("#banner .bn-top");
    if (bt) {
      var b = bt.querySelector(".bn-vw"); if (!b) { b = document.createElement("span"); b.className = "bn-vw"; bt.insertBefore(b, bt.querySelector(".bn-clock")); }
      var c = C.CH[C.S.ch], k = c && N[c.id] || 0;
      var bh = k ? '<i></i>' + fmt(k) + " watching" : ""; if (b.hidden !== !k) b.hidden = !k; if (b.__h !== bh) { b.__h = bh; b.innerHTML = bh; }
    }
    var rows = document.querySelectorAll("#grows .g-row[data-c]");
    for (var i = 0; i < rows.length; i++) {
      var r = rows[i], ch = C.CH[+r.getAttribute("data-c")], cnt = ch && N[ch.id] || 0, g = r.querySelector(".g-ch"); if (!g) continue;
      var s = g.querySelector(".g-vw");
      if (!cnt) { if (s) s.remove(); continue; }
      if (!s) { s = document.createElement("span"); s.className = "g-vw"; g.appendChild(s); }
      var t = fmt(cnt); if (s.textContent !== t) { s.textContent = t; s.title = cnt + " watching"; }
    }
  }
  var css = document.createElement("style");
  css.textContent = ".bn-vw{flex:none;margin-left:auto;font-size:.85rem;font-weight:600;color:#aab1c3;white-space:nowrap}.bn-vw[hidden]{display:none}.bn-vw i,.g-vw:before{content:'';display:inline-block;width:.5em;height:.5em;border-radius:50%;background:#ff3355;margin-right:.35em;vertical-align:.08em}"
    + ".g-ch .g-vw{margin-left:auto;flex:none;font-size:.7rem;font-weight:700;color:#aab1c3;white-space:nowrap}";
  document.head.appendChild(css);
  setInterval(function () { if (!W.CABLE || !W.CABLE.S || !W.CABLE.S.started) return;
    if (idle()) { if (!hidAt) hidAt = Date.now(); else if (chan && Date.now() - hidAt > 90000) stop(); } else hidAt = 0;
    start(); try { tick(); } catch (e) {} push(); paint(); }, 1000);
  document.addEventListener("visibilitychange", function () { try { tick(); } catch (e) {} push(); });
  W.addEventListener("pagehide", function () { try { if (chan) chan.untrack(); } catch (e) {} });
  W.__cvDevice = device; // tests
  // Cable Geeks "Report problem": a viewer-sent error on the current channel (shows in the dashboard's error feed / Health tab)
  W.__cvReport = function (det, ty) {
    var C = W.CABLE, c = C && C.CH && C.S && C.CH[C.S.ch];
    bcast("err", { c: T.c || (c ? c.id : ""), ty: ty || "user-report", det: String(det || "").slice(0, 240), s: T.st || "", rep: 1 });
    return true;
  };
})();
