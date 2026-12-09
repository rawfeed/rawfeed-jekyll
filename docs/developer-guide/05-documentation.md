# Writing documentation

The documentation for rawfeed-jekyll lives in the `docs/` folder of this repository. It has two sections, the
[user guide](../user-guide/README.md) and the developer guide you are reading now. This page explains how to write and
change these files, and how they reach the published site.

## Conventions

Follow these rules in every file under `docs/`:

1. Write plain GitHub-Flavored Markdown.
2. Do not add YAML front matter at the top of a file.
3. Do not use kramdown attribute syntax (curly braces with a colon, such as a target attribute on a link). Avoid HTML
   unless there is no Markdown equivalent.
4. Start each file with exactly one H1 (`# Title`). The H1 is the page title and the navigation label, so keep it short,
   for example `# Installation`. Use `##` and `###` below it.
5. Link to other doc pages with relative links to the `.md` file, for example `[Testing](03-testing.md)` or
   `[testing](../developer-guide/03-testing.md)`. Do not link to `rawfeed.github.io` for doc pages. Link to a folder's
   index with `README.md`, for example `[User guide](README.md)`.
6. Link to a heading only if it exists. Use GitHub's anchor rules: lowercase the text, turn spaces into hyphens, and drop
   punctuation other than hyphens. For example, `## Head settings` becomes `#head-settings`. Prefer short, simple
   headings.
7. Write Liquid examples literally inside fenced code blocks that use the `liquid` language. Liquid is not executed in
   those blocks. Do not put Liquid tags or variables anywhere else.
8. Put a language on every fenced code block (`sh`, `yml`, `ruby`, `liquid`, `css`, `json`, `text`).
9. Write concisely, in the second person ("Run...", "Edit..."). Use tables for options. Avoid marketing wording.
10. Do not use emojis, except when quoting a configuration value.
11. Write paths in a user's site relative to the site root, for example `_data/screen/blog.yml`.
12. Use normal Markdown links for external sites, for example `[Giscus](https://giscus.app)`.
13. Describe the real behavior. Check the code, the config files or the CI workflow before you document an option or
    command. Do not invent options.

## File names, order and URLs

Each file name has the form `NN-name.md`, where `NN` is a two-digit number. The number sets the order of the pages in
the navigation, and it is removed from the URL. Folder index pages are named `README.md`.

| Source file | Page URL |
|---|---|
| `docs/README.md` | `https://rawfeed.github.io/rawfeed-jekyll/docs/` |
| `docs/user-guide/README.md` | `https://rawfeed.github.io/rawfeed-jekyll/docs/user-guide/` |
| `docs/user-guide/01-installation.md` | `https://rawfeed.github.io/rawfeed-jekyll/docs/user-guide/installation/` |
| `docs/developer-guide/README.md` | `https://rawfeed.github.io/rawfeed-jekyll/docs/developer-guide/` |
| `docs/developer-guide/01-environment.md` | `https://rawfeed.github.io/rawfeed-jekyll/docs/developer-guide/environment/` |

When you add a page, add it to the list in the folder's `README.md` too, and check that the relative links work on
GitHub, because GitHub renders the same files directly.

## How publishing works

The documentation site is built in the `rawfeed.github.io` repository, not here:

1. The site's GitHub Actions build checks out the `docs/` folder from the `main` branch of `rawfeed-jekyll`.
2. A Jekyll plugin in `rawfeed.github.io` (`_plugins/remote_docs.rb`) renders the Markdown files under
   `https://rawfeed.github.io/rawfeed-jekyll/docs/`, adds the navigation and adds an "Edit this page on GitHub" link.
3. Changes appear on the site after they are merged into `main`. A branch or an open pull request is not published.

### Automatic rebuild

When a push to `main` changes files under `docs/**`, the `.github/workflows/docs.yml` workflow sends a
`repository_dispatch` event (`docs-updated`) to `rawfeed/rawfeed.github.io`. That event rebuilds the site. The workflow
needs a repository secret named `SITE_DISPATCH_TOKEN`. Create it once:

1. On GitHub, open **Settings** → **Developer settings** → **Personal access tokens** → **Fine-grained tokens**, then
   select **Generate new token**.
2. Under **Repository access**, select **Only select repositories** and choose `rawfeed/rawfeed.github.io`.
3. Under **Repository permissions**, set **Contents** to **Read and write**.
4. Generate the token and copy it.
5. Open the `rawfeed-jekyll` repository, then go to **Settings** → **Secrets and variables** → **Actions**.
6. Select **New repository secret**, name it `SITE_DISPATCH_TOKEN`, paste the token and save.

Without the secret, the documentation site still rebuilds every day at 06:00 UTC. To rebuild it immediately, open the
**Actions** tab of `rawfeed.github.io`, choose the **GitHub Pages** workflow and select **Run workflow**.

## Preview locally

To see your changes on the documentation site before you merge them, run the site from a checkout of
`rawfeed.github.io`, and point it at your local `docs/` folder:

```sh
cd ../rawfeed.github.io
RAWFEED_JEKYLL_DOCS=../rawfeed-jekyll/docs npm run serve
```

Open `http://localhost:4000/rawfeed-jekyll/docs/`. To download the current `main` version of the docs instead, run
`npm run docs:fetch`, which saves them in `_remote/`.

Check the Markdown on GitHub as well. The files there must read correctly, and their relative links must work.

## Checklist for a documentation change

- [ ] The file has no front matter and exactly one H1.
- [ ] Every relative link points to an existing file, and every anchor to an existing heading.
- [ ] Liquid appears only inside fenced code blocks.
- [ ] Commands and options match the code, the config files or the workflow files.
- [ ] The folder's `README.md` lists the new page.
- [ ] The change is in a branch and a pull request, and it is merged into `main` to be published.
