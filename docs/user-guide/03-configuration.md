# Configuration

Most of the site is configured with YAML files. You change text, colours, menu entries and features in these
files and do not need to edit the theme code.

## Where configuration lives

| Location                    | Purpose                                                                      |
| --------------------------- | ---------------------------------------------------------------------------- |
| `_config.yml`               | Site URL and base URL (the top part). Jekyll and rawfeed wiring below it.    |
| `_data/generic.yml`         | Site title, author, language, fonts, width and other global settings.        |
| `_data/screen/*.yml`        | One file per screen or section: navbar, home, blog, contact, and so on.     |
| `_data/screen/<code>/*.yml` | Translated screen texts, when several languages are on. See [Languages](15-languages.md). |
| Front matter of each file   | Per-page and per-post options such as `title`, `published` and `tags`.       |

All paths in this guide are relative to the site root, for example `_data/screen/blog.yml`.

## `_config.yml`

Edit the first two keys of the file:

```yml
# the base hostname & protocol for your site, e.g. http://example.com
url: "https://example.com"

# the subpath of your site, e.g. /blog
baseurl: ""
```

| Key       | Example               | Description                                                                      |
| --------- | --------------------- | -------------------------------------------------------------------------------- |
| `url`     | `https://example.com` | Your site's address. Used for canonical links, the feed, the sitemap and SEO tags. |
| `baseurl` | `/blog`               | Use it only when the site is served from a subpath. Leave it empty otherwise.   |

Below the line marked `CAUTION!!! DO NOT move`, the file contains the theme wiring. Do not move or delete
these keys unless you know what you are changing:

- `theme: rawfeed` and the `plugins` list (`jekyll-feed`, `jekyll-sitemap`, `jekyll-archives`,
  `jekyll-paginate-v2`, `rawfeed`);
- the `pixels` collection and its permalink (`/pixels/:title/`);
- `pagination` (50 posts per page, pages at `/page/:num/`) and `feed` (`/feed.xml`);
- `defaults`: `published: true` for `_posts` and `_pixels`. The [CLI](02-cli.md) changes these values for
  `blog:enable`, `blog:disable`, `pixels:enable` and `pixels:disable`;
- `jekyll-archives` (tag pages at `/blog/tags/:name/`), `include: ["_pages"]`, and `permalink: "/blog/:title/"`;
- Markdown (kramdown with GFM and Rouge), Sass (compressed) and the `exclude` list.

> The CLI writes to `_config.yml` for the blog and pixels switches. It keeps a copy of the previous file as
> `_config.yml.bak`.

## `_data/generic.yml`

This file holds the global settings. Changes apply to the whole site after the next build.

