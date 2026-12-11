#!/usr/bin/env python3
"""Check that the built site contains no JavaScript.

Usage: no-javascript.py DIR

Reads every .html, .htm and .svg file under DIR the way a browser would and
fails (exit status 1) if any of them contains

  - a <script> element,
  - an inline event handler (an attribute such as onclick or onload), or
  - a javascript: address.

Only real elements and attributes count. Text that merely mentions "<script>"
(a post's title, a description, a code example) is fine.

Needs nothing but Python 3 itself. Exit status 2 means the check could not run.
"""

import os
import sys
from html.parser import HTMLParser

EXTENSIONS = (".html", ".htm", ".svg")


class Finder(HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.found = []

    def handle_starttag(self, tag, attrs):
        line, column = self.getpos()
        where = "line %d, column %d" % (line, column + 1)
        if tag.split(":")[-1] == "script":
            self.found.append("%s: a <script> element" % where)
        for name, value in attrs:
            if name.startswith("on"):
                self.found.append("%s: an inline event handler (%s=) on <%s>" % (where, name, tag))
            # Browsers ignore spaces and control characters inside the word "javascript:".
            address = "".join(c for c in (value or "") if c > " ").lower()
            if address.startswith("javascript:"):
                self.found.append("%s: a javascript: address in %s= on <%s>" % (where, name, tag))

    def handle_startendtag(self, tag, attrs):
        self.handle_starttag(tag, attrs)


def main(argv):
    if len(argv) != 2 or not os.path.isdir(argv[1]):
        print("usage: no-javascript.py DIR", file=sys.stderr)
        return 2
    checked = 0
    bad = 0
    for folder, _, names in sorted(os.walk(argv[1])):
        for name in sorted(names):
            if not name.lower().endswith(EXTENSIONS):
                continue
            path = os.path.join(folder, name)
            finder = Finder()
            with open(path, encoding="utf-8", errors="replace") as page:
                finder.feed(page.read())
            finder.close()
            checked += 1
            for problem in finder.found:
                bad += 1
                print("%s: %s" % (path, problem))
    if checked == 0:
        print("No pages found in %s." % argv[1], file=sys.stderr)
        return 2
    if bad:
        print("%d problem(s) in %d file(s) checked." % (bad, checked))
        return 1
    print("No JavaScript in %d file(s)." % checked)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
