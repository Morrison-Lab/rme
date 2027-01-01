#!/usr/bin/env python3
# check-one-function-per-file: allow-multiple
# Kept in one file, so that a site that vendors it syncs one path, not many.
"""Write anchor-index.json: which page of the rendered site holds each id.

anchor-landing.html reads it when a reader arrives at a page whose `#id` the page
no longer holds, because the content moved to another page, and sends them to the
page that holds the id now.  So a link from another site, a bookmark or a search
result keeps working after a definition moves, without the link being rewritten.

Runs as a `post-render` step: it scans every website page in the output directory
(`QUARTO_PROJECT_OUTPUT_DIR`, else `_site`) and writes

    {"version": 2,
     "ids": {"def-intercept": "algebra-polynomials.html", ...},
     "xrefs": {"def-intercept": {"page": "algebra-polynomials.html",
                                 "number": "3", "title": "Intercept"}, ...},
     "pages": {"algebra-polynomials.html": "Polynomials", ...},
     "title": "Math for Data Science"}

with each page given relative to the site root.  `ids` leaves out

- reveal.js decks, which repeat their page's ids (the reader wants the page);
- ids held by more than one page, such as Quarto's own page chrome,
  since a redirect to one of them would be a guess;
- ids that only number a position on the page, such as code lines (`cb3-12`),
  footnotes (`fn2`), callouts and unnumbered sections (`callout-4`, `section-1.2`),
  and random widget ids: the same id on another page is unrelated content;
- ids inside HTML comments and scripts.

An old page can keep the ids that moved off it as empty spans inside an element
with the class `moved-anchors`, beside a script that sends an old link on.
Such a page does not hold those ids:
both `ids` and `xrefs` name the page with the content.
The old page is named only when no page of this site has the content,
as after a move to another site,
so that the script there still sends links on.

`xrefs`, `pages` and `title` are for cross-site-xrefs.lua, which turns a
reference such as `@mcs:def-function` on another site into a link labeled
"Definition 1 in Functions (Math for Computer Science)".  `xrefs` holds every
id Quarto can cross-reference (`def-`, `fig-`, `sec-`, `eq-` and the rest),
with its number and title as this site rendered them.  An id that several pages
hold, such as a definition a later page repeats, gets the page that comes first
in the sidebar.  An old id that a div still answers to, which qwx's
cross-page-refs.lua marks with `<span id="old" data-alias-of="new">`, gets
the entry of the div it names on its own page, so `@mcs:old` keeps resolving
after a rename.

Shared site scaffolding: the canonical copy is in Morrison-Lab/qwt.  The sites
built on it vendor it, with anchor-landing.html, through their
.github/workflows/sync-site-scaffolding.yml (for example Morrison-Lab/mds).
Do not edit a site's copy.

    anchor-index.py [--site DIR] [--out FILE]
"""
import argparse
import json
import os
import posixpath
import re
import sys
from html.parser import HTMLParser
from pathlib import Path

POSITIONAL = re.compile(
    r"^(?:cb\d+(?:-\d+)?|fn(?:ref)?\d+(?:-\d+)?|callout-\d+|tabset-\d+(?:-\d+)*"
    r"|(?:toc-)?section-\d+(?:[.-]\d+)*|htmlwidget-.*|ojs-.*"
    r"|.*[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}.*)$",
    re.I,
)
OUT_NAME = "anchor-index.json"

# The kinds of id Quarto can cross-reference, such as `def-function` or `fig-anatomy`.
THEOREM_KINDS = {"def", "thm", "lem", "cor", "prp", "cnj", "exm", "exr", "sol", "rem", "alg"}
FLOAT_KINDS = {"fig", "tbl", "lst"}
XREF_KINDS = THEOREM_KINDS | FLOAT_KINDS | {"sec", "eq"}
KIND = re.compile(r"^([a-z]+)-")
# "Definition 1 (Function, map)", "Theorem 2.3", "Figure 1: caption".
THEOREM_TITLE = re.compile(r"^\S+\s+(\d+(?:\.\d+)*)(?:\s*\((.*)\))?\.?$", re.S)
FLOAT_CAPTION = re.compile(r"^\S+\s+([\d.]+):\s*(.*)$", re.S)
EQ_TAG = re.compile(r"\\tag\{([^}]*)\}")
HEADINGS = {"h1", "h2", "h3", "h4", "h5", "h6"}
# Quarto's <title> is "<page title> - <site title>", joined by an en dash.
TITLE_SEP = " \u2013 "


def xref_kind(name):
    """The crossref kind of an id, such as "def", or None."""
    m = KIND.match(name)
    return m.group(1) if m and m.group(1) in XREF_KINDS else None


def squash(text):
    return " ".join(text.split())


