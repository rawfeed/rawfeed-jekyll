# Languages

rawfeed can serve the site in several languages. It is off by default: with no other language listed, the site
is exactly as it was before. You choose which languages exist and translate the content yourself; nothing is
translated automatically.

## Turn it on

Set the language of the files at the root in `_data/generic.yml`, and list the other languages:

```yaml
layout:
  language:
    default: "en-US"
    available: ["en-us", "pt-br", "es-es"]
```

- `default` is the language of every file at the root: `_posts/`, `_pages/`, `_pixels/`, `_drafts/`,
  `_data/screen/` and `index.md`. Its addresses have no prefix: `/`, `/blog/hello/`, `/contact/`. The default
  language is part of the site even if you do not list it in `available`.
- `available` lists the other languages. Each one is served under its code: `/pt-br/`, `/pt-br/blog/hello/`.

Each entry is a language code. `pt-br`, `pt_BR` and `PT-br` mean the same thing. To change the name shown in
the selector, use `{ code: "pt-br", name: "Português" }` instead of a plain string. Invalid or repeated codes
are ignored with a warning.

With two or more languages, the header shows a language selector. It works without JavaScript. Each language
shows only its own posts, pages and pixels.

> Upgrading from 1.1.0 with several languages: the addresses of the default language change from `/en-us/...`
> to `/...`. Content that was shared by all languages now appears only in the default language.

## Prepare a language

```bash
rawfeed lang:add pt-br
```

This creates `_posts/pt-br/`, `_pages/pt-br/`, `_pixels/pt-br/` and `_drafts/pt-br/`. It also copies:

- `_data/screen/*.yml` to `_data/screen/pt-br/`;
- `index.md` and the files of `_pages/` to `_pages/pt-br/`;
- `blog/index.md`, `blog/tags/index.md` and `pixels/index.md` to `_pages/pt-br/blog/index.md`,
  `_pages/pt-br/blog/tags/index.md` and `_pages/pt-br/pixels/index.md`, when they exist.

Files that already exist are never overwritten. Posts are not copied. The command adds the code to
`layout.language.available` in `_data/generic.yml` and keeps the comments. If the file has an unexpected shape,
it prints the line to add. It refuses the default language.

## Remove a language

```bash
rawfeed lang:rm pt-br
npm run lang:rm -- pt-br
```

This deletes the folders of the language: `_posts/pt-br/`, `_pages/pt-br/`, `_pixels/pt-br/`, `_drafts/pt-br/`
and `_data/screen/pt-br/`. The command lists each folder with its number of files, then asks for confirmation.
Use `-y` to skip the question. It also removes the code from `layout.language.available` in
`_data/generic.yml` and keeps the comments. The files at the root and the other languages stay.

