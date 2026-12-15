# Resume and donate pages

The theme provides two optional pages built from YAML data: a **resume** with print support and a **donate**
page with copy buttons, links and QR codes. Both are enabled through their page file in `_pages/` and
configured in `_data/screen/`.

## Resume

### Enable the page

The page is `_pages/resume.md`. It is hidden until you set `published: true` in its front matter. To restore the
default page (for example after editing it by mistake), run:

```sh
npm run restore:resume
# or
bundle exec rawfeed restore:resume
```

The command asks before overwriting the file and writes `published: false`, so set it back to `true`. It does
not touch `_data/screen/resume.yml`.

### resume.yml structure

All resume content is in `_data/screen/resume.yml`. Most blocks have the same two keys:

- `enable`: `true` shows the block, `false` hides it.
- `caption`: the heading shown above the block.

The outline below lists every block and its fields.

- `full_name`: your name. The sample value `John A. Doe` shows a yellow warning until you change it.
- `photo.space`: reserve space for a photo.
- `buttons.print`: the print button.
  - `enable`, `text`
- `sidebar`: the left column.
  - `contact`: `enable`, `caption`, `items[]` with `key`, `value`, `link`
  - `personal_details`: `enable`, `caption`, `items[]` with `title`, `value`
  - `languages`: `enable`, `caption`, `names[]` with `value`
  - `education`: `enable`, `caption`, `section[]` with `degree`, `time`, `university`, `link`
  - `skills`: `enable`, `caption`, `section[]` with `group`, `tools` (a list)
- `body`: the main column.
  - `summary`: `enable`, `caption`, `content` (Markdown)
  - `experience`: `enable`, `caption`, `section[]` with `role`, `description`, `company`, `link`, `time`,
    `details` (Markdown)
  - `certificates`: `enable`, `caption`, `section[]` with `course`, `certificate` (link), `period.year`,
    `period.hours`, `company.name`, `company.site`, and optional `company.caption`
  - `publications`: `enable`, `caption`, `section[]` with `title`, `link`, `authors`, `conference`
  - `projects`: `enable`, `caption`, `section[]` with `title`, `link`, `details` (Markdown)
  - `volunteering`: `enable`, `caption`, `section[]` with `role`, `company`, `link`, `time`, `details`
    (Markdown)
  - `markdown`: `enable`, `caption`, `content` (free Markdown)

Example of one entry in `body.experience`:

```yml
body:
  experience:
    enable: true
    caption: Experience
    section:
      - role: Software Engineer
        description: Backend optimization
        company: Example Corp
        link: https://example.com
        time: 2020-Present
        details: |
          - Reduced API latency by **20%** by rewriting the cache layer.
          - Led the migration of the reporting service to **Rust**.
```

Write `details` bullets in the past tense and start each one with a verb.

### Print button

The **print** button opens the browser print dialog for the resume content. Its label is
`buttons.print.text`, and it is hidden when `buttons.print.enable` is `false`. Use the browser's "Save as PDF"
option to create a PDF. In print mode, links are shown in full on paper, while online and PDF versions keep them
clickable.

### Tips

- **Keep it to one or two pages.** Use one page if you have less than 10 years of experience, and two pages if
  you are senior or academic. Check the print preview before you publish.
- **Protect personal details.** `sidebar.personal_details` holds sensitive data such as date of birth, city and
  documents. Enable it only when you print the resume, and set `enable: false` before the site goes online.
- **Replace the sample data.** Change `full_name` and every example entry. The sample name triggers the warning
  on the page.
- **Keep the summary short.** Three or four lines are enough.
- **Use the Notes block** (`body.markdown`) for free text that does not fit the other sections.

## Donate

### Enable the page

The page is `_pages/donate.md`. Like the resume, it is hidden until `published: true` is set. Restore the default
with:

```sh
npm run restore:donate
# or
bundle exec rawfeed restore:donate
```

