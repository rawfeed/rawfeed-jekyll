# Testing

The test suite uses RSpec. Some tests run real commands, so read [Known side effects](#known-side-effects) before you
run them in a working tree with changes you care about.

## Run the specs

Set `RAWFEED_DEV_PATH` first so that Bundler uses your working tree (see
[RAWFEED_DEV_PATH](01-environment.md#rawfeed_dev_path)):

```sh
export RAWFEED_DEV_PATH="$PWD"
bundle exec rspec
```

Equivalent commands:

```sh
bundle exec rake          # default task, runs the specs
bundle exec rake spec     # same as above
```

The `.rspec` file sets `--format documentation`, so each example prints a line. The suite has 285 examples.

## Spec files

| File | Covers |
|---|---|
| `spec/rawfeed_spec.rb` | The version constant and that the library loads without errors |
| `spec/cli_spec.rb` | CLI routing: each command is passed to the right class or module (with stubs), unknown namespaces and tasks print a message, and no arguments exits with status 1 |
| `spec/utils_spec.rb` | `Rawfeed::Utils`: slug generation, date formatting (including the `date` environment override), confirmation prompts, new-content metadata, and directory creation |
| `spec/installer_spec.rb` | `Rawfeed::Installer`: locating the gem root and copying template files to a destination |
| `spec/command/backup_spec.rb` | `Rawfeed::Backup`: error exits (run outside a site, missing destination) and parsing of `-d`, `--destination` and `--append` |
| `spec/command/tools_spec.rb` | `Rawfeed::Tools`, including the `install` command |
| `spec/spec_helper.rb` | Shared setup: loads `lib/rawfeed`, sets RSpec options (no monkey patching, verified partial doubles) |
| `spec/build_spec.rb` | Minifier: `<script>`, `<style>`, `<pre>` and `<textarea>` content is kept intact; UTF-8 files are read and written as UTF-8 |
| `spec/content_spec.rb` | Generators: titles are escaped in the YAML front matter; author substitution does not expand `\\1` |
| `spec/layout_spec.rb` | Front-matter edits: CRLF line endings, inline comments, missing keys stop with an error, `_config.yml.bak` is written once, and a column-0 comment inside a section |
| `spec/safety_spec.rb` | Path and input safety: backup refuses paths outside the project, installer refuses the gem's own folder, `--force` does not delete into the theme |
| `spec/support/theme_site.rb` | Helper: builds a fixture site with the real theme into a temporary folder (the theme is symlinked, nothing is written in the repository) |
| `spec/post_seo_spec.rb` | `dt-modified` and `dateModified` from `update_date`; the page title keeps its case |
| `spec/blog_texts_spec.rb` | Blog texts come from `blog.yml`, with the English defaults and per-language overrides |
| `spec/focus_style_spec.rb` | The compiled CSS shows a `:focus-visible` ring and has no `outline: 0 !important` |
| `spec/robots_spec.rb` | `robots.txt`: `Sitemap:` from `url`/`baseurl`, no asset or feed blocks |
| `spec/picture_rewriter_spec.rb` | `rawfeed minify`: `<img>` with AVIF/WebP copies becomes `<picture>`; everything else is untouched |
| `spec/accessibility_spec.rb` | Skip link, landmarks and labels, system theme rule, reduced motion, Giscus theme attributes |
| `spec/image_include_spec.rb` | `markdown/image` loading, decoding, size and priority attributes; hints on theme images |
| `spec/search_index_spec.rb` | `blog_search.json` fields, optional text, Fuse weights, language filter |
| `spec/markdown_helpers_spec.rb` | `alert`, `chart`, `details`/`tabs`, `video`, `socials`, `image`, `datelang`, and the `with_class` and `reading_time` filters |
| `spec/archive_related_spec.rb` | Year archive, category page, related-post order, tag page pagination |
| `spec/archive_menu_spec.rb` | Archive and categories links sit in the weblog submenu, not the main menu; no bullets in their lists; not built when the blog is off |
| `spec/content_features_spec.rb` | GitHub alerts, heading anchors, print styles (all opt-in) |
| `spec/feeds_spec.rb` | JSON Feed and per-tag and per-language feeds |
| `spec/analytics_spec.rb` | Plausible, Umami, GoatCounter, Google Analytics through the loader, CSP hosts, host validation, consent banner |
| `spec/command/doctor_headers_spec.rb` | `rawfeed doctor` checks and `rawfeed headers` output |
| `spec/fonts_icons_spec.rb` | No external font/icon hosts, only the chosen font family is linked, font files and licenses exist, `fa-*` icon classes exist |

## Lessons from the audit (what the specs now guard against)

- **`exit` inside a spec stops the whole run.** RSpec does not catch `SystemExit` from `exit 1`. Before the fix,
  `spec/cli_spec.rb` stopped after 27 of 34 examples with status 1 and no failure report, so the other examples never
  ran. Any example that reaches a CLI error path must expect the exit:
  `expect { ... }.to raise_error(SystemExit) { |e| expect(e.status).to eq(1) }`.
- **`exit!` skips `at_exit` and cannot be caught.** The Ctrl+C handlers use it on purpose. Do not call such code in an
  example without stubbing it.
- **Per-process memo state leaks between examples.** `Rawfeed::Layout` writes `_config.yml.bak` once per process
  (`@backup_written`). The layout spec resets that memo in `before`.
- **Check the example count.** After a change, compare `bundle exec rspec` with `bundle exec rspec --dry-run`. Both must
  report the same number of examples; a gap means the run stopped early.
- **Gem dependencies must be requirable by gem name.** Jekyll requires every runtime dependency of the theme by its
  gem name. `rubyzip` is therefore declared in the site `Gemfile` with `require: "zip"`, not in the gemspec.

## Known side effects

Two tests change files in the repository while the suite runs. Neither one warns you about it.

1. **`_config.yml` and `_config.yml.bak`.** The `pixels:enable` and `pixels:disable` examples in `spec/cli_spec.rb`
   do not stub `Rawfeed::Layout.change_yml`, so the real method runs. It sets the `_pixels` defaults to
   `published: false` (or `true`) in `_config.yml`, and it writes `_config.yml.bak`.
2. **`Gemfile.lock`.** The "install" example in `spec/command/tools_spec.rb` stubs `Kernel.system`, but
   `Tools.install` calls `system` directly, so a real `bundle install` runs. If `RAWFEED_DEV_PATH` is not set, Bundler
   rewrites `Gemfile.lock` to use the published gem.

To avoid the second side effect, always set `RAWFEED_DEV_PATH` before you run the specs.

After every run, check the working tree:

```sh
git status
```

To restore the two tracked files:

```sh
git checkout -- _config.yml Gemfile.lock
```

This command discards any uncommitted edits to those two files, so save your own changes first. Remove the backup file
if it was created: `rm -f _config.yml.bak`.

## Reproducing CI locally

The `test` job in `.github/workflows/ci.yml` runs on Ruby 3.0, 3.1, 3.2, 3.3 and 3.4 (the gemspec requires
`>= 3.0`) with `RAWFEED_DEV_PATH` set to the workspace. `Gemfile.lock` is only used on 3.4; older versions resolve
their own gems. The 3.4 run also checks the links and images of the built site with
[html-proofer](https://github.com/gjtorikian/html-proofer). The `accessibility` job builds the site in production mode
and runs [Lighthouse CI](https://github.com/GoogleChrome/lighthouse-ci) with `.lighthouserc.json`: accessibility below
0.9 fails the job, SEO and best practices only warn. The `release` job still waits only for `test`. To run the same
checks locally:

```sh
export RAWFEED_DEV_PATH="$PWD"
bundle install
ruby -c lib/rawfeed.rb
bundle exec ruby -Ilib -e 'require "rawfeed"; puts "rawfeed v#{Rawfeed::VERSION} loaded"'
bundle exec rspec
bundle exec rawfeed build --destination .site_build
gem build rawfeed.gemspec
gem install html-proofer --no-document     # once
htmlproofer .site_build --disable-external --allow-missing-href
```

For Lighthouse (needs Chrome): `JEKYLL_ENV=production bundle exec rawfeed build --destination .site_build`, then
`npx @lhci/cli@0.14.0 autorun --config=.lighthouserc.json`. Reports go to `.lighthouseci/` (git-ignored).

`gem build` writes `rawfeed-<version>.gem` to the repository root, and `--destination .site_build` writes the build to a
git-ignored folder. Delete the package with `rm -f rawfeed-*.gem` when you are done.

CI also runs two smoke tests, which you can copy from the workflow:

- **Backup:** creates a small site in a temporary folder, runs `Rawfeed::Backup.site` with `-d`, and checks that a
  `backup-*.zip` file exists.
- **`rawfeed new`:** runs `bundle exec rawfeed new <folder> --force`, writes a `Gemfile` that uses
  `path: "<workspace>"`, removes `Gemfile.lock`, runs `bundle config set frozen false`, and runs `bundle exec rawfeed build`.

## Manual test checklist

Run the checks below in a local or production-mode build before you merge a change that affects the theme. The unit
tests do not cover visual behavior.

- [ ] Home terminal: `help`, `about`, `socials`, `date` and `clear` work, and Esc clears the output.
- [ ] Light and dark toggle switches the theme, and the choice is kept after a page reload.
- [ ] Blog search finds posts by title and tag, and Esc closes the results.
- [ ] Tag pages (`/blog/tags/` and `/blog/tags/<tag>/`) list the right posts.
- [ ] Blog pagination works at `/blog/page/2/` (after enabling pagination).
- [ ] Drafts show the "[ this is a draft ]" badge with `--drafts` and are absent from a production build.
- [ ] Pixels grid shows the image overlay with the date and the first 50 characters of the description.
- [ ] Resume prints correctly with the browser's print preview.
- [ ] Donate page: the copy button copies the address, and the QR code opens in a modal.
- [ ] Contact page shows the setup tutorial when the captcha is not configured, and the form when it is.
- [ ] Production build has no Content Security Policy errors in the browser console.
- [ ] The 404 page renders.
- [ ] `rawfeed minify` runs on `_site` and the minified pages still work.

## Testing a production build

Production-only features (CSP, comments and Google Analytics) are enabled with `JEKYLL_ENV=production`:

```sh
export RAWFEED_DEV_PATH="$PWD"
JEKYLL_ENV=production bundle exec rawfeed serve
```

Or build and minify, then inspect `_site/`:

```sh
JEKYLL_ENV=production bundle exec rawfeed build
bundle exec rawfeed minify
```

Then check the following:

- **CSP.** Open the browser developer tools and the Console tab, then reload a page. Messages that start with
  `Refused to` mean the Content Security Policy blocked a resource. Add the origin to `head.csp` in
  `_data/screen/head.yml` if the resource is needed.
- **Comments.** Comments appear only in production, and only on posts where `comments` is not `false` and a provider
  is configured in `_data/screen/blog.yml`.
- **Analytics.** The Google Analytics script loads only when `head.google.analytics.enable` is `true` and an `id` is set.
  Check the Network tab for requests to `googletagmanager.com` and `google-analytics.com`.
