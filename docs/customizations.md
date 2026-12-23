# Customizations

Every change made on top of the Academic Pages template is logged here, with its WordPress replacement (CLAUDE.md rule A5). The template's own files under `_layouts/`, `_sass/`, `assets/` and the existing `_includes/` files are not edited, with one exception Dikshya approved on Dec 11, 2026: `_includes/footer/custom.html` (see "Math script" under Design). Custom code lives only in the head hook `_includes/head/custom.html` (it holds the template's own jQuery and icon tags, plus four lines that load the site design, sharing tags, Google Scholar tags and structured data) and in new files under `_includes/custom/`.

This file is public (it is visible on GitHub, not on the website). It holds no private information.

## Custom includes (`_includes/custom/`)

| File | What it does | Used by | WordPress replacement |
|---|---|---|---|
| `_includes/custom/video-embed.html` | Privacy-friendly YouTube embed (`youtube-nocookie.com`), lazy-loaded, 16:9 | `_pages/videos.md` | Core Embed block for YouTube with lazy loading, or a `[video id="..."]` shortcode |
| `_includes/custom/figure.html` | A figure: the image with its alt text and its width and height in pixels (A6), so the page holds its space and nothing jumps while it loads; lazy loading; the caption below it, with Markdown allowed. Called on one line of its own in a post or page. | Blog posts, first in `_posts/2026-12-23-south-carolina-rural-prenatal-telehealth-gap.md` | The core Image block with alt text and caption; WordPress adds width, height and lazy loading itself |
| `_includes/custom/about-intro.html` | Home page body: the long bio (it opens with the canonical one-liner), the research themes, the three newest papers, and the latest posts once there are any | `_pages/about.md` | A home page template part that reads the site options page, with query loops for papers and posts |
| `_includes/custom/site-style.html` | The site design: fonts, colours for light and dark mode, the profile column (one thin ring around the photo, visible links on phones), publication entries, footer, reduced motion. See "Design" below. | `_includes/head/custom.html` | `theme.json` (palette, font families, sizes) plus a short stylesheet in the child theme |
| `_includes/custom/seo-jsonld.html` | One JSON-LD block per page, from `identity.yml` and front matter: ProfilePage with the Person (home), ScholarlyArticle or Thesis with the abstract (papers), BlogPosting (posts), Event (talks), VideoObject (videos page), CollectionPage (list pages), WebPage (the rest) | `_includes/head/custom.html` | The SEO plugin's schema settings, or a small theme function |
| `_includes/custom/scholar-meta.html` | Google Scholar (Highwire Press) `citation_*` tags on paper pages: title, authors in order, date, journal or conference or university, volume, issue, pages, DOI; `citation_pdf_url` only when a PDF is hosted here | `_includes/head/custom.html` | A Scholar meta-tag plugin, or a small theme function on the publication post type |
| `_includes/custom/analytics.html` | Private visitor statistics with GoatCounter (decision D3, Dec 22, 2026): one async script, no cookies, about 3.5 KB, only in production builds. The site code is `goatcounter_code` in `_config.yml`; the pinned `count.v5.js` carries its integrity hash, so browsers refuse it if it ever changes. The dashboard at dikshya.goatcounter.com is visible only to Dikshya. | `_includes/head/custom.html` | GoatCounter's WordPress instructions (the same script tag in the theme's head) |
| `_includes/custom/social-meta.html` | The sharing tags the theme leaves out: `og:description` and `og:type` where missing, the share image's alt text, and `twitter:card` | `_includes/head/custom.html` | The SEO plugin's social settings |
| `_includes/custom/publication-item.html` | One publication in a list: title, authors with Dikshya's name in bold, venue and year, DOI and full-text links | `about-intro.html`, `_pages/publications.md`, `_pages/cv.md` | A publication entry block pattern inside a query loop for the publication post type |
| `_includes/custom/affiliations.html` | Lab and advisor lines, read from `_data/identity.yml` | `_pages/research.md` | A reusable block or a `[affiliations]` shortcode reading the same options |
| `_includes/custom/research-themes.html` | The research themes as a bulleted list, read from `_data/identity.yml` | `_pages/research.md` | A reusable block, or a `[research_themes]` shortcode that lists the theme terms |

