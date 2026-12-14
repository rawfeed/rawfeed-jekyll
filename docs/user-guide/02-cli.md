# Command line (CLI)

rawfeed ships a command line tool, `rawfeed`, that builds, serves and maintains the site. It also creates
posts, drafts, pages and pixels, and switches the home page, blog and pixels sections on or off.

The starter project wraps every command in an npm script, so you can run them with `npm run`. Both ways
call the same Ruby CLI.

## How to run a command

| Style            | Example                       | When to use it                                   |
| ---------------- | ----------------------------- | ------------------------------------------------ |
| npm script       | `npm run create:draft`        | Starter project (recommended)                    |
| Bundler          | `bundle exec rawfeed create:draft` | Any site that has the `rawfeed` gem in its `Gemfile` |
| Docker           | `docker compose run --rm jekyll npm run create:draft` | Site running in Docker |

To pass options to a command through npm, add `--` before them:

```sh
npm run build -- --verbose
npm run clean -- --cache        # same as: bundle exec rawfeed clean --cache
npm run list:posts -- --tag=ruby --date=2025-09-25
```

Without arguments, `rawfeed` lists its commands. The repository and sites created with `rawfeed new` also support `npm run rawfeed -- <command>`.

Generator commands (`create:*`, `post:draft`, `restore:*`) ask questions in the terminal. Press `Ctrl+C` to
cancel.

## Commands

