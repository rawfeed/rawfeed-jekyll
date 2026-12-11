# Project structure

rawfeed-jekyll has two halves that live in one repository: the Ruby gem (the `rawfeed` CLI and Jekyll plugins under
`lib/`) and the Jekyll theme (layouts, includes, styles, scripts and data files). The repository is also a working site,
described in [Running the theme locally](02-running-the-theme.md).

## Directory tree

```text
rawfeed-jekyll/
├── exe/
│   └── rawfeed               # CLI entry point (the executable installed by the gem)
├── lib/
│   ├── rawfeed.rb            # Loads everything below
│   └── rawfeed/
│       ├── core/             # Version, utilities and layout toggles
│       ├── build/            # Minifiers and the build cleaner
│       ├── command/          # CLI router, tools, installer and backup
│       ├── content/          # Content generators, restore commands, author generator
│       └── plugin/           # Jekyll tags, filters and generators (i18n, feeds, alerts, pub, ...)
├── spec/                     # RSpec tests (see Testing)
├── _layouts/                 # Page layouts (default, home, page, blog/*, pixels/*, ...)
├── _includes/
│   ├── assigned              # Shared variables used by the other includes
│   ├── layout/               # Head, navbar, footer, search, comments, paginator, analytics
│   ├── feed/                 # Atom and JSON Feed templates used by the feeds generator
│   ├── markdown/             # Helpers used in content (alert, tabs, image, chart, ...)
│   └── contact/              # Captcha widgets, setup guide and the Apps Script source
├── _sass/                    # Stylesheets: base, components, includes, layouts, theme
├── _data/                    # generic.yml and screen/*.yml (site configuration)
├── assets/
│   ├── css/style.scss        # Stylesheet entry point
│   ├── js/                   # Front-end scripts (Liquid-processed, see below)
│   ├── json/                 # blog_search.json and datelang.json
│   ├── vendors/              # Bootstrap 5.2.3, Chart.js 4.6.3 and Fuse.js
│   └── images/               # Avatars, favicon, donate icons, sample images
├── _posts/, _pages/, _pixels/, _drafts/   # Sample content
├── blog/, pixels/, index.md, 404.html     # Index pages of the sample site
├── docs/                     # This documentation (not packaged in the gem)
├── Gemfile, rawfeed.gemspec  # Dependencies and gem metadata
├── _config.yml               # Jekyll configuration
└── .github/workflows/ci.yml  # CI: test job and release job
```

## Ruby code under lib/

| File | Role | Runs in |
|---|---|---|
| `lib/rawfeed.rb` | Requires the core, build, command and content files. Requires the Jekyll plugins only when Jekyll is loaded. | Both |
| `lib/rawfeed/core/version.rb` | `Rawfeed::VERSION`, the single source of the version | Both |
| `lib/rawfeed/core/utils.rb` | Shared helpers: slugs, dates (honors the `date` environment variable), prompts, directory creation. Paths in `Rawfeed::CONFIG` are relative to the current directory. | CLI |
| `lib/rawfeed/core/layout.rb` | Switches the home, blog and pixels features on and off, and updates YAML files (`change_yml`) | CLI |
| `lib/rawfeed/build/minifier.rb` | Minifies JavaScript (Uglifier) and HTML in `_site/` | CLI (`minify`) |
| `lib/rawfeed/build/image_minifier.rb` | Re-encodes images with ImageMagick (JPEG, WebP and AVIF copies) | CLI (`minify`) |
| `lib/rawfeed/build/picture_rewriter.rb` | Wraps `<img>` in `<picture>` with AVIF/WebP sources when those files exist next to the image | CLI (`minify`) |
| `lib/rawfeed/build/cleaner.rb` | Removes the build output and caches (`clean`) | CLI |
| `lib/rawfeed/command/cli.rb` | Routes `rawfeed <command>` to the right class | CLI |
| `lib/rawfeed/command/tools.rb` | `help`, `install`, `build`, `serve`, `minify` and `clean` | CLI |
| `lib/rawfeed/command/installer.rb` | `new`: copies the starter files from the gem into a new site | CLI |
| `lib/rawfeed/command/doctor.rb` | `doctor`: checks `url`, `baseurl`, robots.txt, sitemap, broken internal links, contact form, comments and analytics settings | CLI |
| `lib/rawfeed/command/headers.rb` | `headers`: writes HSTS, COOP, COEP and related headers for Netlify, Cloudflare Pages, nginx and Caddy | CLI |
| `lib/rawfeed/command/backup.rb` | `backup`: creates the zip archive | CLI |
| `lib/rawfeed/content/*.rb` | Generators for drafts, posts, pages and pixels; `restore:*` commands for the default pages; and `PostList` for `list:posts` | CLI |
| `lib/rawfeed/content/author.rb` | `Jekyll::AuthorGenerator`: copies `author` from `_data/generic.yml` into the index files | Jekyll |
| `lib/rawfeed/core/language.rb` | Language codes and the default language (`layout.language` in `_data/generic.yml`), shared by the CLI and the plugin | CLI, Jekyll |
| `lib/rawfeed/content/lang.rb` | `lang:add`: creates the folders of a language and adds it to `layout.language.available` | CLI |
| `lib/rawfeed/plugin/i18n.rb` | Builds one version of each page per language, with the language folders, translation links and merged screen texts | Jekyll |
| `lib/rawfeed/plugin/datelang.rb` | The `datelang` Liquid tag, which formats dates in the language of the page | Jekyll |
| `lib/rawfeed/plugin/pub.rb` | Generates the "Index of" pages for files under `pub/` | Jekyll |
| `lib/rawfeed/plugin/reading_time.rb` | The reading-time filter for posts | Jekyll |
| `lib/rawfeed/plugin/github_alerts.rb` | Turns `> [!NOTE]` blockquotes into alert boxes after the Markdown conversion (opt-in: `content.github_alerts`) | Jekyll |
| `lib/rawfeed/plugin/feeds.rb` | Generates the JSON Feed and the feeds per tag and per language (opt-in: `feeds` in `generic.yml`), from `_includes/feed/` | Jekyll |
| `lib/rawfeed/plugin/blog_pages.rb` | Drops the archive and categories pages (layout `blog/archive`) when the blog is disabled | Jekyll |
| `lib/rawfeed/plugin/with_class.rb` | The `with_class` Liquid filter, which wraps text in a `<span>` with a CSS class | Jekyll |
| `lib/rawfeed/plugin/csp_filters.rb`, `typescript_liquid.rb` | Present in the repository but not loaded by `lib/rawfeed.rb` (`csp_filters.rb` would add a SHA-256 hash filter for inline-script CSP entries) | Not loaded |

