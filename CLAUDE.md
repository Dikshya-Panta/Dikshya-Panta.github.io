# CLAUDE.md: Dikshya Panta's Personal Research Website

This repo is Dikshya Panta's personal academic website (Ph.D. Candidate, Geography, University of South Carolina), built on the **Academic Pages** Jekyll template and hosted on **GitHub Pages** at https://dikshyapanta.com. The goal is personal branding and one searchable home for her research: papers, talks, a short blog of recent updates, and YouTube videos.

Two design goals come before convenience on every change:
1. **Portable:** the site can move to self-hosted WordPress (WordPress.org) later **without changing a single URL** and without rewriting content.
2. **SEO-ready:** every page ships with what search engines, Google Scholar, and AI assistants need. SEO is never "added later".

**At the start of every session, read `SITE_PLAN.md`** (in this folder; it is private and never committed). It holds the strategy, open decisions, the task list (Section 11), and the editorial calendar. Work through tasks in order, skip any whose inputs are still marked `INPUT NEEDED`, tick finished tasks, and add a Changelog line at the end of each session.

Standing decisions: the name is always `Dikshya Panta` (exact spelling); all content is in English; all AI crawlers are allowed; site facts come from `_data/identity.yml`.

---

## Ground rules

1. **Never invent facts.** Do not guess authors, venues, years, DOIs, or abstracts. If a detail is missing, ask Dikshya or leave a clearly marked `TODO`.
2. **Copyright.** Only add a PDF to `files/` if Dikshya confirms she has the right to share it (preprint, accepted-manuscript policy, or open access). Otherwise link to the publisher's DOI page.
3. **One item = one file.** One markdown file per paper, post, or talk. Never combine items.
4. **Preview before pushing.** Run `bundle exec jekyll serve`, check `http://localhost:4000`, show Dikshya a summary of the changes, and push only after she says OK. GitHub redeploys in 1 to 3 minutes.
5. **Small, clear commits.** Example: `Add publication: telehealth prenatal care accessibility`.
6. **Tone.** Clear, professional, first-person-friendly academic writing. No hype, no filler.
7. **Commits are Dikshya's.** Git author is Dikshya Panta with her GitHub no-reply email. Never add `Co-Authored-By` trailers or any "Generated with" footer. Check `git log -1` after the first commit.
8. **Privacy.** Never publish a home street address, phone number, or other personal contact details. The public CV (PDF and HTML) shows email only.
9. **Her raw files live in `_inbox/`.** That folder is git-ignored and never published. Copy only cleared files out of it, with descriptive names, into `files/` or `images/`. Never commit anything directly from `_inbox/`.

---

## Architecture rules (portable to WordPress, SEO-ready)

### A1. Permanent, WordPress-compatible URLs

Use only these patterns. All lowercase, hyphens between words, trailing slash.

| Content | Source file | URL | WordPress equivalent later |
|---|---|---|---|
| Page | `_pages/<name>.md` | `/<name>/` | Page with slug `<name>` |
| Blog post | `_posts/YYYY-MM-DD-<slug>.md` | `/blog/<slug>/` | Post; permalink setting `/blog/%postname%/` |
| Publication | `_publications/YYYY-MM-DD-<slug>.md` | `/publications/<slug>/` | Custom post type `publication`, rewrite slug `publications` |
| Talk / poster | `_talks/YYYY-MM-DD-<slug>.md` | `/talks/<slug>/` | Custom post type `talk`, rewrite slug `talks` |
| Lists | `_pages/` | `/blog/`, `/publications/`, `/talks/` | Posts page and custom post type archives |
| Video | one entry in `_data/videos.yml` | shown on `/videos/` (no own URL) | Page with embed blocks |
| PDF | `files/<descriptive-name>.pdf` | `/files/<name>.pdf` | Copy the `files/` folder to the WordPress web root unchanged |
| Image | `images/<section>/<descriptive-name>.<ext>` | `/images/...` | Copy the `images/` folder unchanged (or import and redirect) |

**Slugs:** 3 to 6 meaningful words, no dates, unique across the whole site, never changed after publishing. If a change is unavoidable, add `redirect_from:` in the front matter (jekyll-redirect-from) and record it in `docs/redirects.md`.

The date stays in the **file name** (for sorting), never in the URL.

### A2. Front matter is the content model

Every content file uses exactly the fields in its template below, with the same names and formats (dates `YYYY-MM-DD`, authors as a list, keywords as a list). No ad hoc fields. If a new field is truly needed, add it to `docs/content-model.md` first, with its WordPress mapping, then use it everywhere.

### A3. Content files are plain Markdown

