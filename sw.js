try { importScripts("https://cdn.onesignal.com/sdks/web/v16/OneSignalSDK.sw.js"); } catch (e) {}
/* Cable service worker (2026-12-08 v6): instant updates on first reload + cached assets.
   - the page itself: fast network-first (2 s timeout) so updates take effect immediately on refresh
   - epg.json: stale-while-revalidate (instant guide + silent background refresh)
   - versioned files (?v=<hash>: app.js, app.css, live.json, catalog.json ...), logos, fonts, icons: cache first
   - everything else (YouTube, video streams, guide APIs, Supabase, relays): not touched */
var V = "cable-plus-v51";
/* S: long-lived cache for logos, fonts, images and ?v=<hash> files. It is NOT wiped when V changes,
   so a lineup push no longer forces every TV to re-download 600+ logos and the 1.7 MB catalog.
   Old ?v= copies of the same file are pruned when a new one is stored. */
var S = "cable-static-30";
self.addEventListener("install", function (e) { self.skipWaiting(); });
self.addEventListener("activate", function (e) {
  e.waitUntil(caches.keys().then(function (ks) { return Promise.all(ks.filter(function (k) { return k.indexOf("cable-") === 0 && k !== V && k !== S; }).map(function (k) { return caches.delete(k); })); }).then(function () { return self.clients.claim(); }));
});
function netFirst(req, ms) {
  return caches.open(V).then(function (c) {
    return new Promise(function (res) {
      var done = false, t = setTimeout(function () { c.match(req, { ignoreSearch: true }).then(function (r) { if (r && !done) { done = true; res(r); } }); }, ms);
      fetch(req, { cache: "no-cache" }).then(function (r) { if (r && r.ok) c.put(req, r.clone()); if (!done) { done = true; clearTimeout(t); res(r); } })
        .catch(function () { c.match(req, { ignoreSearch: true }).then(function (r) { if (!done) { done = true; clearTimeout(t); res(r || Response.error()); } }); });
    });
  });
}
function swr(req, e, cn) {
  return caches.open(cn || V).then(function (c) {
    return c.match(req, { ignoreSearch: true }).then(function (hit) {
      var net = (hit && cn === S && Date.now() - (Date.parse(hit.headers.get("date") || "") || 0) < 864e5) ? null : fetch(req).then(function (r) {
        if (r && r.ok) c.put(req, r.clone());
        return r;
      }).catch(function () { return hit || Response.error(); });
      if (hit) {
        var age = Date.now() - (Date.parse(hit.headers.get("date") || "") || 0);
        if (cn === S && age < 864e5) return hit; /* logos/images: re-check at most once a day */
        if (e && e.waitUntil) e.waitUntil(net);
        return hit;
      }
      return net;
    });
  });
}
function cacheFirst(req) {
  return caches.open(S).then(function (c) {
    return c.match(req).then(function (hit) {
      return hit || fetch(req).then(function (r) {
        if (r && r.ok) {
          var cl = r.clone(), u = new URL(req.url);
          if (/[?&]v=/.test(u.search)) {
            c.keys().then(function (ks) { ks.forEach(function (k) { var ku = new URL(k.url); if (ku.pathname === u.pathname && ku.search !== u.search) c.delete(k); }); }).catch(function () {});
          }
          c.put(req, cl).catch(function () {});
        }
        return r;
      });
    });
  });
}
self.addEventListener("fetch", function (e) {
  var r = e.request; if (r.method !== "GET") return;
  var u = new URL(r.url); if (u.origin !== location.origin) return;
  var p = u.pathname, base = location.pathname.replace(/sw\.js$/, "");
  if (p.indexOf(base) !== 0) return; var rel = p.slice(base.length);
  if (/^(remote|link|roku|roku-app|webos|tizen|pi|cast|appletv)\//.test(rel) || /\.(apk|zip|ipk|wgt|sh)$/.test(rel)) return;
  if (r.mode === "navigate" || rel === "" || rel === "index.html") return e.respondWith(netFirst(r, 8000));
  if (/^epg\.json/.test(rel)) return e.respondWith(swr(r, e));
  if (/[?&]v=[0-9a-f]{6,}/.test(u.search)) return e.respondWith(cacheFirst(r));
  if (/^(logos|fonts|splash|mem|promo)\//.test(rel) || /\.(png|webp|svg|woff2|jpg)$/.test(rel)) return e.respondWith(swr(r, e, S));
});
