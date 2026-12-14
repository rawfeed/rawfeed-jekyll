document.addEventListener("DOMContentLoaded", () => {
  var starts = Array.from(document.querySelectorAll('.tabs-start'));
  let nextGroup = 0;
  starts.forEach(function (start) {
    var end = start.nextSibling;
    while (end && !(end.nodeType === 1 && end.classList && end.classList.contains('tabs-end'))) {
      end = end.nextSibling;
    }
    if (!end) return;

    var node = start.nextSibling;
    var tabs = [];
    var currentTab = null;
    while (node && node !== end) {
      var next = node.nextSibling;
      if (node.nodeType === Node.TEXT_NODE && !node.textContent.trim()) {
        node = next; continue;
      }
      var text = (node.textContent || '').trim();
      var m = text.match(/^\s*tab\d*\s*:\s*(.+)$/i);
      if (m) {
        currentTab = { title: m[1].trim(), nodes: [] };
        tabs.push(currentTab);
        if (node.parentNode) node.parentNode.removeChild(node);
      } else if (currentTab) {
        currentTab.nodes.push(node);
      }
      node = next;
    }

    if (tabs.length === 0) {
      return;
    }

    var wrap = document.createElement('div');
    wrap.className = 'tabs-wrap';

    var nav = document.createElement('div');
    nav.className = 'tabs-nav';

    var panels = document.createElement('div');
    panels.className = 'tabs-panels';

    nav.setAttribute('role', 'tablist');
    const buttons = [];
    const tabPanels = [];
    let groupId;
    do {
      groupId = 'rawfeed-tabs-' + ++nextGroup;
    } while (tabs.some((_, index) =>
      document.getElementById(groupId + '-tab-' + index) ||
      document.getElementById(groupId + '-panel-' + index)
    ));

    function select(index, focus = false) {
      buttons.forEach((button, i) => {
        const selected = i === index;
        button.setAttribute('aria-selected', String(selected));
        button.tabIndex = selected ? 0 : -1;
        button.classList.toggle('active', selected);
        tabPanels[i].hidden = !selected;
        tabPanels[i].classList.toggle('active', selected);
      });
      if (focus) buttons[index].focus();
    }

    tabs.forEach((tab, index) => {
      const button = document.createElement('button');
      const panel = document.createElement('div');
      button.id = groupId + '-tab-' + index;
      panel.id = groupId + '-panel-' + index;
      button.type = 'button';
      button.className = 'tab-btn';
      button.textContent = tab.title;
      button.setAttribute('role', 'tab');
      button.setAttribute('aria-controls', panel.id);
      button.addEventListener('click', () => select(index));

      panel.className = 'tab-panel';
      panel.tabIndex = 0;
      panel.setAttribute('role', 'tabpanel');
      panel.setAttribute('aria-labelledby', button.id);
      panel.append(...tab.nodes);
      nav.appendChild(button);
      panels.appendChild(panel);
      buttons.push(button);
      tabPanels.push(panel);
    });

    nav.addEventListener('keydown', event => {
      const index = buttons.indexOf(event.target);
      if (index === -1 || event.altKey || event.ctrlKey || event.metaKey || event.shiftKey) return;
      const rtl = getComputedStyle(nav).direction === 'rtl';
      let next;
      switch (event.key) {
        case 'ArrowRight': next = index + (rtl ? -1 : 1); break;
        case 'ArrowLeft': next = index + (rtl ? 1 : -1); break;
        case 'Home': next = 0; break;
        case 'End': next = buttons.length - 1; break;
        default: return;
      }
      event.preventDefault();
      select((next + buttons.length) % buttons.length, true);
    });
    select(0);

    wrap.appendChild(nav);
    wrap.appendChild(panels);

    start.parentNode.insertBefore(wrap, start);

    var cur = start;
    while (cur) {
      var nx = cur.nextSibling;
      if (cur.parentNode) cur.parentNode.removeChild(cur);
      if (cur === end) break;
      cur = nx;
    }
  });
});
