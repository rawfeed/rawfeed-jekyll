# rawfeed-jekyll documentation

rawfeed-jekyll is a Jekyll theme and a command line tool, distributed as the `rawfeed` Ruby gem. The theme gives you a
terminal-style site with a blog, pixels, a resume, a donate page and a contact form. The CLI creates content, toggles
features and builds the site. Most people start from the
[rawfeed-jekyll-starter](https://github.com/rawfeed/rawfeed-jekyll-starter) repository, which is a ready-to-run site
that already uses the theme.

## User guide

For people who build and publish a site with rawfeed.

- [Installation](user-guide/01-installation.md): install the starter or the gem and start a local server.
- [Command line (CLI)](user-guide/02-cli.md): every `rawfeed` command and its `npm run` equivalent.
- [Configuration](user-guide/03-configuration.md): `_config.yml` and the `_data/` files that control the site.
- [Writing content](user-guide/04-writing-content.md): posts, drafts, pages and pixels, with their front matter.
- [Markdown helpers](user-guide/05-markdown-helpers.md): alerts, details, tabs, images, videos, charts and dates.
- [Home and navigation](user-guide/06-home-and-navigation.md): the terminal home, the menu and the light/dark theme.
- [Blog](user-guide/07-blog.md): search, tags, pagination, reading time, related posts and comments.
- [Appearance](user-guide/08-appearance.md): colors, fonts, avatar, favicon and custom CSS.
- [Contact form](user-guide/09-contact-form.md): captcha providers and the Google Apps Script backend.
- [Resume and donate pages](user-guide/10-resume-and-donate.md): the resume and donate pages and their data files.
- [SEO, security and analytics](user-guide/11-seo-security-analytics.md): meta tags, CSP, Analytics and Search Console.
- [Deployment](user-guide/12-deployment.md): production builds and publishing with GitHub Actions or GitLab CI.
- [Updating and backup](user-guide/13-updating-and-backup.md): upgrade the theme gem and back up your site.
- [Languages](user-guide/15-languages.md): serve the site in several languages.
- [Troubleshooting](user-guide/14-troubleshooting.md): common problems and how to fix them.

The same list, with links relative to the user guide folder, is in the [user guide index](user-guide/README.md).

## Developer guide

For people who change the theme or the gem itself.

- [Developer guide](developer-guide/README.md): who it is for and a quick start.
- [Development environment](developer-guide/01-environment.md): Ruby, Bundler, `RAWFEED_DEV_PATH`, Docker and Dev Containers.
- [Running the theme locally](developer-guide/02-running-the-theme.md): run the repository as a site and test it with the starter.
- [Testing](developer-guide/03-testing.md): RSpec, the known side effects of the test suite, and CI reproduction.
- [Project structure](developer-guide/04-project-structure.md): where the Ruby code, templates and assets live, and how the gem is packaged.
- [Writing documentation](developer-guide/05-documentation.md): conventions for these docs and how they are published.
- [Releasing](developer-guide/06-release.md): versioning, changelog generation and the CI release job.

## Links

- [Theme preview](https://rawfeed.github.io/rawfeed-jekyll/preview/)
- [Repository](https://github.com/rawfeed/rawfeed-jekyll)
- [Starter repository](https://github.com/rawfeed/rawfeed-jekyll-starter)
- [Changelog](https://github.com/rawfeed/rawfeed-jekyll/blob/main/CHANGELOG.md)
- [License](https://github.com/rawfeed/rawfeed-jekyll/blob/main/LICENSE)
