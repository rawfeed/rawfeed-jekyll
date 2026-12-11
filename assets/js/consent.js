// Optional consent banner (footer.yml: consent.enable). Analytics scripts load only after "Accept".
// The choice is kept in localStorage ("rawfeed-consent": "granted" or "denied"). To change your mind,
// clear the site data of the browser. Texts come from data-* attributes of this script tag.
(function () {
  var self = document.currentScript;
  var KEY = 'rawfeed-consent';
  var holder = document.getElementById('analytics-items');
  if (!self || !holder) return;

  var items = [];
  try { items = JSON.parse(holder.textContent); } catch (e) { return; }

  function load() {
    items.forEach(function (item) {
      var script = document.createElement('script');
      script.src = item.src;
      Object.keys(item.attrs || {}).forEach(function (name) { script.setAttribute(name, item.attrs[name]); });
      document.head.appendChild(script);
    });
  }

  var saved = null;
  try { saved = localStorage.getItem(KEY); } catch (e) {}
  if (saved === 'granted') { load(); return; }
  if (saved === 'denied') return;

  function show() {
    var box = document.createElement('div');
    box.className = 'consent-banner';
    box.setAttribute('role', 'region');
    box.setAttribute('aria-label', self.dataset.label || 'Cookie consent');

    var text = document.createElement('p');
    text.className = 'consent-banner__text';
    text.textContent = self.dataset.title || '';
    box.appendChild(text);

    function button(label, value) {
      var b = document.createElement('button');
      b.type = 'button';
      b.className = 'consent-banner__btn consent-banner__btn--' + value;
      b.textContent = label;
      b.addEventListener('click', function () {
        try { localStorage.setItem(KEY, value); } catch (e) {}
        box.remove();
        if (value === 'granted') load();
      });
      return b;
    }
    box.appendChild(button(self.dataset.accept || 'Accept', 'granted'));
    box.appendChild(button(self.dataset.decline || 'Decline', 'denied'));
    document.body.appendChild(box);
  }

  if (document.body) show(); else document.addEventListener('DOMContentLoaded', show);
})();
