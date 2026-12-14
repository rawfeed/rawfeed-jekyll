(function() {
  // Saved choice first. Without one, theme.default ("light" or "dark") from the page, else the
  // system preference (prefers-color-scheme), else light.
  let savedTheme = null;
  try { savedTheme = localStorage.getItem('theme'); } catch (e) {}
  const fixed = document.documentElement.getAttribute('data-theme-default');
  const system = window.matchMedia && window.matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light';
  const fallback = fixed === 'light' || fixed === 'dark' ? fixed : system;
  document.documentElement.setAttribute('data-theme', savedTheme === 'dark' || savedTheme === 'light' ? savedTheme : fallback);
})();
