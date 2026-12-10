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
- `index.md` and the files of `_pages/` to `_pages/pt-br/`.

Files that already exist are never overwritten. Posts are not copied. The command adds the code to
`layout.language.available` in `_data/generic.yml` and keeps the comments. If the file has an unexpected shape,
it prints the line to add. It refuses the default language.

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