| Key                         | Default            | Description                                                                      |
| --------------------------- | ------------------ | -------------------------------------------------------------------------------- |
| `title`                     | `rawfeed`          | Site title.                                                                      |
| `author`                    | your name          | Author for SEO meta tags. The theme also copies it into the index files (see below). |
| `layout.language.default`   | `"en-US"`          | Language of the files at the root (`_posts`, `_pages`, `_data/screen` and so on). Its pages have no prefix in the address. |
| `layout.language.available` | commented out     | Other languages, for example `["pt-br", "es-es"]`. Each one is served under `/<code>/`. See [Languages](15-languages.md). |
| `default.separator`         | `⨟`                | Character used between social links and other content lists.                            |
| `default.width`             | `920`              | Content width in pixels.                                                         |
| `default.background_focus`  | `false`             | Puts the content of pages, posts and donate on a bordered background box (screens 600 px and wider). |
| `default.rounding`          | `false`            | Set to `true` for rounded corners on boxes and images.                           |
| `default.user_select`       | `text`             | `none` blocks text selection on the page. `text` allows it.                      |
| `default.font.style`        | IBM Plex Mono, DejaVu Sans Mono, Consolas, monospace        | Font family. Other options are listed in the file comments.                      |
| `default.font.size`         | `16px`          | Base font size.                                                                  |
| `default.font.spacing`      | `normal`          | Letter spacing.                                                                  |
| `content.github_alerts`     | `false`            | `true` turns `> [!NOTE]` style blockquotes into alert boxes. See [Writing content](04-writing-content.md). |
| `content.heading_anchors`   | `false`            | `true` adds a `#` link next to the h2 to h4 headings.                            |
| `feeds.json`, `feeds.tags`, `feeds.languages` | `false` | Extra feeds: JSON Feed, one feed per tag, one per language. See [Blog](07-blog.md#more-feeds). |
| `feeds.full_content`, `feeds.limit` | `false`, `20` | Full text of each post in the extra feeds, and how many posts each feed has. |
| `seo.image`                 | `""`               | Default social sharing picture for pages with no `image:`. See [SEO, security and analytics](11-seo-security-analytics.md). |

Font options you can put in `default.font.style` (keep the quotes):

```yml
style: "'JetBrains Mono', monospace"
```

Other available values are `'Ubuntu', sans-serif`, `'Inconsolata', monospace`, `'Roboto Mono', monospace` and
`'Open Sans', sans-serif`.

These fonts are part of the theme (`assets/fonts/`, latin and latin-ext characters) and are served from your own site:
there is no request to Google Fonts. Only the family you choose is loaded, and a font file is downloaded only when the
page uses it. The default stack uses fonts installed on the visitor’s device and falls back to the browser’s monospace font. The fonts are under the SIL Open Font License (Ubuntu: Ubuntu Font Licence);
each folder has a copy of its licence. Ubuntu comes in the weights 300, 400, 500 and 700, with italic at 400 and 700.
To use another font, add its `@font-face` rules in `assets/css/custom.css` and its host to `head.csp` if it is external.

> **Author values.** On every build, the theme rewrites the `author:` line of `index.md`, `blog/index.md`,
> `blog/tags/index.md` and `pixels/index.md` with the `author` value from `_data/generic.yml`. Change the
> author in `generic.yml`, not in those four files.

For colours, custom CSS and the favicon, see [Appearance](08-appearance.md).

## `_data/screen/*.yml`

Each file controls one screen or part of the site. The keys are in the file itself, with comments.

| File                  | Root key        | What it controls                                                                  | Details                                                    |
| --------------------- | --------------- | --------------------------------------------------------------------------------- | ---------------------------------------------------------- |
| `head.yml`            | `head`          | Content Security Policy (CSP), Google site verification, analytics (Google, Plausible, Umami, GoatCounter), contact form captcha and Apps Script URL | [SEO, security and analytics](11-seo-security-analytics.md), [Contact form](09-contact-form.md) |
| `navbar.yml`          | `navbar`        | Header title and description, avatar images, the menu (emoji and titles) and the accessibility texts (skip link, theme button, menu label) | [Home and navigation](06-home-and-navigation.md)            |
| `home.yml`            | `home`          | Home terminal: enable it, the user and host names, prompt, welcome and help text | [Home and navigation](06-home-and-navigation.md)            |
| `socials.yml`         | `socials`       | Social network links shown on the home page and in the terminal `socials` command | [Home and navigation](06-home-and-navigation.md)            |
| `footer.yml`          | `footer`        | Footer message, copyright line, "back to top" button, licenses link and the optional analytics consent banner | [Home and navigation](06-home-and-navigation.md)            |
| `blog.yml`            | `blog`          | Blog texts, search, pagination labels, reading time, related posts, comments, archive and categories pages, alert titles, copy button label | [Blog](07-blog.md)                                         |
| `contact.yml`         | `contact`       | Contact form placeholders, messages, button text and captcha messages            | [Contact form](09-contact-form.md)                         |
| `donate.yml`          | `donate`        | Donation method list, form labels and copy button text                            | [Resume and donate](10-resume-and-donate.md)               |
| `resume.yml`          | none            | Resume data: name, photo, contact, sections and print button                     | [Resume and donate](10-resume-and-donate.md)               |
| `maintenance.yml`     | `maintenance`   | Maintenance mode (replaces every page with a maintenance screen)                 | [SEO, security and analytics](11-seo-security-analytics.md) |
| `page.yml`            | `page`          | Table of contents title, "updated on" text and the 404 error page                | [SEO, security and analytics](11-seo-security-analytics.md) |
| `pixels.yml`          | `pixels`        | Pixels page title and grid width                                                 | [Writing content](04-writing-content.md)                    |
| `pub.yml`             | `pub`           | Title of the automatic directory listing for the `pub/` folder                   | [Writing content](04-writing-content.md)                    |

A few keys to know:

- **`head.yml`**: add the origin of any external script or embed you use to the matching `csp` list. Do not
  remove the entries already there.
- **`navbar.yml`**: the avatar appears only when the three image files (`front.light`, `front.dark` and
  `back`) all exist under `assets/images/`.
- **`blog.yml`**: `post.comments.provider` is `giscus` or `disqus`. See [Blog](07-blog.md).
- **`maintenance.yml`**: set `enable: true` to replace the site with the maintenance screen. Set it back to
  `false` to publish again.
- **`resume.yml`**: the file has no root key. Its keys start at the top of the file.

## Example: change the site title and author

Edit `_data/generic.yml`:

```yml
title: "My Notes"
author: "Jane Doe"
```

Dates follow the language of each page, so there is no date setting to change. See [Languages](15-languages.md#dates).

Then rebuild or restart the server (`npm run serve`) to see the change.

## Next steps

- [Writing content](04-writing-content.md): how to write posts, pages and pixels.
- [Home and navigation](06-home-and-navigation.md): the home terminal, avatar, menu and footer.
- [Blog](07-blog.md): search, tags, comments and feeds.