In posts, publications, talks, and ordinary pages, use only: headings, paragraphs, lists, links, images with alt text, tables, block quotes, and fenced code blocks (for BibTeX). **No** raw HTML, inline styles, Liquid tags, kramdown attribute lists (`{: .class}`), or theme-specific shortcodes.

Exceptions: the `citation` front matter field may use `<i>` around the journal name (the template expects it). Generated pages (`_pages/videos.md`, `llms.txt`, `robots.txt`) may use Liquid.

Anything reusable (video embed, figure with caption, callout) is an include under `_includes/custom/`. Later each one becomes a WordPress block or shortcode.

### A4. One source for each fact

- Facts about Dikshya: `_data/identity.yml`
- Videos: `_data/videos.yml`
- Menu: `_data/navigation.yml`

Pages, JSON-LD, `llms.txt`, and bios read from these files. Never hard-code the same fact in two places.

### A5. The theme stays replaceable

Do not edit the template's own files under `_layouts/`, `_sass/`, `assets/`, or existing `_includes/` files. Custom code goes only in:
- the template's head hook, `_includes/head/custom.html` (if the template has no such hook, add one include line to the head layout and log it), and
- new files under `_includes/custom/` (for example `seo-jsonld.html`, `scholar-meta.html`, `video-embed.html`).

Log every customization in `docs/customizations.md`: what it does, which file, and its WordPress replacement (plugin setting or theme function). Design changes happen only when Dikshya asks, and are logged too.

### A6. SEO on every page, every time

- Unique `title` (60 characters or fewer) and `description` (155 or fewer) in front matter. These feed the meta description, Open Graph, and Twitter tags.
- Canonical URL on `https://dikshyapanta.com`.
- Exactly one H1 (the page title). Body headings start at H2.
- One JSON-LD block per page. Check the template's own SEO include first; never output duplicates. Types: `ProfilePage`/`Person` (home), `ScholarlyArticle` (publication), `BlogPosting` (post), `VideoObject` (videos page), `Event` (talk, optional).
- Publication pages also carry Highwire `citation_*` meta tags. `citation_pdf_url` only when a PDF is hosted here.
- Images: descriptive file names, alt text, width and height set, under 300 KB.
- Internal links: every item links to related items (paper to its talks and posts, and back).
- Update `last_modified_at` on meaningful edits (feeds `dateModified` and the sitemap).
- Every page is reachable from the menu or a list page within 3 clicks.
- No heavy scripts. Lazy-load embeds. Lighthouse SEO and accessibility scores of 90 or higher.

### A7. Repo hygiene

- `.gitignore` contains: `_inbox/`, `SITE_PLAN.md`, `.claude/settings.local.json`, `_site/`.
- `_config.yml` `exclude:` contains: `CLAUDE.md`, `SITE_PLAN.md`, `docs/`, `_inbox/`, `README.md`.
- `CLAUDE.md` and everything in `docs/` are visible on GitHub, so they hold no private information.

---

## Folder structure

```
CLAUDE.md                this file (public on GitHub, not on the website)
SITE_PLAN.md             private plan (git-ignored)
_inbox/                  Dikshya's raw files: headshot, CV, PDFs, notes (git-ignored)
_config.yml              site settings, plugins, exclude list
_data/
  identity.yml           all facts about Dikshya (single source)
  navigation.yml         menu
  videos.yml             YouTube videos, newest first
_pages/                  about (home), research, publications, talks, blog, teaching, videos, cv, recognition
_publications/           one .md per paper
_talks/                  one .md per talk or poster
_posts/                  one .md per blog post
_includes/head/custom.html   the single head hook for custom tags
_includes/custom/        custom includes (SEO, Scholar tags, video embed)
files/                   cleared PDFs only
images/<section>/        photos and figures, descriptive names
docs/                    content-model.md, customizations.md, redirects.md, paper-launch-checklist.md
robots.txt, llms.txt     generated from _data
CNAME                    dikshyapanta.com (do not delete)
```

If a folder or page does not exist yet, create it. Delete all template sample content ("Paper Title Number 1", sample posts and talks).

---

## Template: Publication

**File:** `_publications/YYYY-MM-DD-<slug>.md` (the date is the publication date shown on the CV)

````markdown
---
title: "Full Paper Title"
collection: publications
permalink: /publications/<slug>/
date: YYYY-MM-DD
last_modified_at: YYYY-MM-DD
description: "155 characters or fewer: what the paper shows, written for search results."
excerpt: "One or two plain-language sentences shown on the Publications list."
authors:
  - "Dikshya Panta"
  - "Coauthor Name"
