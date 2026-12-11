---
---

{%- include assigned -%}

document.addEventListener("DOMContentLoaded", () => {
  const btn = document.getElementById('blog-search__btn');
  const box = document.querySelector('.blog-search');
  const searchInput = document.getElementById('blog-search__input');
  const blogPosts = document.getElementById('posts');
  const searchResults = document.getElementById('blog-search__results');
  const searchResultsWrap = document.getElementById('blog-search__results-wrap');
  const btnSearchClean = document.getElementById('blog-search__btn-clean');
  const blogSearchInput = document.getElementById('blog-search__input');


  if (!btn || !box) return;

  const openSearch = () => {
    box.classList.add('is-open');
    box.removeAttribute('inert');
    box.style.maxHeight = box.scrollHeight + 'px';
    box.style.opacity = '1';
    box.addEventListener('transitionend', function onOpened(e) {
      if (e.propertyName === 'max-height') {
        box.style.maxHeight = 'none';
        box.removeEventListener('transitionend', onOpened);
      }
    });
    blogSearchInput.focus();
  };

  const closeSearch = () => {
    box.style.maxHeight = box.scrollHeight + 'px';
    void box.offsetHeight; // reflow force
    requestAnimationFrame(() => {
      box.style.maxHeight = '0';
      box.style.opacity = '0';
    });
    box.setAttribute('inert', '');
    box.classList.remove('is-open');
  };

  btn.addEventListener('click', (e) => {
    e.preventDefault();

    // if are already in /blog/, toggle
    const pathname = location.pathname.replace(/\/$/, '');
    const blogPath = {{ '/blog' | relative_url | jsonify }};
    const isBlog = pathname === blogPath || pathname === blogPath + '/index.html';

    if (!isBlog) {
      // if are on another page, go to /blog/ and open it
      window.location.href = {{ search_url | jsonify }};
      return;
    }

    // toggle
    if (box.classList.contains('is-open')) {
      closeSearch();
      searchInput.value = '';
      blogPosts.classList.remove('disabled');
      searchResultsWrap.classList.add('disabled');
    } else {
      openSearch();
    }
  });

  // opens automatically if arrived from another link with ?search=open
  const params = new URLSearchParams(location.search);
  if (params.get('search') === 'open') {
    setTimeout(openSearch, 30);
  }

  /* clean button input blog search
  --------------------------------------------------------------------------------------------------
  */
  function clearSearch() {
    blogSearchInput.value = '';
    blogPosts.classList.remove('disabled');
    searchResults.classList.add('disabled');
    searchResultsWrap.classList.add('disabled');
    blogSearchInput.focus();
  }
  btnSearchClean.addEventListener('click', clearSearch);
  document.addEventListener('keydown', (e) => {
    if (e.key === 'Escape') {
      clearSearch();
      closeSearch();
    }
  });

  /* open results and close posts in search (toggle)
  --------------------------------------------------------------------------------------------------
  */
  /* Fuse.js search implementation
  --------------------------------------------------------------------------------------------------
  */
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
    })
    .catch(error => {
      console.error('Error fetching search data:', error);
    });

  function renderResults(results) {
    if (results.length === 0) {
      searchResults.innerHTML = "";
      const noResults = document.createElement("p");
      noResults.textContent = {{ blog.search.no_results | default: "No results found" | jsonify }};
      searchResults.appendChild(noResults);
      return;
    }

    // Built with DOM methods: titles, dates and URLs are text, never HTML.
    searchResults.innerHTML = "";
    for (const result of results) {
      const item = result.item;

      const li = document.createElement("li");
      const meta = document.createElement("span");
      meta.className = "blog-list__meta";
      const time = document.createElement("time");
      time.setAttribute("datetime", item.date);
      time.textContent = item.date;
      meta.appendChild(time);

      const link = document.createElement("a");
      link.className = "blog-list__link";
      link.setAttribute("href", item.url);
      link.textContent = item.title;

      li.appendChild(meta);
      li.appendChild(document.createTextNode("\u00a0»\u00a0 "));
      li.appendChild(link);
      searchResults.appendChild(li);
    }
  }

  searchInput.addEventListener('input', () => {
    const query = searchInput.value.trim();
    if (query.length > 0) {
      blogPosts.classList.add('disabled');
      searchResults.classList.remove('disabled');
      searchResultsWrap.classList.remove('disabled');

      if (fuse) {
        const results = fuse.search(query);
        renderResults(results);
      }
    } else {
      blogPosts.classList.remove('disabled');
      searchResults.classList.add('disabled');
      searchResultsWrap.classList.add('disabled');
      searchResults.innerHTML = '';
    }
  });
});
