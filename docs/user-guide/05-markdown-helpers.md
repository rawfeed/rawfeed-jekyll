# Markdown helpers

Helpers are small Liquid includes that add components Markdown does not have: alerts, collapsible sections,
tabs, images with a frame, videos, charts, social links and localized dates. You call them from a post or a
page with an `include` tag (or the `datelang` tag). The tags are shown in the examples below.

Helpers work in posts (`_posts/`, `_drafts/`), pages (`_pages/`) and the home page. Write them as-is in the
Markdown file. The examples below are copied from the starter's sample content (`_pages/any-page.md` and the
sample posts).

> The helper calls in this guide are written inside code blocks so they are shown literally. In your own
> files, write them as normal Liquid tags without the code fence.

## Alerts

A coloured box for notes, warnings and success messages.

| Parameter | Default | Description                                                                 |
| --------- | ------- | --------------------------------------------------------------------------- |
| `type`    | `info`  | Colour of the box. Use `success`, `warning`, `danger`, `info` and the other Bootstrap alert names. |
| `content` | none    | Text of the alert. Markdown is rendered.                                    |

```liquid
{% include markdown/alert type="success" content="Congratulations! Your theme is working." %}

{% include markdown/alert type="warning" content="Back up your site before you update the theme." %}
```

## Details

A collapsible section. The reader clicks the summary to open it. The content between the two tags is normal
Markdown.

| Include                     | Parameter | Description                                 |
| --------------------------- | --------- | ------------------------------------------- |
| `markdown/details`          | `summary` | Text of the clickable line.                 |
| `markdown/enddetails`       | none      | Closes the section. Required.               |

```liquid
{% include markdown/details summary="How to install" %}

Run `npm install`, then `npm run serve`.

- Use Ruby 3.0 or newer.
- Use Node.js LTS.

{% include markdown/enddetails %}
```

## Tabs

Tabs show alternative content in one box. Each tab starts with a line `tabN: Title`, where `N` is the number
of the tab (`tab1`, `tab2`, ...). Leave a blank line between the title and its content.

| Include                  | Parameter | Description                                     |
| ------------------------ | --------- | ----------------------------------------------- |
| `markdown/tabs`          | none      | Opens the tab group. Required.                  |
| `tabN: Title`            | `Title`   | Starts tab number `N` with this title.          |
| `markdown/endtabs`       | none      | Closes the tab group. Required.                 |

```liquid
{% include markdown/tabs %}

tab1: Installation

Clone the starter and run `npm install`.

tab2: Settings

Edit `_data/generic.yml` to change the title and author.

{% include markdown/endtabs %}
```

## Images

An image with an optional caption, a border and alignment. Use it when you need options that Markdown images
do not have.

| Parameter       | Default   | Description                                                                 |
| --------------- | --------- | --------------------------------------------------------------------------- |
| `src`           | none      | Image address: a path such as `/assets/images/photo.jpg` or a full URL.     |
| `title`         | caption   | Alternative text (`alt`) for screen readers and search engines.             |
| `caption`       | none      | Text shown under the image.                                                 |
| `width`         | `auto`    | Width. A number is pixels (`300`); you can also write `50%` or `300px`.     |
| `height`        | `auto`    | Height, for example `auto` or `200`.                                        |
| `border-radius` | `0`       | Rounded corners in pixels.                                                  |
| `border-color`  | `#ddd`    | Colour of the border, for example `#858585`.                                |
| `align`         | none      | `left` (text wraps on the right), `right` (text wraps on the left) or `center`. |
| `img_width`, `img_height` | none | Real size of the file in pixels, written as the `width` and `height` attributes. The browser reserves the space before the image loads, so the page does not jump (layout shift). They do not resize the picture: use `width` and `height` for that. |
| `loading`       | `lazy`    | `lazy` loads the image when it gets near the screen; `eager` loads it at once (use it for an image at the top of the page). |
| `fetchpriority` | none      | `high` for the main image of the page (it also sets `loading` to `eager` unless you pass `loading`), `low` for unimportant ones, or `auto`. |
| `decoding`      | `async`   | `async`, `sync` or `auto`. |

