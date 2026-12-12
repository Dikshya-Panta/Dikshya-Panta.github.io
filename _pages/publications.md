---
layout: archive
title: "Publications"
permalink: /publications/
description: "Journal articles, conference papers, and reports by Dikshya Panta."
author_profile: true
last_modified_at: 2026-12-11
---

Papers are also listed on [Google Scholar]({{ site.data.identity.profiles.google_scholar }}).

{% assign papers = site.publications | sort: "date" | reverse %}
{% for post in papers %}
{% include custom/publication-item.html pub=post %}
{% else %}
Publication pages are coming soon. In the meantime, see the [CV](/cv/).
{% endfor %}
