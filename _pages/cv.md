---
layout: archive
title: "CV"
permalink: /cv/
description: "Curriculum vitae of Dikshya Panta, Ph.D. Candidate in Geography at the University of South Carolina: education, publications, talks, and teaching."
author_profile: true
last_modified_at: 2026-12-11
---

[todo-cv-pdf]: # (TODO D7: add a PDF download link once Dikshya clears _inbox/CV.pdf for publishing as /files/dikshya-panta-cv.pdf. The PDF must stay free of any street address or phone number.)

## Education

{% for edu in site.data.identity.education -%}
- **{{ edu.degree }}, {{ edu.field }}**, {{ edu.institution }}, {{ edu.place }} ({{ edu.start | slice: 0, 4 }} to {{ edu.end | slice: 0, 4 }}{% if edu.expected %}, expected{% endif %}){% if edu.advisor %}. Advisor: {{ edu.advisor }}{% endif %}{% if edu.notes %}. {{ edu.notes }}{% endif %}{% if edu.proposal_defended %}. Proposal defended {{ edu.proposal_defended | date: "%B %-d, %Y" }}{% endif %}{% if edu.thesis %}. {{ edu.thesis_label }}: *{{ edu.thesis }}*{% endif %}.
{% endfor %}

{% assign papers = site.publications | sort: "date" | reverse -%}
{% if papers.size > 0 %}
## Publications

<ul>{% for post in papers %}{% include archive-single-cv.html %}{% endfor %}</ul>
{% endif %}

{% assign talks = site.talks | sort: "date" | reverse -%}
{% if talks.size > 0 %}
## Talks and posters

<ul>{% for post in talks %}{% include archive-single-talk-cv.html %}{% endfor %}</ul>
{% endif %}

Teaching experience is on the [Teaching](/teaching/) page.
