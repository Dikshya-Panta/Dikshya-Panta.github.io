# Content model

The front matter of every content file is the content model (CLAUDE.md rule A2). A file uses exactly the fields listed here, with the formats below. If a new field is truly needed, add it to this file first, with its WordPress mapping, and then use it everywhere. `scripts/check-site.rb` fails when a file uses a field that is not in the content model, and when this document does not list a field that the content model contains.

This file is public (it is visible on GitHub, not on the website). It holds no private information.

## Formats

| Kind | Format |
|---|---|
| Date | `YYYY-MM-DD`, for example `2026-12-11`. When only the month is known, use the first day of that month; when only the year is known, use January 1. The citation text shows only what is known. |
| List | A YAML list. Authors and keywords are lists, never one comma-separated string. |
| Slug | Lowercase letters, digits and hyphens. 3 to 6 meaningful words, no dates, unique across the site, never changed after publishing. |
| URL | Lowercase, hyphens between words, trailing slash. Files such as PDFs keep their extension. |
| Text length | `description` is 155 characters or fewer. `title` is 60 characters or fewer, except a publication's title, which is the full paper title (see the decision at the end). |
| Hidden note | `[todo-id]: # (text)` on its own line. The text holds no quote marks and no brackets, because kramdown shows the note on the page if it does. |

## Pages (`_pages/<name>.md`)

URL: `/<name>/`. The home page (`about.md`) is `/`. WordPress: a Page whose slug is `<name>`.

| Field | Meaning | WordPress mapping |
|---|---|---|
| `title` | The page title and the only H1 | Page title |
| `permalink` | The permanent URL | Page slug (the home page is the static front page) |
| `description` | Meta description, Open Graph and Twitter text | SEO plugin meta description (Yoast, Rank Math or similar) |
| `last_modified_at` | Date of the last meaningful edit; feeds `dateModified` and the sitemap | Modified date (set automatically) |
| `author_profile` | Show the author sidebar | Page template or block pattern with the sidebar |
| `layout` | Which template draws the page (list pages use `archive`) | Page template |
| `sitemap` | `false` keeps a page out of the sitemap | SEO plugin: exclude from the sitemap |
| `redirect_from` | Old URLs that now lead here | Redirection plugin or a 301 rule; also logged in `redirects.md` |

## Blog posts (`_posts/YYYY-MM-DD-<slug>.md`)

URL: `/blog/<slug>/`. WordPress: a Post, with the permalink setting `/blog/%postname%/`.

| Field | Meaning | WordPress mapping |
|---|---|---|
| `title` | Post title | Post title |
| `permalink` | `/blog/<slug>/` | Post slug |
| `date` | Publication date; the same date is in the file name | Publish date |
| `last_modified_at` | Last meaningful edit | Modified date |
| `description` | Meta description | SEO plugin meta description |
| `tags` | Topic tags, for example `research update` | Post tags |
| `related` | List of site URLs this post links to, for example a paper | A related-links block or a custom field holding the URLs |

`redirect_from` is allowed as in pages.

## Publications (`_publications/YYYY-MM-DD-<slug>.md`)

URL: `/publications/<slug>/`. The date in the file name is the publication date shown on the CV. WordPress: custom post type `publication` with the rewrite slug `publications`, one custom field per row below (ACF or Meta Box).