venue: "Journal or Conference Name"
venue_type: journal          # journal | conference | report | thesis
volume: ""
issue: ""
pages: ""                    # page range or article number
doi: "10.xxxx/xxxxx"
paperurl: "https://doi.org/10.xxxx/xxxxx"
pdf: ""                      # /files/<name>.pdf only if sharing is allowed
citation: 'Panta, D., & Coauthor, A. (YYYY). Full paper title. <i>Journal Name</i>, volume(issue), pages. https://doi.org/10.xxxx/xxxxx'
keywords: [keyword one, keyword two, keyword three]
---

## Summary

Two or three plain-language sentences.

## Key findings

- Three to five bullets.

## Abstract

The author-written abstract.

## Presented at

- [Event name, City, Month Year](/talks/<slug>/)

## Cite this

APA: Panta, D., & Coauthor, A. (YYYY). ...

```bibtex
@article{panta_YYYY_keyword,
  ...
}
```

## Links

[DOI](https://doi.org/10.xxxx/xxxxx) · [PDF](/files/<name>.pdf) · [Code](URL) · [Data](URL)
````

Notes:
- `paperurl` is the DOI link unless a cleared PDF exists in `files/`.
- Remove empty fields' links from **Links** and drop sections with nothing in them (for example **Presented at**).
- Work in progress is **not** a publication page. It goes in the "In progress" list on the Research page.

---

## Template: Blog post

**File:** `_posts/YYYY-MM-DD-<slug>.md`

```markdown
---
title: "Post Title"
permalink: /blog/<slug>/
date: YYYY-MM-DD
last_modified_at: YYYY-MM-DD
description: "155 characters or fewer, for search results."
tags: [research update, telehealth]
related: [/publications/<slug>/]
---

One or two sentences on what this post is about.

## What I did

Plain description of the work, result, or event.

## Why it matters

One short paragraph.

## Links

- [Paper, poster, repo, or video](URL)
```

Post types: paper accepted, conference trip, new dataset or tool, fieldwork, a talk given, a new video. Keep posts 150 to 400 words.

---

## Template: Talk or poster

**File:** `_talks/YYYY-MM-DD-<slug>.md`

```markdown
---
title: "Talk or Poster Title"
collection: talks
permalink: /talks/<slug>/
type: "Poster"               # Poster | Conference presentation | Invited talk | Guest lecture | Webinar
date: YYYY-MM-DD
last_modified_at: YYYY-MM-DD
description: "155 characters or fewer, for search results."
authors:
  - "Dikshya Panta"
  - "Coauthor Name"
venue: "Event name"
location: "City, State or Country"
event_id: ""                 # e.g. TRBAM-27-05052 or AAG Abstract 55462
related_publication: /publications/<slug>/
---

One or two sentences on what was presented.

[Slides](/files/<name>.pdf) · [Poster](/files/<name>.pdf) · [Related paper](/publications/<slug>/)
```

---

## Template: YouTube video

Videos live in one data file, `_data/videos.yml`. Add one entry at the top (newest first). Do not create a page per video.

```yaml
- id: "YOUTUBE_VIDEO_ID"     # the part after v= in the URL
  title: "Video Title"
  date: YYYY-MM-DD
  description: "One sentence on what the video covers."
  duration: "PT5M30S"        # ISO 8601, for VideoObject JSON-LD
  related: /publications/<slug>/
  tags: [telehealth, explainer]
```

**The embed** lives in `_includes/custom/video-embed.html` (create once):

```html
<div class="video-embed" style="position:relative;padding-bottom:56.25%;height:0;overflow:hidden;margin:0.5em 0 1em;">
  <iframe src="https://www.youtube-nocookie.com/embed/{{ include.id }}"
    title="{{ include.title }}" loading="lazy"
    style="position:absolute;top:0;left:0;width:100%;height:100%;border:0;"
    allow="accelerometer; clipboard-write; encrypted-media; gyroscope; picture-in-picture"
    allowfullscreen></iframe>
</div>
```

**The page** `_pages/videos.md` (create once, then leave alone):

```markdown
---
title: "Videos"
permalink: /videos/
description: "Research talks, paper explainers, and geospatial tutorials by Dikshya Panta."
author_profile: true
---

{% for video in site.data.videos %}
## {{ video.title }}
{{ video.date | date: "%B %d, %Y" }}

{% include custom/video-embed.html id=video.id title=video.title %}

{{ video.description }}
{% endfor %}
```

Video ID: `https://www.youtube.com/watch?v=ABC123xyz` and `youtu.be/ABC123xyz` both give `ABC123xyz`.

---

## Template: Research page

**File:** `_pages/research.md`

```markdown
---
title: "Research"
permalink: /research/
description: "155 characters or fewer, for search results."
author_profile: true
---

## Research interests

Two or three sentences describing the overall research focus.

## Current projects

### Project name
- **Goal:** one sentence
- **Methods and data:** one line
- **Status:** ongoing, under review, or completed
- **Related:** [paper](/publications/<slug>/) · [talk](/talks/<slug>/)

## In progress

- Working title (target venue), only items Dikshya approves for public listing

## Collaborators and affiliations

- Lab, department, university
```

---

## Common requests and what to do

| Dikshya says | Do this |
|---|---|
| "Add this paper, DOI is ..." | Create a file in `_publications/` from the template. Take details from what she gives and from `_inbox/`; mark anything unknown `TODO` and ask. |
| "Post an update about ..." | Create a short post in `_posts/` with today's date. |
| "Add this YouTube video ..." | Add one entry at the top of `_data/videos.yml`. |
| "Add my talk at ..." | Create a file in `_talks/`. |
| "I presented paper X at ..." | Never make a second publication page. Create a `_talks/` entry linking to the paper, and add the talk to the paper page's **Presented at** list (`SITE_PLAN.md` 2.5). |
| "Update my bio, photo, or links" | Edit `_data/identity.yml`; pages update from it. |
| "Update my CV" | Check the new file has no home address, then replace `files/cv.pdf`. |
| "Add a new menu item" | Edit `_data/navigation.yml`. |
| "I put files in the inbox" | List what is in `_inbox/`, say what each file will be used for, and ask before publishing any of it. |

After every change: preview locally, confirm the page renders and passes the A6 checklist, summarize, wait for OK, then commit and push.

---

## Site-wide facts (keep `_data/identity.yml` in sync with this list)

- **Name:** Dikshya Panta
- **Current role:** Ph.D. Candidate, Department of Geography, University of South Carolina, Columbia, SC (proposal defended Aug 12, 2026; expected completion Dec 2028)
- **Dissertation:** Thermal Landscapes of Urban Mobility: Personal Heat Exposure, Physiological Strain, and Built Environment Modifiers During Routine Walking
- **Lab:** Center for GIScience and Geospatial Big Data (CeGIS), USC Department of Geography. Advisor: Dr. Sicheng Wang
- **Previous degrees:** M.S., Geography and Environment Studies, Auburn University, 2024 (Advisor: Dr. Jake Nelson; Graduate Certificate in GIS). B.S., Forestry, Agriculture and Forestry University, Nepal, 2020
- **Research themes (confirmed by Dikshya, Dec 11, 2026):** Disaster preparedness and risk; Health care accessibility; Human-environment interaction
- **Methods:** GIS-based accessibility modeling, spatial statistics, mobility big data (Advan), wearable environmental and physiological sensing, GPS trajectories, gEMA, GAMMs and distributed-lag models; Python, R, ArcGIS Pro, GeoDa
- **Teaching:** Instructor of Record, GEOG 105 The Digital Earth, USC (Summer and Fall 2026); TA, Global Geography, Auburn (2022 to 2024)
- **Source of truth for publications, talks, and dates:** the CV, plus `SITE_PLAN.md` Sections 2.2 and 2.3. Resolve every item in Section 2.4 before publishing the affected page.
- **Domain:** dikshyapanta.com (canonical: https://dikshyapanta.com; `www` redirects to it). Repo: `Dikshya-Panta/Dikshya-Panta.github.io`
- **Contact email:** dpanta@email.sc.edu
- **Profiles:**
  - ORCID: https://orcid.org/0009-0004-3678-7711
  - Google Scholar: https://scholar.google.com/citations?user=dfCQk2cAAAAJ&hl=en
  - LinkedIn: https://www.linkedin.com/in/dikshya-panta
  - ResearchGate: https://www.researchgate.net/profile/Dikshya-Panta-2
  - GitHub: https://github.com/Dikshya-Panta
  - USC graduate student directory: https://sc.edu/study/colleges_schools/artsandsciences/geography/our_people/graduate_students/
  - CeGIS lab: https://sc.edu/study/colleges_schools/artsandsciences/geography/research/cegis/
  - USC Nurse Stress and Burnout Study team page: https://nurseburnoutstudy.usccreate.org/our-team/ (TODO: her role on this project)
  - YouTube: TODO | Semantic Scholar author page: TODO
- **Short bio (2 to 3 sentences):** drafted in `_data/identity.yml` (`bio_short`, `bio_medium`, `bio_long`) from the facts above, with no pronouns because none were given; Dikshya approves before it is published
