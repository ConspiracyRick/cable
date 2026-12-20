(function () {
  if (window.__cableKey) return;
  var last = 0;

  function target() {
    var el = document.activeElement;
    if (!el || el === document.documentElement || el.tagName === "IFRAME") {
      el = document.body || document.documentElement;
    }
    return el;
  }

  function keyCodeFor(key) {
    return {
      ArrowUp: 38, ArrowDown: 40, ArrowLeft: 37, ArrowRight: 39,
      Enter: 13, Escape: 27, ChannelUp: 427, ChannelDown: 428,
      MediaPlayPause: 179, MediaFastForward: 417, MediaRewind: 412
    }[key] || (key && key.length === 1 ? key.toUpperCase().charCodeAt(0) : 0);
  }

  window.__cableKey = function (key, repeat) {
    var now = Date.now();
    if (repeat && now - last < 90) return;
    last = now;
    var el = target();
    var code = keyCodeFor(key);
    var options = {
      key: key, code: key, keyCode: code, which: code,
      bubbles: true, cancelable: true, composed: true
    };
    el.dispatchEvent(new KeyboardEvent("keydown", options));
    el.dispatchEvent(new KeyboardEvent("keyup", options));
  };

  window.__cableBack = function () {
    var active = document.activeElement;
    if (active && /^(INPUT|TEXTAREA)$/.test(active.tagName)) {
      active.blur();
      return "handled";
    }
    return "nav";
  };
})();
