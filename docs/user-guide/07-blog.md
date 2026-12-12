# Blog

The blog is the list of your posts, with search, tags, pagination, related posts, reading time, comments and
an RSS feed. This page explains how to turn it on and off and how to configure each feature. To write posts,
see [Writing content](04-writing-content.md).

## Enabling and disabling the blog

```sh
npm run blog:enable
npm run blog:disable
```

The commands change these files:

- `blog/index.md`: the `published` value and the pagination `enabled` value;
- `blog/tags/index.md`: the `published` value;
- `_config.yml`: the `published` and `pagination.enabled` values for `_posts`. The previous file is saved as
  `_config.yml.bak`.

When the blog is disabled, the **weblog** entry leaves the menu. The archive and categories pages are not built either, even if their `published` is `true`. The posts in `_posts/` are not shown. Your pages
stay in the menu. For the full list of commands, see the [CLI](02-cli.md#layout-commands).

## Search

Search lets visitors find posts by title, tags and excerpt (and, if you turn it on, the text of the posts). It runs in the browser on a search index file that the theme
builds from your posts (`assets/json/blog_search.json`). Results update as you type.

- Open search from the **search** entry in the menu. The link goes to `/blog/?search=open`.
- Press `Esc` to close the search box.

Texts are set in `_data/screen/blog.yml`:

```yml
blog:
  search:
    enable: true
    placeholder: "type here to search for a post or Esc to exit"
    button_clean:
      text: "clean"
    results: "results"
    no_results: "No results found"
    excerpt_length: 200
    content: false
    content_length: 1000
    weights:
      title: 3
      tags: 2
      excerpt: 1
      content: 0.5
```

| Key                    | Description                                              |
| ---------------------- | -------------------------------------------------------- |
| `enable`               | `true` turns search on.                                  |
| `placeholder`          | Hint text inside the search box.                         |
| `button_clean.text`    | Label of the button that clears the search box.          |
| `results`              | Label shown next to the number of results.               |
| `no_results`           | Message shown when nothing matches.                      |
| `excerpt_length`       | Characters of the excerpt kept in the index (default `200`). The excerpt is the `description` of the post, or the start of its text. |
| `content`              | `true` also searches the text of the posts. Default `false`: the index stays small. |
| `content_length`       | With `content: true`, the characters of text kept per post (default `1000`). A larger value finds more but makes `blog_search.json` bigger, and every visitor who searches downloads it. |
| `weights`              | How much each field counts in the ranking: `title`, `tags`, `excerpt` and `content`. A higher number ranks first. |

With several languages, each language has its own index with only its posts, and the texts above can be translated in
`_data/screen/<lang>/blog.yml`. The message `no_results` is read from `search.no_results`, as in the table (earlier
versions ignored this key and always showed the English text).

## Tags

Each tag you add to a post in `tags:` gets its own page:

- `/blog/tags/` lists all tags;
- `/blog/tags/<tag>/` lists the posts with that tag.

Tags are also used to find related posts (see below). The **tags** entry in the menu links to the tag index. Its
label is set in `navbar.yml` under `menu.blog.tags`. The label before the tag name on a tag page is set in
`post.posts_by_tags.title` in `blog.yml`.

### Pagination of a tag page

A tag page lists all its posts. To split a long one, set `blog.tags.per_page` in `blog.yml`:

```yml
blog:
  tags:
    per_page: 20   # 0 (default) = all posts on one page
```

All posts stay in the HTML (search engines and visitors without JavaScript see them all). The theme script shows
`per_page` posts at a time and adds "newer posts" and "older posts" buttons, with the texts of `blog.pagination`.
The page number is kept in the address (`#page-2`).

The weblog submenu switches the content below its links while keeping the weblog navigation visible.
Each section has a regular page URL that can be opened directly or shared.

## Archive by year and by category

Two pages ship **unpublished**. Turn on the ones you want by setting `published: true` in their front matter:

| File | Address | Shows |
|---|---|---|
| `_pages/archive.md` | `/archive/` | All posts grouped by year, newest year first, with a count and a list of years at the top |
| `_pages/categories.md` | `/categories/` | Posts grouped by `categories:` (a list in the front matter of the post) |

Both are normal pages: `in_menu` and `order` put them in the menu. With several languages, `rawfeed lang:add` copies
them to `_pages/<code>/` and each copy lists only the posts of its language (folders named after a language are not
shown as categories). Their texts are in `blog.archive` in `blog.yml`. When published, both appear in the `weblog »` submenu (between `tags` and `feed`), not in the main menu; the submenu is also shown while you are on them.

## Pagination

The blog list is split into pages of 50 posts. The second and later pages are at `/blog/page/N/`.

Pagination needs two switches to be on. The `blog:enable` command sets both:

- `pagination.enabled: true` in `_config.yml`;
- `pagination.enabled: true` in `blog/index.md`.

The labels of the navigation buttons are set in `blog.yml`:

```yml
blog:
  pagination:
    newer_text: "newer posts"
    counter: ["page", "of"]
    older_text: "older posts"
```

## Post texts and metadata

The `post` block of `blog.yml` sets the small texts that appear around each post:

| Key                       | Starter value             | Where it appears                                        |
| ------------------------- | -------------------------- | ------------------------------------------------------- |
| `post.author`             | `Posted by`                | Before the author name in the post header               |
| `post.updated_on`         | `Post updated on`          | Before the date when the post has `update_date`         |
| `post.related_posts.title`| `related posts`            | Heading of the related posts block                      |
| `post.comments.title`     | `comments`                 | Heading of the comments block                           |
| `post.posts_by_tags.title`| `posts by tag`             | Label before the tag name on a tag page                 |
| `post.tags_label`         | `tags`                     | Label before the tag list of a post                     |
| `post.end_of_post`        | `end of post`              | Line after the post content                             |
| `draft_badge`             | `this is a draft`          | Badge next to a draft in the blog list, tag pages and related posts (key at the `blog` level) |
| `tags.title`              | `tags`                     | Heading of the `/blog/tags/` page (key at the `blog` level) |

With `update_date` in the front matter, the post shows the "updated on" line and marks the modified time
(`dt-modified` and `dateModified` use the `update_date`, not the publication date).

### Reading time

```yml
blog:
  post:
    reading_time:
      enable: true
      words_per_minute: 180
```

When `enable` is `true`, each post shows an estimate such as `Read this post in 3 minutes`. **Only `enable` takes
effect at the moment.** The reading speed (`words_per_minute`) and the texts (`message`, `minutes_label`) in
`blog.yml` are not read by the theme. The estimate always uses 180 words per minute and the built-in English
wording. Setting `enable: false` hides it.

### Related posts

```yml
blog:
  post:
    related_posts:
      enable: true
      title: "related posts"
```

When `enable` is `true`, each post shows up to five other posts that share at least one tag with it. The posts that
share the most tags come first; posts with the same number of shared tags are listed newest first. Give your posts
tags to see this block.

## Comments

Comments are shown under each post. They are available only in a production build (see below). Two providers are
supported: [Giscus](https://giscus.app), which uses GitHub Discussions, and [Disqus](https://disqus.com).

### Option 1: Giscus

1. Install the **giscus** GitHub app on the repository that will hold the comments, from
   [giscus.app](https://giscus.app).
2. In that repository, turn on **Discussions** in the repository settings.
3. On [giscus.app](https://giscus.app), enter the repository name and choose a discussion category. The page
   shows a `data-repo-id` and a `data-category-id`. Copy them.
4. Fill in `_data/screen/blog.yml`:

   ```yml
   blog:
     post:
       comments:
         provider: "giscus"
         giscus:
           repo: "your-user/your-repo"
           repo_id: "R_kgD..."           # from giscus.app
           repo_category: "Announcements" # the category name you chose
           category_id: "DIC_kwD..."     # from giscus.app
           mapping: "pathname"
           reactions_enabled: 1
           theme: "light"
           theme_light: "noborder_light"
           theme_dark: "noborder_gray"
           lang: "en"
   ```

5. Make sure each post that should have comments does not set `comments: false` in its front matter. A post without
   the `comments` key shows comments, but drafts created with `create:draft` start with `comments: false`: change it
   to `comments: true` (or remove the line) in the posts that should have comments.

The Giscus block is shown only when `repo` and `category_id` are both filled in. The comment box uses the
`theme_light` value. The `theme` and `theme_dark` keys are not read by the theme at the moment.

### Option 2: Disqus

1. Create a site on [disqus.com](https://disqus.com) and note its **shortname**.
2. Fill in `_data/screen/blog.yml`:

   ```yml
   blog:
     post:
       comments:
         provider: "disqus"
         disqus:
           shortname: "your-shortname"
   ```

Disqus is shown only when `shortname` is not empty.

### Hiding comments on one post

Add `comments: false` to the post's front matter:

```yml
---
title: "A post without comments"
comments: false
---
```

## Comments and analytics appear only in production

Comments, analytics (Google Analytics, Plausible, Umami, GoatCounter) and the production security headers are enabled only when Jekyll runs with
`JEKYLL_ENV=production`. The commands `npm run serve` and `npm run build` do not set it by themselves, so you
will not see comments in a local preview unless you set the variable. See
[Deployment](12-deployment.md) for how to build and publish with production settings. The analytics and CSP
settings are in [SEO, security and analytics](11-seo-security-analytics.md).

## RSS feed

The feed is generated at `/feed.xml` and lists your posts. The feed is advertised in the page head, and the
**feed** entry opens it in a separate tab. Change the feed entry's text in `navbar.yml` under `menu.blog.feed`.

### More feeds

The `feeds` block of `_data/generic.yml` adds feeds. Everything is **off by default**:

```yml
feeds:
  json: false          # /feed.json (JSON Feed 1.1), and a .json copy of the other feeds below
  tags: false          # one feed per tag
  languages: false     # one feed per language (two or more languages)
  full_content: false  # the full post in the feed, not only a summary
  limit: 20            # posts per feed
```

| Feed | Address | Needs |
|---|---|---|
| JSON Feed of the site | `/feed.json` | `json: true` |
| One tag | `/feed/tags/<tag>.xml` (Atom), `.json` with `json: true` | `tags: true` |
| One language | `/feed/<lang>.xml`, `.json` with `json: true` | `languages: true` and two or more languages |
| One tag in one language | `/feed/<lang>/tags/<tag>.xml` | `tags: true` and `languages: true` |

`<lang>` is the lowercase code, such as `pt-br`. Only tags that have posts in that language get a feed. With
`json: true` the head links the JSON Feed (the one of the page language when `languages: true`), so feed readers find
it. The feed summary is the post `description` (or the start of the text); with `full_content: true` each entry also
has the full HTML of the post. The site-wide `/feed.xml` is made by `jekyll-feed`; for the same choice there, set
`feed: excerpt_only: false` in `_config.yml`.

## Next steps

- [Writing content](04-writing-content.md): front matter for posts, including `tags`, `comments` and `toc`.
- [Deployment](12-deployment.md): production builds for comments and analytics.
- [Markdown helpers](05-markdown-helpers.md): charts, images and other blocks for your posts.
