function updatePageMetadata(page) {
  document.title = page.title;
  // Replace the whole set because translations and social images can vary by view.
  const selector = [
    'meta[name="description"]', 'meta[property^="og:"]', 'meta[name^="twitter:"]',
    'link[rel="canonical"]', 'link[rel="alternate"][hreflang]', 'script[type="application/ld+json"]'
  ].join(",");
  document.head.querySelectorAll(selector).forEach(node => node.remove());
  document.head.append(...page.head.querySelectorAll(selector));
}

function updateWeblogNavigation() {
  const url = new URL(location.href);
  const searchOpen = url.searchParams.get("search") === "open";
  document.querySelectorAll(".subnav a:not([target])").forEach((link) => {
    const isSearch = link.id === "blog-search__btn";
    const target = new URL(link.href);
    // The page of a tag or category also marks its index (tags, categories) as the current section.
    const view = (document.getElementById("weblog-content") || { dataset: {} }).dataset.view || "";
    const section = !isSearch && /^blog\/posts_by_(tag|category)$/.test(view) &&
      url.pathname.startsWith(target.pathname);
    const active = section || target.pathname === url.pathname && (isSearch ? searchOpen : !searchOpen);
    link.classList.toggle("menu-active", active);
    if (active) link.setAttribute("aria-current", "page");
    else link.removeAttribute("aria-current");
    if (isSearch && document.getElementById("blog-search")) {
      link.setAttribute("aria-controls", "blog-search");
      link.setAttribute("aria-expanded", String(searchOpen));
    } else if (isSearch) {
      link.removeAttribute("aria-controls");
      link.removeAttribute("aria-expanded");
    }
  });
}

document.addEventListener("DOMContentLoaded", () => {
  const panel = document.getElementById("weblog-content");
  const submenu = document.querySelector(".weblog-navigation .subnav");
  if (!panel || !submenu) return;

  let pending;
  let currentPage = location.pathname + location.search;
  const views = ["blog/index", "blog/tags", "blog/posts_by_tag", "blog/posts_by_category", "blog/archive"];

  document.addEventListener("rawfeed:search-closed", () => {
    currentPage = location.pathname + location.search;
    updateWeblogNavigation();
  });

  function initializeView() {
    updateWeblogNavigation();
    document.dispatchEvent(new Event("rawfeed:weblog-content"));
  }

  async function navigate(url, push) {
    if (pending) pending.abort();
    const request = new AbortController();
    pending = request;
    panel.setAttribute("aria-busy", "true");
    try {
      const response = await fetch(url.href, { signal: request.signal });
      if (!response.ok || new URL(response.url).origin !== location.origin) throw new Error("Unavailable weblog view");
      const page = new DOMParser().parseFromString(await response.text(), "text/html");
      const next = page.getElementById("weblog-content");
      if (request.signal.aborted) return;
      if (!next || !views.includes(next.dataset.view) || page.documentElement.lang !== document.documentElement.lang) {
        throw new Error("Full navigation required");
      }

      const destination = new URL(response.url);
      destination.hash = url.hash;
      if (push && destination.href !== location.href) history.pushState(null, "", destination);
      currentPage = destination.pathname + destination.search;
      panel.dataset.view = next.dataset.view;
      document.body.dataset.layout = next.dataset.view;
      updatePageMetadata(page);
      const heading = submenu.parentElement.querySelector('.list-header > :first-child');
      const nextHeading = page.querySelector('.weblog-navigation .list-header > :first-child');
      if (heading && nextHeading) heading.replaceWith(nextHeading);
      document.querySelectorAll(".lang-switch a[hreflang]").forEach((link) => {
        const nextLink = Array.from(page.querySelectorAll(".lang-switch a[hreflang]"))
          .find((item) => item.hreflang === link.hreflang);
        if (nextLink) link.href = nextLink.getAttribute("href");
      });

      document.dispatchEvent(new Event("rawfeed:weblog-leave"));
      panel.replaceChildren(...next.childNodes);
      const search = destination.searchParams.get("search") === "open";
      if (!search) panel.focus({ preventScroll: true });
      initializeView();
      if (destination.hash && !destination.hash.startsWith("#page-")) {
        const target = document.getElementById(destination.hash.slice(1));
        if (target) target.scrollIntoView();
      }
    } catch (error) {
      if (!request.signal.aborted) {
        if (push) location.assign(url.href);
        else location.reload();
      }
    } finally {
      if (pending === request) {
        pending = null;
        panel.removeAttribute("aria-busy");
      }
    }
  }

  document.addEventListener("click", (event) => {
    const link = event.target.closest("a[href]");
    if (!link || event.defaultPrevented || event.button !== 0 || event.metaKey ||
        event.ctrlKey || event.shiftKey || event.altKey || link.target || link.hasAttribute("download")) return;
    const eligible = submenu.contains(link) || panel.contains(link) &&
      link.matches(".term-index__link:not([href^='#']), .blog-pagination a[href]:not([href^='#'])");
    if (!eligible || link.origin !== location.origin) return;
    event.preventDefault();
    navigate(new URL(link.href), true);
  });

  window.addEventListener("popstate", () => {
    if (location.pathname + location.search !== currentPage) navigate(new URL(location.href), false);
  });

  initializeView();
});
