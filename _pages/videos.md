---
title: "Videos"
permalink: /videos/
description: "Research talks, paper explainers, and geospatial tutorials by Dikshya Panta."
author_profile: true
last_modified_at: 2026-12-11
---

{% for video in site.data.videos %}
## {{ video.title }}
{{ video.date | date: "%B %d, %Y" }}

{% include custom/video-embed.html id=video.id title=video.title %}

{{ video.description }}
{% else %}
Videos are coming soon.
{% endfor %}
