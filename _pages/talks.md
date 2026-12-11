---
layout: archive
title: "Talks and posters"
permalink: /talks/
description: "Conference presentations, posters, and invited talks by Dikshya Panta."
author_profile: true
last_modified_at: 2026-12-11
---

{% assign talks = site.talks | sort: "date" | reverse %}
{% for post in talks %}{% include archive-single-talk.html %}{% else %}Talk and poster pages are coming soon.{% endfor %}
