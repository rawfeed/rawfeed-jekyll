# Languages

rawfeed can serve the site in several languages. It is off by default: with no language list, or only one
language, the site is exactly as it was before. You choose which languages exist and translate the content
yourself; nothing is generated automatically.

## Turn it on

List the languages in `_data/generic.yml`. The first one is the default language.

```yaml
layout:
  language:
    available: ["pt-br", "en-us", "es-es"]
```

Each entry is a language code. `pt-br`, `pt_BR` and `PT-br` mean the same thing. To change the name shown in
the selector, use `{ code: "pt-br", name: "Português" }` instead of a plain string. Invalid or repeated codes
are ignored with a warning.

With two or more languages:

- every page gets the language in its address: `/pt-br/`, `/en-us/blog/hello/`;
- `/` redirects to the visitor's saved language, then to the browser language if the site has it, then to
  the default language;
- the header shows a language selector. It works without JavaScript.

> Turning the second language on changes the address of existing posts and pages (`/blog/x/` becomes
> `/pt-br/blog/x/`). Update links you shared outside the site.

## Prepare a language

```bash
rawfeed lang:add pt-br
```

This creates `_posts/pt-br/`, `_pages/pt-br/`, `_drafts/pt-br/` and copies `_data/screen/*.yml` to
`_data/screen/pt-br/`. If the code is not in `generic.yml` yet, it prints the line to add.

## Posts and pages

Put each translation in the folder of its language:

```text
_posts/pt-br/2025-11-01-bem-vindo-ao-jekyll.md
_posts/en-us/2025-11-01-welcome-to-jekyll.md
_pages/pt-br/contato.md
```

- **Keep the date in the file name** (`YYYY-MM-DD-title.md`). Jekyll silently ignores posts without it;
  rawfeed prints a warning for such files inside a language folder.
- **Files outside a language folder are shared.** A post in `_posts/` or a page in `_pages/` appears in every
  language with the same text. Use this for content you do not translate. The page chrome (menu, labels) is
  still in the visitor's language.
- If a translated page has the same `permalink` as a shared one, the translation wins in its language.

### Linking translations

Give the translations of the same post or page the same `ref` in the front matter:

```yaml
ref: welcome
```

The language selector then goes straight to the translation. Without it, the selector goes to the blog (for
a post) or to the home page of the other language.

## Texts of the interface

Menu, labels and messages live in `_data/screen/`. To translate them, copy a file to
`_data/screen/<code>/` (for example `_data/screen/pt-br/contact.yml`). You only need the keys you change:
they are merged over the base file. Lists are replaced as a whole, not merged. Missing files and keys use the
base text. The selector label is `navbar.language.label`.

Site title and author per language: put a `generic:` block in `_data/screen/<code>/generic.yml`. Dates use the
month names of the language (`pt-br` uses `pt_BR` in `assets/json/datelang.json`).

## Command line

```bash
rawfeed create:draft --lang pt-br --ref welcome
rawfeed create:page  --lang en-us
rawfeed restore:contact --lang pt-br
rawfeed list:posts --lang pt-br
rawfeed post:draft            # keeps the language folder
```

With several languages and no `--lang`, the default language is used and a notice is printed. An unknown
language exits with an error. `--lang` on a single-language site is an error.

## Notes

- Tags, the blog list, pagination and search only show posts of the current language.
- `/feed.xml` lists posts of all languages.
- The `404.html` page and the `pub/` folder stay at the root, without a language.
- Shared content is built once per language, so a large shared blog makes the build slower. Moving posts into
  language folders avoids that.
