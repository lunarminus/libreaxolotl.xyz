# LibreAxolotl

The source of <https://libreaxolotl.xyz/>: a personal website with blog posts, a list of coding projects and a few links.

You write posts as plain text files (Markdown). A program called [Hugo](https://gohugo.io/) turns them into ordinary HTML and CSS pages. You do not need Hugo on your computer or on the server: GitHub runs it for you.

## How publishing works

1. You change something on the `main` branch and push it.
2. GitHub builds the site (this takes a minute or two). You can watch it on the [Actions page](https://github.com/lunarminus/libreaxolotl.xyz/actions).
3. The finished pages land on a second branch called `site`. That branch holds only the built website: no Markdown, no templates, no settings.
4. On the server, you run one command, `sync-site`, which downloads the `site` branch and puts it in place.

```sh
# on your computer
git add content/blog/my-first-pond.md
git commit -m "New post: My first pond"
git push

# a minute or two later, on the server, as root
sync-site
```

If the build fails (for example because of a typo in a post's header), the `site` branch is left alone, so the live site cannot break. GitHub normally emails you, and the Actions page shows which step failed and why. Fix it and push again.

Nothing reaches the live site until you run `sync-site` on the server.

## Writing a post

Create one file per post in `content/blog/`. The file name becomes the address, so `content/blog/my-first-pond.md` is published at `https://libreaxolotl.xyz/blog/my-first-pond/`. Use lowercase letters, digits and hyphens in the name.

Every post starts with a short header between two `---` lines, then the text:

```markdown
---
title: "My first pond"
date: 2026-12-20
summary: "One sentence that appears under the title in the list of posts."
tags: ["hugo", "css"]
---

The post starts here. This is an ordinary paragraph.

## A heading inside the post

More text, with a [link](https://example.org/) and some `inline code`.
```

- `title` and `date` are required. Write the date as year-month-day. Posts are listed newest first.
- Type quotes, apostrophes and dashes the ordinary way (`"`, `'`, `--`). The site turns them into their typographic forms, in the title as well as in the text. Apart from that a title is shown letter for letter: Markdown such as `*stars*` has no effect in it.
- `summary` and `tags` are optional; leave the lines out if you do not want them. The summary is the sentence shown under the title in the lists of posts. Every post in a list also gets a "peek at the first lines" fold-out with the opening of the post, so a post without a summary still has something to show. Tags are lowercase words.
- A post is published as soon as its file is in `content/blog/` and pushed, whatever its date says. Keep unfinished posts in `drafts/` (see below).

If you have Hugo installed, `hugo new content blog/my-first-pond.md` creates the file with the header already filled in. Making the file by hand works just as well.

### Markdown that matters

````markdown
## Section heading        (start at ##; the post's title is the page's main heading)
### Smaller heading

*italic*, **bold**, `inline code`, [link text](https://example.org/)

- a list item
- another one

1. a numbered item
2. another one

> A quotation.

![Description of the picture](/images/pond.png "An optional caption")

| Column | Another |
| ------ | ------- |
| cell   | cell    |

```python
# A code block: three backticks, then the language name, for coloured code.
print("hello, pond")
```
````

- Name the language after the opening backticks (`python`, `sh`, `rust`, `html`, `toml` and so on) to get syntax colouring. With no language the block is shown plain. Long lines scroll sideways inside the block.
- To number the lines of a code block, write `{linenos=true}` after the language name (`` ```python {linenos=true} ``). `{hl_lines=[2,5]}` marks lines 2 and 5; both can be combined, separated by a comma.
- Pictures: put the file in `static/images/` and refer to it as `/images/<file name>`. Always write a description between the square brackets; it is what screen readers read out. The text in quotes is optional and becomes a caption under a picture that stands on a line of its own. If the file is not there (or its name is mistyped, capitals included), the build stops and names the post and the picture. Pictures on other websites are refused the same way: the site only shows its own.
- Write posts in Markdown only. HTML tags typed into a post (for example `<div>` or `<kbd>`) are not allowed and make the build fail, which keeps the "no JavaScript, no surprises" promise honest. Comments (`<!-- like this -->`) are fine and never appear on the site.

## Drafts

Keep unfinished posts in the `drafts/` folder at the top of the repository. Create it if it is not there:

```sh
mkdir -p drafts
```

Git ignores that folder, so a draft is never committed or pushed. This matters because the repository is public: anything you commit can be read by anyone, even if it is not on the website yet, and stays in the history even if you delete it later.

When a post is ready, move it and publish:

```sh
mv drafts/my-first-pond.md content/blog/
git add content/blog/my-first-pond.md
git commit -m "New post: My first pond"
git push
```

Drafts exist only on your computer, so back them up yourself if they matter.

## Adding a project

Projects live in `data/projects.toml`. Add one block per project:

```toml
[[project]]
name = "my-project"
description = "One or two sentences about what it does."
url = "https://github.com/lunarminus/my-project"
tags = ["rust", "cli"]
```

- `url` is the project's GitHub repository. The card on the site links straight to it; there are no separate project pages.
- `tags` are short labels, by habit in lowercase (`"rust"`, `"c++"`, `"web audio"`). They become the chips above the cards: choosing one makes the projects without that tag step back. Capital letters make no difference (`"CSS"` and `"css"` are the same tag); otherwise a tag must be spelled the same on every project that shares it. The chips appear once there are at least two projects and at least two different tags.

For a project you helped with but did not start, add two more lines to its block:

```toml
[[project]]
name = "their-project"
description = "One or two sentences about what it does."
url = "https://github.com/someone/their-project"
tags = ["python"]
role = "contributor"
by = "someone"
```

- `role = "contributor"` marks the project as somebody else's. Its card says so under the title ("contributed to a project by someone"), and it is listed after your own projects, wherever its block is in the file. Leave the line out for your own projects.
- `by` is whose project it is: a name or a GitHub user name. Without it the card says "contributed to someone else's project". It belongs only with `role = "contributor"`: if a block has `by` but not that line (or the word is misspelled), the build stops and names the project, so that somebody else's project is never shown as yours.

## Social links

The buttons under "Around the pond" are listed in `hugo.toml`, one block each:

```toml
[[params.socials]]
  name = "Code"
  url = "https://github.com/lunarminus"
  icon = "code"
```

- `name` is the text on the button, `url` is where it goes.
- `icon` is one of `code`, `fediverse`, `rss`, `email` or `link`. Anything else is shown with the `link` icon.
- To remove a button, delete its block. To add one, copy a block and change it. `hugo.toml` has commented-out examples for a fediverse profile and an email address.

Remember that an email address in this file is public twice over: on the website and in this repository.

## About text and the greeting

- The About page, and the short blurb under "Around the pond" on the home page, come from `content/about.md`. Edit the text below the header.
- The greeting at the top of the home page and the line under it are `greeting` and `lede` in the `[params]` part of `hugo.toml`. The comments in that file explain the details.

## The server

The server only ever receives finished files. It needs no Hugo and no git, just what FreeBSD ships with.

### First-time setup

Run these on the server as root.

1. Install the update script. It is short; read it first if you like, since it runs as root.

   ```sh
   fetch -o /usr/local/sbin/sync-site https://raw.githubusercontent.com/lunarminus/libreaxolotl.xyz/main/deploy/sync-site.sh
   chmod 755 /usr/local/sbin/sync-site
   ```

2. Download the site for the first time. This creates `/usr/local/www/libreaxolotl.xyz`.

   ```sh
   sync-site
   ```

3. Tell Caddy to serve that folder. Open [`deploy/Caddyfile.example`](deploy/Caddyfile.example), copy its `libreaxolotl.xyz { ... }` block into the server's Caddyfile (usually `/usr/local/etc/caddy/Caddyfile`), then check and reload:

   ```sh
   caddy validate --config /usr/local/etc/caddy/Caddyfile
   service caddy reload
   ```

### Updating the site

After GitHub has finished building:

```sh
sync-site
```

The script downloads the `site` branch, checks that it unpacked properly and contains the home page, and only then swaps it in. If anything goes wrong it says so and leaves the live site untouched. Caddy does not need a restart.

With the example Caddy settings, visitors' browsers may show the old pages for up to five minutes after an update.

### Going back to the previous version

Each update keeps the version it replaced in `/usr/local/www/libreaxolotl.xyz.previous`. To put it back:

```sh
mv /usr/local/www/libreaxolotl.xyz /usr/local/www/libreaxolotl.xyz.bad
mv /usr/local/www/libreaxolotl.xyz.previous /usr/local/www/libreaxolotl.xyz
```

Then fix the problem on `main`, push, and run `sync-site` again. Delete the `.bad` folder when you no longer need it.

### A different folder

To serve the site from somewhere else, give the folder as an argument, and change the `root` line in the Caddyfile to match:

```sh
sync-site /some/other/folder
```

## Previewing on your computer (optional)

You only need this if you want to see changes before pushing them.

1. Download Hugo **0.172.0**, the "extended" build for your system, from the [Hugo releases page](https://github.com/gohugoio/hugo/releases/tag/v0.172.0). It is a single program called `hugo`; unpack it somewhere on your `PATH`. Use this exact version: it is the one GitHub builds with, and other versions may behave differently.
2. In the repository folder, run:

   ```sh
   hugo server
   ```

3. Open <http://localhost:1313/>. The page refreshes when you save a file. Press Ctrl-C to stop.

The preview adds a small live-reload script to each page so it can refresh itself. That script exists only in the preview; it is never part of the published site. `hugo server --disableLiveReload` turns it off.

To preview a draft, copy it into `content/blog/` while the preview is running, and take it out again (or simply do not `git add` it) until it is ready.

To run exactly the build GitHub runs:

```sh
hugo --gc --minify --panicOnWarning
```

It writes the site to `public/`, which git ignores.

## Where things are

| Path | What it is |
| ---- | ---------- |
| `content/blog/` | Blog posts, one Markdown file each. |
| `content/about.md` | The About text. |
| `data/projects.toml` | The list of projects. |
| `hugo.toml` | Site settings: title, greeting, social links. |
| `drafts/` | Unfinished posts. Ignored by git, never published. |
| `static/` | Files copied to the site as they are: the favicon, pictures for posts. |
| `layouts/` | The HTML templates for every kind of page. |
| `assets/css/` | The site's styles. |
| `archetypes/blog.md` | The starting template `hugo new content` uses for a post. |
| `.github/workflows/build.yml` | The instructions GitHub follows to build and publish. |
| `.github/scripts/no-javascript.py` | The check, run on GitHub after every build, that no JavaScript got into the pages. |
| `deploy/sync-site.sh` | The update script that runs on the server. |
| `deploy/Caddyfile.example` | Example web server settings. |

Two folders appear when you run Hugo locally and are ignored by git: `public/` (the built site) and `resources/` (Hugo's cache).

## Rules the site keeps

- **No JavaScript.** Everything, including the theme switch, the fold-outs and the project filter, is HTML and CSS. The build on GitHub stops if a `<script>` element, an inline event handler (`onclick=` and the like) or a `javascript:` address ever turns up in a page. Writing *about* `<script>` is fine in a post's title, in `inline code` and in code blocks; typed bare in the body or the summary it counts as an HTML tag and stops the build.
- **No third-party requests.** No web fonts, analytics, trackers, embeds or files loaded from other sites. Fonts are the ones already on the visitor's device. Pictures are served from this site.
- **Styles live in one stylesheet.** No styles are written into the pages themselves, so the server can send a strict Content-Security-Policy (see `deploy/Caddyfile.example`) that tells browsers to refuse anything else.
- **The server gets only finished files.** Source and settings stay on `main`; the server downloads the `site` branch.

## Updating Hugo

The Hugo version GitHub uses is fixed in `.github/workflows/build.yml`, at the top, as `HUGO_VERSION` together with a checksum, `HUGO_SHA256`. The comment next to them explains how to change both. There is no need to update unless you want a newer Hugo; if you do, preview locally with the same version first.

## Licence

Everything in this repository is released under the GNU General Public License, version 3. The full text is in `LICENSE`.