Deleted files cannot be recovered. Make a backup first with `npm run backup` (see [Backup](02-cli.md#backup)).

The command refuses the default language.

## Posts, pages and pixels

Put each translation in the folder of its language. The root folders hold the default language:

```text
_posts/2025-11-01-welcome-to-jekyll.md           # default language (en-us)
_posts/pt-br/2025-11-01-bem-vindo-ao-jekyll.md   # pt-br
_pages/pt-br/contato.md
```

- **Keep the date in the file name** (`YYYY-MM-DD-title.md`). Jekyll silently ignores posts without it;
  rawfeed prints a warning for such files inside a language folder.
- **Each file belongs to the language of its folder.** A file at the root belongs to the default language.
- Drafts follow the same rule: `_drafts/` and `_drafts/pt-br/`.

### Linking translations

Translated pages are linked by their `permalink`: a page in `_pages/pt-br/` with the same permalink as the
English page is its translation.

Posts have different file names in each language, so give the translations of the same post the same `ref`
in the front matter:

```yaml
ref: welcome
```

The language selector then goes straight to the translation. Without a translation, the selector goes to the
blog (for a post) or to the home page of the other language.

## Home, blog and pixels pages

`index.md`, `blog/index.md`, `blog/tags/index.md` and `pixels/index.md` are created for every language. To
replace one of them in a language, add a page in `_pages/<code>/` with the same permalink. For example,
`_pages/pt-br/index.md` with `permalink: /` replaces the home page in `pt-br`.

The blog, tags and pixels pages of a language are the files in `_pages/<code>/blog/index.md`,
`_pages/<code>/blog/tags/index.md` and `_pages/<code>/pixels/index.md`. `lang:add` copies them, and
`page:translate` translates them into the same paths. They keep their address with the language prefix, for
example `/pt-br/blog/`. The blog page lists only the posts of its language.

`blog:enable`, `blog:disable`, `pixels:enable` and `pixels:disable` change these copies too. So a section is
on or off in every language.

## Texts of the interface

Menu, labels and messages live in `_data/screen/`. To translate them, copy a file to `_data/screen/<code>/`
(for example `_data/screen/pt-br/contact.yml`). You only need the keys you change: they are merged over the
base file. Lists are replaced as a whole, not merged. Missing files and keys use the base text. The selector
label is `navbar.language.label`.

To change the site title and author for a language, put a `generic:` block in
`_data/screen/<code>/generic.yml`:

```yaml
generic:
  title: "Minhas Notas"
  author: "Jane Doe"
```

## Dates

Dates follow the language of the page. Each language has its own format and month names, set in
`assets/json/datelang.json`. For example, `en_US` uses `%b %d, %Y` and `pt_BR` uses `%d %b %Y`. A language
without its own entry uses the closest one with the same language code, or English. Nothing needs to be
configured.

The `{% datelang %}` tag still works, and its `format:"..."` argument still overrides the format. See
[Markdown helpers](05-markdown-helpers.md#dates-datelang).

## Translate with AI

rawfeed can write the translations for you. It uses an AI command line tool that is already installed and logged
in on your machine: Claude Code (`claude`), OpenAI Codex (`codex`) or OpenCode (`opencode`). rawfeed has no API
keys and sends nothing by itself. The tool uses your own account, so it uses your plan or credits.

Translation starts only when `layout.language.available` lists a language besides the default. `available: ["pt-br"]`
is enough.

```sh
npm run blog:translate -- -a claude            # starter project
bundle exec rawfeed blog:translate -a claude   # any site with the gem
```

### Commands

| Command            | What it translates                                                       |
| ------------------ | ------------------------------------------------------------------------ |
| `blog:translate`   | Posts in `_posts/`                                                       |
| `page:translate`   | Pages in `_pages/`. The `index.md` at the root is never translated       |
| `config:translate` | Interface texts in `_data/screen/`, except `head.yml`                    |
| `pixel:translate`  | Pixels in `_pixels/`                                                     |
| `translate`        | All of the above. Also accepts `--only` and `--install-skill`            |

The starter has an npm script with each name, for example `npm run page:translate -- -a codex`.

### Options

| Option                             | Description                                                              |
| ---------------------------------- | ------------------------------------------------------------------------ |
| `-a`, `--agent claude\|codex\|opencode` | The AI tool to use. Required, except with `-n` and `--install-skill`. `--with` also works |
| `-m`, `--model NAME`               | The model. See [Default models](#default-models)                         |
| `-e`, `--effort low\|medium\|high`   | Reasoning effort. Default `medium`. Not used by OpenCode                 |
| `-i`, `--ignore FILES`             | Files to skip, separated by commas. See [Ignore files](#ignore-files)    |
| `-l`, `--lang CODE`                | Translate only into this language                                        |
| `-u`, `--update`                   | Also translate files whose source changed since the translation          |
| `-n`, `--dry-run`                  | List what would be translated. Changes nothing                           |
| `-y`, `--yes`                      | Do not ask for confirmation before starting                              |
| `--only posts,pages,pixels,data`   | `translate` only: translate only these kinds of files                    |
| `--install-skill`                  | `translate` only: copy the instructions for interactive use (see below)  |

Without `--yes`, the command lists the files and asks before it calls the AI tool.

### Default models

| Tool        | Default model                                                                 | Effort       |
| ----------- | ----------------------------------------------------------------------------- | ------------ |
| Claude Code | `haiku`                                                                       | `medium`     |
| Codex       | The newest "Luna" model of the Codex catalog (today `gpt-6-luna`)             | `medium`     |
| OpenCode    | The first free model (name ends in `-free`) from `opencode models`            | not used     |

These are light models, so each file is cheap. Use `-m` to choose another one.

### Listing models and status

```sh
rawfeed -a codex -lm              # or: rawfeed ai:models -a codex
npm run rawfeed -- -a codex -lm   # starter project
rawfeed ai:status                 # or: npm run ai:status
```

`-lm` (also `--list-models`) lists the models that `-m` accepts. The default has a `*` mark. Claude Code has no
list command, so it shows the aliases `haiku`, `sonnet`, `opus` and `fable`. Full model names also work.

`ai:status` shows, for each tool, whether it is installed (with an install link if not), whether it is logged in
(with the login command if not), and its default model.

### Errors

Before it starts, the command checks the tool:

- **Not installed.** The message gives the install link. Exit status 1.
- **Not logged in.** The message gives the login command: `claude auth login`, `codex login` or
  `opencode auth login`. Exit status 1. Free OpenCode models need no login. `ANTHROPIC_API_KEY`, `CODEX_API_KEY`
  and `OPENAI_API_KEY` count as logged in.

During the run:

- **Usage limit, quota or rate limit.** The whole run stops, because the other files would fail too. The message
  shows how many files are done and how many are left. Exit status 2. Run the command again later.
- **Login lost.** The run stops. Exit status 1.
- **Other failures.** Only that file is skipped. The others continue, and the command exits with status 1 at the end.

### Ignore files

`-i` takes a comma-separated list. Each item is a file name, a path or a glob:

```sh
npm run translate -- -a claude -i "contact.md,_posts/2024-*"
```

Ignored files are listed as `ignored (--ignore)` and are not sent to the AI. A pattern that matches no file
prints a warning.

### What is translated

The source is the default language at the root: `_posts/`, `_pixels/`, `_pages/` and `_data/screen/*.yml`.
The blog, tags and pixels pages (`blog/index.md`, `blog/tags/index.md` and `pixels/index.md`) are translated
too, into `_pages/<code>/blog/index.md` and so on. They keep their address, and no `ref` is added to them.
The `index.md` at the root is never translated, so write the home page text for each language yourself.
`_drafts/` is not translated. `_data/screen/head.yml` is skipped, and so are data files with no text for visitors.

Each file is checked first:

- **Missing** (no translation yet): translated.
- **Untranslated copy** (identical to the source, for example made by `lang:add`): translated.
- **Outdated** (the source changed after the translation was made): translated only with `--update`.
- **Translated by hand** (no rawfeed marker): never overwritten.

The translation command reads `lib/rawfeed/ai/skills/rawfeed-translate/SKILL.md` from the theme. In a gem-based site, this file is inside the installed `rawfeed` gem.

rawfeed sends one file per call. The AI gets the instructions of the bundled `SKILL.md` and no tools. It returns
the text, and rawfeed writes the file. The AI keeps front matter keys, code, Liquid tags and links. It changes
the text a visitor reads, titles, page permalinks, and front matter tags and categories of pages and posts. Translated tags and categories containing spaces use YAML double quotes. Translations carry a `rawfeed_source`
line (in front matter, or as a first line in YAML). rawfeed uses it to find outdated files.

### Addresses and file names

- **Posts and pixels** keep the date and take the slug from the translated title, without accents:
  `_posts/pt-br/2025-01-02-programacao-em-ruby.md`. If no ASCII letters are left (Japanese, Chinese), the
  slug of the source file is kept.
- **Pages** get the translated `permalink` (`/contact/` becomes `/contato/`), without accents, and the file is
  named after it. `/`, `/blog/`, `/blog/tags/` and `/pixels/` keep their address.
- If an untranslated copy has the old file name, the new file replaces it and the old copy is deleted.

### Linking translations

If the source has no `ref`, rawfeed adds `ref: "<slug of the source>"` to the source file. This is the only
change to the default-language files. The translation gets the same `ref`, so the language selector works. Pages
in `_pages/` are also linked by `ref`, so the selector works when the address is translated.

### Checks

Each answer is checked before it is written. If a check fails, nothing is written. The checks are:

- the front matter is valid, and `layout` and `date` are unchanged;
- the number of code blocks and Liquid tags is the same;
- for data files, the keys and list lengths are the same, and URLs, paths, numbers, booleans and
  configuration values (such as `provider`, `theme`, `lang` or `name`) are unchanged.

A failed file is reported and skipped. The command then exits with status 1. Run it again to retry those files.

### Interactive use

`rawfeed translate --install-skill` copies `SKILL.md` to `.claude/skills/rawfeed-translate/` and to
`.agents/skills/rawfeed-translate/`. Claude Code, Codex and OpenCode can then use it in a chat. Ask the AI
to translate a file, or to run `rawfeed translate -a <tool>`.

### Cost and review

Each file is one call to the AI tool, so a large site uses a lot of your plan or credits. Use `--dry-run` (`-n`)
first to see how many files there are, and `--lang` or `--only` to start small.

AI can make mistakes. Review every translation before you publish it, especially the links, the addresses and
the text of the interface.

## Command line

```bash
rawfeed create:draft --lang pt-br --ref welcome
rawfeed create:page --lang pt-br
rawfeed restore:contact --lang pt-br
rawfeed list:posts --lang pt-br
rawfeed post:draft            # keeps the language folder
```

- `--lang` works with `create:*` and `restore:*`. Without it, or with the default language, the file is written
  at the root.
- `--ref` works with `create:*`.
- `list:posts --lang <code>` lists only the posts of that language.
- A language that is neither the default nor in `available` exits with an error. Add it with `lang:add` first.

## Notes

- Tags, the blog list, pagination and search only show posts of the current language.
- `/feed.xml` lists posts of all languages.
- The `404.html` page and the `pub/` folder stay at the root, without a language.
