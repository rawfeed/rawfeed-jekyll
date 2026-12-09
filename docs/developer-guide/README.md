# Developer guide

This guide is for people who change rawfeed-jekyll itself: the theme (layouts, includes, Sass, JavaScript and data
files), the `rawfeed` gem (the CLI and the Jekyll plugins), or these docs. If you only want to build a site, read the
[user guide](../user-guide/README.md) instead.

## Pages

- [Development environment](01-environment.md): Ruby, Bundler, `RAWFEED_DEV_PATH`, Docker and Dev Containers.
- [Running the theme locally](02-running-the-theme.md): run the repository as a site and test it with the starter.
- [Testing](03-testing.md): RSpec, the known side effects of the test suite, and how to reproduce CI locally.
- [Project structure](04-project-structure.md): where the Ruby code, templates and assets live, and how the gem is packaged.
- [Writing documentation](05-documentation.md): conventions for these docs and how they are published.
- [Releasing](06-release.md): versioning, changelog generation and the CI release job.

## Quick start

Clone the repository, point Bundler at the working tree, and run the site and the tests:

```sh
git clone https://github.com/rawfeed/rawfeed-jekyll.git
cd rawfeed-jekyll
export RAWFEED_DEV_PATH="$PWD"
bundle install
bundle exec rawfeed serve
bundle exec rspec
```

`RAWFEED_DEV_PATH` makes the `Gemfile` load the `rawfeed` gem from your working tree instead of RubyGems. Set it in
every shell where you run `bundle` commands, or use direnv as described in [Development environment](01-environment.md#direnv).

Note that `bundle exec rspec` can change `_config.yml` and `Gemfile.lock`. Check `git status` after running the tests
(see [Known side effects](03-testing.md#known-side-effects)).
