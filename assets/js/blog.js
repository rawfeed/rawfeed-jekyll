---
---

{%- include assigned -%}

function initializeBlogSearch(onClose) {
  const btn = document.getElementById("blog-search__btn");
  const box = document.getElementById("blog-search");
  if (!btn || !box) return;

  const searchInput = document.getElementById("blog-search__input");
  const blogPosts = document.getElementById("posts");
  const searchResults = document.getElementById("blog-search__results");
  const resultsWrap = document.getElementById("blog-search__results-wrap");
  const count = resultsWrap.querySelector(".blog-subtitle");
  const noResults = document.getElementById("blog-search__no-results");

  function setSearchOpen(open) {
    box.hidden = !open;
    btn.setAttribute("aria-expanded", String(open));
    if (open) {
      searchInput.focus();
    } else {
      searchInput.value = "";
      updateResults();
      btn.focus();
    }
  }

  document.getElementById("blog-search__btn-clean").addEventListener("click", () => {
    searchInput.value = "";
    updateResults();
    searchInput.focus();
  });
  box.addEventListener("keydown", (event) => {
    if (event.key === "Escape") {
      event.preventDefault();
      const url = new URL(location.href);
      url.searchParams.delete("search");
      history.replaceState(history.state, "", url);
      setSearchOpen(false);
      onClose();
    }
  });

  let fuse;
  const searchJsonUrl = {{ search_json_path | relative_url | jsonify }};

  fetch(searchJsonUrl)
    .then(response => response.json())
    .then(data => {
      fuse = new Fuse(data, {
        keys: [
          { name: 'title', weight: {{ blog.search.weights.title | default: 3 | plus: 0 | jsonify }} },
          { name: 'tags', weight: {{ blog.search.weights.tags | default: 2 | plus: 0 | jsonify }} },
          { name: 'excerpt', weight: {{ blog.search.weights.excerpt | default: 1 | plus: 0 | jsonify }} }
          {%- if blog.search.content -%},
          { name: 'content', weight: {{ blog.search.weights.content | default: 0.5 | plus: 0 | jsonify }} }
          {%- endif %}
        ],
        threshold: 0.3,
        // the text of a post is long: a match may be anywhere, not only near the start
        ignoreLocation: true,
        includeMatches: true
      });
      updateResults();
    })
    .catch(error => {
      console.error('Error fetching search data:', error);
    });

  function renderResults(results) {
    const label = {{ blog.search.results | default: "results" | jsonify }};
    count.textContent = "[ " + label + ": " + results.length + " ]";
    noResults.hidden = results.length !== 0;
    searchResults.textContent = "";
    for (const result of results) {
      const item = result.item;

      const li = document.createElement("li");
      li.className = "blog-list__item";
      const meta = document.createElement("span");
      meta.className = "blog-list__meta";
      meta.textContent = item.date;

      const link = document.createElement("a");
      link.className = "blog-list__link";
      link.href = item.url;
      link.textContent = item.title;

      li.append(meta, link);
      searchResults.appendChild(li);
    }
  }

  function updateResults() {
    const query = searchInput.value.trim();
    if (!query || !fuse) {
      blogPosts.hidden = false;
      resultsWrap.hidden = true;
      return;
    }
    blogPosts.hidden = true;
    resultsWrap.hidden = false;
    renderResults(fuse.search(query));
  }

  searchInput.addEventListener("input", updateResults);
  if (new URLSearchParams(location.search).get("search") === "open") setSearchOpen(true);
}

function updateWeblogNavigation() {
  const url = new URL(location.href);
  const searchOpen = url.searchParams.get("search") === "open";
  document.querySelectorAll(".subnav a:not([target])").forEach((link) => {
    const isSearch = link.id === "blog-search__btn";
    const target = new URL(link.href);
    const active = target.pathname === url.pathname && (isSearch ? searchOpen : !searchOpen);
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
  const views = ["blog/index", "blog/tags", "blog/posts_by_tag", "blog/archive"];

  function initializeView() {
    updateWeblogNavigation();
    initializeBlogSearch(() => {
      currentPage = location.pathname + location.search;
      updateWeblogNavigation();
    });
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
      document.title = page.title;
      const canonical = document.querySelector('link[rel="canonical"]');
      const nextCanonical = page.querySelector('link[rel="canonical"]');
      if (canonical && nextCanonical) canonical.href = nextCanonical.getAttribute("href");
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
      link.matches(".tags__list__link, .blog-pagination a[href]:not([href^='#'])");
    if (!eligible || link.origin !== location.origin) return;
    event.preventDefault();
    navigate(new URL(link.href), true);
  });

  window.addEventListener("popstate", () => {
    if (location.pathname + location.search !== currentPage) navigate(new URL(location.href), false);
  });

  initializeView();
});
