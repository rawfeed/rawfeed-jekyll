# Running the theme locally

The rawfeed-jekyll repository is itself a complete Jekyll site that uses the theme. You can run it directly to preview
the theme, without the starter and without installing the gem.

## What the repository contains

| Path | Content |
|---|---|
| `_config.yml` | Site configuration, with `theme: rawfeed` |
| `index.md`, `404.html`, `robots.txt` | Home page, error page and robots file |
| `_posts/` | Four sample posts |
| `_drafts/` | One sample draft (shown only with `--drafts`) |
| `_pixels/` | One sample pixel |
| `_pages/` | `any-page`, `contact`, `donate`, `licenses` and `resume` pages |
| `blog/`, `pixels/` | Index pages for the blog (including tags) and the pixels grid |
| `_data/` | Theme data files (`generic.yml` and `screen/*.yml`) |
| `_layouts/`, `_includes/`, `_sass/`, `assets/` | Theme templates, styles, scripts and images |
| `lib/`, `exe/`, `spec/` | The gem: CLI, Jekyll plugins and tests |

## Serve with live reload

```sh
export RAWFEED_DEV_PATH="$PWD"
bundle exec rawfeed serve --livereload
```

Open http://localhost:4000. `rawfeed serve` runs `bundle exec jekyll serve` and passes extra options to Jekyll, so
`--livereload` reloads the browser when a file changes. Stop the server with Ctrl+C.

## Drafts

Drafts in `_drafts/` appear only when you serve with `--drafts`. Drafts are marked with a "[ this is a draft ]" badge.

```sh
bundle exec rawfeed serve --livereload --drafts
```

Drafts are never included in production builds.

## Production mode

Production-only features (the Content Security Policy, comments, and Google Analytics) are enabled when
`JEKYLL_ENV=production`:

```sh
JEKYLL_ENV=production bundle exec rawfeed serve
```

To produce a production build in `_site/`, then minify it:

```sh
JEKYLL_ENV=production bundle exec rawfeed build
bundle exec rawfeed minify
```

`rawfeed minify` works only on `_site/`, and it needs ImageMagick. Run it after the build. For a build that writes to
another folder, such as `.site_build` (used by CI), the build works, but `minify` does not apply to it.

## Where the code comes from

When you run the repository as a site, Jekyll reads site files from the repository and the Ruby code from the gem that
Bundler resolved.

| Part | Source | Notes |
|---|---|---|
| `_layouts/`, `_includes/`, `_sass/`, `assets/`, `_data/` | Working tree | Site files in the repository take precedence over the theme's files, so edits take effect immediately. |
| Jekyll plugins in `lib/rawfeed/plugin/` and the author generator in `lib/rawfeed/content/author.rb` | Gem resolved by Bundler | With `RAWFEED_DEV_PATH` set, this is your working tree. Without it, it is the published gem from the `Gemfile`. |
| CLI (`exe/rawfeed` and `lib/rawfeed/command/`, `core/`, `build/`, `content/`) | Gem resolved by Bundler | Same as above. |

This is why `RAWFEED_DEV_PATH` matters. If you change Ruby code in `lib/` and the variable is not set, the site and the
CLI keep using the published gem, and your change has no effect. Set the variable and run `bundle install` once after
you set it for the first time, so that `Gemfile.lock` uses the `PATH` source. See
[RAWFEED_DEV_PATH](01-environment.md#rawfeed_dev_path).

## Try configuration changes safely

Many commands and the author generator rewrite files in the repository, and config edits are easy to forget. Use one of
these approaches to keep your tracked files clean:

- **Work in a temporary copy.** Copy the repository, then experiment in the copy:

  ```sh
  tmp_site="$(mktemp -d)/rawfeed-jekyll"
  cp -R . "$tmp_site"
  cd "$tmp_site"
  ```

- **Edit a file and revert it with git.** For a small change, for example `_data/screen/head.yml`:

  ```sh
  git checkout -- _data/screen/head.yml
  ```

Check your changes with `git status` and `git diff` before you commit.

## Test the contact form

The contact form needs a captcha provider and a deployed Google Apps Script. To test it with Cloudflare Turnstile test
keys, which always pass:

1. In `_data/screen/head.yml`, set `captcha.provider` to `"turnstile"` and `captcha.turnstile.site_key` to
   `1x00000000000000000000AA`.
2. Set `google.apps_script.url` to the `/exec` URL of a deployed Apps Script web app. In that script's Script
   Properties, set `TURNSTILE_SECRET_KEY` to `1x0000000000000000000000000000000AA`.
3. Check that opening the `/exec` URL in a browser returns `{"result":"ok",...}`.
4. Serve in production mode (`JEKYLL_ENV=production bundle exec rawfeed serve`) to check the Content Security Policy
   too, then open `/contact/`.
5. Revert the `_data/screen/head.yml` changes when you are done.

For the full setup, see [Contact form](../user-guide/09-contact-form.md).

## Test with the starter

To check a theme change in a real site, serve the starter with your working tree. Use an absolute path for
`RAWFEED_DEV_PATH`:

```sh
cd ../rawfeed-jekyll-starter
export RAWFEED_DEV_PATH="$(realpath ../rawfeed-jekyll)"
bundle install
bundle exec rawfeed serve
```

The starter's `Gemfile` falls back to `gem "rawfeed", "~> 2.0.0"` when `RAWFEED_DEV_PATH` is not set. Without the
variable, the starter installs the published 2.x gem, not the working tree you want to test, so always set the variable
for this check.

## Test `rawfeed new`

To check the site generator, create a site in a temporary folder and build it with your working tree:

```sh
site_dir="$(mktemp -d)/test-site"
bundle exec rawfeed new "$site_dir" --force
cd "$site_dir"
cat > Gemfile <<'EOF'
source "https://rubygems.org"
gem "rawfeed", path: "/absolute/path/to/rawfeed-jekyll"
EOF
rm -f Gemfile.lock
bundle install
bundle exec rawfeed build
```

Replace `/absolute/path/to/rawfeed-jekyll` with the absolute path of your checkout. The CI job runs the same steps
(see [Testing](03-testing.md#reproducing-ci-locally)).

## Files the build rewrites

On every `build` and `serve`, the author generator (`lib/rawfeed/content/author.rb`) rewrites the `author:` line in:

- `index.md`
- `blog/index.md`
- `blog/tags/index.md`
- `pixels/index.md`

The value comes from `author` in `_data/generic.yml`. In this repository the values already match, so a build normally
makes no change. If you change the author, edit `_data/generic.yml` and expect these four files to change on the next
build. Review them with `git status` before you commit.