## Tools

| File | What it does | WordPress replacement |
|---|---|---|
| `scripts/make-og-image.py` | Draws the share image `images/og-image.png` (1200 x 630) from `identity.yml`, `_config.yml` and the headshot. Replaces the template's script, which drew an "Academic Pages" card. Needs Pillow and PyYAML. | The same PNG set as the SEO plugin's default social image |
| `scripts/check-site.rb` | Reads the source files and the built site and reports against rules A1 to A7: titles, descriptions, canonical URLs, one H1, structured data on every page, Google Scholar and sharing tags, `robots.txt`, `llms.txt`, URL patterns, links (including letter case, and files on disk that git does not track), the sitemap, privacy, and git identity. Run it after every build (see `scripts/README.md`). | An SEO plugin's site health check plus a crawl of the live site (Screaming Frog or similar) |

## Configuration and data

| Change | File | Why | WordPress replacement |
|---|---|---|---|
| Site identity, domain, repository | `_config.yml` | `url` is `https://dikshyapanta.com` so canonical URLs and the sitemap use the real domain | Settings, General (site title and address) |
| URL patterns | `_config.yml` (`permalink`, `collections`, `defaults`) | Posts at `/blog/<slug>/`, publications at `/publications/<slug>/`, talks at `/talks/<slug>/`, with no dates in any URL | Settings, Permalinks (`/blog/%postname%/`); custom post types `publication` and `talk` with rewrite slugs |
| Only the collections in use | `_config.yml` | The template's teaching and portfolio collections and their sample content are removed; teaching is a plain page | Not needed |
| Future-dated items show | `_config.yml` (`future: true`) | A talk or paper dated after today is still listed | Scheduled posts publish themselves; set the status to Published |
| Author block mirrors `identity.yml` | `_config.yml` (`author:`) | The theme's sidebar reads `author:` and cannot read `_data/identity.yml`. The checker fails if the two differ. | Site options page feeding the sidebar block |
| No `social:` and no `og_image:` | `_config.yml` | The theme turns each into its own JSON-LD block. Leaving them unset avoids duplicate JSON-LD; `custom/seo-jsonld.html` writes the one block per page. | The SEO plugin's Person and Organization settings |
| Single sources | `_data/identity.yml`, `_data/navigation.yml`, `_data/videos.yml` | Rule A4 | Site options page, Appearance, Menus, a repeater field |
| Excluded from the build | `_config.yml` (`exclude:`) | `CLAUDE.md`, `SITE_PLAN.md`, `docs/`, `_inbox/`, `README.md`, `scripts/` and the lock files never reach the website | Not needed |
| Windows timezone data | `Gemfile` (`tzinfo-data`) | Windows has no timezone database, so Jekyll cannot build locally without it. Linux, including GitHub Actions, ignores the line. | Not needed |
| Deploy from `main` | `.github/workflows/jekyll.yml` | The template deploys from its own default branch name; this repository uses `main`. The template's other workflows were removed. | Hosting setup |
| Published by GitHub Actions | Repository settings, Pages, Source: GitHub Actions | GitHub's own branch builder uses Jekyll 3.10, which cannot read this theme's styles, so it failed on every push. Only `.github/workflows/jekyll.yml` builds and publishes the site. | Not needed |
| Custom domain | `CNAME`, and repository settings, Pages, Custom domain | Serves the site on `dikshyapanta.com`, with `www` redirecting to it. With GitHub Actions as the source, the domain comes from the settings; the `CNAME` file records it. | DNS and hosting setup |

## Pages