The restore writes `published: false`. Set it back to `true`.

The centered heading and introductory description at the top of the page are Markdown content in `_pages/donate.md`. Edit that file to change them. `_data/screen/donate.yml` contains the donation method list and the interface labels.

### donate.yml keys

The page is configured in `_data/screen/donate.yml`:

| Key | Purpose |
|---|---|
| `donate.input.label.key` | Label of the read-only field for Pix keys (default `Chave`). |
| `donate.input.label.address` | Label of the read-only field for other addresses (default `Address`). |
| `donate.copy_button.text` | Text of the copy button (default `Copy`). |
| `donate.copy_button.clicked` | Text shown after a successful copy (default `Copied!`). |
| `donate.services` | The list of donation methods. |

Each method's `description` remains a field in `donate.services` and is rendered as Markdown under that method's name.

### Services

Each item in `donate.services` is one donation method:

| Field | Required | Content |
|---|---|---|
| `name` | Yes | Display name. It also decides the behavior (see below). |
| `logo` | Yes | Image path from the site root, for example `/assets/images/donate/pix.svg`. SVG is recommended. |
| `description` | Yes | Markdown text shown under the name. |
| `address` | Yes | Key, address or URL. |
| `qrcode` | No | Image path of a QR code. Clicking it opens a larger view in a modal. |

```yml
donate:
  services:
    - name: pix
      logo: "/assets/images/donate/pix.svg"
      description: |
        Donate with Pix. Use the key below.
      address: "your-pix-key"
      qrcode: "/assets/images/donate/your_qrcode.jpg"   # optional

    - name: paypal
      logo: "/assets/images/donate/paypal.svg"
      description: |
        Donate with your PayPal balance or a linked card.
      address: "https://www.paypal.com/donate/?hosted_button_id=YOUR_ID"
```

### Copy button or Open link

The layout chooses the control from the `name` of the service:

| Service name | Control shown |
|---|---|
| `pix` | Read-only field with the key and a **Copy** button |
| Any name containing `bitcoin` | Read-only field with the address and a **Copy** button |
| Any other name | **Open** link that goes to `address` in a new tab |

Because the rule is based on the name, keep the words `pix` or `bitcoin` in the name of the method you want to copy.
A name such as `Lightning (bitcoin)` also uses the copy field.

### Replace the sample entries

The sample services in `donate.yml` contain addresses and links that belong to the theme author. Do not publish
them on your site. Replace each `address` and `qrcode`, or delete the services you do not use. Also check the
logo files.

### Logos and QR codes

- The theme ships icons in `assets/images/donate/` (for example `pix.svg`, `paypal.svg`, `card.svg`,
  `bitcoin.svg`, `lightning_network.svg`) and sample QR codes in the same folder.
- For your own images, add the files to `assets/images/donate/` in your site and reference them with the same
  path style.
- Use SVG for logos, which stay sharp at any size.
- Make sure each QR code is generated for the exact address shown next to it.

## See also

- [Appearance](08-appearance.md) for colors and fonts that also apply to these pages.
- [SEO, security and analytics](11-seo-security-analytics.md) for the external domains that embeds may need.
- [Troubleshooting](14-troubleshooting.md) for the warning that the resume shows.

### Classes for contact items and skill groups

In `_data/screen/resume.yml`, each object in `sidebar.contact.items` and `sidebar.skills.section` accepts an optional `classes` string. The theme adds its space-separated CSS classes to that contact row or skills group. For example, set `classes: 'mb-4'` to add bottom margin. Leave it empty or omit it to use the default styling.

### Email links in contact details

In `_data/screen/resume.yml`, a bare email address in `sidebar.contact.items[].link` is converted to a `mailto:` link. Regular URLs continue to open as external links.

### Donation link label

Add `donate.open_button.text` in `_data/screen/donate.yml` to customize the label for donation service links. It defaults to `Open` when omitted. The copy button label remains controlled by `donate.copy_button.text`.
