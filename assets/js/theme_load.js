(function() {
  // Saved choice first. Without one, follow the system (prefers-color-scheme), else light.
  let savedTheme = null;
  try { savedTheme = localStorage.getItem('theme'); } catch (e) {}
  const system = window.matchMedia && window.matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light';
  document.documentElement.setAttribute('data-theme', savedTheme === 'dark' || savedTheme === 'light' ? savedTheme : system);
})();
