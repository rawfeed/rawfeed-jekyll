# Installation

This page shows how to create a new rawfeed site and run it on your computer. You can run the site
directly with Ruby and Node.js (local mode) or inside Docker.

## Requirements

Check the tools you need for the mode you choose.

| Required      | Version     | How to verify          | How to install                                                        |
| ------------- | ----------- | ---------------------- | --------------------------------------------------------------------- |
| `curl` and `tar` | Current | `command -v curl` / `command -v tar` | Included with most Linux and macOS systems |
| `jq` | Current | `jq --version` | Optional when pinning a version with `-v` |
| Ruby          | >= 3.0.0    | `ruby -v`              | [ruby-lang.org](https://www.ruby-lang.org)                             |
| RubyGems      | >= 3.0      | `gem -v`               | Included with Ruby                                                    |
| Bundler       | >= 2.0      | `bundler -v`           | `gem install bundler`                                                 |
| Node.js / npm | Current LTS | `node -v` / `npm -v`   | [nodejs.org](https://nodejs.org)                                       |
| ImageMagick   | Current     | `identify -version`    | [imagemagick.org](https://imagemagick.org) (needed for image minification) |
| Docker        | Current     | `docker --version`     | [docker.com](https://www.docker.com) (with Compose; Docker mode only)  |

Docker mode needs Docker with Compose, `curl` and `tar`. It also needs `jq` to detect the latest tag unless you pin a version with `-v`. Ruby, Bundler, Node.js and ImageMagick run inside the container.

> ImageMagick is used by `rawfeed minify` to optimize the images in `_site/` during a production build.
> Local development works without it, but the minify step exits with an install hint when it is missing.

## Install a site

Run the installer from the directory where you want the site created:

```sh
sh -c "$(curl -fsSL https://rawfeed.github.io/install/rawfeed-jekyll.sh)"
```

The installer asks whether to run the site locally or with Docker, then asks for the destination directory. The default is `my-site`. It checks the selected mode's requirements, creates the site without the starter repository's Git history, and installs dependencies. The destination must not already exist.

The installer extracts a pinned snapshot of `rawfeed-jekyll-starter` and installs a tagged `rawfeed-jekyll` release. It pins the gem version in the project, which must be 2.0.1 or newer, and adds the `npm run update` script. By default, the installer uses `jq` to select the highest numeric stable `x.y.z` release. To pin a version and skip that lookup, pass `-v 2.0.1` or `-v v2.0.1`. The installer uses the canonical `v2.0.1` tag. To choose the mode without a prompt, pass `--local` or `--docker`. You can also pass a destination without a mode and choose the mode interactively:

```sh
sh -c "$(curl -fsSL https://rawfeed.github.io/install/rawfeed-jekyll.sh)" -- --local -v 2.0.1 my-site
```

When the installer finishes, enter the project directory and run the command for the selected mode:

```sh
cd my-site
npm run serve
```

For Docker mode, run `docker compose up` instead of `npm run serve`. The site is available at `http://localhost:4000`.

For update and backup instructions, see [Updating and backup](13-updating-and-backup.md).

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