The theme images follow the same rules: the pictures of the donate page and the back of the avatar are lazy, the
avatar, the error image and the pixels use `decoding="async"`, the main picture of a pixel page has
`fetchpriority="high"`, and the pixels grid is lazy after the first six.

```liquid
{% include markdown/image src="/assets/images/hello.gif" title="Hello!" caption="Example" width="300" height="auto" border-radius="2" align="left" border-color="#858585" %}
```

## Videos

Embeds a YouTube video. The `url` must be the **embed** address, not the normal watch link.

| Parameter | Default | Description                                                                              |
| --------- | ------- | ---------------------------------------------------------------------------------------- |
| `url`     | none    | Embed address, for example `https://www.youtube.com/embed/VIDEO_ID`. Required.           |
| `title`   | `Video` | Title of the frame, used by screen readers.                                              |

Use the address from the `src` attribute of the YouTube embed code.

```liquid
{% include markdown/video title="Video" url="https://www.youtube.com/embed/VIDEO_ID" %}
```

## Charts

Draws a chart with Chart.js. The script is vendored with the theme (`assets/vendors/chartjs-4.4.1/`, MIT licence) and
loaded from your own site the first time a chart is on the page, so the chart works under the Content Security
Policy without `'unsafe-inline'`. Chart.js supports many chart types; the most common are `line`, `bar`, `pie`, `doughnut` and `radar`.

| Parameter | Default   | Description                                                                 |
| --------- | --------- | --------------------------------------------------------------------------- |
| `type`    | `line`    | Chart type, for example `bar`, `line`, `pie`.                               |
| `labels`  | none      | Comma-separated labels for the axis or slices.                              |
| `data`    | none      | Comma-separated values, in the same order as `labels`.                      |
| `label`   | `Dataset` | Name of the data series, shown in the legend and tooltip. Also used for the chart's element `id`. |
| `color`   | `#00bfff` | Colour of the series, as a hex value (`#3c7052`).                           |

```liquid
{% include markdown/chart
  type="bar"
  labels="January,February,March,April,May"
  data="10,13,20,25,50"
  label="Sales"
  color="#3c7052"
%}
```

> Give each chart on a page a different `label`. The label is used to build the chart's `id`.

## Social links

Prints the links from `_data/screen/socials.yml` as a line of text. Edit the list there, not in the helper.

| Parameter | Default  | Description                                                |
| --------- | -------- | ---------------------------------------------------------- |
| `pos`     | `center` | Alignment of the line: `center`, `left` or `right`.        |

```liquid
{% include markdown/socials pos="center" %}
```

See [Home and navigation](06-home-and-navigation.md) for how to edit the social links.

## Dates (`datelang`)

Prints a date in the language of the page, with that language's format and month names (see
[Languages](15-languages.md#dates)). Without a language list, the default language is used.

| Argument        | Required | Description                                                                              |
| --------------- | -------- | ---------------------------------------------------------------------------------------- |
| first argument  | yes      | The date to print, for example `page.date`.                                              |
| `date:"..."`    | no       | Use this date instead of the first argument, in `YYYY-MM-DD` format.                     |
| `format:"..."`  | no       | `strftime` format, for example `%d/%b/%Y`. Must not contain spaces. Default: the format of the page language in `assets/json/datelang.json`. |

```liquid
{% datelang page.date %}
{% datelang date:"2025-01-31" format:"%d/%b/%Y" %}
```

The format string cannot contain spaces, because arguments are split on whitespace. Use `-` or `/` between
the parts instead.

## Tabs and details are built by JavaScript

The `tabs` and `details` includes only mark the start and end of the block. A script on the page reads those
marks and builds the tab bar or the collapsible box.

## Next steps

- [Writing content](04-writing-content.md): front matter for posts, pages and pixels.
- [Appearance](08-appearance.md): colours and fonts that the helpers use.
- [SEO, security and analytics](11-seo-security-analytics.md): the Content Security Policy for external
  scripts and embeds (add the origin of any new embed there).
