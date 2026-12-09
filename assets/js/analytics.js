// Google Analytics loader. Settings come from the data-* attributes of this script tag,
// so no inline script is needed (the Content Security Policy forbids inline scripts).
(function () {
  var self = document.currentScript;
  if (!self || !self.dataset || !self.dataset.id) return;

  var gaId = self.dataset.id;
  var script = document.createElement('script');
  script.async = true;
  script.src = 'https://www.googletagmanager.com/gtag/js?id=' + encodeURIComponent(gaId);
  document.head.appendChild(script);

  window.dataLayer = window.dataLayer || [];
  function gtag() {
    window.dataLayer.push(arguments);
  }
  gtag('js', new Date());
  gtag('config', gaId, {
    cookie_domain: self.dataset.domain || '',
    anonymize_ip: true,
    cookie_flags: 'SameSite=None;Secure',
    update: true
  });

  console.log('Google Analytics loaded!');
})();