| Change | File | Why | WordPress replacement |
|---|---|---|---|
| Crawler rules | `robots.txt` (repository root) | Allows everyone, names the major AI crawlers, and points to the sitemap. Dikshya allows all AI crawlers. | The SEO plugin's robots.txt editor |
| Guide for AI assistants | `llms.txt` (repository root) | The one-liner, themes, papers with DOIs, talks, the ten newest blog posts, main pages and profile links, generated from site data so it never drifts | A page template that outputs plain text, or a small plugin |
| List pages built from data | `_pages/publications.md`, `talks.md`, `blog.md`, `videos.md`, `cv.md`, `sitemap.md`, `tag-archive.html` | They list items from collections and data files, so they need Liquid loops. This is the A3 exception for generated pages. | Archive templates, a Posts page, a Videos page with embeds, an HTML sitemap block |
| Includes in ordinary pages | `_pages/about.md`, `_pages/research.md` | Rule A4 forbids typing a fact twice, so these pages call an include that reads `identity.yml`. The checker allows only `{% include custom/... %}` lines in an ordinary page. | Reusable blocks |
| Tag page without the template include | `_pages/tag-archive.html` | The template's `group-by-array` include writes a third-party name and email address into an HTML comment on the page. The page now loops over Jekyll's own `site.tags`. The URL `/tags/` and the `#tag` anchors are unchanged. | Core tag archives (set the tag base to `tags`) |
| HTML sitemap | `_pages/sitemap.md` | The template footer links to `/sitemap/`; the page lists every page, paper, talk and post | An HTML sitemap block or plugin |
| Publication lists | `_pages/publications.md`, `_pages/cv.md` | They list papers with `custom/publication-item.html` instead of the template's `archive-single.html`, which shows no authors and repeats a "Download Paper" link | A query loop with the publication entry pattern |
| Hidden notes | All pages | A TODO is written as `[todo-id]: # (text)`, which no visitor sees. The checker lists them all and fails if a note would show on the page. | Not needed; the notes are removed before the content is imported |

## Images

| File | What it is | WordPress replacement |
|---|---|---|
| `images/profile/dikshya-panta-headshot-400.jpg` | The same headshot at 400 x 400 (22 KB) for the profile column, which shows it at up to 198 px. Search engines and the share card keep using the 800-pixel file. | A thumbnail size of the same Media Library image |
| `images/og-image.png` | The default share image: name, role, themes and headshot, drawn by `scripts/make-og-image.py` | The SEO plugin's default social image |
| `images/profile/dikshya-panta-headshot.jpg` | The one canonical headshot. A square crop of Dikshya's own portrait (the original stays in the private `_inbox/` folder), resized to 800 x 800 and saved as a JPEG with no embedded metadata, under 300 KB. It replaces the template's grey placeholder `images/profile.png`, which was deleted. | The Media Library image used for the author avatar and the Person settings |

## Design (Dikshya asked for it on Dec 11, 2026)

All of it lives in `_includes/custom/site-style.html`; no template file was edited. To undo it, remove the one include line from `_includes/head/custom.html`.

