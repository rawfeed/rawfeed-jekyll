# Contact form

The contact page sends messages through a **Google Apps Script** web app that you deploy in your own Google
account. Robots are blocked by an anti-robot check, which you can choose between **Google Cloud Fraud Defense**
and **Cloudflare Turnstile**. The site never holds secret keys: they live only in the Apps Script.

## How it works

1. The visitor fills in the form. The anti-robot widget creates a single-use **token**.
2. The browser sends the message and the token to your Apps Script web app.
3. The script checks the token with Google or Cloudflare, using the secret key stored in its Script Properties.
4. If the token is valid, the script e-mails the message to the address in `TO_ADDRESS` using `MailApp`.

Only the public **site key** goes into your site (`_data/screen/head.yml`).

## The form and the setup tutorial

The form appears only when all three of these are set:

- `head.captcha.provider`
- the `site_key` of the chosen provider
- `head.google.apps_script.url`

Until then, the `/contact/` page shows a **setup tutorial** instead of the form. It lists the status of each
setting (set or empty) and walks you through every step below, including the full script to copy. The script
source is the file `_includes/contact/google-apps-script.gs` in the theme.

## Choose a provider

| | Google Cloud Fraud Defense | Cloudflare Turnstile |
|---|---|---|
| What it is | The new name of Google reCAPTCHA, part of Google Cloud | Cloudflare's privacy-friendly CAPTCHA alternative |
| Account | Google account and a Google Cloud project | Free Cloudflare account (your site does not have to use Cloudflare) |
| Cost | 10,000 assessments per month free; billing is needed above that | Free |
| Visitor experience | `score` key: invisible. `checkbox` key: "I'm not a robot" box | Usually one click or nothing (Managed mode) |
| `provider` value | `fraud_defense` | `turnstile` |

Pick Turnstile for the simplest setup. Pick Fraud Defense if you already use Google Cloud or want a score-based
invisible check.

## Configure head.yml

Edit `_data/screen/head.yml` in your site (not `_config.yml`). Keep the other keys of the file (`csp`,
`site_verification`, `analytics`) as they are.

### Google Cloud Fraud Defense

```yml
head:
  google:
    apps_script:
      url: "https://script.google.com/macros/s/AKfy.../exec"
  captcha:
    provider: "fraud_defense"
    fraud_defense:
      site_key: "6Lc..."    # Key ID
      type: "score"         # "score" (invisible, recommended) or "checkbox"
      action: "contact"     # must match EXPECTED_ACTION in the script
```

### Cloudflare Turnstile

```yml
head:
  google:
    apps_script:
      url: "https://script.google.com/macros/s/AKfy.../exec"
  captcha:
    provider: "turnstile"
    turnstile:
      site_key: "0x4AAAA..."  # Site Key
      theme: "auto"           # "auto", "light" or "dark"
      action: "contact"       # must match EXPECTED_ACTION in the script
```

| Key | Values | Notes |
|---|---|---|
| `captcha.provider` | `fraud_defense`, `turnstile`, `""` | Empty disables the form. |
| `captcha.fraud_defense.site_key` | Key ID | From Google Cloud, Security, Fraud Defense. |
| `captcha.fraud_defense.type` | `score` (default), `checkbox` | Must match the key type you created. |
| `captcha.turnstile.site_key` | Site Key | From the Cloudflare Turnstile page. |
| `captcha.turnstile.theme` | `auto` (default), `light`, `dark` | Widget theme. |
| `captcha.<provider>.action` | `contact` (default) | Must equal `EXPECTED_ACTION` in the script. |
| `google.apps_script.url` | URL ending in `/exec` | Web app URL from the deployment. |

