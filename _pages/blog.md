---
layout: archive
title: "Blog"
permalink: /blog/
description: "Short updates and plain-language explainers on Dikshya Panta's research: new papers, conference trips, tools, and fieldwork."
author_profile: true
last_modified_at: 2026-12-11
---

{% for post in site.posts %}{% include archive-single.html %}{% else %}Posts are coming soon.{% endfor %}
