# Developing rawfeed-jekyll

This guide covers the local environment and workflow for changing the theme, Ruby gem, or CLI. For creating and publishing a site, start with the [user guide](docs/user-guide/README.md).

## Install the tools

For local development, install:

- Git 2 or newer.
- Ruby 3.0 or newer and RubyGems 3.0 or newer.
- Bundler 2 or newer (`gem install bundler`).
- ImageMagick if you need to run image optimization or its related specs (`identify -version`).
- Node.js/npm only when working with a starter site, whose npm commands wrap the Ruby CLI.

Docker development needs Git and Docker with Compose v2; the container includes Ruby and ImageMagick.

Check your tools, clone the repository, point Bundler at this checkout, and install dependencies:

```sh
ruby --version
gem --version
bundle --version
git clone https://github.com/rawfeed/rawfeed-jekyll.git
cd rawfeed-jekyll
export RAWFEED_DEV_PATH="$PWD"
bundle install
```

Set `RAWFEED_DEV_PATH` before running Bundler commands. The `Gemfile` uses that path to load the working copy of the `rawfeed` gem. Without it, Bundler can resolve the published gem and ignore changes to local Ruby code. Keep the tracked `Gemfile.lock` using its local path source; if a bundle operation changes that source, restore the lockfile and run `bundle install` with the variable set.

The repository configures Bundler to keep installed gems under `.bundle-cache/`, which is ignored by Git.

## Run the site and CLI

The repository is itself a sample Jekyll site using the theme files in the checkout. Start it with:

```sh
bundle exec rawfeed serve --livereload --drafts
```

Open [http://localhost:4000](http://localhost:4000). Drafts are in `_drafts/`; omit `--drafts` when you do not want them included in the preview.

Useful commands:

| Command | What it does |
| --- | --- |
| `bundle exec rawfeed serve --livereload` | Runs the development server with live reload |
| `bundle exec rawfeed build` | Builds the site into `_site/` |
| `bundle exec rawfeed minify` | Optimizes the existing `_site/`; needs ImageMagick |
| `bundle exec rawfeed doctor` | Checks site configuration and generated output |
| `bundle exec rspec` | Runs the Ruby specs |
| `gem build rawfeed.gemspec` | Builds the Ruby gem package |

For production-only behavior, build with `JEKYLL_ENV=production`. The separate `minify` command operates on `_site/`; run it after building. See the [running the theme guide](docs/developer-guide/02-running-the-theme.md) for deployment-mode details and side effects.

## Configure and preview changes

| Path | Purpose |
| --- | --- |
| `_config.yml` | Site URL, base path, collections, plugins, permalinks, and Markdown settings |
| `_data/generic.yml` | Author and shared site identity values |
| `_data/screen/` | Interface labels, navigation, appearance, and integration settings |
| `_posts/`, `_drafts/`, `_pages/`, `_pixels/` | Sample posts, drafts, pages, and gallery content |
| `_layouts/`, `_includes/`, `_sass/`, `assets/` | Theme templates, Liquid helpers, styles, scripts, and assets |
| `lib/rawfeed/`, `exe/rawfeed` | Gem implementation, Jekyll plugins, build tools, and CLI |
| `spec/` | RSpec tests |

This repository is both the theme source and a sample site. Jekyll reads the root layouts, includes, Sass, assets, and data directly, so those edits appear in the local preview. Ruby code under `lib/` is loaded from the gem path selected by Bundler; this is why `RAWFEED_DEV_PATH` must be set.

Many CLI commands modify site files. Review `git status` and `git diff` after trying generators or configuration changes. For isolated experiments, copy the repository to a temporary directory. The author generator also updates the `author:` field in the home, blog index, tag index, and pixels index from `_data/generic.yml` during build and serve.

## Test a starter site with the working gem

To check that a change works in a separate starter, point it to this checkout:

```sh
cd ../rawfeed-jekyll-starter
export RAWFEED_DEV_PATH="$(realpath ../rawfeed-jekyll)"
bundle install
bundle exec rawfeed serve
```

This ensures the starter runs the local gem code rather than the published RubyGems version. The [theme development guide](docs/developer-guide/02-running-the-theme.md) also documents testing `rawfeed new` and using Docker.

## Project references

- [Development environment](docs/developer-guide/01-environment.md)
- [Running the theme locally](docs/developer-guide/02-running-the-theme.md)
- [Testing](docs/developer-guide/03-testing.md)
- [Project structure and gem packaging](docs/developer-guide/04-project-structure.md)
- [Contributing](CONTRIBUTING.md)

The repository and sites created with `rawfeed new` provide npm shortcuts for the Ruby CLI.
After setting `RAWFEED_DEV_PATH` for local development, use `npm run build`, `npm run preview`,
or `npm run rawfeed -- doctor --all`. Production builds require ImageMagick and optimize the
configured destination. Use `bundle exec jekyll build` for direct access to the Jekyll compiler.
