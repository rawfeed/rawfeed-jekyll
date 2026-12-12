---
---

{%- include assigned -%}

document.addEventListener("DOMContentLoaded", () => {
  const terminal = document.getElementById("terminal");
  if (!terminal) return;

  const home = terminal.closest(".home-terminal");
  const screen = document.getElementById("screen");
  const output = terminal.querySelector(".terminal-history");
  const input = document.getElementById("terminal-command");
  const prompt = terminal.querySelector(".prompt");
  const title = terminal.querySelector(".terminal-header__max");
  const socials = document.getElementById("terminal-screen--socials");
  const history = [];
  let historyIndex = 0;
  let draft = "";

  function appendLine(parent, text, className) {
    const line = document.createElement("p");
    line.textContent = text;
    if (className) line.className = className;
    parent.appendChild(line);
    return line;
  }

  function focusInput() {
    input.focus({ preventScroll: true });
    screen.scrollTop = screen.scrollHeight;
  }

  function clear() {
    output.textContent = "";
    input.value = "";
    historyIndex = history.length;
    draft = "";
    focusInput();
  }

  const commandHelp = {
    theme: {{ home.terminal.help.extra.theme | default: 'Show or change the theme' | jsonify }},
    lang: {{ home.terminal.help.extra.lang | default: 'List or switch languages' | jsonify }},
    ls: {{ home.terminal.help.extra.ls | default: 'List pages in the site menu' | jsonify }},
    cd: {{ home.terminal.help.extra.cd | default: 'Open a path listed by ls' | jsonify }},
    pwd: {{ home.terminal.help.extra.pwd | default: 'Print the current path' | jsonify }},
    whoami: {{ home.terminal.help.extra.whoami | default: 'Print the terminal user' | jsonify }},
    hostname: {{ home.terminal.help.extra.hostname | default: 'Print the terminal hostname' | jsonify }},
    history: {{ home.terminal.help.extra.history | default: 'List commands in this session' | jsonify }}
  };

  function printHelpEntry(block, name, description) {
    const line = appendLine(block, "");
    const command = document.createElement("span");
    command.className = "terminal-dim";
    command.textContent = name.padEnd(10, "·");
    line.append(command, " " + description);
  }

  function printHelp(block) {
    const description = document.createElement("div");
    description.className = "help-description";
    description.innerHTML = {{ home.terminal.help.description | markdownify | jsonify }};
    block.appendChild(description);

    const commandTitle = {{ home.terminal.help.commands.title | default: '' | jsonify }};
    const descriptionTitle = {{ home.terminal.help.commands.description | default: '' | jsonify }};
    if (commandTitle || descriptionTitle) {
      appendLine(block, [commandTitle, descriptionTitle].filter(Boolean).join("   "), "terminal-dim");
    } else {
      block.appendChild(document.createElement("br"));
    }

    const menu = {{ home.terminal.help.menu | default: '' | jsonify }};
    const documented = new Set();
    menu.trimEnd().split("\n").filter(Boolean).forEach((entry) => {
      const parts = /^([\w-]+)\s+-{2,}\s+([^<>]+)$/.exec(entry);
      if (parts) {
        documented.add(parts[1].toLowerCase());
        printHelpEntry(block, parts[1], parts[2]);
      } else {
        // Custom help entries may contain HTML from the site configuration.
        appendLine(block, "").innerHTML = entry;
      }
    });
    Object.keys(commandHelp).forEach((name) => {
      if (!documented.has(name)) printHelpEntry(block, name, commandHelp[name]);
    });
  }

  function themeCommand(block, argument) {
    const root = document.documentElement;
    const mode = argument.toLowerCase();
    if (["light", "dark", "toggle", "auto"].includes(mode)) {
      const target = mode === "toggle" ? (root.dataset.theme === "dark" ? "light" : "dark") : mode;
      document.dispatchEvent(new CustomEvent("rawfeed:theme", { detail: target }));
    } else {
      appendLine(block, "theme [light|dark|toggle|auto]", "terminal-dim");
    }
    appendLine(block, root.dataset.theme);
  }

  function languageCommand(block, argument) {
    const normalize = (code) => code.toLowerCase().replace(/_/g, "-");
    const current = document.documentElement.lang;
    const requested = normalize(argument);
    const links = Array.from(document.querySelectorAll(".lang-switch a[hreflang]"));
    const target = links.find((link) => normalize(link.hreflang) === requested);
    if (target) {
      window.location.assign(target.href);
      return;
    }
    if (requested && requested !== normalize(current)) {
      appendLine(block, {{ home.terminal.messages.unknown_language | default: 'Unknown language. Available languages:' | jsonify }});
    }
    appendLine(block, current);
    if (requested !== normalize(current)) {
      links.forEach((link) => appendLine(block, link.hreflang + " — " + link.textContent.trim()));
    }
  }

  const homeLink = document.querySelector(".navigation .topline a");
  const pages = [homeLink].concat(Array.from(document.querySelectorAll(".navigation .menu a[href]")))
    .filter((link) => link && link.origin === window.location.origin);

  function listPages(block) {
    pages.forEach((page) => {
      const link = document.createElement("a");
      link.href = page.href;
      link.textContent = page.pathname;
      appendLine(block, "").append(link, " — " + page.textContent.trim());
    });
  }

  function changePage(block, argument) {
    const path = (value) => value.replace(/\/+$/, "") || "/";
    const target = !argument || argument === "~" ? homeLink
      : pages.find((link) => path(link.pathname) === path(argument));
    if (target) {
      if (target.href !== window.location.href) window.location.assign(target.href);
      return;
    }
    appendLine(block, {{ home.terminal.messages.unknown_destination | default: 'Unknown destination. Available paths:' | jsonify }});
    listPages(block);
  }

  function dateShow() {
    const langBrowser = navigator.language || navigator.userLanguage;
    const options = {
      weekday: "long", year: "numeric", month: "long", day: "numeric",
      hour: "2-digit", minute: "2-digit"
    };
    const suffix = langBrowser === "pt-BR" ? " (Horário de Brasília)" : "";
    try {
      return new Date().toLocaleString(langBrowser, options) + suffix;
    } catch (error) {
      return new Date().toLocaleString("en-US", options) + suffix;
    }
  }

  function createPrompt() {
    const echo = document.createElement("span");
    echo.className = "prompt";
    echo.textContent = prompt.textContent;
    return echo;
  }

  function aboutContent() {
    return document.getElementById("home-content").content.cloneNode(true);
  }

  function showStartupAbout() {
    const block = document.createElement("div");
    block.appendChild(aboutContent());
    const echo = createPrompt();
    const first = block.firstElementChild;
    if (first && first.tagName === "P") {
      first.prepend(echo, " ");
    } else {
      const line = document.createElement("p");
      line.appendChild(echo);
      block.prepend(line);
    }
    output.appendChild(block);
  }

  function run(raw) {
    const [name = "", ...args] = raw.trim().split(/\s+/);
    const cmd = name.toLowerCase();
    const argument = args.join(" ");
    const command = argument && cmd !== "theme" && cmd !== "lang" && cmd !== "cd"
      ? raw.trim().toLowerCase() : cmd;
    if (command === "clear") {
      clear();
      return;
    }

    const block = document.createElement("div");
    block.className = "terminal-block";
    const line = appendLine(block, "");
    line.append(createPrompt(), cmd ? " " + raw.trim() : "");

    if (cmd) history.push(raw);
    historyIndex = history.length;
    draft = "";

    switch (command) {
      case "help":
        printHelp(block);
        break;
      case "about":
        block.appendChild(aboutContent());
        break;
      case "socials":
        appendLine(block, {{ socials.description.terminal.command.description | default: '' | jsonify }}, "terminal-dim");
        if (socials) block.appendChild(socials.content.cloneNode(true));
        else appendLine(block, {{ home.terminal.no_socials | jsonify }});
        break;
      case "theme":
        themeCommand(block, argument);
        break;
      case "lang":
        languageCommand(block, argument);
        break;
      case "ls":
        listPages(block);
        break;
      case "cd":
        changePage(block, argument);
        break;
      case "pwd":
        appendLine(block, window.location.pathname);
        break;
      case "whoami":
        appendLine(block, {{ home.terminal.user | jsonify }});
        break;
      case "hostname":
        appendLine(block, {{ home.terminal.hostname | jsonify }});
        break;
      case "history":
        history.forEach((entry, index) => appendLine(block, (index + 1) + "  " + entry));
        break;
      case "date":
        appendLine(block, dateShow());
        break;
      case "":
        break;
      default:
        appendLine(block, command + {{ home.terminal.error | jsonify }});
    }
    output.appendChild(block);
    input.value = "";
    focusInput();
  }

  input.form.addEventListener("submit", (event) => {
    event.preventDefault();
    run(input.value);
  });

  screen.addEventListener("click", (event) => {
    if (!event.target.closest("a, button, input") && !window.getSelection().toString()) focusInput();
  });

  terminal.addEventListener("keydown", (event) => {
    if (event.defaultPrevented || event.isComposing) return;
    if (event.key === "Escape") {
      event.preventDefault();
      clear();
    } else if (event.target === input && (event.key === "ArrowUp" || event.key === "ArrowDown")) {
      event.preventDefault();
      if (historyIndex === history.length) draft = input.value;
      const step = event.key === "ArrowUp" ? -1 : 1;
      historyIndex = Math.max(0, Math.min(history.length, historyIndex + step));
      input.value = history[historyIndex] || draft;
      input.setSelectionRange(input.value.length, input.value.length);
    }
  });

  title.addEventListener("click", () => {
    const expanded = terminal.classList.toggle("terminal-fullscreen");
    title.setAttribute("aria-pressed", String(expanded));
    title.title = expanded ? title.dataset.restore : title.dataset.maximize;
  });

  home.querySelectorAll("[data-cmd]").forEach((button) => {
    button.addEventListener("click", () => run(button.dataset.cmd));
  });
  terminal.querySelector(".terminal-clear").addEventListener("click", clear);

  if ({{ home.terminal.show_about_on_start | jsonify }} === true) showStartupAbout();

  home.hidden = false;
  home.nextElementSibling.hidden = true;
});
