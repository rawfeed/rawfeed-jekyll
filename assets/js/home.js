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
    menu.trimEnd().split("\n").forEach((entry) => {
      const parts = /^([\w-]+)\s+-{2,}\s+([^<>]+)$/.exec(entry);
      const line = document.createElement("p");
      if (parts) {
        const command = document.createElement("span");
        command.className = "terminal-dim";
        command.textContent = parts[1].padEnd(10, "·");
        line.append(command, " " + parts[2]);
      } else {
        // Custom help entries have historically accepted HTML from the site configuration.
        line.innerHTML = entry;
      }
      block.appendChild(line);
    });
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

  function run(raw) {
    const cmd = raw.trim().toLowerCase();
    if (cmd === "clear") {
      clear();
      return;
    }

    const block = document.createElement("div");
    block.className = "terminal-block";
    const line = appendLine(block, "");
    const pastPrompt = document.createElement("span");
    pastPrompt.className = "prompt";
    pastPrompt.textContent = prompt.textContent;
    line.append(pastPrompt, cmd ? " " + raw.trim() : "");

    if (cmd) history.push(raw);
    historyIndex = history.length;
    draft = "";

    switch (cmd) {
      case "help":
        printHelp(block);
        break;
      case "about":
        block.appendChild(document.getElementById("home-content").content.cloneNode(true));
        break;
      case "socials":
        appendLine(block, {{ socials.description.terminal.command.description | default: '' | jsonify }}, "terminal-dim");
        if (socials) block.appendChild(socials.content.cloneNode(true));
        else appendLine(block, {{ home.terminal.no_socials | jsonify }});
        break;
      case "date":
        appendLine(block, dateShow());
        break;
      case "":
        break;
      default:
        appendLine(block, cmd + {{ home.terminal.error | jsonify }});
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

  home.hidden = false;
  home.nextElementSibling.hidden = true;
});
