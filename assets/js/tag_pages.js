// Pagination of a tag page. The page lists every post in the HTML (search engines and visitors without
// JavaScript see them all); this script shows `data-per-page` posts at a time and adds the buttons.
function initializeTagPage() {
  const list = document.querySelector('ul[data-per-page]');
  if (!list || list.dataset.paginationReady) return;

  const perPage = parseInt(list.dataset.perPage, 10);
  const items = Array.from(list.children);
  if (!perPage || perPage < 1 || items.length <= perPage) return;

  list.dataset.paginationReady = "true";
  const total = Math.ceil(items.length / perPage);
  const nav = document.createElement('nav');
  const ul = document.createElement('ul');
  ul.className = 'pagination justify-content-center blog-pagination';
  nav.appendChild(ul);
  list.insertAdjacentElement('afterend', nav);

  const li = (child) => {
    const item = document.createElement('li');
    item.className = 'page-item';
    item.appendChild(child);
    return item;
  };
  const link = (cls, text, target) => {
    const a = document.createElement('a');
    a.className = 'page-link ' + cls;
    a.setAttribute('href', '#page-' + target);
    a.textContent = text;
    a.addEventListener('click', (event) => {
      event.preventDefault();
      show(target);
      list.scrollIntoView({ block: 'start' });
    });
    return a;
  };

  function show(page) {
    page = Math.min(Math.max(page, 1), total);
    items.forEach((item, index) => {
      item.hidden = Math.floor(index / perPage) !== page - 1;
    });
    ul.textContent = '';
    if (page > 1) ul.appendChild(li(link('blog-pagination__newer', '← ' + (list.dataset.newer || 'newer posts'), page - 1)));
    const counter = document.createElement('span');
    counter.className = 'page-link blog-pagination__counter';
    counter.textContent = ' [ ' + (list.dataset.counterPage || 'page') + ' ' + page + ' ' +
      (list.dataset.counterOf || 'of') + ' ' + total + ' ] ';
    ul.appendChild(li(counter));
    if (page < total) ul.appendChild(li(link('blog-pagination__older', (list.dataset.older || 'older posts') + ' →', page + 1)));
    history.replaceState(null, '', page > 1 ? '#page-' + page : location.pathname + location.search);
  }

  const start = /^#page-(\d+)$/.exec(location.hash);
  show(start ? parseInt(start[1], 10) : 1);
}

document.addEventListener('DOMContentLoaded', initializeTagPage);
document.addEventListener('rawfeed:weblog-content', initializeTagPage);
