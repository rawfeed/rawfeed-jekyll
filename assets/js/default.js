document.addEventListener("DOMContentLoaded", () => {
  /* lock menu context (click right mouse)
  --------------------------------------------------------------------------------------------------
  */
  document.addEventListener('contextmenu', e => e.preventDefault());

  /* avatar
  -------------------------------------------------------------------------------------------------
  */
  const modalEl = document.getElementById('avatarModal');
  if (modalEl && window.bootstrap && window.bootstrap.Modal) {
    const flipperAvatars = document.querySelectorAll('.avatar-flipper__open-true');
    const modalAvatar = document.getElementById('modalAvatar');
    const navigation = document.querySelector('.navigation');
    const bsModal = new bootstrap.Modal(modalEl);

    const reduceMotion = window.matchMedia ? window.matchMedia('(prefers-reduced-motion: reduce)') : null;

    flipperAvatars.forEach((flipper) => {
      let opening = false;
      const open = () => {
        if (opening || modalEl.classList.contains("show")) return;
        const card = flipper.querySelector('.avatar-card');
        const backImage = flipper.querySelector('.avatar-back img');
        const backImageSrc = backImage.src;
        const front = flipper.querySelector('.avatar-front img');
        modalAvatar.alt = front ? front.alt : '';

        let fallback;
        const showModal = () => {
          opening = false;
          clearTimeout(fallback);
          card.removeEventListener("animationend", showModal);
          card.classList.remove("flip-avatar");
          modalAvatar.src = backImageSrc;
          bsModal.show();
        };

        // With reduced motion there is no flip animation, so animationend would never fire.
        if (reduceMotion && reduceMotion.matches) {
          showModal();
          return;
        }

        opening = true;
        card.classList.add("flip-avatar");
        fallback = setTimeout(showModal, 700);
        card.addEventListener("animationend", showModal, { once: true });
      };

      flipper.addEventListener("click", open);
      // keyboard: the avatar is a role="button"
      flipper.addEventListener("keydown", (e) => {
        if (e.key === 'Enter' || e.key === ' ') {
          e.preventDefault();
          open();
        }
      });
    });

    modalEl.addEventListener("shown.bs.modal", () => {
      modalAvatar.classList.remove("modal-avatar");
      void modalAvatar.offsetWidth;
      modalAvatar.classList.add("modal-avatar");
      navigation.classList.remove("modal-active");

      flipperAvatars.forEach((flipper) => flipper.classList.add("hidden"));
    });

    modalEl.addEventListener("hidden.bs.modal", () => {
      flipperAvatars.forEach((flipper) => flipper.classList.remove("hidden"));
    });
  }


  /* Show/disappear top button
  --------------------------------------------------------------------------------------------------
  */
  const topButton = document.getElementById("top-link");
  const scrollThreshold = 700;

  if (topButton) {
    window.addEventListener("scroll", () => {
      if (window.scrollY > scrollThreshold) {
        topButton.classList.add("show");
      } else {
        topButton.classList.remove("show");
      }
    });

    topButton.addEventListener("click", (e) => {
      e.preventDefault();
      const still = window.matchMedia && window.matchMedia("(prefers-reduced-motion: reduce)").matches;
      window.scrollTo({ top: 0, behavior: still ? "auto" : "smooth" });
    });
  }

  /* function Giscus
  --------------------------------------------------------------------------------------------------
  */
  function setGiscusTheme(theme) {
    // The themes come from data-theme-light / data-theme-dark on #giscus (see giscus.html)
    const box = document.getElementById('giscus');
    const themes = window.giscusThemes || (box && box.dataset.themeLight
      ? { light: box.dataset.themeLight, dark: box.dataset.themeDark }
      : null);
    if (themes) {
      const giscusTheme = theme === 'light' ? themes.light : themes.dark;

      const message = {
        giscus: {
          setConfig: {
            theme: giscusTheme
          }
        }
      };

      // Let's use a timeout to ensure the Giscus iframe is ready
      const giscusInterval = setInterval(() => {
        const giscusFrame = document.querySelector('iframe.giscus-frame');
        // If the iframe exists in the document...
        if (giscusFrame) {
          // ...we sent the message...
          giscusFrame.contentWindow.postMessage(message, 'https://giscus.app');
          // ...and we stopped trying.
          clearInterval(giscusInterval);
        }
      }, 500);

      // As an extra safeguard, we stop trying after a few seconds
      // to avoid creating an infinite loop if something goes wrong.
      setTimeout(() => {
        clearInterval(giscusInterval);
      }, 4000); // Stop trying after 4 seconds
    }
  }

  // Giscus starts in the light theme. When it reports that it has loaded, send the theme in use,
  // so a visitor in dark mode (saved or from the system) does not get a light comment box.
  let giscusSynced = false;
  window.addEventListener('message', (event) => {
    if (event.origin !== 'https://giscus.app' || !event.data || !event.data.giscus || giscusSynced) return;
    giscusSynced = true;
    setGiscusTheme(document.documentElement.getAttribute('data-theme'));
  });

  /* change theme light/dark
  --------------------------------------------------------------------------------------------------
  */
  const toggleButton = document.getElementById('toggle-theme');
  const root = document.documentElement;

  if (toggleButton) {
    function setTheme(theme) {
      root.setAttribute('data-theme', theme);

      if (typeof setGiscusTheme === 'function') {
        setGiscusTheme(theme);
      }

      toggleButton.setAttribute('aria-pressed', theme === 'dark' ? 'true' : 'false');
    }

    // Saved choice, else theme.default from the page ("light" or "dark"), else the system
    // preference (the same rule as theme_load.js). Only a click on the button stores a choice.
    const darkQuery = window.matchMedia ? window.matchMedia('(prefers-color-scheme: dark)') : null;
    const savedTheme = () => {
      try {
        const value = localStorage.getItem('theme');
        return value === 'dark' || value === 'light' ? value : null;
      } catch (error) {
        return null;
      }
    };
    const fixedDefault = root.getAttribute('data-theme-default');
    const systemTheme = () =>
      fixedDefault === 'light' || fixedDefault === 'dark'
        ? fixedDefault
        : darkQuery && darkQuery.matches ? 'dark' : 'light';

    let preference = savedTheme();
    setTheme(preference || systemTheme());

    function chooseTheme(value) {
      preference = value === 'auto' ? null : value;
      setTheme(preference || systemTheme());
      try {
        if (preference) localStorage.setItem('theme', preference);
        else localStorage.removeItem('theme');
      } catch (error) {
        // The choice still applies to this page when storage is unavailable.
      }
    }

    toggleButton.addEventListener('click', () => {
      chooseTheme(root.getAttribute('data-theme') === 'light' ? 'dark' : 'light');
    });

    document.addEventListener('rawfeed:theme', (event) => {
      if (['light', 'dark', 'auto'].includes(event.detail)) chooseTheme(event.detail);
    });

    if (darkQuery && darkQuery.addEventListener) {
      darkQuery.addEventListener('change', () => {
        if (!preference) setTheme(systemTheme());
      });
    }
  }


  /* heading anchors (heading_anchors in _config/generic/markdown.ts)
  --------------------------------------------------------------------------------------------------
  */
  if (document.body.dataset.headingAnchors) {
    document.querySelectorAll('.post-content :is(h2, h3, h4)[id], .page-content :is(h2, h3, h4)[id]').forEach((heading) => {
      const anchor = document.createElement('a');
      anchor.className = 'heading-anchor';
      anchor.setAttribute('href', '#' + heading.id);
      anchor.setAttribute('aria-label', document.body.dataset.headingAnchors);
      anchor.textContent = '#';
      heading.appendChild(anchor);
    });
  }

  /* highlight code
  --------------------------------------------------------------------------------------------------
  */
  document.querySelectorAll("div.highlight, figure.highlight").forEach(highlightBlock => {
    const container = document.createElement("div");
    container.className = "code-block-container";
    const header = document.createElement("div");
    header.className = "code-block-header";

    // button copy
    const button = document.createElement("button");
    button.className = "copy-btn";
    button.type = "button";
    button.setAttribute("aria-label", document.body.dataset.copyLabel || "Copy code");

    const icon = document.createElement("i");
    icon.className = "fa-solid fa-clipboard";
    button.appendChild(icon);

    header.appendChild(button);

    highlightBlock.parentNode.insertBefore(container, highlightBlock);
    container.appendChild(header);
    container.appendChild(highlightBlock);
  });

  // event delegation for copy buttons (works even on cloned nodes inside <details>)
  document.addEventListener("click", (e) => {
    const btn = e.target.closest(".copy-btn");
    if (!btn) return;

    const container = btn.closest(".code-block-container");
    if (!container) return;

    const highlightBlock = container.querySelector(".highlight, figure.highlight");
    if (!highlightBlock) return;

    const codeElement = highlightBlock.querySelector("td.code");
    const textToCopy = codeElement ? codeElement.innerText.trim() : highlightBlock.innerText.trim();

    const icon = btn.querySelector("i");

    navigator.clipboard.writeText(textToCopy).then(() => {
      icon.className = "fa-solid fa-check";
      setTimeout(() => (icon.className = "fa-solid fa-clipboard"), 2000);
    }, () => {
      icon.className = "fa-solid fa-xmark";
      setTimeout(() => (icon.className = "fa-solid fa-clipboard"), 2000);
    });
  });

});
