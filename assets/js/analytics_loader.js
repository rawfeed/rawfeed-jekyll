// Loads the analytics scripts listed in data-items (JSON, made by _includes/layout/analytics).
// Used when there is no consent banner; with the banner, consent.js does this after "Accept".
(function () {
  var self = document.currentScript;
  if (!self || !self.dataset || !self.dataset.items) return;
  var items;
  try { items = JSON.parse(self.dataset.items); } catch (e) { return; }
  window.rawfeedLoadAnalytics = function (list) {
    (list || []).forEach(function (item) {
      var script = document.createElement('script');
      script.src = item.src;
      Object.keys(item.attrs || {}).forEach(function (name) { script.setAttribute(name, item.attrs[name]); });
      document.head.appendChild(script);
    });
  };
  window.rawfeedLoadAnalytics(items);
})();
