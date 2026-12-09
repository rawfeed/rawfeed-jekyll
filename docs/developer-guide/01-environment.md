# Development environment

This page sets up a machine for working on rawfeed-jekyll, either directly on your system or inside Docker.

## Requirements

| Tool | Version | Used for |
|---|---|---|
| Git | 2.x | Cloning, and gem packaging (`git ls-files` decides which files go into the gem) |
| Ruby | 3.0 or newer (CI uses 3.4) | Running the CLI, Jekyll and the specs |
| RubyGems | 3.0 or newer | Installing gems |
| Bundler | 2.0 or newer | Installing the `Gemfile` dependencies |
| Node.js and npm | current LTS | Only for the starter's npm scripts, which wrap the Ruby CLI |
| ImageMagick | any recent version | `rawfeed minify` (images) and the minify checks; verify with `identify -version` |

Optional tools: `git-cliff` (changelog generation, see [Releasing](06-release.md)), `ruby-lsp` and `rubocop` (editor
support and linting), and `direnv`. Docker needs only Git and Docker with Compose v2 (see [Docker](#docker)).

## Install Ruby and tools

### Arch Linux

```sh
sudo pacman -S ruby ruby-lsp rubocop git-cliff imagemagick
gem install bundler
```

### Fedora

```sh
sudo dnf install ruby ruby-devel rubygems git-cliff ImageMagick
gem install bundler ruby-lsp rubocop
```

`ruby-lsp` and `rubocop` are not packaged for Fedora, so install them with `gem install`.

### macOS and other systems

Install Ruby 3.0 or newer with your package manager or a version manager (such as rbenv, asdf or mise), then install
Bundler with `gem install bundler`. Also install ImageMagick if you want to run `rawfeed minify`.

Check the versions:

```sh
ruby --version
bundle --version
identify -version
```

## Clone the repository

```sh
git clone https://github.com/rawfeed/rawfeed-jekyll.git
cd rawfeed-jekyll
```

### RAWFEED_DEV_PATH

The theme's `Gemfile` decides where the `rawfeed` gem comes from:

```ruby
if ENV["RAWFEED_DEV_PATH"] && File.directory?(ENV["RAWFEED_DEV_PATH"])
  gem "rawfeed", path: ENV["RAWFEED_DEV_PATH"]
else
  gem "rawfeed", "~> 1.0.3"
end
```

- **With `RAWFEED_DEV_PATH` set** to the repository root, Bundler uses your working tree. `Gemfile.lock` then contains a
  `PATH` entry with `remote: .`. Your changes to `lib/` take effect immediately.
- **Without it**, Bundler resolves the published `rawfeed` gem from RubyGems. Bundler rewrites `Gemfile.lock`, replacing
  the `PATH` entry with a `GEM` entry, and your `lib/` changes are not used.

Set the variable before any `bundle` command:

```sh
export RAWFEED_DEV_PATH="$PWD"
bundle install
```

`Gemfile.lock` is tracked in this repository, and it should keep the `PATH` form. Do not commit a `Gemfile.lock` that
has a `GEM` entry for `rawfeed` produced by a run without the variable. If that happens, run
`git checkout -- Gemfile.lock` and set the variable again.

### direnv

If you use [direnv](https://direnv.net/), create a git-ignored `.envrc` file in the repository root:

```sh
export RAWFEED_DEV_PATH="$PWD"
```

Then allow it once with `direnv allow`. The variable is set automatically whenever you enter the directory.

## Install gems

```sh
bundle install
```

The repository's `.bundle/config` (tracked) sets:

```yaml
BUNDLE_PATH: ".bundle-cache/bundle"
BUNDLE_DISABLE_SHARED_GEMS: "true"
```

So gems are installed inside the repository, under `.bundle-cache/`, and not in your system gem directory. The folder
is git-ignored. To remove the gems, delete `.bundle-cache/`.

## Editor setup

### VS Code

Install the [Ruby LSP extension](https://marketplace.visualstudio.com/items?itemName=Shopify.ruby-lsp)
(`Shopify.ruby-lsp`). Add this to your workspace or user `settings.json`:

```json
{
  "rubyLsp.rubyVersionManager": {
    "identifier": "none"
  }
}
```

Use `"none"` when Ruby is installed system-wide, as in the Arch and Fedora steps above. The repository's
`.vscode/extensions.json` lists more recommended extensions.

## Docker

Docker lets you work without installing Ruby. You need Docker 24 or newer with Compose v2.

```sh
git clone https://github.com/rawfeed/rawfeed-jekyll.git
cd rawfeed-jekyll
docker compose up
```

The site is served on `http://localhost:4000` and LiveReload listens on port `35729`. Changes are picked up without
restarting the container.

Rebuild the image after you change `Gemfile` or `rawfeed.gemspec`:

```sh
docker compose up --build
```

Run commands in the container without opening a shell:

```sh
docker compose run --rm rawfeed bundle exec rspec
docker compose run --rm rawfeed gem build rawfeed.gemspec
docker compose run --rm rawfeed bash
```

Stop the containers, and optionally remove the gem cache volume:

```sh
docker compose down
docker compose down -v
```

The `Dockerfile` uses `ruby:3.4-slim`, installs ImageMagick and WebP, and sets `RAWFEED_DEV_PATH=/srv/jekyll`, so the
container always uses the mounted working tree.

## Dev Container

The repository includes `.devcontainer/devcontainer.json`, which uses the `rawfeed` service from `docker-compose.yml`.

1. Open the repository in VS Code.
2. Run **Dev Containers: Reopen in Container** from the command palette.
3. In the container terminal, run the commands as usual:

   ```sh
   bundle exec rspec
   bundle exec rawfeed serve --host 0.0.0.0 --livereload
   ```

Ports 4000 and 35729 are forwarded to your host. After you change `Gemfile`, `rawfeed.gemspec` or
`.devcontainer/devcontainer.json`, run **Dev Containers: Rebuild Container**.

## Next steps

- [Running the theme locally](02-running-the-theme.md)
- [Testing](03-testing.md)
