# Updating and backup

This page covers how to update the theme to a new version, how to keep your data files in step with the new
defaults, how to restore the default pages, and how to create a backup of your site.

## Update the theme

Update from the site root in this order:

1. Back up your site. For the starter, run `npm run backup`. For a site created from the gem, run `bundle exec rawfeed backup`. The archive is saved in `tmp/backup-<timestamp>.zip` by default.
2. Read the [release notes](https://github.com/rawfeed/rawfeed-jekyll/releases), then preview the changes with `npm run update -- --dry-run`. A gem-based site can use `bundle exec rawfeed update --dry-run`.
3. Apply the update with `npm run update` or `bundle exec rawfeed update`.
4. Build with `npm run build` or `bundle exec rawfeed build`, then start the site with `npm run serve` or `bundle exec rawfeed serve` and inspect it.

In Docker mode, start the service with `docker compose up -d`, then run the same commands through `docker compose exec jekyll`. For example, use `docker compose exec jekyll npm run update -- --dry-run` to preview and `docker compose exec jekyll npm run update` to apply. For a one-off container, run `docker compose run --rm jekyll sh -lc 'bundle install && npm run update -- --dry-run'`, then repeat with `npm run update` to apply.

The updater compares the installed version, the latest stable release and your local files. It adds new configuration keys while keeping your values. A checkout update excludes documentation, specs and Rake tasks. If the preview reports a conflict, it stops before applying changes. Review the listed local edits and resolve them before retrying. The updater also saves changed files under `tmp/rawfeed-update-backup-*` with a `changes.json` list. The separate ZIP backup from step 1 remains in `tmp/backup-<timestamp>.zip`.

### Repair the updater

The installer pins a Jekyll starter snapshot and a `rawfeed-jekyll` release at version 2.0.1 or newer. It adds the `npm run update` script to new sites. If an existing gem-based site has a `Gemfile.lock` resolving `rawfeed` 2.0.1 or newer but lacks the script, run the repair from the site root:

```sh
sh -c "$(curl -fsSL https://rawfeed.github.io/install/rawfeed-jekyll.sh)" -- --repair-updater
```

The site path is optional and defaults to the current directory. For a Docker site, add `--docker` before `--repair-updater`. The repair adds the npm script only when it is missing and the lockfile has a supported gem version. It also repairs the original updater in a v2.0.1 theme checkout. It is safe to repeat and leaves customized or unsupported checkout updaters unchanged.

For a gem older than 2.0.1, use the standalone updater from a rawfeed-jekyll v2.0.2 checkout. Run it with Ruby and point it at the existing site:

```sh
ruby lib/rawfeed/command/update.rb --project /path/to/site
```

For a Docker site, mount the v2.0.2 checkout into a one-off container and set the project path to `/site`:

```sh
docker compose run --rm -v /path/to/rawfeed-jekyll-v2.0.2:/updater jekyll ruby /updater/lib/rawfeed/command/update.rb --project /site
```

If the updater reports a conflict, review the listed files and resolve local edits before retrying. If it cannot download the installed-version archive, pass `--base /path/to/clean-installed-version` to the standalone command. That directory must be a pristine copy of the installed version. For a gem-based site, the updater also requires one literal `rawfeed` version declaration in `Gemfile`.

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

`restore:resume` does not change `_data/screen/resume.yml`, so your resume content is kept. The donate page's
heading and introductory text are in `_pages/donate.md`; its methods and form labels are in
`_data/screen/donate.yml`. Contact form settings are in `_data/screen/contact.yml`. See [Resume and donate](10-resume-and-donate.md)
and [Contact form](09-contact-form.md).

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
