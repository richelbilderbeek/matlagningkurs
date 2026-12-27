#!/usr/bin/env python3
"""Checks that the built website has no links that can run code.

The pages are generated from a Google Doc, which can contain
links such as 'javascript:...'. These run code when clicked.
Only links with a known, harmless scheme are allowed.

Usage, from the root of this repo, after running 'zensical build':

  python3 scripts/check_links.py site
"""

import re
import sys
from html.parser import HTMLParser
from pathlib import Path

ALLOWED_SCHEMES = {"http", "https", "mailto", "tel"}
LINK_ATTRIBUTES = {"href", "src", "action", "formaction", "xlink:href"}


def get_scheme(link):
    """Get the scheme of a link, or an empty string for a relative link."""
    # Browsers ignore whitespace and control characters in a scheme
    cleaned_link = re.sub(r"[\x00-\x20]", "", link)
    match = re.match(r"([a-zA-Z][a-zA-Z0-9+.-]*):", cleaned_link)
    return match.group(1).lower() if match else ""


class LinkChecker(HTMLParser):
    """Collects the links with a scheme that is not allowed."""

    def __init__(self):
        super().__init__()
        self.unsafe_links = []

    def handle_starttag(self, tag, attrs):
        for name, value in attrs:
            if name in LINK_ATTRIBUTES and value:
                scheme = get_scheme(value)
                if scheme and scheme not in ALLOWED_SCHEMES:
                    self.unsafe_links.append(value)


def main():
    if len(sys.argv) != 2:
        sys.exit("ERROR: give exactly one folder, e.g. 'site'")
    html_filenames = sorted(Path(sys.argv[1]).rglob("*.html"))
    if not html_filenames:
        sys.exit(f"ERROR: no HTML files found in '{sys.argv[1]}'")
    n_unsafe_links = 0
    for html_filename in html_filenames:
        checker = LinkChecker()
        checker.feed(html_filename.read_text(encoding="utf-8"))
        checker.close()
        for link in checker.unsafe_links:
            print(f"ERROR: unsafe link in '{html_filename}': {link[:100]!r}")
            n_unsafe_links += 1
    if n_unsafe_links > 0:
        sys.exit(1)
    print(f"No unsafe links in {len(html_filenames)} HTML files")


if __name__ == "__main__":
    main()
