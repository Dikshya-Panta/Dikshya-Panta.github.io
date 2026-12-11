# Customizations

Every change made on top of the Academic Pages template is logged here, with its WordPress replacement (CLAUDE.md rule A5). The template's own files under `_layouts/`, `_sass/`, `assets/` and the existing `_includes/` files are not edited. Custom code lives only in the head hook `_includes/head/custom.html` (it holds the template's own jQuery and icon tags; our additions arrive in Phase 2) and in new files under `_includes/custom/`.

This file is public (it is visible on GitHub, not on the website). It holds no private information.

## Custom includes (`_includes/custom/`)

| File | What it does | Used by | WordPress replacement |
|---|---|---|---|
| `_includes/custom/video-embed.html` | Privacy-friendly YouTube embed (`youtube-nocookie.com`), lazy-loaded, 16:9 | `_pages/videos.md` | Core Embed block for YouTube with lazy loading, or a `[video id="..."]` shortcode |
| `_includes/custom/about-intro.html` | Home page text: the long bio (it opens with the canonical one-liner), the one-liner alone until the bio is approved, and the latest posts | `_pages/about.md` | A reusable block pattern or template part that reads the site options page |
| `_includes/custom/affiliations.html` | Lab and advisor lines, read from `_data/identity.yml` | `_pages/research.md` | A reusable block or a `[affiliations]` shortcode reading the same options |
| `_includes/custom/research-themes.html` | The research themes as a bulleted list, read from `_data/identity.yml` | `_pages/research.md` | A reusable block, or a `[research_themes]` shortcode that lists the theme terms |

## Tools

| File | What it does | WordPress replacement |
|---|---|---|
| `scripts/check-site.rb` | Reads the source files and the built site and reports against rules A1 to A7: titles, descriptions, canonical URLs, one H1, one JSON-LD block, URL patterns, links (including letter case, and files on disk that git does not track), the sitemap, privacy, and git identity. Run it after every build (see `scripts/README.md`). | An SEO plugin's site health check plus a crawl of the live site (Screaming Frog or similar) |

## Configuration and data

| Change | File | Why | WordPress replacement |
|---|---|---|---|
| Site identity, domain, repository | `_config.yml` | `url` is `https://dikshyapanta.com` so canonical URLs and the sitemap use the real domain | Settings, General (site title and address) |
| URL patterns | `_config.yml` (`permalink`, `collections`, `defaults`) | Posts at `/blog/<slug>/`, publications at `/publications/<slug>/`, talks at `/talks/<slug>/`, with no dates in any URL | Settings, Permalinks (`/blog/%postname%/`); custom post types `publication` and `talk` with rewrite slugs |
| Only the collections in use | `_config.yml` | The template's teaching and portfolio collections and their sample content are removed; teaching is a plain page | Not needed |
| Future-dated items show | `_config.yml` (`future: true`) | A talk or paper dated after today is still listed | Scheduled posts publish themselves; set the status to Published |
| Author block mirrors `identity.yml` | `_config.yml` (`author:`) | The theme's sidebar reads `author:` and cannot read `_data/identity.yml`. The checker fails if the two differ. | Site options page feeding the sidebar block |
| No `social:` and no `og_image:` | `_config.yml` | The theme turns each into its own JSON-LD block. Leaving them unset avoids duplicate JSON-LD; the one block per page is added in Phase 2. | The SEO plugin's Person and Organization settings |
| Single sources | `_data/identity.yml`, `_data/navigation.yml`, `_data/videos.yml` | Rule A4 | Site options page, Appearance, Menus, a repeater field |
| Excluded from the build | `_config.yml` (`exclude:`) | `CLAUDE.md`, `SITE_PLAN.md`, `docs/`, `_inbox/`, `README.md`, `scripts/` and the lock files never reach the website | Not needed |
| Windows timezone data | `Gemfile` (`tzinfo-data`) | Windows has no timezone database, so Jekyll cannot build locally without it. Linux, including GitHub Actions, ignores the line. | Not needed |
| Deploy from `main` | `.github/workflows/jekyll.yml` | The template deploys from its own default branch name; this repository uses `main`. The template's other workflows were removed. | Hosting setup |
| Custom domain | `CNAME` | Serves the site on `dikshyapanta.com` | DNS and hosting setup |

## Pages

| Change | File | Why | WordPress replacement |
|---|---|---|---|
| List pages built from data | `_pages/publications.md`, `talks.md`, `blog.md`, `videos.md`, `cv.md`, `sitemap.md`, `tag-archive.html` | They list items from collections and data files, so they need Liquid loops. This is the A3 exception for generated pages. | Archive templates, a Posts page, a Videos page with embeds, an HTML sitemap block |
| Includes in ordinary pages | `_pages/about.md`, `_pages/research.md` | Rule A4 forbids typing a fact twice, so these pages call an include that reads `identity.yml`. The checker allows only `{% include custom/... %}` lines in an ordinary page. | Reusable blocks |
| Tag page without the template include | `_pages/tag-archive.html` | The template's `group-by-array` include writes a third-party name and email address into an HTML comment on the page. The page now loops over Jekyll's own `site.tags`. The URL `/tags/` and the `#tag` anchors are unchanged. | Core tag archives (set the tag base to `tags`) |
| HTML sitemap | `_pages/sitemap.md` | The template footer links to `/sitemap/`; the page lists every page, paper, talk and post | An HTML sitemap block or plugin |
| Hidden notes | All pages | A TODO is written as `[todo-id]: # (text)`, which no visitor sees. The checker lists them all and fails if a note would show on the page. | Not needed; the notes are removed before the content is imported |

## Images

| File | What it is | WordPress replacement |
|---|---|---|
| `images/profile/dikshya-panta-headshot.jpg` | The one canonical headshot. A square crop of Dikshya's own portrait (the original stays in the private `_inbox/` folder), resized to 800 x 800 and saved as a JPEG with no embedded metadata, under 300 KB. It replaces the template's grey placeholder `images/profile.png`, which was deleted. | The Media Library image used for the author avatar and the Person settings |

## Template behaviour to know about (nothing changed)

| Item | What happens | What to do |
|---|---|---|
| MathJax | The template's footer hook (`_includes/footer/custom.html`) loads MathJax on every page. It is a large script and A5 does not allow editing that file. | Leave it, or ask Dikshya to approve a logged change that removes it. |
| Share image | `images/og-image.png` is the template's "Academic Pages" card. | Replace it in task P2-03 (the template's `scripts/make-og-image.py` can draw a new one). The checker flags it. |
| Download Paper label | The template's `_includes/components/citations.html` prints a Recommended citation line and a link labelled Download Paper for `paperurl`. The label is hard-coded and A5 does not allow editing that file. | Where a DOI leads to a paywall, `paperurl` points to the free full text instead (see `content-model.md`). |
| Talk type line | The template's talk layout prints the talk type only from a field named `talk_type`; the content model uses `type` (rule A2), which the lists read. | Until a layout change is approved, state the type in the first sentence of each talk page. |
| Sass deprecation warnings | The build prints Sass warnings from the template's own styles. | Ignore; they come from the theme, not from this site. |
