---
layout: archive
title: "Sitemap"
permalink: /sitemap/
description: "A list of every page, blog post, publication, and talk on Dikshya Panta's website."
author_profile: true
last_modified_at: 2026-12-11
---

Search engines can read the [XML sitemap](/sitemap.xml).

## Pages

{% assign listed = site.pages | where_exp: "p", "p.title and p.sitemap != false" | sort: "title" -%}
{% for p in listed -%}
- [{{ p.title }}]({{ p.url | relative_url }})
{% endfor %}

{% assign papers = site.publications | sort: "date" | reverse -%}
{% if papers.size > 0 %}
## Publications

{% for p in papers -%}
- [{{ p.title }}]({{ p.url | relative_url }})
{% endfor %}
{% endif %}

{% assign talks = site.talks | sort: "date" | reverse -%}
{% if talks.size > 0 %}
## Talks and posters

{% for p in talks -%}
- [{{ p.title }}]({{ p.url | relative_url }})
{% endfor %}
{% endif %}

{% if site.posts.size > 0 %}
## Blog posts

{% for p in site.posts -%}
- [{{ p.title }}]({{ p.url | relative_url }})
{% endfor %}
{% endif %}
