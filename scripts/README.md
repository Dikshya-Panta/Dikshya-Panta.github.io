# scripts/

Utility scripts for the Academic Pages template, and the checker for this site.
Nothing in this folder is published on the website (`_config.yml` excludes it).

## `check-site.rb`

Checks the source files and the built site against the rules in `CLAUDE.md`
(A1 to A7): titles and descriptions, canonical URLs, one H1 per page, structured
data, Google Scholar and sharing tags, `robots.txt` and `llms.txt`, URL patterns,
links (also their letter case, and linked files that git does not track), the
sitemap, privacy, the content model, and the git history. It only reads; it never
changes a file.

```
JEKYLL_ENV=production bundle exec jekyll build
bundle exec ruby scripts/check-site.rb
```

Options: `--strict` (items that belong to a later phase also fail; use before
go-live), `--verbose` (list every pass), `--no-git` (skip the git checks),
`--site=DIR` (check a build in another folder, so a running preview can stay up).
The exit code is 1 if any rule is broken. Requires only the gems already in the
`Gemfile` bundle (Nokogiri comes with `jemoji`). Logged in `docs/customizations.md`.

Two link checks exist because the local preview and GitHub differ. Windows
ignores letter case in file names and the preview reads every file on disk, while
GitHub Pages runs on Linux and builds only what is committed. So the checker
fails a link whose letter case differs from the real file, and a linked file that
git does not track.

## `make-og-image.py`

Draws the share image, `images/og-image.png` (1200x630), shown when a page of the
site is shared. The name, title, field, university, themes and headshot come from
`_data/identity.yml` and the address from `_config.yml`, so run it again after any
of those change.

```
python scripts/make-og-image.py
```

Needs [Pillow](https://python-pillow.org) and PyYAML. Fonts: Segoe UI on Windows,
DejaVu Sans on Linux; set `FONT_DIR` to use another folder. The site build does not
need this script, because the image is committed.
