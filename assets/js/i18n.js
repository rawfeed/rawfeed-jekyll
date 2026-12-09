// Language helper. A static file (no inline script), so it works under the CSP.
// - Remembers the language the visitor picks in the selector.
// - On the site root ("/") it sends the visitor to the saved language, else to the browser's
//   language when the site has it, else to the default one.
(function () {
  "use strict";
  var KEY = "rawfeed:lang";

  function read() {
    try { return window.localStorage.getItem(KEY); } catch (e) { return null; }
  }
  function save(code) {
    try { window.localStorage.setItem(KEY, code); } catch (e) { /* storage blocked */ }
  }

  document.addEventListener("click", function (event) {
    var link = event.target && event.target.closest ? event.target.closest("[data-lang-switch]") : null;
    if (link) { save(link.getAttribute("data-lang-switch")); }
  });

  // Root page only: it carries the list of languages in data-langs.
  var script = document.currentScript;
  if (!script || !script.dataset.langs) { return; }

  var langs = script.dataset.langs.split(",");
  var base = script.dataset.base || "";
  var fallback = script.dataset.default || langs[0];

  function fromBrowser() {
    var wanted = (navigator.languages && navigator.languages.length ? navigator.languages : [navigator.language]);
    for (var i = 0; i < wanted.length; i++) {
      var tag = String(wanted[i] || "").toLowerCase();
      if (langs.indexOf(tag) !== -1) { return tag; }
      var short = tag.split("-")[0];
      for (var j = 0; j < langs.length; j++) {
        if (langs[j] === short || langs[j].split("-")[0] === short) { return langs[j]; }
      }
    }
    return null;
  }

  var saved = read();
  var chosen = (saved && langs.indexOf(saved) !== -1) ? saved : (fromBrowser() || fallback);
  window.location.replace(base + "/" + chosen + "/");
})();
