// Loads the vendored Chart.js once per page, the first time a chart is on the page.
// The path comes from the data-src attribute of this script tag (it respects baseurl).
(function () {
  if (window.Chart || window.__rawfeedChartLoading) return;
  window.__rawfeedChartLoading = true;

  var self = document.currentScript;
  var src = self && self.dataset ? self.dataset.src : null;
  if (!src) {
    console.warn('chart-loader: missing data-src');
    return;
  }

  var script = document.createElement('script');
  script.src = src;
  script.onload = function () {
    window.dispatchEvent(new Event('rawfeed:chart-ready'));
  };
  script.onerror = function () {
    console.warn('Chart.js could not be loaded');
  };
  document.head.appendChild(script);
})();
