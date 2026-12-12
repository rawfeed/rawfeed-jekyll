# Writing content

rawfeed content is plain Markdown files with a YAML block at the top (the front matter). The theme reads
the front matter to decide the title, date, menu position, layout and other options. This page explains the
four kinds of content: posts, pages, pixels and the home page.

| Content | Folder        | URL                  | Create it with         |
| ------- | ------------- | -------------------- | ---------------------- |
| Post    | `_posts/`     | `/blog/<slug>/`      | `npm run create:draft`, then `npm run post:draft` |
| Draft   | `_drafts/`    | shown only in `serve` | `npm run create:draft` |
| Page    | `_pages/`     | `/<slug>/`           | `npm run create:page`  |
| Pixel   | `_pixels/`    | `/pixels/<slug>/`    | `npm run create:pixel` |

The generators are described in the [CLI](02-cli.md). You can also create the files by hand, as long as the
front matter is correct.

With several languages, each file goes in the folder of its language, for example `_posts/pt-br/`. Use
`--lang <code>` with the generators. See [Languages](15-languages.md).

## Posts

### File name and location

Posts live in `_posts/` and are named `YYYY-MM-DD-slug.md`. The date in the file name sets the order of the
posts, and the slug becomes part of the URL. The URL is built from the title (`permalink: "/blog/:title/"`).

```text
_posts/2026-12-09-my-first-post.md
```

### Front matter

```yml
---
layout: blog/post
author: "Jane Doe"
title: "My first post"
description: "A short summary, used in the list of posts and in SEO tags."
date: 2026-12-09 10:30:00 -0300
update_date: 2026-12-10 08:15:00 -0300
categories: [jekyll]
tags: [notes, jekyll]
comments: false
toc:
  enable: true
published: true
---

Your post content in Markdown starts here.
```

| Key           | Required | Description                                                                                  |
| ------------- | -------- | -------------------------------------------------------------------------------------------- |
| `layout`      | yes      | Must be `blog/post`.                                                                         |
| `title`       | yes      | Post title. Shown in the post header, the list and the browser tab.                          |
| `description` | no       | Short summary. Used in the SEO meta tags of the post.                                        |
| `author`      | no       | Author name shown in the post header. Also used by the theme for SEO.                        |
| `date`        | yes      | Publication date and time. Format: `YYYY-MM-DD HH:MM:SS -0300`.                             |
| `update_date` | no       | When set, the post shows "Post updated on" with this date.                                   |
| `tags`        | no       | List of tags. Creates tag pages and is used to find related posts.                           |
| `comments`    | no       | `false` hides the comments on this post (`create:draft` writes `false`; set `true` to enable them). See [Blog](07-blog.md). |
| `toc.enable`  | no       | `true` shows a floating table of contents built from the `h1` to `h3` headings.              |
| `published`   | no       | Set to `false` to hide the post. Posts are published by default.                             |

> Use the same time format as the CLI (`date: 2026-12-09 10:30:00 -0300`). The `-0300` offset is written by
> the generators; keep it in your files too.

### Alerts, heading anchors, copy button and printing

These options are in the `content` block of `_data/generic.yml` and are **off by default**:

```yml
content:
  github_alerts: false   # true: GitHub-style alerts
  heading_anchors: false # true: a "#" link on h2 to h4 headings
```

- **Alerts.** With `github_alerts: true`, a quote that starts with a marker becomes a box. The markers are `NOTE`,
  `TIP`, `IMPORTANT`, `WARNING` and `CAUTION`:

  ```md
  > [!WARNING]
  > Back up your site before you update.
  ```

  The box titles are in `blog.alerts` in `blog.yml` (translatable). Quotes without a marker stay quotes. The
  `markdown/alert` helper still works.
- **Heading anchors.** With `heading_anchors: true`, a `#` link shows next to each `h2`, `h3` and `h4` of posts and pages
  when you hover or focus the heading, so you can link to a section. Its accessible name is `blog.anchor_label`.
- **Copy button.** Every code block already has a copy button. Its accessible name is `blog.copy_code`.
- **Printing.** Printing (or saving as PDF) a post or page prints only the content, in black on white, with the
  address after each external link. The menu, footer, comments, table of contents and buttons are left out. There
  is nothing to turn on.

## Drafts

Drafts are posts you are still writing. They live in `_drafts/` and use the same front matter as posts.

1. Create a draft with the title you want:

   ```sh
   npm run create:draft
   ```

   The command creates `_drafts/YYYY-MM-DD-slug.md`.

2. Write the post. Run the server to preview it:

   ```sh
   npm run serve
   ```

   `npm run serve` includes drafts. They appear in the blog list and on the post page, marked with a
   `[ this is a draft ]` badge.

3. When the post is ready, move it to `_posts/`:

   ```sh
   npm run post:draft
   ```

   The command lists the drafts. Choose one by number, choose **move all**, or choose **cancel**.

> Drafts are never included in a production build (`npm run build`). Only the posts in `_posts/` are published.
> A draft with the same file name as an existing post is not moved.

## Pages

Pages live in `_pages/`. Each file is a standalone page with its own URL. A page appears in the menu when
`in_menu` is `true`.