The theme adds the domains of the chosen provider to the Content Security Policy automatically in production
builds. See [SEO, security and analytics](11-seo-security-analytics.md#content-security-policy).

## Create the keys

### Google Cloud Fraud Defense

1. Open the Google Cloud console, Security, Fraud Defense, and select or create a project. Enable the
   **reCAPTCHA Enterprise API** if asked.
2. In the **Keys** tab, create a key: application type `Web`, domain list with your domain (subdomains are
   included; add `localhost` to test locally), key type **Score-based** or **Checkbox**.
3. Copy the **Key ID**. This is the `site_key`.
4. For the script, choose one option:
   - **Option A (recommended):** create an API key under APIs and Services, Credentials, restricted to the
     **reCAPTCHA Enterprise API**. Copy the project ID and the API key. Application restrictions stay `None`.
   - **Option B (legacy):** in the key's Integration tab, copy the legacy **secret key** (SiteVerify).
     Google keeps this only for old integrations; prefer Option A.

### Cloudflare Turnstile

1. In the Cloudflare dashboard, open Turnstile and click **Add widget**.
2. Set a widget name and your domain under **Hostnames**. Choose the mode `Managed` (recommended),
   `Non-interactive` or `Invisible`.
3. Copy the **Site Key** (goes into `head.yml`) and the **Secret Key** (goes into the Script Properties).

## Create and edit the Apps Script

1. Open [script.google.com](https://script.google.com) with the Google account that will send the e-mails and
   create a **New project**. Rename it, for example `my-site-contact`.
2. Replace the content of `Code.gs` with the script from the setup tutorial or from
   `_includes/contact/google-apps-script.gs` in the theme.
3. Edit the constants at the top of the script (table below) and save.

### Script constants

| Constant | What to put |
|---|---|
| `TO_ADDRESS` | E-mail address that receives the messages. |
| `SITE` | Your site URL, for example `https://example.com`. |
| `LOGO_URL` | Logo shown in the e-mail. Use `""` to hide it. |
| `MINIMUM_MESSAGE` | Same value as `contact.message.characters.min` in `_data/screen/contact.yml` (default `50`). |
| `MAXIMUM_MESSAGE` | Longest message accepted (default `5000`). |
| `EXPECTED_ACTION` | Same value as `action` in `head.captcha` (default `contact`). |
| `MIN_SCORE` | Fraud Defense only. Lowest accepted score, from `0.0` (bot) to `1.0` (human). Default `0.5`. |
| `ALLOWED_HOSTNAMES` | Domains allowed to use the form, subdomains included. `[]` disables the check. |
| `RATE_LIMIT_SECONDS` | Time an e-mail address must wait between two messages (default `60`). |
| `DATE_LOCALE` | Date format in the e-mail footer, for example `en-US` or `pt-BR`. |

## Script Properties

Store the secrets in the Apps Script editor: **Project Settings** (gear icon), **Script Properties**,
**Add script property**. Never put them in the site.

| Property | Used by | Value |
|---|---|---|
| `CAPTCHA_PROVIDER` | Both | `fraud_defense` or `turnstile`. Required when both providers have properties set; optional otherwise. |
| `FRAUD_DEFENSE_PROJECT_ID` | Fraud Defense, Option A | Google Cloud project ID. |
| `FRAUD_DEFENSE_API_KEY` | Fraud Defense, Option A | API key restricted to the reCAPTCHA Enterprise API. |
| `FRAUD_DEFENSE_SITE_KEY` | Fraud Defense, Option A | Key ID. Must equal `site_key` in `head.yml`. |
| `FRAUD_DEFENSE_SECRET_KEY` | Fraud Defense, Option B | Legacy secret key. `RECAPTCHA_SECRET_KEY` is also accepted. |
| `TURNSTILE_SECRET_KEY` | Turnstile | Turnstile secret key. |

If Option A and Option B are both set, Option A is used. Changing Script Properties does not require a new
deployment.

## Deploy the script

1. In the editor toolbar, select the function `testConfiguration` and click **Run**. Authorize the script when
   asked. The execution log must end with `Everything looks fine`; otherwise fix the errors it lists.
2. Click **Deploy**, **New deployment**, the gear icon, and choose **Web app**:
   - **Execute as:** Me
   - **Who has access:** Anyone
3. Click **Deploy** and copy the web app URL. It ends with `/exec`. Put it in `head.google.apps_script.url`.
4. Open the URL in a browser. You should see a JSON response similar to
   `{"result":"ok","service":"rawfeed-contact","provider":"turnstile"}`.

After you change the script code, go to **Deploy**, **Manage deployments**, the pencil icon, **Version**,
**New version**, and **Deploy**. This keeps the same URL. A **New deployment** creates a new URL, which you
would then have to update in `head.yml`.

## Texts

The labels, placeholders and messages of the form are in `_data/screen/contact.yml`:

| Key | Shown when |
|---|---|
| `contact.name.placeholder`, `contact.email.placeholder`, `contact.email.help` | Form fields |
| `contact.message.placeholder`, `contact.message.status` | Message box and "sending" state |
| `contact.message.characters.min`, `.warning` | Message shorter than the minimum |
| `contact.message.success`, `contact.message.error` | Result of the submission |
| `contact.button.text` | Send button |
| `contact.captcha.warning`, `.fail`, `.error`, `.rate_limit` | Anti-robot problems |
| `contact.captcha.notice` | Privacy notice, shown for score keys only |

Keep `contact.message.characters.min` and the script's `MINIMUM_MESSAGE` equal.

## Test with Turnstile test keys

Cloudflare provides test keys that work on any host, including `localhost`. Use them in pairs:

| Site key | Secret key | Result |
|---|---|---|
| `1x00000000000000000000AA` | `1x0000000000000000000000000000000AA` | Always passes |
| `2x00000000000000000000AB` | `2x0000000000000000000000000000000AA` | Always fails |

To test locally, set `captcha.provider: "turnstile"` with the passing site key, point
`google.apps_script.url` at your deployed `/exec` URL, and store the passing secret key as
`TURNSTILE_SECRET_KEY`. Use production mode to check the Content Security Policy. Revert the test values
afterwards. Test keys must never be used on the live site.

If a message fails, see [Troubleshooting](14-troubleshooting.md#the-contact-form-is-disabled-or-shows-errors).

## Deprecated reCAPTCHA key

Older sites set `head.google.recaptcha.pubkey` (reCAPTCHA v2 checkbox). It still works when
`head.captcha.provider` is empty, but it is deprecated. Move to `head.captcha`:

```yml
# Old (deprecated)
head:
  google:
    recaptcha:
      pubkey: "6Lc..."

# New (create a key in Fraud Defense and use its Key ID; an old key is not guaranteed to work)
head:
  captcha:
    provider: "fraud_defense"
    fraud_defense:
      site_key: "6Lc..."     # Key ID of the new key
      type: "checkbox"       # must match the key type
      action: "contact"
```

The matching `contact.recaptcha.*` texts in `contact.yml` are kept only as a fallback.

## Quotas and limits

- `MailApp` sends up to 100 e-mails per day with a free Google account, and up to 1,500 with Google Workspace.
- `RATE_LIMIT_SECONDS` limits each e-mail address to one message per period.
- New Fraud Defense keys can return low scores during their first days. Lower `MIN_SCORE` or use a checkbox key
  if legitimate visitors are rejected.
