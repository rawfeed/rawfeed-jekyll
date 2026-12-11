# Updating and backup

This page covers how to update the theme to a new version, how to keep your data files in step with the new
defaults, how to restore the default pages, and how to create a backup of your site.

## Update the theme

The theme is a Ruby gem. Your site's `Gemfile` pins the version range:

```ruby
gem "rawfeed", "~> X.Y.Z"
```

1. Read the release notes first (see below).
2. Change the version in the `Gemfile` to the new release, for example `"~> 1.0.4"`.
3. Update the locked version and install it:

   ```sh
   bundle update rawfeed
   ```

4. Rebuild and check the site: `npm run serve` for a preview, then a production build.

In a starter-based site, `npm install` runs `bundle install`, which installs the version range in the `Gemfile`.
If the locked version does not change, run `bundle update rawfeed` as shown above.

> **Note:** the gem version and the `Gemfile` line must match the release you read about. A version that does not
> exist on RubyGems is reported by Bundler, see [Troubleshooting](14-troubleshooting.md#bundler-cannot-find-the-rawfeed-gem-version).

## Check the release notes

Before you update, read what changed:

- Releases and the version notes: <https://github.com/rawfeed/rawfeed-jekyll/releases>
- The changelog in the theme repository (`CHANGELOG.md`), which lists the changes by version.

Look for changes to `_data/` files, to the CSP, to commands and to the layout names. Those are the places where
your site may need an edit.

## Compare your data files with the new defaults

Updates can add keys to the `_data/` files, and a few defaults change between versions. Your files are not
overwritten, so the new keys are missing until you add them. Compare your files with the starter's files:

1. Clone the starter repository to a temporary folder:

   ```sh
   git clone --depth=1 https://github.com/rawfeed/rawfeed-jekyll-starter.git ~/starter-new
   ```

2. Compare the two `_data` folders:

   ```sh
   diff -ru ~/starter-new/_data _data
   ```

3. Copy the new keys you want into your files. Keep your own values (names, links, texts, addresses).

Do not copy the whole starter `_data` folder over your files. That would replace your content with the sample
content.

## Upgrading to 1.2.0

- In `_data/generic.yml`, the language of the root files is now `layout.language.default`. The old `default.lang`
  key is still read when `layout.language.default` is missing, with a deprecation warning. Move it to the new key.
- The `datelang` block is no longer used. Dates follow the language of each page. Remove the block; a warning
  is printed while it is there.
- If your site has several languages, the default language moves from `/en-us/...` to `/...`, and content that
  was shared by all languages now appears only in the default language. Copy and translate it into the
  language folders. See [Languages](15-languages.md).

## Upgrading to 1.4.0

- New commands translate one kind of content each: `blog:translate` (posts), `page:translate` (pages),
  `config:translate` (interface texts) and `pixel:translate` (pixels). `translate` still runs all of them. See
  [Translate with AI](15-languages.md#translate-with-ai).
- `translate --with` still works. `-a` (`--agent`) is the new name, and both are accepted.
- The `index.md` at the root is no longer translated. Write the home page text for each language yourself.
- The default models are light models: `haiku` for Claude Code, the newest Luna model for Codex and a free model
  for OpenCode. To use another model, pass `-m`. List them with `rawfeed -a <tool> -lm`.

## Restore default pages

The `restore:*` commands rewrite a default page in `_pages/` with the theme's current version. They ask before
overwriting the file.

| Command | Page restored |
|---|---|
| `npm run restore:contact` | `_pages/contact.md` |
| `npm run restore:donate` | `_pages/donate.md` |
| `npm run restore:licenses` | `_pages/licenses.md` |
| `npm run restore:resume` | `_pages/resume.md` |

Each command also works as `bundle exec rawfeed restore:<name>`. A restored page has `published: false`, so set it
to `true` to show it again.

`restore:resume` does not change `_data/screen/resume.yml`, so your resume content is kept. The donate and
contact pages read their content from `_data/screen/` as well (see [Resume and donate](10-resume-and-donate.md)
and [Contact form](09-contact-form.md)).

## Back up your site

Create a zip file with your content and settings:

```sh
npm run backup
# or
bundle exec rawfeed backup
```

The archive is written to the `tmp/` folder of your site as `backup-YYYY-MM-DD_HH-MM-SS.zip`. The `tmp/` folder and
`backup-*.zip` files are not published with the site and are listed in `.gitignore`, so they are not committed. Use
`-d` to write the archive somewhere else. The command refuses to run in the theme's own source folder (the one that
contains `rawfeed.gemspec`).

### Options

| Option | Meaning |
|---|---|
| `-d PATH`, `--destination PATH` | Folder where the zip is written. It must exist. Default: the current folder. |
| `-a PATH`, `--append PATH` | Adds a file or folder to the backup. Repeat the option for more paths. Paths are relative to the site root. |

Examples:

```sh
# Write the backup to another folder
npm run backup -- -d ~/backups

# Add the drafts, pixels and blog folders
npm run backup -- -a _drafts -a _pixels -a blog -a pixels

# Both at once
npm run backup -- -d ~/backups -a _drafts -a _pixels
```

A path that does not exist is reported with a warning, and the backup is still created.

### What is included

By default the backup includes:

| Item | Notes |
|---|---|
| `assets/`, `pub/`, `.vscode/` | Folders |
| `_posts/`, `_pages/`, `_data/` | Folders with your posts, pages and settings |
| `_config.yml`, `index.md`, `robots.txt`, `CNAME` | Files in the site root |
| `*.sh`, `*.py`, `*.rb`, `*.bat`, `*.ps1` | Scripts in the site root |
| `google*.html` | Google verification files in the site root |

### What is not included

These are left out by default. Add them with `-a` when you need them:

| Item | Add with |
|---|---|
| `_pixels/` | `-a _pixels` |
| `_drafts/` | `-a _drafts` |
| `blog/` | `-a blog` |
| `pixels/` | `-a pixels` |

Also not included: `Gemfile`, `Gemfile.lock`, `_site/` and the cache folders. They can be rebuilt. Keep your
`Gemfile` in version control.

## See also

- [Deployment](12-deployment.md) for building the site after an update.
- [Troubleshooting](14-troubleshooting.md) for problems after an update.
