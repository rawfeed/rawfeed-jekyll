# Appearance

This page covers the visual settings of your site: the light and dark modes, custom colors, fonts and layout,
the favicon, and the avatar images.

## Light and dark mode

Visitors switch between the light and the dark theme with the moon/sun button. The choice is saved in the
browser (`localStorage`), so it is kept on the next visit. There is nothing to configure for this.

A visitor who has not chosen yet gets the theme of the operating system (`prefers-color-scheme`), with no flash of the
wrong theme on load, and the site follows the system if it changes. The system preference is not saved; only a click on
the button is. The Giscus comment box follows the theme in use (set `theme_light` and `theme_dark` in `blog.yml`).

The colors come from CSS custom properties (variables) that the theme writes for each mode. You can override
them in your site without touching the theme files.

## Custom colors

Create the file `assets/css/custom.css` in your site. The theme loads it after its own stylesheet, but only
when the file exists. Use one block per mode:

```css
:root[data-theme="light"] {
  --bg-color: #c2c2c2 !important;
  --primary-color: blue !important;
  --text-color: black !important;
}

:root[data-theme="dark"] {
  --bg-color: #222222 !important;
  --primary-color: cyan !important;
  --text-color: white !important;
}
```

> **Note:** keep the `!important` flag. Without it, the theme's own declarations can take precedence over yours.

Changes are picked up on the next build or `npm run serve`.

### Most useful variables

Every key of the color maps in `_sass/theme/_light.scss` and `_sass/theme/_dark.scss` is emitted as a CSS
variable named `--<key>`. The table lists the ones you are most likely to change. Values are the theme defaults.

| Variable | Light | Dark | Used for |
|---|---|---|---|
| `--bg-color` | `#f3f3f3` | `#181818` | Page background |
| `--text-color` | `#020202` | `#d5d5d5` | Main text |
| `--text-muted-color` | `#3e3e3e` | `#9b9b9b` | Secondary text |
| `--primary-color` | `#a00` | `#5ebdac` | Links, buttons, accents |
| `--border-color` | `#dfdfdf` | `#373737` | Borders |
| `--code-color` | `#db3688` | `#f55ca8` | Inline code |
| `--code-block-header-color` | `#f5f5f5` | `#141414` | Code block header |
| `--blockquote-bg-color` | `#e4e4e4` | `#131313` | Blockquotes |
| `--details-bg-color` | `#fbfbfb` | `#383838` | Collapsible `details` blocks |
| `--summary-bg-color` | `#fbfbfb` | `#303030` | `summary` line |
| `--card-bg-color` | `#f3f3f3` | `#181818` | Cards |
| `--tags-bg-color` | `#e8e8e8` | `#1e1e1e` | Blog tag badges |
| `--footer-bg-color` | `#f3f3f3` | `#111111` | Footer background |
| `--terminal-color` | `#131313` | `#97ff97` | Home terminal text |
| `--terminal-bg-color` | `#ffffff` | `#000000` | Home terminal background |
| `--table-tr-odd-bg-color` | `#f3f3f3` | `#313131` | Odd table rows |
| `--table-tr-even-bg-color` | `#e7e7e7` | `#181818` | Even table rows |

Example: a dark theme with a green accent only:

```css
:root[data-theme="dark"] {
  --primary-color: #7cff6b !important;
}
```

To see every variable, open the two SCSS files listed above. To add a new color, change the `_sass` source in
the theme, not the CSS of your site.

## Fonts, size and layout

The general look is set in `_data/generic.yml`:

