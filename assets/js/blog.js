---
---

{%- include assigned -%}

document.addEventListener("DOMContentLoaded", () => {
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

  btn.addEventListener("click", (event) => {
    event.preventDefault();
    setSearchOpen(box.hidden);
  });
  document.getElementById("blog-search__btn-clean").addEventListener("click", () => {
    searchInput.value = "";
    updateResults();
    searchInput.focus();
  });
  box.addEventListener("keydown", (event) => {
    if (event.key === "Escape") {
      event.preventDefault();
      setSearchOpen(false);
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
});
