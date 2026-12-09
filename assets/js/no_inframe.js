// Anti-framing fallback. The real protection is the frame-ancestors directive, which must be sent
// as an HTTP header by the server. When this page is inside a frame, it stays hidden and tries to
// move to the top level. If the browser blocks that (for example, a sandboxed frame), the page
// stays hidden instead of showing a clickjacking target.
(function () {
  if (window.top === window.self) return;

  document.documentElement.style.display = 'none';
  try {
    window.top.location = window.self.location;
  } catch (e) {
    // Navigation blocked: keep the page hidden.
  }
})();
