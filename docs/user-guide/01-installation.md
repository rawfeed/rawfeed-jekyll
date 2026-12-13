# Installation

This page shows how to create a new rawfeed site and run it on your computer. You can run the site
directly with Ruby and Node.js (local mode) or inside Docker.

## Requirements

Check the tools you need for the mode you choose.

| Required      | Version     | How to verify          | How to install                                                        |
| ------------- | ----------- | ---------------------- | --------------------------------------------------------------------- |
| Git           | >= 2        | `git --version`        | [git-scm.com](http://git-scm.com/)                                     |
| Ruby          | >= 3.0.0    | `ruby -v`              | [ruby-lang.org](https://www.ruby-lang.org)                             |
| RubyGems      | >= 3.0      | `gem -v`               | Included with Ruby                                                    |
| Bundler       | >= 2.0      | `bundler -v`           | `gem install bundler`                                                 |
| Node.js / npm | Current LTS | `node -v` / `npm -v`   | [nodejs.org](https://nodejs.org)                                       |
| ImageMagick   | Current     | `identify -version`    | [imagemagick.org](https://imagemagick.org) (needed for image minification) |
| Docker        | Current     | `docker --version`     | [docker.com](https://www.docker.com) (with Compose; Docker mode only)  |

Docker mode needs only Git and Docker with Compose. Ruby, Bundler, Node.js and ImageMagick run inside the
container.

> ImageMagick is used by `rawfeed minify` to optimize the images in `_site/` during a production build.
> Local development works without it, but the minify step exits with an install hint when it is missing.

## Option 1: One-line interactive installer (recommended)

Run this command in the folder where you want the site to be created:

```sh
sh -c "$(curl -fsSL https://rawfeed.github.io/rawfeed-jekyll/setup.sh)"
```

The script asks two questions:

1. **Mode**: `[1] Local` or `[2] Docker`.
2. **Site name**: the folder name for your site. The default is `my-site`. Spaces are replaced with `-`.

It then:

- checks the prerequisites for the chosen mode (local: Ruby >= 3.0, `gem`, `node`, `npm`, ImageMagick,
  installing Bundler if it is missing; Docker: `docker` and `docker compose`);
- clones the starter project with `--depth=1` and removes its `.git` folder, so your site starts without the starter's Git history;
- runs `npm install` (local mode) or `docker compose build` (Docker mode).

When it finishes, it prints the next step: `npm run serve` for local mode, or `docker compose up` for
Docker mode. The script stops if the target folder already exists.

To skip the questions, pass the mode and destination after `--`:

```sh
sh -c "$(curl -fsSL https://rawfeed.github.io/install/rawfeed-jekyll.sh)" -- --local my-site
sh -c "$(curl -fsSL https://rawfeed.github.io/install/rawfeed-jekyll.sh)" -- --docker my-site
```

## Option 2: Manual installation (local)

Clone the starter, remove its Git history, and install the dependencies:

```sh
git clone --depth=1 https://github.com/rawfeed/rawfeed-jekyll-starter.git "my-site"
cd my-site
rm -rf .git
npm install        # runs `bundle install`
npm run serve      # http://localhost:4000
```

`npm install` runs `bundle install` for you through the `install` script of the starter's `package.json`.
The starter's npm scripts are thin wrappers around the Ruby CLI. See [CLI](02-cli.md) for the commands.

## Option 3: Manual installation (Docker)

Clone the starter the same way, then build and start the container:

```sh
git clone --depth=1 https://github.com/rawfeed/rawfeed-jekyll-starter.git "my-site"
cd my-site
rm -rf .git
docker compose up --build
```

The Compose service is named `jekyll`. Dependencies (Bundler gems and npm packages) are installed during the
Docker build. If you add gems or packages later, rebuild the image.

### Useful Docker commands

```sh
# Run a one-off command (for example, create a draft post)
docker compose run --rm jekyll npm run create:draft

# Build the site without serving it
docker compose run --rm jekyll npm run build

# Rebuild the image after adding gems or packages
docker compose build

# Stop the containers
docker compose down

# Full reset: remove volumes and rebuild from scratch
docker compose down -v && docker compose up --build
```

## Option 4: Alternative with the `rawfeed` gem

If you do not want the starter project, install the gem and let it create the site files:

```sh
gem install rawfeed
rawfeed new my-site
cd my-site
bundle install
bundle exec rawfeed serve
```

`rawfeed new <path>` copies the default files from the gem into `<path>`: the `Gemfile`, `_config.yml`,
`index.md`, `404.html`, `.gitignore`, `.editorconfig`, `robots.txt`, the `_data`, `_posts`, `_pages`,
`_pixels`, `blog`, `pixels` folders and the default images in `assets/images`.

- Use `.` as the path to create the site in the current folder.
- Add `--force` to create the site in a folder that is not empty.

> The starter project has no `assets/` folder. Its default images (avatars, favicon, donate icons) come from
> the gem.

## First run

Start the development server:

```sh
npm run serve          # starter project
bundle exec rawfeed serve   # gem-based site
```

Open [http://localhost:4000](http://localhost:4000) in your browser. The site includes sample posts,
pages and a home page, so you can see the theme working before you change anything.

`npm run serve` also shows draft posts (`--drafts`) and enables LiveReload, so the browser refreshes when you
save a file. Stop the server with `Ctrl+C`.

## Where to go next

- [Command line (CLI)](02-cli.md): all `rawfeed` commands and the files they change.
- [Configuration](03-configuration.md): `_config.yml` and the files under `_data/`.
- [Writing content](04-writing-content.md): posts, drafts, pages and pixels.
