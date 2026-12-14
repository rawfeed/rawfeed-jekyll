# Home and navigation

This page covers the first things visitors see: the home page with its terminal, the avatar, the menu in the
header, the social links and the footer.

## Home page and terminal

The home page is `index.md`. It uses the `home` layout, which shows your text and, when enabled, an interactive
terminal. Switch the layout with the CLI:

```sh
npm run home:about     # home layout: text and terminal
npm run home:blog      # blog layout: list of posts
```

The terminal appears only when both are true:

- `home.terminal.enable` is `true` in `_data/screen/home.yml`;
- `index.md` uses `layout: home`.

### Settings in `home.yml`

```yml
home:
  terminal:
    enable: true
    user: "rawfeed"        # text of the prompt
    hostname: "linux"       # text of the prompt
    signal: "#"            # prompt symbol
    welcome: "type 'help'"
    show_about_on_start: false
    error: ": command not found."
    no_socials: "No socials found"
    help:
      description: |
        Use the commands below:
      commands:
        title: ""
        description: ""
      menu: |
        about ------------- A brief summary about 'rawfeed'
        socials ----------- Links to my active social networks
        clear ------------- Clear the terminal screen (or press Esc)
        date -------------- Print the system date and time
        help -------------- Print this menu
```

| Key                         | Description                                                                 |
| --------------------------- | --------------------------------------------------------------------------- |
| `enable`                    | `true` shows the terminal on the home page.                                 |
| `user`, `hostname`, `signal`| Parts of the terminal prompt.                                               |
| `welcome`                   | Placeholder shown in the command input.                      |
| `show_about_on_start` | Set to `true` to print the `about` content after a startup prompt, followed by an editable prompt. Defaults to `false`. |
| `error`                     | Text printed after an unknown command name.                                 |
| `no_socials`                | Text printed by `socials` when no links are set.                            |
| `help.description`          | Introduction line shown above the help list.                                |
| `help.commands.title`       | Heading of the command list.                                                |
| `help.commands.description` | Heading of the description column.                                          |
| `help.menu`                 | The text printed by `help`. It is display text only.                        |

### Built-in commands

The theme defines the commands. The configuration controls the help text.

