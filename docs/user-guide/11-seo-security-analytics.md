# SEO, security and analytics

This page covers the metadata the theme generates for search engines and social previews, the sitemap and
robots.txt, the security headers that the theme writes in production builds, Google Analytics, site verification,
maintenance mode and the 404 page.

Several features run only in production builds. Build with `JEKYLL_ENV=production` as described in
[Deployment](12-deployment.md).

## SEO tags

The layout `_includes/layout/head.html` writes these tags on every page:

| Tag | Source |
|---|---|
| `<title>` | `page.title` (first letter in upper case, the rest unchanged, so "using GitHub" becomes "Using GitHub") and `generic.yml` `title`. The home page uses the site title and `url`. |
| `meta description` | `description` of the page. If it is empty, `navbar.yml` `navbar.description` is used. |
| `meta author` | `author` of the page, or `author` in `_data/generic.yml`. |
| `og:title`, `og:description`, `og:url`, `og:site_name` | Same sources as the title and description. |
| `og:type` | `article` on posts, `website` elsewhere. Posts also get `article:published_time` and, with `update_date`, `article:modified_time`. |
| `og:image`, `twitter:image` | `image:` in the front matter of the page, then `seo.image` in `_data/generic.yml`. A path such as `/assets/images/cover.png` becomes a full address from `url`. Not written when both are empty. |
| `og:locale` | Language of the page, for example `en_US`. It comes from `layout.language.default` in `_data/generic.yml`, or from the language folder of the page. |
| `link rel="canonical"` and `og:url` | `url` in `_config.yml` plus the page URL. |
| `twitter:card`, `twitter:title` | `summary_large_image` when the page has an image, `summary` otherwise. The title is the page title (the site title on pages without one). |
| `twitter:site`, `twitter:creator` | Generated from an `x.com` link in `socials.links` (`_data/screen/socials.yml`). |
| `meta robots` | `index, follow` on every page. |
| JSON-LD | A `WebSite` block, or a `BlogPosting` block on posts, with `mainEntityOfPage` and, when there is an image, `image`. A post with `update_date` also gets `dateModified`. |

### Social image

Set a cover for one post in its front matter, and a default for every page in `_data/generic.yml`:

```yml
# _data/generic.yml
seo:
  image: "/assets/images/social.png"   # 1200x630 px works well; empty = no image
```

```yml
# a post
image: /assets/images/cover.png
```

Tips for better results:

- Set `url` in `_config.yml` to your real address (for example `https://example.com`). The canonical link and
  the social previews are built from it. The `baseurl` must match your deployment path.
- Give every page a short `description`. The meta description and the JSON-LD
  description are both cut to 160 characters.
- Set `author` in `_data/generic.yml`. The build also writes it into the index files.

## Sitemap, robots.txt and feed

- **Sitemap:** the `jekyll-sitemap` plugin creates `sitemap.xml` at build time.
- **robots.txt:** the file at the root of your site starts with `Allow: /`, so every page, asset and the feed can be
  crawled, and new pages need no line. It blocks only system files (`/LICENSE`, `/README.md`, `/CNAME`) and
  `/404.html`. The CSS and JavaScript stay open on purpose: search engines need them to render the pages. The
  `Sitemap:` line is generated from `url` and `baseurl` in `_config.yml` (for example
  `Sitemap: https://example.com/sitemap.xml`). It is left out when `url` is empty. The file has an empty front matter
  block, so keep the `---` lines at the top.
- **Existing sites:** updating the gem does not change your `robots.txt`. To adopt the new file, copy it from the
  theme and keep your own `Disallow` lines.
- **Feed:** the blog feed is at `/feed.xml` (`jekyll-feed`). It is not blocked: feed readers and crawlers find it
  through the `<link rel="alternate">` in the page head, and a `Disallow` would not remove it from search results anyway.

## Production-only features

These features are written only when `JEKYLL_ENV=production` is set during the build or serve:

| Feature | Where it is configured |
|---|---|
| Content Security Policy (CSP) meta tag | `head.csp` in `_data/screen/head.yml` |
| Anti-iframe script (`no_inframe.js`) | Built in |
| Security headers | Not written by the theme. Set them on your server (see below) |
| Comments (Giscus or Disqus) | `_data/screen/blog.yml` |
| Google Analytics | `head.google.analytics` in `_data/screen/head.yml` |
| Plausible, Umami, GoatCounter | `head.plausible`, `head.umami`, `head.goatcounter` in `_data/screen/head.yml` |
| Consent banner | `footer.consent` in `_data/screen/footer.yml` |
| Contact form captcha domains | Added automatically from `head.captcha` |

In development (`npm run serve`), none of these tags are written. Test them with
`JEKYLL_ENV=production npm run serve` or with a production build.

## Content Security Policy

The `head.csp` section lists the origins the site may load from, grouped by directive:

| Directive | Controls | Default origins (summary) |
|---|---|---|
| `frame-src` | Iframes | Google, YouTube, Giscus, Disqus |
| `connect-src` | `fetch` and XHR requests | Google, GitHub API, Google Apps Script; Google Analytics, Plausible, Umami and GoatCounter only when enabled |
| `img-src` | Images | Google, Giphy, GitHub assets |
| `script-src` | JavaScript | Google, gstatic, cdnjs, Giscus; Disqus, the captcha and the analytics services (Google, Plausible, Umami, GoatCounter) only when enabled |
| `style-src` | Stylesheets | jsDelivr, Giscus, Disqus |
| `font-src` | Fonts | None. The theme fonts and icons come from your own site (`'self'`) |

