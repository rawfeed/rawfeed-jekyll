<!-- markdownlint-disable MD033 -->
<!-- markdownlint-disable MD041 -->

<div align="center">
  <img src="https://raw.githubusercontent.com/rawfeed/rawfeed-brand/refs/heads/main/SVG/rawfeed-mark.svg" alt="RAWFeed" width="120">
  <br>
  <strong>Jekyll</strong>
  <br><br>
  <sub>A minimalist Jekyll theme, site framework, and CLI for blogs and personal sites.</sub>
  <br><br>
  <a href="https://badge.fury.io/rb/rawfeed"><img src="https://badge.fury.io/rb/rawfeed.svg?icon=si%3Arubygems" alt="Gem Version" height="18"></a>
  <a href="https://github.com/rawfeed/rawfeed-jekyll/actions/workflows/ci.yml"><img src="https://github.com/rawfeed/rawfeed-jekyll/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
  <a href="https://rubygems.org/gems/rawfeed"><img src="https://img.shields.io/gem/dt/rawfeed?label=downloads" alt="RubyGems downloads"></a>
  <a href="https://www.ruby-lang.org/"><img src="https://img.shields.io/badge/Ruby-%3E%3D%203.0-ruby" alt="Ruby 3.0 or newer"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-blue" alt="MIT license"></a>
  <br>
  <a href="https://github.com/rawfeed/rawfeed-jekyll/issues"><img src="https://img.shields.io/github/issues/rawfeed/rawfeed-jekyll" alt="GitHub issues"></a>
  <a href="https://github.com/rawfeed/rawfeed-jekyll/pulls"><img src="https://img.shields.io/github/issues-pr/rawfeed/rawfeed-jekyll" alt="GitHub pull requests"></a>
  <a href="https://www.rubydoc.info/gems/rawfeed"><img src="https://img.shields.io/badge/docs-rubydoc-blue" alt="RubyDoc"></a>
  <br>
  <br>
  <a href="https://rawfeed.github.io/rawfeed-jekyll/docs/">Documentation</a>
</div>

## About

RAWFeed Jekyll is a customizable static site framework and Ruby gem for blogs, personal pages, and portfolios. It combines Jekyll's build workflow with RAWFeed's terminal-inspired home page and content tools. Start with the [starter project](https://github.com/rawfeed/rawfeed-jekyll-starter), or add the gem to an existing Jekyll project.

## Features

- Terminal-style home page with navigation and light/dark themes.
- Blog with search, tags, categories, archive, pagination, reading time, related posts, and feeds.
- Pixels photo gallery, resume, contact form, donate, and license pages.
- Multiple languages, translated interface text, and commands for content translation.
- Markdown helpers for alerts, details, tabs, images, video, charts, and social links.
- `rawfeed` commands to create content, enable or disable sections, build, serve, back up, and check a site.
- SEO metadata, sitemap, robots support, security headers, and optimized image formats.

## Quick start

### Install a site (recommended)

Install curl, Git, Ruby 3.0 or newer, Bundler 2 or newer, Node.js/npm, and ImageMagick (used by production image optimization). Run this in the directory where you want the site created:

```sh
sh -c "$(curl -fsSL https://rawfeed.github.io/install/rawfeed-jekyll.sh)"
cd my-site
npm run serve
```

The installer asks whether to use local Ruby or Docker, then asks for a destination (default: `my-site`). It creates a ready-to-use site without the starter repository's Git history and prepares its dependencies. Open [http://localhost:4000](http://localhost:4000). `npm run serve` starts Jekyll with drafts and LiveReload. To build for production, run `npm run build`; generated files are placed in `_site/`.

To skip the prompts, pass the mode and destination after `--`, for example `sh -c "$(curl -fsSL https://rawfeed.github.io/install/rawfeed-jekyll.sh)" -- --docker my-site`.

Set `url` and `baseurl` in `_config.yml` before publishing. Configure appearance, navigation, integrations, and interface labels in `_data/`. Write posts in `_posts/`, drafts in `_drafts/`, pages in `_pages/`, and gallery entries in `_pixels/`.

### Use the gem in an existing site

Install the gem and generate the starter files in a new directory:

```sh
gem install rawfeed
rawfeed new my-site
cd my-site
bundle install
bundle exec rawfeed serve
```

See [Installation](docs/user-guide/01-installation.md) for Docker setup, the interactive installer, and available options.

## Commands

The starter provides npm shortcuts for the Ruby CLI. Use `npm run rawfeed -- <command>` for the full command set, or `bundle exec rawfeed <command>` in any site with the gem installed.

```sh
npm run create:draft
npm run create:page
npm run rawfeed -- help
npm run build
npm run rawfeed -- doctor
```

Run `npm run rawfeed -- help` or `bundle exec rawfeed help` to see available commands. The [CLI guide](docs/user-guide/02-cli.md) explains arguments and behavior.

## Documentation

- [User guide](docs/user-guide/README.md): installation, commands, configuration, content, and deployment
- [Developer guide](docs/developer-guide/README.md): environment, theme development, tests, and releases
- [Developer setup](DEVELOPMENT.md): concise local setup and project map

The docs are also published at [rawfeed.github.io/rawfeed-jekyll/docs](https://rawfeed.github.io/rawfeed-jekyll/docs/).

## Project resources

- [Contributing](CONTRIBUTING.md)
- [Code of conduct](CODE_OF_CONDUCT.md)
- [Changelog](CHANGELOG.md)
- [Release checklist](RELEASE_CHECKLIST.md)
- [Starter repository](https://github.com/rawfeed/rawfeed-jekyll-starter)

## Contributing

Contributions are welcome. Read [CONTRIBUTING.md](CONTRIBUTING.md) for the contribution workflow, test expectations, and release process.

## License

rawfeed-jekyll is released under the [MIT License](LICENSE).
