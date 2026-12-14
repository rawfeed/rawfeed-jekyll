---
---

{%- include assigned -%}

document.addEventListener("rawfeed:weblog-content", () => {
  const btn = document.getElementById("blog-search__btn");
  const box = document.getElementById("blog-search");
  if (!btn || !box) return;

  const searchInput = document.getElementById("blog-search__input");
  const blogPosts = document.getElementById("posts");
  const searchResults = document.getElementById("blog-search__results");
  const resultsWrap = document.getElementById("blog-search__results-wrap");
  const count = resultsWrap.querySelector(".blog-subtitle");
  const noResults = document.getElementById("blog-search__no-results");

  const loading = document.getElementById("blog-search__loading");
  const error = document.getElementById("blog-search__error");
  const retry = document.getElementById("blog-search__retry");

  function setSearchOpen(open) {
    box.hidden = !open;
    btn.setAttribute("aria-expanded", String(open));
    if (open) {
      if (!fuse && loading.hidden) loadIndex();
      searchInput.focus();
    } else {
      searchInput.value = "";
      updateResults();
      btn.focus();
    }
  }

  document.getElementById("blog-search__btn-clean").addEventListener("click", (event) => {
    event.preventDefault();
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
      document.dispatchEvent(new Event("rawfeed:search-closed"));
    }
  });

  let fuse;
  const searchJsonUrl = {{ search_json_path | relative_url | jsonify }};

  retry.addEventListener("click", () => {
    searchInput.focus();
    loadIndex();
  });

  async function loadIndex() {
    loading.hidden = false;
    error.hidden = retry.hidden = true;
    try {
      const response = await fetch(searchJsonUrl);
      if (!response.ok) throw new Error(response.statusText);
      const data = await response.json();
      if (!Array.isArray(data)) throw new Error("Invalid search index");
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
    } catch (errorResponse) {
      error.hidden = retry.hidden = false;
    } finally {
      loading.hidden = true;
    }
    updateResults();
  }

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

      const title = document.createElement("div");
      title.append(link);
      li.append(meta, title);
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
});