| Command    | What it does                                                    |
| ---------- | --------------------------------------------------------------- |
| `help`     | Prints the available commands and their descriptions                                |
| `about`    | Prints the content of `index.md`                                |
| `socials`  | Prints the links from [`socials.yml`](#social-links)            |
| `date`     | Prints the current date and time                                |
| `clear`    | Clears the screen. `Esc` does the same                          |
| `theme [light\|dark\|toggle\|auto]` | Show the current theme, save a choice, or return to the system preference with `auto`. |
| `lang [code]` | List configured languages or follow the language selector's link. Codes such as `pt-BR` and `pt_BR` are equivalent. |
| `ls` | List links to the home page and the destinations in the main menu. |
| `cd [path]` | Open a path shown by `ls`. Use `cd` or `cd ~` to return to the current language's home. |
| `pwd` | Show the current URL path, including the base URL prefix. |
| `whoami` | Show the configured terminal user. |
| `hostname` | Show the configured terminal hostname. |
| `history` | Show the numbered command history for the current page, including the current call. Reloading or navigating resets it. |

Configure the new help descriptions in `home.terminal.help.extra` and the language and path errors in
`home.terminal.messages`. Put translated values in the corresponding language's `home.yml`.
Clearing the screen leaves the session history available with the arrow keys.

Activate the terminal title to maximize or restore it. The terminal works on small screens, and the text view is available when the terminal or JavaScript is disabled. Use ↑ and ↓ to recall commands.

The terminal appends the new commands to older `help.menu` definitions. An existing entry for one of those commands keeps its description.

## Avatar

The avatar is the picture in the header. It has a light and a dark version, which switch with the theme toggle.

1. Create `assets/images/` in your site if it does not exist.
2. Put three images in it: a front image for the light theme, a front image for the dark theme and a back image.
   A 4 x 4 image size is recommended.
3. Set the paths in `_data/screen/navbar.yml`:

```yml
navbar:
  avatar:
    open: true
    flip: true
    image:
      front:
        light: "/assets/images/avatars/light.png"
        dark: "/assets/images/avatars/dark.png"
      back: "/assets/images/avatars/back.png"
```

| Key                  | Description                                                                                       |
| -------------------- | ------------------------------------------------------------------------------------------------- |
| `flip`               | `true` enables the flip animation on the avatar.                                                  |
| `open`               | `true` makes a click flip the avatar and open the back image in a larger preview.                 |
| `image.front.light`  | Front image for the light theme.                                                                  |
| `image.front.dark`   | Front image for the dark theme.                                                                   |
| `image.back`         | Back image, shown after the flip and in the preview.                                              |

The avatar is shown only when all three image paths point to files that exist. If one file is missing, the
avatar is hidden and the header shows the title only. The header title and description are set in the
`title` and `description` keys of the same `navbar` block.

The favicon (the browser tab icon) is a separate file: `assets/images/favicon.png`.

## Navigation menu

The menu is the row of links under the header. It has the built-in sections (home, blog, pixels, pub) and one
entry for each page you add.

### Built-in entries

The text of each built-in entry comes from its `title` in `navbar.yml`:

```yml
navbar:
  menu:
    title: "menu"
    label: "Main menu"   # accessible name of the menu, read by screen readers
    home:
      emoji: "🏠"
      title: "/home"
    blog:
      emoji: "📝"
      title: "weblog"
      subtitle: "posts"
      search:
        emoji: "🔍"
        title: "search"
      tags:
        emoji: "🔖"
        title: "tags"
      feed:
        emoji: "📰"
        title: "feed"
    pixels:
      emoji: "📷"
      title: "pixels"
    pub:
      emoji: "📂"
      title: "pub"
```

The `blog` entry also has links for search, tags and the feed. Pages with the `blog/archive` layout (the archive by
year and the categories page, once published) are listed in this submenu too, between `tags` and `feed`, and not in
the main menu. The `pixels` entry appears when the pixels section is
enabled. The `pub` entry appears when the `pub/` folder has files. See [Blog](07-blog.md) for the blog
entries.

The Unix menu leaves decorative emoji out of the visible links.

### Pages in the menu

A page is added to the menu by its front matter in `_pages/`:

| Front matter key | Effect                                                                                  |
| ---------------- | --------------------------------------------------------------------------------------- |
| `in_menu`        | `true` adds the page to the menu. `false` keeps it out.                                 |
| `order`          | Position in the menu. Lower numbers come first.                                         |
| `emoji`          | Legacy decorative menu icon.                                           |
| `title`          | Text of the menu link. It is shown in lowercase.                                        |
| `published`      | A page with `published: false` is not shown in the menu.                                |

The navbar has three more texts, all in `navbar.yml`: `skip_link` (the "skip to content" link for keyboard users),
`theme_toggle` (the name of the light/dark button) and `avatar.label` and `avatar.modal_label` (the name of the avatar
when it opens a picture). They are translated like the other texts.

For example, the sample pages use these values:

```yml
# _pages/contact.md
order: 3
emoji: ✉️
in_menu: true
```

Pages are listed in ascending `order`. The `licenses` page has `in_menu: false`, so it is reachable only through the
footer link.

## Social links

The social links are set in `_data/screen/socials.yml`:

```yml
socials:
  enable: true
  description:
    text: |
      These are my social networks:
    terminal:
      about:
        description: |
          If you want to know our other links, use the "socials" command.
      command:
        description: |
          Click on a link and go directly to my social network:
  links:
    - title: github
      url: https://github.com/your-user
    - title: mastodon
      url: https://example.social/@your-user
```

| Key                                | Description                                                                   |
| ---------------------------------- | ----------------------------------------------------------------------------- |
| `enable`                           | `true` shows the links on the home page.                                      |
| `description.text`                 | Text shown above the links on the home page.                                  |
| `description.terminal.*`           | Text shown by the terminal `about` and `socials` commands.                    |
| `links`                            | List of `title` and `url` pairs. Add as many as you need.                     |

If one of the links is `x.com`, the theme also adds the Twitter card meta tags for it.

The links are also printed by the `socials` terminal command and by the `markdown/socials` helper. See
[Markdown helpers](05-markdown-helpers.md#social-links).

## Footer

The footer is set in `_data/screen/footer.yml`:

```yml
footer:
  top_button:
    icon: ⇡
    enable: true
  copyright:
    title: "my-site"
    since: 2026
    message:
  licenses:
    title: "Licenses"
    page_url: "/licenses/"
  consent:               # optional analytics consent banner, off by default
    enable: false
    message: "This site uses analytics to count visits."
    accept: "Accept"
    decline: "Decline"
    label: "Cookie consent"
  message: |
    Your impactful phrase!
```

| Key                          | Description                                                                 |
| ---------------------------- | --------------------------------------------------------------------------- |
| `top_button.enable`          | `true` shows a "back to top" button.                                        |
| `top_button.icon`            | Character used for the button, for example `⇡` or `↑`.                      |
| `copyright.title`            | Name in the copyright line. Defaults to the theme name.                     |
| `copyright.since`            | Year shown after the copyright symbol and the title.                        |
| `copyright.message`          | Optional text after the copyright line.                                     |
| `licenses.title`, `page_url` | Text and link of the licenses link in the footer.                           |
| `consent.*`                  | The consent banner for analytics. See [SEO, security and analytics](11-seo-security-analytics.md#consent-banner-optional). |
| `message`                    | Markdown text shown in the middle of the footer.                            |

### The theme credit

The footer always ends with **Using the rawfeed theme for Jekyll**. The theme is released under
[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), and that license requires the credit to stay. Do not
remove or hide it. You can keep your own text in `message` and `copyright`.

## Next steps

- [Configuration](03-configuration.md): the other `_data/screen` files.
- [Appearance](08-appearance.md): colours, fonts and the light and dark themes.
- [Blog](07-blog.md): the blog entries in the menu, search and tags.

The `pub` link in the site navigation opens the public files index in a new browser tab. It is shown when the site has files in `pub/`.