class Ids(HTMLParser):
    """The ids on one page, read with an HTML parser.

    The parser unescapes attribute values and does not read tags inside a
    <script> or <style>, or inside a comment, so those yield no ids.

    It also reads the text that labels each cross-referenceable id: a theorem-type
    div's title, a float's caption, a section's heading and `data-number`, and the
    `tag` of an equation; the page's title; and the sidebar's links, in order.
    """

    def __init__(self, split_moved=True):
        """Start a page; split_moved=False reads moved ids as content."""
        super().__init__(convert_charrefs=True)
        self._split_moved = split_moved
        self.ids = set()
        self.moved = set()  # ids that the page keeps only to send old links on
        self.deck = False
        self.labels = {}  # id -> the text that labels it
        self.numbers = {}  # sec- id -> its data-number
        self.aliases = {}  # old id -> the id of the div it names
        self.sidebar = []  # hrefs of the sidebar's links, in order
        self.title = None  # the text of <h1 class="title">
        self.doc_title = None  # the text of the page's own <title>
        self._pending = {}  # "theorem", "float" or "sec" -> the id awaiting its label
        self._capture = None  # [tag, depth, id, text parts]
        self._reading = None  # "title" or "doc_title"
        self._moved_in = None  # [tag, depth] inside a moved-anchors element

    def handle_starttag(self, tag, attrs):
        a = dict(attrs)
        classes = (a.get("class") or "").split()
        name = a.get("id")
        if self._moved_in and tag == self._moved_in[0]:
            self._moved_in[1] += 1
        elif (
            self._split_moved
            and not self._moved_in
            and "moved-anchors" in classes
        ):
            self._moved_in = [tag, 0]
        if self._moved_in:
            if name:
                self.moved.add(name)
            return
        if name:
            self.ids.add(name)
        # qwx's cross-page-refs.lua marks an old id a div still answers to
        # with an empty <span id="old" data-alias-of="new">.
        # It labels nothing, so it opens no pending label below.
        alias = bool(name and a.get("data-alias-of"))
        if alias:
            self.aliases[name] = a["data-alias-of"]
        if tag == "div" and "reveal" in classes:
            self.deck = True
        if tag == "a" and "sidebar-link" in classes and a.get("href"):
            self.sidebar.append(a["href"])
        # An inline SVG can hold a <title> too; the page's own comes first.
        if tag == "title" and self.doc_title is None:
            self._reading = "doc_title"
            self.doc_title = ""
        elif tag == "h1" and "title" in classes and self.title is None:
            self._reading = "title"
            self.title = ""
        if self._capture:
            if tag == self._capture[0]:
                self._capture[1] += 1
            return
        # A caption's own id, `fig-x-caption-<uuid>`, is positional, not a target.
        kind = name and not alias and not POSITIONAL.match(name) and xref_kind(name)
        if kind == "eq":
            self._capture = [tag, 0, name, []]
        elif kind == "sec" and tag == "section":
            # An empty <span id="sec-..."> kept for old links labels nothing.
            self._pending["sec"] = name
            if a.get("data-number"):
                self.numbers[name] = a["data-number"]
        elif kind in THEOREM_KINDS:
            self._pending["theorem"] = name
        elif kind in FLOAT_KINDS:
            self._pending["float"] = name
        # Remarks and solutions title themselves with a proof-title span.
        elif tag == "span" and ("theorem-title" in classes or "proof-title" in classes):
            self._start("theorem", tag)
        elif tag in ("figcaption", "caption"):
            self._start("float", tag)
        elif tag in HEADINGS:
            self._start("sec", tag)

    def handle_startendtag(self, tag, attrs):
        name = dict(attrs).get("id")
        if name:
            (self.moved if self._moved_in else self.ids).add(name)

    def moved_is_unclosed(self):
        """Whether the page ended inside a moved-anchors element."""
        return self._moved_in is not None

    def _start(self, group, tag):
        name = self._pending.pop(group, None)
        if name:
            self._capture = [tag, 0, name, []]

    def handle_endtag(self, tag):
        if self._moved_in:
            if tag == self._moved_in[0]:
                if self._moved_in[1]:
                    self._moved_in[1] -= 1
                else:
                    self._moved_in = None
            return
        if (tag, self._reading) in (("title", "doc_title"), ("h1", "title")):
            self._reading = None
        cap = self._capture
        if not cap or tag != cap[0]:
            return
        if cap[1]:
            cap[1] -= 1
        else:
            self.labels.setdefault(cap[2], "".join(cap[3]))
            self._capture = None

    def handle_data(self, data):
        if self._capture:
            self._capture[3].append(data)
        if self._reading == "doc_title":
            self.doc_title += data
        elif self._reading == "title":
            self.title += data


def read_page(text):
    """The parser of one page's HTML."""
    for split_moved in (True, False):
        parser = Ids(split_moved)
        parser.feed(text)
        parser.close()
        # An element that never closes would hide the rest of the page's ids,
        # so read such a page again with the element treated as content.
        if not parser.moved_is_unclosed():
            break
    return parser