| Part | What it is | Why | WordPress replacement |
|---|---|---|---|
| Typefaces | Overpass (headings, menu, labels, the name beside the photo, footer, Previous and Next, tables, figure captions) and Source Serif 4 (reading text), loaded from Google Fonts with `display=swap` | Two families at most. Overpass is an open typeface drawn from US highway signage, a nod to mobility and wayfinding; Source Serif 4 is a reading face for long text. Google receives visitors' IP addresses when it serves the fonts; self-hosting the font files is the alternative if that matters later. | Font Library in `theme.json`, or the same Google Fonts link enqueued by the theme |
| Colours | White page, dark slate text, links in `#225ea8`; dark mode on `#101c28` with links in `#7cc0e0`. The accent colours come from the ColorBrewer YlGnBu ramp. Body text contrast is above 7:1 and link contrast above 6:1 in both modes. | One palette from a standard thematic-map scheme instead of the theme's grey default | `theme.json` colour palette, with a dark style variation |
| Headshot ring | One thin ring in the link colour around the photo, with a small gap (CSS only) | Dikshya asked for fewer rings (Dec 11, 2026); the first version drew five contour rings | A border rule on the avatar block |
| Profile on phones and tablets | Photo (120 to 140 px with its ring) beside the name, and every profile link visible as a row of tappable links; the theme's Follow button is hidden | Links were hidden behind a Follow menu and the photo was 36 px | The author block's mobile styles |
| Profile column on desktop | Sticky instead of fixed, so it stays in view while reading and stops where the page ends; long lines wrap instead of being cut off | With the fixed column, location lines were cut off and the footer covered the last links | Sidebar styles in the child theme |
| Footer | Part of the page at every width | The theme pinned it over the bottom of the screen on desktop, hiding about 120 px of reading space | Footer template part |
| Motion | The theme's fade-in (its `intro` animation) is replaced by content that is visible from the start; smooth scrolling is off for visitors who ask for reduced motion | Each page started invisible. Where animations are paused it stayed blank, which made Google's Lighthouse report "no content painted" on four of six runs (Dec 11, 2026). | Not needed |
| Faster first view | jQuery loads with `defer` (in the head hook), and resized local fallback fonts keep the text in place until the web fonts arrive. The font stylesheet still loads before the first paint: loading it later redrew the main paragraph and lowered the Lighthouse performance score from 97 to 74. | Google's Lighthouse report (Dec 11, 2026): jQuery delayed the first view by up to a second on a slow phone | The theme's own script loading; fonts through `theme.json` |
| No jumps while loading | Until the theme's menu script has sorted the links, they stay hidden (class `dp-menu-wait`, removed when the page is ready or after four seconds); the name stays on one line; the space under the menu bar on phones and the width of the profile icons are set from the start | Before, the menu rearranged and the page moved while scripts loaded. The theme's fade-in hid it; once that was gone, Lighthouse measured a layout shift of 0.60 and performance fell to 77 (Dec 11, 2026). This brought it to 0.015 on the home page and 0.17 on paper pages; the next row covers the rest. | The theme's menu block needs no script to fit |
| Steady while fonts load | The stand-in fonts have the web fonts' measured height as well as width; 1.5rem between the profile links on phones instead of 1.25rem; the menu bar is equally high on every page (the name always carries the 2px line it had on the home page) | At 412px wide a profile link was 3px from fitting on the row above: with a slightly narrower stand-in font it sat there first, then jumped almost 300px when the web font arrived, at the moment the title moved 3px. That gave a layout shift of 0.17 on paper pages (Dec 12, 2026). With late scripts and fonts it now measures 0.001 at most on Windows fonts and 0.002 with a narrower one. | Fonts through `theme.json`; check the author block's rows at 360 to 430px |
| Light or dark from the start | A short script in `site-style.html` sets the colour mode before anything is drawn, by the theme's own rules | With faster loading, dark mode would flash white first | The theme's dark style variation |
| Math script | `_includes/footer/custom.html` loads MathJax only when the page's content holds a formula (kramdown writes `$$...$$` as `\(...)` or `\[...]`) | The template loaded 213 KB on every page, about 23% of each download, though no page has a formula. The theme's documentation names this file as the place for custom scripts. | A math block that loads its script only where it is used |
| Code box colours | The BibTeX box uses three tones of the site's palette (contrast 5.9 or higher in light and dark mode) instead of the theme's code colours; the corner icon has no white tab, and scrollbars turn dark with the page | Contrast was 2.2 and 2.9 for entry types and titles in light mode, and 2.9 for field names in dark mode; 4.5 is the minimum. Found by Lighthouse on a paper page at desktop size (Dec 12, 2026) | The code block's colours in `theme.json`, or the syntax-highlighting plugin's palette |
| Share buttons | Bluesky and Mastodon buttons are darker (white text contrast 5.8 and 5.7 instead of 3.7 and 4.4), X keeps its dark blue in dark mode (6.5 instead of 2.0), and "Share on" is announced as a level 3 heading | Lighthouse accessibility check on a paper page (Dec 11, 2026) | Button colours in `theme.json` |
| Menu button name | A short script names the theme's icon-only menu button "More menu links" for screen readers | Lighthouse accessibility check (Dec 11, 2026): the template gives it no name | The theme's menu block already names its button |

## Template behaviour to know about (nothing changed)

| Item | What happens | What to do |
|---|---|---|
| Download Paper label | The template's `_includes/components/citations.html` prints a Recommended citation line and a link labelled Download Paper for `paperurl`. The label is hard-coded and A5 does not allow editing that file. | Where a DOI leads to a paywall, `paperurl` points to the free full text instead (see `content-model.md`). |
| Talk type line | The template's talk layout prints the talk type only from a field named `talk_type`; the content model uses `type` (rule A2), which the lists read. | Until a layout change is approved, state the type in the first sentence of each talk page. |
| Sass deprecation warnings | The build prints Sass warnings from the template's own styles. | Ignore; they come from the theme, not from this site. |