`exe/rawfeed` adds `lib/` to the load path when it runs from a checkout, then calls `Rawfeed::CLI.run`.

## Theme files

- **`_layouts/`**: one layout per page type. Pages pick a layout with `layout:` in their front matter. Blog and pixel
  layouts live in `blog/` and `pixels/` subfolders.
- **`_includes/`**: reusable fragments. `assigned` sets shared variables from `_data/`, so other includes can use
  short names. `layout/` holds the global pieces (head, navbar, footer, blog search, comments and paginator).
  `markdown/` holds the helpers that content authors include by name (`markdown/alert`, `markdown/tabs`, and so on). `contact/` holds the
  captcha widgets, the setup guide and `google-apps-script.gs`, the backend source that users copy into Apps Script.
- **`_sass/`**: `main.scss` maps the colors from `_sass/theme/` (light and dark) to CSS variables, and imports the
  `base`, `components`, `layouts` and `includes` folders. The stylesheet entry point is `assets/css/style.scss`.
- **`assets/js/`**: front-end scripts. Each file starts with empty front matter and includes `assigned`, so Liquid
  runs on it and it can read the shared variables. Two exceptions are plain files with no Liquid: `analytics_loader.js` and
  `consent.js`, which read their settings from `data-*` attributes and a JSON block, so the page needs no inline script
  (the CSP forbids it). Analytics are chosen in `_includes/layout/analytics`, which also builds the CSP hosts.
- **`_data/`**: `generic.yml` holds values shared by the whole site. `screen/*.yml` holds one file per screen. The
  user guide describes each file in [Configuration](../user-guide/03-configuration.md).

## Gem packaging

The gemspec builds its file list with `git ls-files`:

```ruby
spec.files = `git ls-files -z`.split("\x0").select { ... }
```

Consequences:

- **Only committed files are packaged.** Commit your changes before you run `gem build`. An untracked file is not in
  the gem, even if it exists on disk.
- **Included directories:** `lib`, `exe`, `assets`, `blog`, `pixels`, `_includes`, `_layouts`, `_sass`, `_data`,
  `_pixels`, `_pages` and `_posts`.
- **Included root files:** `Gemfile`, `.editorconfig`, `.gitignore`, `.hidden`, `404.html`, `index.md`, `_config.yml`,
  `LICENSE`, `README`, `robots.txt`, and the GitHub Pages and GitLab CI templates.
- **Not packaged:** `docs/`, `spec/`, `_drafts/`, `CHANGELOG.md`, `CONTRIBUTING.md`, `RELEASE_CHECKLIST.md`, the
  Rakefile and the Dockerfile. The `_config.yml` `exclude` list also excludes `docs`, `spec`, `lib` and `exe` from the
  site build.

To list the files in the built gem, build it and read the `data.tar.gz` inside the `.gem` archive (GNU tar):

```sh
gem build rawfeed.gemspec
tar -xOf rawfeed-*.gem data.tar.gz | tar -tz
rm -f rawfeed-*.gem
```
