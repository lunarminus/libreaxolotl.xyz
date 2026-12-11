---
title: "{{ replace .File.ContentBaseName "-" " " | strings.FirstUpper }}"
date: {{ now.Format "2006-01-02" }}
summary: ""
tags: []
---