| Command                                             | npm script                             | Description                                                    |
| --------------------------------------------------- | -------------------------------------- | -------------------------------------------------------------- |
| `help`                                              | `npm run help`                         | Show the command list                                          |
| `new [path] [--force]`                              | none                                   | Create a new site from the files in the gem                    |
| `install`                                           | `npm install` (runs `bundle install`)  | Install the Ruby gems of the site                              |
| `build [options]`                                   | `npm run build`                        | Build the site into `_site/` (also cleans, then minifies)      |
| `serve [options]`                                   | `npm run serve`                        | Run the local development server                               |
| `minify`                                            | `npm run minify`                       | Minify `_site/` (HTML, JS, images). Run after `build`          |
| `backup [-d PATH] [-a PATH]`                        | `npm run backup`                       | Create a `.zip` backup of the site                             |
| `doctor [PATH]`                                     | none                                   | Check the settings that break a deployed site (see below)      |
| `headers [options]`                                 | none                                   | Write security headers for Netlify, Cloudflare Pages, nginx, Caddy |
| `clean --cache` / `clean --all`                     | `npm run clean:cache` / `npm run clean:all` | Remove the Jekyll cache, or the cache and `_site/`        |
| `create:draft`                                      | `npm run create:draft`                 | Create a draft post in `_drafts/`                              |
| `create:page`                                       | `npm run create:page`                  | Create a page in `_pages/`                                     |
| `create:pixel`                                      | `npm run create:pixel`                 | Create a pixel entry in `_pixels/`                             |
| `post:draft`                                        | `npm run post:draft`                   | Move drafts from `_drafts/` to `_posts/`                       |
| `list:posts [--tag=x] [--date=YYYY-MM-DD]`          | `npm run list:posts`                   | List the posts in a table (not shown by `help`)                |
| `lang:add CODE`                                     | `npm run lang:add pt-br`               | Prepare a language: its folders, copied screen texts and pages (see [Languages](15-languages.md)) |
| `lang:rm CODE`                                      | `npm run lang:rm -- pt-br`             | Delete the folders of a language and turn it off. Asks first (`-y`: do not ask). See [Remove a language](15-languages.md#remove-a-language) |
| `blog:translate`                                    | `npm run blog:translate -- -a claude`  | Translate the posts with an AI tool installed on this machine (see [Translate with AI](15-languages.md#translate-with-ai)) |
| `page:translate`                                    | `npm run page:translate -- -a claude`  | Translate the pages in `_pages/` (never the `index.md` at the root) |
| `config:translate`                                  | `npm run config:translate -- -a claude` | Translate the interface texts in `_data/screen/` (not `head.yml`) |
| `pixel:translate`                                   | `npm run pixel:translate -- -a claude` | Translate the pixels                                           |
| `translate`                                         | `npm run translate -- -a claude`       | Translate all of the above (`--only`, `--install-skill`)       |
| `-a AGENT -lm`                                      | `npm run rawfeed -- -a codex -lm`      | List the models of an AI tool (also `ai:models -a AGENT`)      |
| `ai:status`                                         | `npm run ai:status`                    | Show which AI tools are installed and logged in                |
| `restore:resume`                                    | `npm run restore:resume`               | Restore the default resume page                                |
| `restore:donate`                                    | `npm run restore:donate`               | Restore the default donate page                                |
| `restore:contact`                                   | `npm run restore:contact`              | Restore the default contact page                               |
| `restore:licenses`                                  | `npm run restore:licenses`             | Restore the default licenses page                              |
| `home:about`                                        | `npm run home:about`                   | Set the home page to the about (terminal) layout               |
| `home:blog`                                         | `npm run home:blog`                    | Set the home page to the blog layout                           |
| `blog:enable` / `blog:disable`                      | `npm run blog:enable` / `npm run blog:disable` | Turn the blog on or off                             |
| `pixels:enable` / `pixels:disable`                  | `npm run pixels:enable` / `npm run pixels:disable` | Turn the pixels section on or off               |

Any other `rawfeed` command also runs as `npm run rawfeed <command>`, for example `npm run rawfeed help`.
The `create:*`, `restore:*` and `list:posts` commands accept `--lang <code>` (and `create:*` accept `--ref`).
For example: `npm run create:draft -- --lang pt-br`. See [Languages](15-languages.md#command-line).

The starter also defines `npm run clean`, but it needs an argument (`--cache` or `--all`). Without one, it
prints `Missing argument.` and exits. Use `clean:cache` or `clean:all` instead.

## Site commands

These commands build, serve, clean, back up and check the site. They do not edit your content.

### `build` and `serve`

`rawfeed build` runs `bundle exec jekyll build` and writes the site to `_site/`. `rawfeed serve` runs
`bundle exec jekyll serve`. Extra arguments are passed to Jekyll.

```sh
bundle exec rawfeed build --destination .site_build
bundle exec rawfeed serve --port 4001 --livereload
bundle exec rawfeed build --help        # Jekyll options, with "rawfeed" in the text
```

`npm run serve` first runs `clean --all`, then starts the server on `127.0.0.1:4000` with drafts
(`--drafts`) and LiveReload. `npm run build` runs the production build and optimizes its output.

Set the site-wide author in `_data/generic.yml`.

> Production features (comments, analytics, CSP) are enabled only when `JEKYLL_ENV=production` is set. The
> npm build script does not set it. See [Deployment](12-deployment.md).

### `minify`

Minifies the files already in `_site/`. It does not touch your source files.

- JavaScript in `_site/assets/js/**/*.js` and HTML files are minified.
- JPEG, PNG images in `_site/assets/images/**` are re-encoded as JPEG (quality 75). `.webp` and `.avif` copies
  are created next to them.
- Every `<img>` in the HTML that has a `.avif` or `.webp` copy next to its JPEG or PNG is wrapped in a `<picture>`
  with `<source>` entries for AVIF and WebP (AVIF first). The `<img>` keeps all its attributes, so classes, styles,
  `alt` and `loading` still apply. Images with no copy, images with a `srcset`, external images and images inside
  code blocks are not changed.
- Needs ImageMagick. If it is missing, the command exits with an install hint and the HTML is not changed.

Run it after `build`. `npm run build` already does this.

### `clean`

| Command                 | Removes                                                       |
| ----------------------- | ------------------------------------------------------------- |
| `clean --cache`         | `.jekyll-metadata`, `.jekyll-cache`, `_site/`                 |
| `clean --all`           | `.jekyll-metadata`, `.jekyll-cache`, `_site/`                 |

Both forms currently remove the same folders. Neither command touches your content. Without a flag, the
command prints an error.

### `doctor`

Checks the site in the current folder (or in `PATH`) and prints one line per check: `[ok]`, `[!]` (warning) or `[x]`
(error). It exits with status 1 when there is an error, so you can use it in CI. It changes nothing.

| Area | What it checks |
|---|---|
| `url`, `baseurl` | `url` is `https://host` with no path or trailing slash; `baseurl` is empty or `/path` with no trailing slash |
| `robots` | `robots.txt` exists, has no placeholder, does not `Disallow: /`, does not block `/assets/css` or `/assets/js`, has a `Sitemap:` line |
| `sitemap` | `jekyll-sitemap` is in `plugins`; `_site/sitemap.xml` exists after a build |
| `links` | After `rawfeed build`: every internal `href` and `src` in `_site/` points to a file that exists (links in code and comments are ignored) |
| `contact` | With a captcha provider set: the site key and the Apps Script URL are filled in |
| `comments` | With giscus or disqus chosen: the repository ids or the shortname are filled in |
| `analytics` | Google Analytics is not enabled without an id |

Run `rawfeed build` first to check the links. External links are not checked.

### `headers`

`HSTS`, `COOP`, `COEP` and `frame-ancestors` only work as HTTP response headers (see
[SEO, security and analytics](11-seo-security-analytics.md#security-headers-hsts-coop-coep-and-frame-ancestors)).
This command writes them in the format of your host, into `headers/<host>/`:

| Host | File | What to do with it |
|---|---|---|
| Netlify | `headers/netlify/_headers` | Copy it to the root of the published folder (for example `_site/`) |
| Cloudflare Pages | `headers/cloudflare/_headers` | Same as Netlify |
| nginx | `headers/nginx/rawfeed-headers.conf` | `include` it in the `server` block |
| Caddy | `headers/caddy/rawfeed-headers.caddy` | `import` it in the site block |

| Option | Effect |
|---|---|
| `-t`, `--target LIST` | Hosts to write, separated by commas: `netlify,cloudflare,nginx,caddy` or `all` (default) |
| `-o`, `--output DIR` | Folder for the files (default `headers`) |
| `--preload` | Add `preload` to HSTS. Only when you will submit the domain to the HSTS preload list: it is hard to undo |
| `--coep require-corp\|credentialless` | Also send `Cross-Origin-Embedder-Policy`. Off by default because it can block embeds; test every page |
| `--frame-ancestors VALUE` | Default `'self'`. Use `'none'` to forbid all framing, or a list of hosts |
| `-f`, `--force` | Replace files that already exist |

The files also set `X-Content-Type-Options`, `Referrer-Policy` and `Permissions-Policy`. The folder `headers/` is
not part of the site build: do not put it inside `_site/`. GitHub Pages cannot set response headers.

### `backup`

Creates `backup-YYYY-MM-DD_HH-MM-SS.zip` in the `tmp/` folder of the project (change it with `-d`). The zip contains:

- the folders `assets`, `pub`, `.vscode`, `_posts`, `_drafts`, `_pages`, `_pixels`, `_data`, `blog`, `pixels`;
- the files `_config.yml`, `index.md`, `404.html`, `robots.txt`, `CNAME`, `Gemfile`;
- the root files `*.sh`, `*.py`, `*.rb`, `*.bat`, `*.ps1`, the `google*.html` verification files.

Options:

| Option                  | Description                                              |
| ----------------------- | -------------------------------------------------------- |
| `-d PATH`, `--destination PATH` | Save the zip in this folder instead of the project folder |
| `-a PATH`, `--append PATH`      | Add a file or folder to the zip. Repeat it for more paths |

Add other files or folders with `-a`:

```sh
npm run backup -- -d ~/backups -a notes -a package.json
```

### `install` and `new`

- `rawfeed install` runs `bundle install`. `npm install` runs it for you.
- `rawfeed new <path>` creates a new site from the gem files. Without a path, the folder is `my-site`. Use `.`
  for the current folder and add `--force` to use a folder that is not empty. With `--force`, existing files that
  the new site would replace are moved to a `rawfeed-backup-<date>/` folder, not deleted. The command also refuses
  to create a site inside the theme's own source folder. See [Installation](01-installation.md).

## Content generators

Each generator asks for a title, creates one file, and prints where it saved it. The date in the file name and
in the front matter comes from the current time, or from the `date` override described below.

### `create:draft`

Asks for a title and creates `_drafts/YYYY-MM-DD-slug.md` (the `_drafts/` folder is created if it is missing).
The file contains this front matter:

```yml
---
layout: blog/post
author: # "Your Name"
title: "My new post"
description: "Description of your post"
date: 2026-12-09 10:30:00 -0300
update_date:
comments: false
toc:
  enable: true
tags: [tag1, tag2]
---
```

If a file with the same name exists, the command asks before it overwrites it. See
[Writing content](04-writing-content.md) for each key.

### `create:page`

Asks for a title and creates `_pages/<slug>.md`. The slug is the title in lowercase with spaces replaced by `-`.
The page is created with `published: false` and `in_menu: true`, and the command reminds you to set
`published: true`. The `permalink` is `/<slug>/`. The `order` and `emoji` lines are placeholders you must edit.

### `create:pixel`

Asks for a title and creates `_pixels/YYYY-MM-DD-slug.md` with an `image` block. Set `image.path` to your
picture, for example `/assets/images/pixels/example.jpg`. The entry does not show in the pixels grid until
`image.path` is set.

### `post:draft`

Shows a numbered list of the files in `_drafts/`. Type the number of the draft to move, the number for
**move all**, or the number for **cancel**. Each draft is moved from `_drafts/` to `_posts/` with the same file
name. A draft is skipped with a warning if `_posts/` already has a file with that name.

```text
1 - 2026-12-09-my-new-post.md
2 - move all
3 - cancel
```

### `list:posts`

Prints a read-only table of the files in `_posts/`, newest first. It shows the date, whether the post is
published, the title and the tags. It does not change any file.

```sh
npm run list:posts
npm run list:posts -- --tag=ruby            # only posts with this tag (case-insensitive)
npm run list:posts -- --date=2025-09-25     # only posts from this date
```

`list:posts` is not listed in `rawfeed help`. It is documented here and in the starter's `package.json`.

## Restore pages

`restore:*` commands write one of the default pages into `_pages/`. Each command asks before it overwrites an
existing file.

| Command             | File written            | Notes                                          |
| ------------------- | ----------------------- | ---------------------------------------------- |
| `restore:contact`   | `_pages/contact.md`     | Contact form page (`/contact/`)                |
| `restore:donate`    | `_pages/donate.md`      | Donation page (`/donate/`)                     |
| `restore:licenses`  | `_pages/licenses.md`    | Licenses page (not in the menu by default)     |
| `restore:resume`    | `_pages/resume.md`      | Resume page (`/resume/`). Does not touch `_data/screen/resume.yml` |

Every restored page has `published: false`. Edit the file and set `published: true` to show it. The page content
comes from the theme, so your text is replaced when you overwrite the file.

## Layout commands

These commands switch sections on or off. Each one edits a few specific lines in the files listed below, so
your other content is kept.

### `home:about` and `home:blog`

| Command       | File changed | Change                                                   |
| ------------- | ------------ | -------------------------------------------------------- |
| `home:about`  | `index.md`   | Sets `layout: home` (terminal and about page)            |
| `home:blog`   | `index.md`   | Sets `layout: blog/index` (posts on the home page)       |

### `blog:enable` and `blog:disable`

| File changed                 | What changes                                                    |
| ---------------------------- | --------------------------------------------------------------- |
| `blog/index.md`              | `published:` and `enabled:` (pagination) values                 |
| `blog/tags/index.md`         | `published:` value                                              |
| `_config.yml`                | `_posts` defaults `published:` and `pagination.enabled`         |

When `_config.yml` changes, the previous version is saved as `_config.yml.bak`.

### `pixels:enable` and `pixels:disable`

| File changed                 | What changes                                                    |
| ---------------------------- | --------------------------------------------------------------- |
| `pixels/index.md`            | `published:` value                                              |
| `_config.yml`                | `_pixels` defaults `published:`                                 |

As with the blog commands, `_config.yml.bak` is written when `_config.yml` changes.

## The `date` override

Generators use the current time for the file name date and the `date:` front matter. To use another day,
set the `date` environment variable in `YYYY-MM-DD` format for one command:

```sh
date=2025-09-25 npm run create:draft
date=2025-09-25 npm run create:page
```

When you pass only the day, the time is midnight. An invalid value stops the command with an error message. The
generated `date:` values always end with the `-0300` offset.

## Next steps

- [Installation](01-installation.md)
- [Configuration](03-configuration.md)
- [Writing content](04-writing-content.md)

### Preview and output checks

`rawfeed preview` serves the existing build. `rawfeed jekyll stop` stops the Rawfeed servers
for the current project on Linux. `rawfeed test` builds, runs the checks below and runs RSpec
when a local suite is present.

Run `rawfeed doctor --all` to check duplicate IDs, missing image alternative text, local
source maps and canonical links. The checks are also available individually as `--html`,
`--assets` and `--seo`. HTML findings fail the command. Asset and SEO findings are warnings.
