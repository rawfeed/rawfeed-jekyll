# Updating and backup

This page covers how to update the theme to a new version, how to keep your data files in step with the new
defaults, how to restore the default pages, and how to create a backup of your site.

## Update the theme

Run `npm run update` from the site root to install the latest stable GitHub release. It also works as `bundle exec rawfeed update`. The updater handles a Jekyll checkout and a site that uses the `rawfeed` gem. For a gem-based site, it updates the literal `rawfeed` version in `Gemfile` and resolves the bundle.

Preview the planned changes with `npm run update -- --dry-run`. The checkout updater handles project runtime files and configuration, while excluding documentation, specs, and Rake tasks. Configuration updates add newly introduced keys while retaining local values and keys removed by the site owner. Code edits are merged where possible. Conflicts in managed project files stop the update before source files are applied. A successful update keeps a backup under `tmp/rawfeed-update-backup-*`, including a `changes.json` manifest of changed paths.

A Jekyll checkout can run `npm run update` directly. To use `bundle exec rawfeed update`, configure the development bundle with `RAWFEED_DEV_PATH` pointing to the checkout. A gem-based site uses the npm command or `bundle exec rawfeed update` with its installed bundle. If an older updater stops on a conflict in documentation or specs, extract the corrected release to a separate directory and run its updater against the existing site. Pass `--base` only when the installed-version archive is unavailable, using a pristine copy of that version:

```sh
ruby lib/rawfeed/command/update.rb --project /path/to/site
```

Pass `--base /path/to/clean-installed-version` only when the installed-version archive is unavailable. It must point to a pristine copy of the installed version. For gem-based sites, the updater stops if the `Gemfile` does not contain exactly one literal `rawfeed` version declaration.

## Check the release notes

Before you update, read what changed:

- Releases and the version notes: <https://github.com/rawfeed/rawfeed-jekyll/releases>
- The changelog in the theme repository (`CHANGELOG.md`), which lists the changes by version.

Look for changes to `_data/` files, to the CSP, to commands and to the layout names. Those are the places where
your site may need an edit.

## Compare your data files with the new defaults

The automatic updater adds newly introduced keys in `_data/` files and preserves your configured values. Use this manual comparison when you want to review or apply data changes yourself, or when a version change cannot be handled automatically:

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

# Add another folder and a file
npm run backup -- -a notes -a package.json

# Both at once
npm run backup -- -d ~/backups -a notes
```

A path that does not exist is reported with a warning, and the backup is still created.

### What is included

By default the backup includes:

| Item | Notes |
|---|---|
| `assets/`, `pub/`, `.vscode/` | Folders |
| `_posts/`, `_drafts/`, `_pages/`, `_pixels/`, `_data/` | Folders with your posts, drafts, pages, pixels and settings, in every language |
| `blog/`, `pixels/` | The blog, tags and pixels pages |
| `_config.yml`, `index.md`, `404.html`, `robots.txt`, `CNAME`, `Gemfile` | Files in the site root |
| `*.sh`, `*.py`, `*.rb`, `*.bat`, `*.ps1` | Scripts in the site root |
| `google*.html` | Google verification files in the site root |

### What is not included

`Gemfile.lock`, `_site/`, `node_modules/` and the cache folders are left out: they can be rebuilt. Add any
other file or folder with `-a`.

## See also

- [Deployment](12-deployment.md) for building the site after an update.
- [Troubleshooting](14-troubleshooting.md) for problems after an update.