| Key | Default | Effect |
|---|---|---|
| `default.font.style` | `monospace` | Font family. Options are listed in the file comments, for example `'Ubuntu', sans-serif`, `'Inconsolata', monospace`, `'JetBrains Mono', monospace`, `'Roboto Mono', monospace`, `'Open Sans', sans-serif`. |
| `default.font.size` | `16.34px` | Base font size. |
| `default.font.spacing` | `-0.05em` | Letter spacing. |
| `default.width` | `860` | Content width in pixels. |
| `default.background_focus` | `true` | Adds the framed "focus" background to the main content (applied from 600 px wide screens). |
| `default.rounding` | `false` | Rounds the corners of the frames (applied from 600 px wide screens). |
| `default.user_select` | `none` | `none` blocks text selection on the site; `text` allows it. |
| `default.separator` | `⨟` | Separator used in the social links line. |

### Icons

The icons of the theme (theme toggle, language switch, copy button) are Font Awesome Free icons stored in the
stylesheet as small SVG masks. They keep the Font Awesome class names, such as `<i class="fa-solid fa-sun"></i>`, and
follow the text colour and size. Only these icons exist: `sun`, `moon`, `clipboard`, `check`, `xmark`, `language`
and `earth-americas`. If a post uses another Font Awesome icon, add a rule for it in `assets/css/custom.css` (see
`_sass/components/_icons.scss`). The icons are CC BY 4.0 (`assets/icons/FONTAWESOME-LICENSE.txt`).

### Accessibility

- **Skip link:** the first Tab on any page shows "Skip to content", which jumps to the `<main>` area.
- **Reduced motion:** for visitors who ask the system to reduce motion, the avatar flip, transitions and animations
  are turned off, and the avatar picture opens right away.
- **Keyboard and screen readers:** the theme button is a real button with a name and a pressed state, the menu is a
  labelled navigation landmark, and the avatar can be opened with Enter or Space.
- **Texts:** the names used by screen readers are in `navbar.yml` (`skip_link`, `theme_toggle`, `menu.label`,
  `avatar.label`, `avatar.modal_label`) and can be translated like any other text.
- **Text selection:** `default.user_select: none` (the default) blocks selecting and copying text, and the site also
  blocks the right-click menu. This hurts people who rely on selection, translation or screen magnifiers. Set
  `user_select: text` in `generic.yml` to allow selection. The default stays `none` so existing sites do not change.

### Keyboard focus

Links, buttons and fields show a 2 px outline in the theme's primary colour (`--primary-color`, defined for both the
light and the dark theme) when you reach them with the keyboard. A mouse click does not show the outline. To change it
in `assets/css/custom.css`, override `:focus-visible`. Do not hide it with `outline: none`, because keyboard users
need it to see where they are. The two text inputs that draw their own focus, the home terminal prompt and the blog search field, show no frame.

Example: a wider page with a sans-serif font and selectable text:

```yml
default:
  width: 960
  user_select: text
  font:
    style: "'Open Sans', sans-serif"
    size: 16px
    spacing: 0em
```

The font families listed in the file are part of the theme and are served from your own site, with no request to Google
Fonts (see [Configuration](03-configuration.md)). If you use a font that is not in the list, add its `@font-face` rules in
`assets/css/custom.css`; without them the browser falls back to the generic family after the comma.

## Favicon

Place your icon at `assets/images/favicon.png` in your site. The theme links it as the page icon and as the
Apple touch icon. If your site has no file at that path, the theme's default icon is used.

## Avatar images

The avatar on the navigation bar uses three images, one for the front in light mode, one for the front in dark
mode and one for the back (shown when the avatar flips). Store them in `assets/images/` and set their paths in
`_data/screen/navbar.yml`. The avatar is shown only when all three files exist. The full navbar configuration,
including the avatar options, is described in [Home and navigation](06-home-and-navigation.md).

```yml
navbar:
  avatar:
    open: true
    flip: true
    image:
      front:
        light: /assets/images/avatars/light.png
        dark: /assets/images/avatars/dark.png
      back: /assets/images/avatars/back.png
```

The theme ships example files in `assets/images/avatars/`. Replace them with your own images, or keep the
same file names.

## See also

- [Configuration](03-configuration.md) for how `_data` files are organized.
- [Deployment](12-deployment.md) for building the site after you change the styles.
