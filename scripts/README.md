# scripts/

Utility scripts for the Academic Pages template, and the checker for this site.
Nothing in this folder is published on the website (`_config.yml` excludes it).

## `check-site.rb`

Checks the source files and the built site against the rules in `CLAUDE.md`
(A1 to A7): titles and descriptions, canonical URLs, one H1 per page, JSON-LD,
URL patterns, links (also their letter case, and linked files that git does not
track), the sitemap, privacy, the content model, and the git
history. It only reads; it never changes a file.

```
JEKYLL_ENV=production bundle exec jekyll build
bundle exec ruby scripts/check-site.rb
```

Options: `--strict` (items that belong to a later phase also fail; use before
go-live), `--verbose` (list every pass), `--no-git` (skip the git checks).
The exit code is 1 if any rule is broken. Requires only the gems already in the
`Gemfile` bundle (Nokogiri comes with `jemoji`). Logged in `docs/customizations.md`.

Two link checks exist because the local preview and GitHub differ. Windows
ignores letter case in file names and the preview reads every file on disk, while
GitHub Pages runs on Linux and builds only what is committed. So the checker
fails a link whose letter case differs from the real file, and a linked file that
git does not track.

## `make-isochrones.py`

Draws the contour rings that frame the headshot, in light and dark versions
(`images/site/isochrones-light.svg`, `images/site/isochrones-dark.svg`). The
colours come from the ColorBrewer YlGnBu ramp. Standard library only; the
output is the same every time.

```
python scripts/make-isochrones.py
```

The stylesheet sizes the photo to 76% of the ring box, so keep `PHOTO_R = 76`.

## `make-og-image.py`

Generates the default Open Graph / social preview image at
`images/og-image.png` (1200x630 PNG) used by `_includes/seo.html` when a page
does not define its own header image.

```
python3 scripts/make-og-image.py
```

Requirements:

- Python 3 with [Pillow](https://python-pillow.org) (`pip install Pillow`)
- A TrueType font; defaults to DejaVu Sans (`/usr/share/fonts/truetype/dejavu`),
  override with the `FONT_DIR` environment variable
- The site favicon at `images/favicon-512x512.png` (already in the template);
  it is composited as the card logo

The output is byte-reproducible for a given Pillow/font version and is committed
to the repo, so the build itself does not need Pillow.