```yml
---
layout: page
author: "Jane Doe"
title: "About"
order: 7
emoji: 😃
date: 2026-12-09 10:30:00 -0300
update_date:
in_menu: true
published: true
toc:
  enable: false
permalink: /about/
---

Your page content in Markdown starts here.
```

| Key           | Description                                                                                                  |
| ------------- | ------------------------------------------------------------------------------------------------------------ |
| `layout`      | Usually `page`.                                                                                              |
| `title`       | The page title. In the menu, the title is shown in lowercase.                                                 |
| `order`       | Position in the menu. Lower numbers come first.                                                              |
| `emoji`       | Icon shown before the title in the menu. Use Unicode 6.0 emoji for the widest compatibility.                  |
| `in_menu`     | `true` adds the page to the menu. `false` keeps it reachable only by its URL.                                 |
| `published`   | `false` hides the page from the site and the menu. The CLI creates new pages with `published: false`.         |
| `permalink`   | URL of the page, for example `/about/`. The CLI sets it from the title.                                       |
| `date`        | Creation date, format `YYYY-MM-DD HH:MM:SS -0300`.                                                            |
| `update_date` | Optional. Shows a "last updated" date when set.                                                              |
| `toc.enable`  | `true` shows a floating table of contents built from the `h1` to `h3` headings.                             |
| `author`      | Optional author name.                                                                                        |

Create a page with `npm run create:page`. It sets `published: false`, so set it to `true` before you publish.

### Default pages

The starter includes these pages. The `restore:*` commands recreate the first four.

| File                  | Purpose                                                                 | Menu       |
| --------------------- | ----------------------------------------------------------------------- | ---------- |
| `any-page.md`         | Example page that shows every Markdown helper                           | yes        |
| `contact.md`          | Contact form page (`/contact/`). See [Contact form](09-contact-form.md) | yes        |
| `donate.md`           | Donation page (`/donate/`). See [Resume and donate](10-resume-and-donate.md) | yes   |
| `licenses.md`         | License page. Not in the menu by default                                 | no         |
| `resume.md`           | Resume page (`/resume/`). See [Resume and donate](10-resume-and-donate.md) | yes   |

Restore a default page with `npm run restore:contact`, `restore:donate`, `restore:licenses` or
`restore:resume`. See the [CLI](02-cli.md#restore-pages).

## Pixels

Pixels are photo entries for the pixels gallery (`/pixels/`). Each entry is one picture with a caption.

```yml
---
layout: pixels/post
author: "Jane Doe"
title: "Morning light"
description: "Sunrise over the bay."
image:
  path: /assets/images/pixels/morning-light.jpg
  caption: "Sunrise over the bay"
  width: 100%
toc:
  enable: false
date: 2026-12-09 06:40:00 -0300
---
```

| Key              | Description                                                                                      |
| ---------------- | ------------------------------------------------------------------------------------------------ |
| `image.path`     | **Required.** Path to the picture, relative to the site root. An entry without it does not appear in the grid. |
| `image.caption`  | Caption shown under the picture.                                                                 |
| `image.width`    | Width of the picture on the entry page, for example `100%`.                                      |
| `description`    | Short description of the entry. The grid overlay shows the date and the first 50 characters of the entry body, not this field. |

Put the picture files in `assets/images/` (for example `assets/images/pixels/`). Create an entry with
`npm run create:pixel`, which fills in the `image` block for you.

Turn the section on or off with `npm run pixels:enable` or `npm run pixels:disable`. See the [CLI](02-cli.md).

## The `pub/` folder

Files you place in `pub/` are published as they are. The theme also creates an "Index of" listing page for the
folder, so visitors can browse and download the files. A **pub** item appears in the menu when the folder
has files. The title of the listing is set in `_data/screen/pub.yml`.

## The home page (`index.md`)

`index.md` is the home page. It uses `permalink: /` and should keep that line unchanged. Its `layout` decides
what the home page shows:

| Command        | Sets `layout:`     | Home page shows                                              |
| -------------- | ------------------ | ------------------------------------------------------------ |
| `home:about`   | `home`             | The text of `index.md` and the home terminal                 |
| `home:blog`    | `blog/index`       | The list of posts                                            |

Run `npm run home:about` or `npm run home:blog` to switch. The text you write in `index.md` is shown on the
`home` layout. Keep the front matter with `layout`, `author`, `text_center` and `published`. The
`text_center: true` line centres the text.

## Turning the blog and pixels on or off

The blog and the pixels gallery each have an index page and a default in `_config.yml`. Use the commands
instead of editing these files by hand:

```sh
npm run blog:enable       # or blog:disable
npm run pixels:enable     # or pixels:disable
```

The commands update `blog/index.md`, `blog/tags/index.md`, `pixels/index.md` and the `defaults` block of
`_config.yml`. Disabling the blog sets `published: false` on the blog index and tags pages, so they are no longer built. Your other pages are not affected. The
[CLI](02-cli.md#layout-commands) lists every file that changes.

## Next steps

- [Markdown helpers](05-markdown-helpers.md): alerts, tabs, images, videos, charts and more.
- [Blog](07-blog.md): search, tags, comments and the feed.
- [Home and navigation](06-home-and-navigation.md): the menu and the home terminal.