The theme loads its fonts and its icons from the site itself, so Google Fonts and cdnjs are no longer in `style-src`
and `font-src`. Sites that already have their own `head.yml` keep the old entries until they remove them.

The theme allows `'self'` for scripts and styles. Scripts do not allow `'unsafe-inline'`: the theme's JavaScript lives
in `assets/js/`, and per-page data is passed with `data-*` attributes or `jsonify`. Styles still allow
`'unsafe-inline'`. Other origins must be listed.

### Add an origin

If you embed an external script, image, iframe or call an external API from a post or page, add its origin to
the matching list. Do not remove the existing entries. Add a new line under the list:

```yml
head:
  csp:
    img-src:
      - https://www.google.com
      - https://media.giphy.com
      - https://images.example.org   # new origin
```

Use only the origin (scheme and host), without paths. The example above shows one directive with a new line
added. In your file, add the new line under the existing entries of that directive.

### Captcha domains

When the contact form is configured, the theme adds the domains of the active provider (Google reCAPTCHA or
Cloudflare Turnstile) and the Apps Script domains by itself. You do not need to list them. See
[Contact form](09-contact-form.md).

## Security headers: HSTS, COOP, COEP and frame-ancestors

The theme does not write `Strict-Transport-Security`, `Cross-Origin-Opener-Policy`, `Cross-Origin-Embedder-Policy` or
`frame-ancestors`. Browsers ignore these when they come in a `<meta>` tag, so the tags gave a false sense of
security. Set them as HTTP response headers on your server or CDN. The anti-iframe script (`no_inframe.js`) is only
a fallback for old browsers.

- `Strict-Transport-Security` tells browsers to use HTTPS only for your domain.
- `rawfeed headers` writes these headers for Netlify, Cloudflare Pages, nginx and Caddy (see [CLI](02-cli.md#headers)).
- `Cross-Origin-Embedder-Policy: require-corp` can block third-party resources that do not send the matching
  headers, so test every page after you change it.

## Google Analytics

1. Set the tracking ID and enable it in `_data/screen/head.yml`:

```yml
head:
  google:
    analytics:
      enable: true
      id: "G-XXXXXXXXXX"   # your measurement ID
```

2. Nothing else to configure. When Analytics is enabled, the theme adds the Google origins
   (`googletagmanager.com`, `google-analytics.com` and the Google Analytics subdomains) to the Content Security Policy
   by itself, so you do not list them in `head.csp`.

Analytics runs only in production builds, and only when `enable` is `true` and `id` is not empty.

## Plausible, Umami and GoatCounter

Three analytics services that do not use cookies are supported. Turn on the one you use in
`_data/screen/head.yml`. They run only in production builds, like Google Analytics:

```yml
head:
  plausible:
    enable: true
    domain: "example.com"      # the site as registered in Plausible
    host: ""                   # only if self-hosted, e.g. https://plausible.example.org
  umami:
    enable: true
    website_id: "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx"
    host: ""                   # default https://cloud.umami.is
  goatcounter:
    enable: true
    code: "mysite"             # https://mysite.goatcounter.com
    host: ""                   # only if self-hosted
```

The script and connection hosts of each enabled service are added to the Content Security Policy by the theme, so you
do not edit `head.csp`. A `host` must be `https://host` (no path, spaces, quotes, `;` or `,`); an invalid one is
ignored, so a typo cannot widen the policy, and the service is not loaded.

### Consent banner (optional)

By default analytics start as soon as they are enabled. To ask first, turn on the banner in
`_data/screen/footer.yml`:

```yml
footer:
  consent:
    enable: true
    message: "This site uses analytics to count visits."
    accept: "Accept"
    decline: "Decline"
    label: "Cookie consent"
```

With `enable: true`, **no analytics script is loaded** until the visitor clicks Accept. The choice is saved in the
browser (`localStorage`, key `rawfeed-consent`) and the banner does not return. It covers Google Analytics, Plausible,
Umami and GoatCounter. It does not cover Giscus, Disqus or the captcha, and it is not legal advice: whether you need
a banner depends on your service and country.

## Site verification

To prove ownership of your site to Google Search Console, put the verification code in
`head.google.site_verification`. The theme writes it as a `google-site-verification` meta tag:

```yml
head:
  google:
    site_verification: "abc123..."
```

## Maintenance mode

Set `enable: true` in `_data/screen/maintenance.yml` to replace every page with the maintenance screen. Use it
while you migrate or fix the site.

| Key | Purpose |
|---|---|
| `enable` | `true` activates maintenance mode. |
| `gif` | Animation shown on the screen (any image URL). |
| `title` | Heading. |
| `subtitle` | Markdown text under the heading. |

```yml
maintenance:
  enable: true
  gif: "https://example.com/maintenance.gif"
  title: "Back soon"
  subtitle: |
    We are updating the site. Thanks for your patience.
```

Turn it off by setting `enable: false` and rebuilding.

## 404 page

Pages that do not exist show the error layout. Its text and image come from `_data/screen/page.yml`:

| Key | Purpose |
|---|---|
| `page.error.image` | Image URL shown above the title. Leave empty to hide it. |
| `page.error.title` | Title (default `Error 404`). |
| `page.error.message` | Markdown text under the title. |

The error page is `404.html` in the site root (`layout: error`). robots.txt already blocks it from search
engines, so keep that rule.

## See also

- [Deployment](12-deployment.md) for the production build and the HTTP headers on your host.
- [Troubleshooting](14-troubleshooting.md) for comments, analytics and CSP messages that do not show.