def site_pages(site):
    """The website pages in `site`, as (path relative to the site root, its parser)."""
    for path in sorted(site.rglob("*.html")):
        rel = path.relative_to(site).as_posix()
        # site_libs holds Quarto's assets; a notebook preview repeats its page's ids.
        if rel.startswith("site_libs/") or "/site_libs/" in rel or rel.endswith(".ipynb.html"):
            continue
        parser = read_page(path.read_text(encoding="utf-8", errors="replace"))
        if not parser.deck:
            yield rel, parser


def reading_order(parsers):
    """The site's pages in sidebar order, read from the home page's sidebar if it has one."""
    pages = sorted(parsers, key=lambda rel: rel != "index.html")
    for rel in pages:
        hrefs = parsers[rel].sidebar
        if not hrefs:
            continue
        order = []
        for href in hrefs:
            if re.match(r"^[a-z][a-z0-9+.-]*:", href, re.I) or href.startswith("/"):
                continue
            page = posixpath.normpath(posixpath.join(posixpath.dirname(rel), href.split("#")[0]))
            if page not in order:
                order.append(page)
        return order
    return []


def xref_entry(name, page, parser):
    """The page, number and title of a cross-referenceable id on `page`."""
    kind = xref_kind(name)
    raw = parser.labels.get(name, "")
    text = squash(raw)
    number, title = None, None
    if kind == "eq":
        m = EQ_TAG.search(raw)
        number = m.group(1) if m else None
    elif kind == "sec":
        number = parser.numbers.get(name)
        title = text
        if number and title.startswith(number):
            title = title[len(number):].strip()
    elif kind in THEOREM_KINDS:
        m = THEOREM_TITLE.match(text)
        number, title = (m.group(1), m.group(2)) if m else (None, text)
    else:
        # A caption can run to a paragraph, so a float keeps only its number.
        m = FLOAT_CAPTION.match(text)
        number = m.group(1) if m else None
    entry = {"page": page}
    if number:
        entry["number"] = number
    if title:
        entry["title"] = title
    return entry


def build(site):
    holders = {}
    moved = {}
    parsers = {}
    for rel, parser in site_pages(site):
        parsers[rel] = parser
        for found, where in ((parser.ids, holders), (parser.moved, moved)):
            for name in found:
                if not POSITIONAL.match(name):
                    where.setdefault(name, set()).add(rel)
    # An old page answers for a moved id only when no page holds its content.
    holders = {**moved, **holders}
    ids = {i: next(iter(p)) for i, p in sorted(holders.items()) if len(p) == 1}

    rank = {page: i for i, page in enumerate(reading_order(parsers))}
    # Page -> {old id: the div it names there}, for divs a reference can cite.
    aliases = {
        page: {
            old: new
            for old, new in p.aliases.items()
            if new in p.ids and xref_kind(new)
        }
        for page, p in parsers.items()
    }
    xrefs = {}
    for name, pages in sorted(holders.items()):
        # An alias cites the div it names on its own page, so a page that says
        # what the id names comes before one that only holds the id.
        aliasing = {p for p in pages if name in aliases[p]}
        page = min(aliasing or pages, key=lambda p: (rank.get(p, len(rank)), p))
        target = aliases[page].get(name, name)
        if xref_kind(target):
            xrefs[name] = xref_entry(target, page, parsers[page])

    titles = {}
    suffixes = {}
    for rel, p in sorted(parsers.items()):
        head, sep, tail = squash(p.doc_title or "").rpartition(TITLE_SEP)
        if sep:
            suffixes[tail] = suffixes.get(tail, 0) + 1
        titles[rel] = squash(p.title) if p.title else (head if sep else tail)

    index = {"version": 2, "ids": ids, "xrefs": xrefs, "pages": titles}
    if suffixes:
        index["title"] = max(sorted(suffixes), key=suffixes.get)
    return index


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("--site", default=os.environ.get("QUARTO_PROJECT_OUTPUT_DIR", "_site"),
                    help="the rendered site (default: $QUARTO_PROJECT_OUTPUT_DIR or _site)")
    ap.add_argument("--out", help=f"where to write the index (default: SITE/{OUT_NAME})")
    args = ap.parse_args(argv)
    site = Path(args.site)
    if not site.is_dir():
        sys.exit(f"anchor-index.py: no rendered site at {site}")
    index = build(site)
    out = Path(args.out) if args.out else site / OUT_NAME
    out.write_text(json.dumps(index, separators=(",", ":"), sort_keys=True) + "\n", encoding="utf-8")
    print(f"anchor-index.py: {len(index['ids'])} ids, {len(index['xrefs'])} xrefs -> {out}")


if __name__ == "__main__":
    main()
