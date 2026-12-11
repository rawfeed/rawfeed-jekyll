# Deployment

This page explains how to build the site for production and how to publish it on GitHub Pages, GitLab Pages or
any other static host.

## Production build

Build with the `JEKYLL_ENV=production` environment variable:

```sh
JEKYLL_ENV=production npm run build
```

The result is written to `_site/`. Upload or publish that folder.

Set the variable on every build that you publish. Without `JEKYLL_ENV=production` the build still works, but these
features are left out:

- the Content Security Policy and the other security meta tags
- comments (Giscus and Disqus)
- Google Analytics

The starter's `npm run build` script does not set the variable for you. Your CI must set it too (see below).

With Docker, pass the variable to the container:

```sh
docker compose run --rm -e JEKYLL_ENV=production jekyll npm run build
```

### What npm run build runs

The starter script is:

```sh
bundle exec rawfeed clean --all && bundle exec rawfeed build && bundle exec rawfeed minify
```

| Step | What it does |
|---|---|
| `clean --all` | Removes `_site/`, `.jekyll-cache/` and `.jekyll-metadata`, so the build starts from scratch. |
| `build` | Runs `bundle exec jekyll build` and writes `_site/`. |
| `minify` | Minifies the files in `_site/` in place. |

`minify` handles three kinds of files:

- **JavaScript** in `_site/assets/js/` is compressed with Uglifier.
- **HTML** is stripped of comments and extra whitespace. Content of `pre`, `code`, `textarea` and `svg` is kept.
- **Images** in `_site/assets/images/` (`.jpg`, `.jpeg`, `.png`) are re-encoded as JPEG at quality 75. The
  script also writes `.webp` (quality 75) and `.avif` (quality 50) copies next to them.

Image minification needs **ImageMagick**. If `identify` is not found, `minify` prints an install hint and exits
with an error, so the whole build fails. Check it with:

```sh
identify -version
```

Install it with `sudo apt-get install imagemagick` (Debian and Ubuntu), `sudo pacman -S imagemagick` (Arch),
or `brew install imagemagick` (macOS).

Run `minify` only on a finished build. It works on `_site/` and does not rebuild anything. Read the warning
about PNG transparency in [Troubleshooting](14-troubleshooting.md) before you use it on images that need
transparent PNG areas.

## Before you build

1. **Set `url` and `baseurl`** in `_config.yml`:

   ```yml
   url: "https://example.com"   # your site address, without a trailing slash
   baseurl: ""                  # empty for a root domain; "/blog" for a subpath
   ```

   Canonical links, the sitemap and the social previews are built from these values.

2. **Check robots.txt.** Its `Sitemap:` line is built from `url` and `baseurl`, so there is nothing to edit (see [SEO, security and analytics](11-seo-security-analytics.md#sitemap-robotstxt-and-feed)).

3. **Check the production-only settings**: contact form, analytics ID, comments provider, and the CSP origins.

4. **Remove sample data.** The sample resume, donate addresses and contact placeholders must be replaced.

## GitHub Pages

The starter includes `.github/workflows/jekyll.yml`. On every push to `main` it:

1. installs Ruby 3.3 and Node 20,
2. runs `bundle install` and `npm install`,
3. runs `npm run build`,
4. publishes the `_site` folder to the `gh-pages` branch with `peaceiris/actions-gh-pages`.

### Set the production variable

Add an `env` block to the **Build site** step:

```yml
      - name: Build site
        env:
          JEKYLL_ENV: production
        run: |
          npm run build
```

Commit the change to `main`. The next push runs the production build.

### Configure the Pages source

1. In the repository, open **Settings**, **Pages**.
2. Under **Build and deployment**, choose **Deploy from a branch**.
3. Select the branch `gh-pages` and the folder `/ (root)`, then save.

The site is then available at `https://<user>.github.io/<repository>/`, or at your custom domain.

### Custom domain

1. Put your domain in the `CNAME` file at the root of the repository, for example `example.com`. The starter
   ships a `CNAME` file with the placeholder text `site`, so replace it or delete it if you use the default
   `<user>.github.io` address.
2. Set `url` in `_config.yml` to `https://example.com` and `baseurl` to `""`.
3. In **Settings**, **Pages**, enter the same domain under **Custom domain**, and enable **Enforce HTTPS** when it
   becomes available.
4. Configure the DNS records at your domain provider as GitHub documents them.

### Build problems in GitHub Actions

If the build step fails with the ImageMagick error, add an install step before **Build site**:

```yml
      - name: Install ImageMagick
        run: sudo apt-get update && sudo apt-get install -y imagemagick
```

## GitLab Pages

The starter includes `.gitlab-ci.yml`. It has two jobs:

- `build_job` installs Ruby and Node in a `node:20-alpine` image, runs `npm run build` and keeps `_site/` as an
  artifact. It runs only on `main`.
- `pages` moves `_site/` to `public/`, which GitLab Pages publishes.

### Set the production variable

Add `variables` to `build_job`:

```yml
build_job:
  stage: build
  variables:
    JEKYLL_ENV: production
  script:
    - apk add --no-cache ruby ruby-dev
    # ...the other lines stay the same
```

### ImageMagick

The Alpine image does not include ImageMagick. Without it, `minify` fails the build. Add the package to the
`apk` line, then check the job log:

```yml
    - apk add --no-cache ruby ruby-dev imagemagick
```

The starter does not include this change, so verify it in your first pipeline run.

### Other GitLab settings

- The starter deploys from `main` only. Change the `only:` rules if you publish from another branch.
- Your site address is the GitLab Pages URL, or your custom domain set under **Settings**, **Pages**. Match
  `url` and `baseurl` to it.

## Other hosts

For Netlify, Cloudflare Pages, a VPS or any static host:

1. Build the site with the production variable:

   ```sh
   JEKYLL_ENV=production npm run build
   ```

2. Upload the **contents** of `_site/` to the web root of the host. Do not upload the `_site` folder itself
   unless the host expects it.
3. Make sure `url` and `baseurl` in `_config.yml` match the address where the site is served.
4. Serve the site over HTTPS. Configure the security headers on the host, because the theme's meta tags are
   only a fallback. See [SEO, security and analytics](11-seo-security-analytics.md#security-headers-hsts-coop-coep-and-frame-ancestors).
5. Make sure `404.html` is served for unknown paths, so the 404 page is shown.

To preview production behavior locally (CSP, analytics, comments), run:

```sh
JEKYLL_ENV=production npm run serve
```

`npm run serve` is meant for development. It includes drafts, which a production build never does.

## See also

- [Updating and backup](13-updating-and-backup.md) before you deploy a new theme version.
- [Troubleshooting](14-troubleshooting.md) for build and deploy problems.
