# Troubleshooting

Answers to the problems that come up most often. For the setup steps themselves, see
[Installation](01-installation.md), and for each command, see [CLI](02-cli.md).

## Bundler cannot find the rawfeed gem version

**Symptom:** `bundle install` or `npm install` stops with an error such as `Could not find gem 'rawfeed (~> X.Y.Z)'`.

**Cause:** the version in the `Gemfile` does not exist on RubyGems, or it does not match the version you
installed. The starter's `Gemfile` pins a version range with a line like `gem "rawfeed", "~> 2.0.0"`.

**Fix:**

1. List the versions that exist:

   ```sh
   gem list rawfeed --remote --all
   ```

2. Change the `gem "rawfeed"` line in the `Gemfile` to one of them, then run `bundle install`.

If you develop the theme itself, check that `RAWFEED_DEV_PATH` points to an existing folder. If the folder does not
exist, Bundler falls back to the gem line in the `Gemfile`.

## The contact form is disabled or shows errors

If the `/contact/` page shows a setup tutorial, the provider, its site key or the Apps Script URL is not set.
Follow [Contact form](09-contact-form.md). The browser console (F12) shows the error code of a failed message,
and the messages and fixes are listed in the troubleshooting table of that page.

## Comments, analytics or CSP are not showing

**Cause:** these features are written only in production builds, when `JEKYLL_ENV=production` is set.
`npm run serve` and a plain `npm run build` do not set it.

**Fix:** build or preview with the variable:

```sh
JEKYLL_ENV=production npm run build
JEKYLL_ENV=production npm run serve
```

For comments, also check that `_data/screen/blog.yml` has a provider with its settings (Giscus `repo`,
`repo_id`, `repo_category`, `category_id`, or Disqus `shortname`). A post with `comments: false` never shows
comments. For analytics, check `head.google.analytics.enable` and `id`, and the CSP origins listed in
[SEO, security and analytics](11-seo-security-analytics.md#google-analytics).

## A browser console error says an external script or image is blocked

**Symptom:** the console shows `Refused to load ... because it violates the following Content Security Policy directive`.

**Cause:** the production CSP allows only the origins listed in `head.csp` in `_data/screen/head.yml`. The
error appears only in production builds.

**Fix:** add the origin to the list that matches the resource type, and rebuild:

| Resource | Directive |
|---|---|
| JavaScript | `script-src` |
| Stylesheet | `style-src` |
| Image | `img-src` |
| Font | `font-src` |
| Iframe (video, embed) | `frame-src` |
| `fetch` or XHR request | `connect-src` |

```yml
head:
  csp:
    script-src:
      - https://cdn.example.org   # new origin, added below the existing entries
```

Add only the origin, not the full path. Do not remove the existing entries. See
[Content Security Policy](11-seo-security-analytics.md#content-security-policy).

## Images are not minified

**Symptom:** the build fails with `ImageMagick is not installed or not found in PATH`, or the images in `_site/` are
the same size as before.

**Cause:** image minification needs ImageMagick. It is applied only to `.jpg`, `.jpeg` and `.png` files in
`assets/images/` of the built site, and only by `minify`, which runs in `npm run build`.

**Fix:**

1. Check the installation with `identify -version`.
2. Install ImageMagick: `sudo apt-get install imagemagick` (Debian and Ubuntu), `sudo pacman -S imagemagick`
   (Arch) or `brew install imagemagick` (macOS).
3. Run the production build again: `JEKYLL_ENV=production npm run build`.

Images in other folders are not changed. Files that need transparency should be read first, see
[Minify re-encodes PNG files](#minify-re-encodes-png-files-as-jpeg).

## clean --cache and clean --all do the same thing

**Symptom:** `clean --cache` removes the same folders as `clean --all`.

**Cause:** in the current version both flags remove the same items: `.jekyll-metadata`, `.jekyll-cache` and
`_site`. Running `clean` with no flag gives an error.

**Fix:** use either one. `npm run clean:cache` and `npm run clean:all` are equivalent for now.

## Minify re-encodes PNG files as JPEG

**Symptom:** a PNG image with a transparent background shows a solid background, or its edges look wrong after a
build.

**Cause:** `minify` converts each `.jpg`, `.jpeg` and `.png` file in `_site/assets/images/` to a JPEG at quality
75 and writes it back under the same file name. JPEG has no transparency, so the transparent areas are lost.

**Fix:**

- Run the build without the minify step: `JEKYLL_ENV=production bundle exec rawfeed build`. This skips JavaScript,
  HTML and image minification, so the site is larger. Use it only when transparent images matter more than size.
- Keep transparent images in a folder outside `assets/images/`. The image step only changes files in that folder.
  Note that the JavaScript and HTML minification still runs on the whole site with `npm run build`.

## Backup does not include my drafts, pixels or blog folder

**Cause:** `_pixels/`, `_drafts/`, `blog/` and `pixels/` are not included by default.

**Fix:** add them with `-a`:

```sh
npm run backup -- -a _pixels -a _drafts -a blog -a pixels
```

See [Updating and backup](13-updating-and-backup.md#back-up-your-site).

## A file named _config.yml.bak appeared

**Cause:** the `blog:enable`, `blog:disable`, `pixels:enable` and `pixels:disable` commands write a copy of
`_config.yml` as `_config.yml.bak` before they change the file.

**Fix:** check the change in `_config.yml`. If it is correct, delete the `.bak` file. Do not commit it.

## The author line in my pages changes after a build

**Cause:** on every build the theme rewrites the `author:` line of `index.md`, `blog/index.md`,
`blog/tags/index.md` and `pixels/index.md`, using the `author` value from `_data/generic.yml`.

**Fix:** change the author in `_data/generic.yml`, not in those files. Set `author` in a post or page only when you
need a different author for that content.

## The resume shows a warning about the name

**Cause:** `full_name` in `_data/screen/resume.yml` still has the sample value `John A. Doe`. The theme shows a
yellow warning until you change it.

**Fix:** set `full_name` to your name and replace the other sample entries. See
[Resume and donate](10-resume-and-donate.md#resume).

## My draft does not appear on the production site

**Cause:** drafts are shown only by `npm run serve` (which passes `--drafts`), with a "this is a draft" badge.
Production builds never include them.

**Fix:** publish the draft with `npm run post:draft`. The post then appears in the next production build.

## A page or post does not appear in the menu or on the site

Check the front matter of the file:

- Pages need `published: true`. Restored default pages start with `published: false`.
- Posts are published when the `_posts` defaults in `_config.yml` have `published: true`. `npm run blog:enable`
  sets it.
- Pixels need an `image.path` and the `_pixels` defaults set to published.
- A page with `in_menu: false` is reachable by its URL but not in the navigation bar.

## Where to get help

- Search and open issues on GitHub: <https://github.com/rawfeed/rawfeed-jekyll/issues>
- When you open an issue, include the theme version, your Ruby, Bundler and Node.js versions, the command you ran,
  and the full error output.