| Field | Meaning | WordPress mapping |
|---|---|---|
| `title` | Full paper title | Post title |
| `collection` | Always `publications` | The post type itself |
| `permalink` | `/publications/<slug>/` | Post slug |
| `date` | Publication date: the online date when it is known, otherwise the issue date (see Formats for month-only dates) | Publish date |
| `last_modified_at` | Last meaningful edit | Modified date |
| `description` | Meta description for search results | SEO plugin meta description |
| `excerpt` | One or two plain-language sentences for the Publications list | Post excerpt |
| `authors` | List of author names, spelled in full. Dikshya Panta is always `Dikshya Panta`. | Repeater field of text values |
| `venue` | Journal or conference name | Text field |
| `venue_type` | `journal`, `conference`, `report`, or `thesis` | Select field or taxonomy |
| `volume` | Volume, or empty | Text field |
| `issue` | Issue, or empty | Text field |
| `pages` | Page range or article number, or empty | Text field |
| `doi` | Bare DOI, for example `10.xxxx/xxxxx`. Empty when the work has none (a thesis or a report). | Text field; feeds the DOI link and the Highwire tags |
| `paperurl` | The DOI link; or the best free full-text page when the DOI leads to a paywall (for example the USC Scholar Commons record); or the repository page of a work without a DOI; or the cleared PDF if one is hosted | URL field |
| `pdf` | `/files/<name>.pdf`, only if sharing the PDF is allowed; otherwise empty | File field (Media Library URL) |
| `citation` | APA reference. The journal name may use `<i>`; nothing else may use HTML. | Text field |
| `keywords` | List of keywords | Taxonomy `publication_keyword`, or tags |

Page body sections, in order: Summary, Key findings, Abstract, Presented at (only if there is a talk), Cite this (APA and a BibTeX block), Links. A section with nothing in it is dropped.

## Talks and posters (`_talks/YYYY-MM-DD-<slug>.md`)

URL: `/talks/<slug>/`. WordPress: custom post type `talk` with the rewrite slug `talks`.

| Field | Meaning | WordPress mapping |
|---|---|---|
| `title` | Talk or poster title | Post title |
| `collection` | Always `talks` | The post type itself |
| `permalink` | `/talks/<slug>/` | Post slug |
| `type` | `Poster`, `Conference presentation`, `Invited talk`, `Guest lecture`, or `Webinar` | Select field or taxonomy |
| `date` | Date of the talk | Publish date |
| `last_modified_at` | Last meaningful edit | Modified date |
| `description` | Meta description | SEO plugin meta description |
| `authors` | List of author names | Repeater field of text values |
| `venue` | Event name | Text field |
| `location` | City, state or country | Text field |
| `event_id` | Abstract or session number, or empty | Text field |
| `related_publication` | URL of the related paper page, or empty | Post-object relation to a `publication` |

## Videos (`_data/videos.yml`)

One entry per YouTube video, newest first. Videos have no page of their own; they appear on `/videos/`. WordPress: a repeater field, or one YouTube embed block per video on the Videos page.

| Field | Meaning |
|---|---|
| `id` | The YouTube video ID (the part after `v=`) |
| `title` | Video title |
| `date` | Publication date, `YYYY-MM-DD` |
| `description` | One sentence on what the video covers |
| `duration` | ISO 8601 duration, for example `PT5M30S`, for `VideoObject` data |
| `related` | URL of the related paper page, or empty |
| `tags` | List of tags |

## Data files

| File | Holds | WordPress mapping |
|---|---|---|
| `_data/identity.yml` | Every fact about Dikshya: name, role, affiliation, email, education, profile links, bios, headshot | Site options page (ACF or Customizer) that also feeds the SEO plugin's Person data |
| `_data/navigation.yml` | The menu, in display order | Appearance, Menus |
| `_data/videos.yml` | The video list | See Videos above |

## Decision: paper titles and the 60-character rule

Rule A6 asks for a title of 60 characters or fewer. A full paper title is often longer (more than 100 characters in some cases), cannot be cut without misrepresenting the paper, and is what people type into a search engine. Dikshya decided on December 11, 2026 that long paper titles are fine. So a publication's `title` is the full paper title as the publisher prints it, the browser title is `title - Dikshya Panta`, and the checker accepts long titles on publication pages only. Google shortens long titles in results on its own. If a short search title is ever wanted, a new field (for example `seo_title`) must be added here first, and the theme would need a logged change to use it. The WordPress equivalent is the SEO title field of the SEO plugin.

For every other page the 60-character limit applies to the `title` itself. The theme's ending " - Dikshya Panta" adds 16 characters, so a title of 45 to 60 characters makes a browser title over 60; the checker reports that as a warning, not a failure, because search results then trim only the end of the name.
