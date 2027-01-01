#!/usr/bin/env python3
"""Self-test for build_dependency_graph.py.

Builds a tiny site and pins: an `@id` edge, a `page.qmd#id` edge, a cross-site
URL edge (with an external stub node), a link to a page in a folder of another
site, a cross-site label and its cached anchor index, an edge from a subfile, a forward
reference, a cycle, that a reference to an example div adds no edge, and that
reference syntax inside a code block adds no edge and follows no include,
that a proof right after its result counts toward that result,
that a proof after other text does not,
and that a page the `render:` list excludes is left out.

Run it directly with ``python3`` (from the repository root, giving its path). Needs no pytest.
"""

from __future__ import annotations

import contextlib
import http.client
import io
import json
import sys
import tempfile
import urllib.error
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

import build_dependency_graph as bdg  # noqa: E402

PAGE_A = """---
title: A
---

{{< include _subfiles/a/_def-one.qmd >}}

::: {#def-two}
Uses @def-one and [b](b.qmd#thm-b)
and [a definition elsewhere](https://morrison-lab.github.io/pds/expectation.html#def-expectation).
See @exm-skipped.

```markdown
Example syntax: @def-late and {{< include _subfiles/a/_missing.qmd >}}
```

~~~markdown
A tilde block: @def-late and {{< include _subfiles/a/_missing.qmd >}}
~~~

````markdown
```r
# A block shown inside a longer fence: @def-late
```
Still in the outer block: @def-late
````

~~~~ {.markdown}
~~~
A shorter run does not close the block, and backticks do not either: @def-late
```
~~~~

```inline code``` that starts a line opens no block, so this counts: @def-early.

::: {.callout-note}
A nested non-definition div.
:::

After the callout, still in the div: [a vector](https://example.org/mds/vectors.qmd#def-vector).
:::

::: {#def-early}
#### Early <!-- a comment that
ends on the next line -->
Uses @def-late.
:::

::: {#def-late}
Uses @def-early.
:::
"""
SUB = "::: {#def-one}\n\n#### One <!-- some-check: allow -->\n\nNo references.\n\n:::\n"
PAGE_B = "::: {#thm-b}\nUses [one](a.qmd#def-one), @def-early on page a, [late](#def-late) on page a, and @def-nowhere.\n:::\n"

# Pages b and a in module M1 (a through a nested section), c in M2; "Home" and "Notes" are not modules.
SIDEBAR = """website:
  sidebar:
    contents:
      - text: Home
        href: index.qmd
      - section: Notes
        contents:
          - section: M1
            contents:
              - chapters/b.qmd
              - section: Nested
                contents:
                  - href: chapters/a.qmd
          - section: M2
            contents:
              - chapters/missing.qmd
              - chapters/c.qmd
              - chapters/b.qmd
"""

# One-page modules, linked directly: a by its page title, b by its sidebar text; Home is not under chapters/.
SOLO_SIDEBAR = """website:
  sidebar:
    contents:
      - text: Home
        href: index.qmd
      - chapters/a.qmd
      - text: Bee
        href: chapters/b.qmd
"""

# Sections with a page of their own (a): the first lists a page, and the second lists only a section.
OWN_PAGE_SIDEBAR = """website:
  sidebar:
    contents:
      - section: M1
        href: chapters/a.qmd
        contents:
          - chapters/b.qmd
"""
OWN_PAGE_NESTED_SIDEBAR = """website:
  sidebar:
    contents:
      - section: Part
        href: chapters/a.qmd
        contents:
          - section: M1
            contents:
              - chapters/b.qmd
              - chapters/c.qmd
"""

# A proof right after its result belongs to it; a proof after other text does not.
PAGE_C = """::: {#thm-c}
Statement without references.
:::

::: proof
Uses @def-one and [b](b.qmd#thm-b).

::: {.callout-note}
Nested note citing [one](a.qmd#def-one).
:::
:::

::: {#thm-d}
Statement without references.
:::

Some text between the result and the proof.

::: proof
Cites @thm-c, which belongs to no result.
:::

::: {#thm-e}
Statement without references.
:::

::: proof
Cites [one](a.qmd#def-one).
:::

::: proof
A second proof citing [b](b.qmd#thm-b), which the result does not take.
:::

::: {#thm-f}
Statement without references.
:::

::: {.proofreading}
Cites [one](a.qmd#def-one), but this div is not a proof.
:::

::: {.callout-note title="draft.proof"}
Cites [b](b.qmd#thm-b), but this div is not a proof either.
:::

::: {#thm-g}
Statement without references.
:::

::: {.proof}
Cites [one](a.qmd#def-one) in a brace-form proof.
:::
"""


# Links to other sites: folder pages by address, and labels, which name no page.
LABEL_PAGE = """::: {#def-user}
Uses [risk](https://morrison-lab.github.io/lds/chapters/big-ideas.html#def-risk),
[an old preview](https://morrison-lab.github.io/lds/pr-preview/pr-9/chapters/big-ideas.html#def-preview),
[a source file](https://github.com/Morrison-Lab/lds/blob/main/chapters/big-ideas.qmd#def-source),
[its old page](https://morrison-lab.github.io/lds/chapters/old.html#def-moved), [no lab site](https://example.org/lds/copy.html#def-moved),
[a formula title](@sds:def-sigma-algebra), [a bad page](@sds:def-number), [a bad entry](@sds:def-list),
[its own page](https://morrison-lab.github.io/t/chapters/other.html#def-other),
@sds:def-bias, [the variance](@sds:def-variance), [loss](https://morrison-lab.github.io/lds/chapters/big-ideas.html#def-loss)
with [loss](@lds:def-loss) again, [this site](@t:def-self), [moved](@sds:def-gone),
[an example](@sds:exm-skipped), someone@sds:def-mail, and [nowhere](@nosite:def-x).
:::
"""
OTHER_PAGE = "::: {#def-other}\nOther.\n:::\n\n::: {#def-self}\nSelf.\n:::\n"
INDEXES = {
    "sds": {"ids": {"def-bias": "estimation.html", "def-variance": "old.html", "def-mail": "c.html", "exm-skipped": "c.html",
                    "def-number": 5},
            "xrefs": {"def-variance": {"number": "3", "page": "chapters/spread.html", "title": "Variance of a sample"},
                      "def-bias": "not an entry", "def-list": {"page": ["a"]},
                      "def-sigma-algebra": {"page": "old.html", "title": "Borel \\(\\sigma\\)-algebra"}}},
    "lds": {"ids": {"def-loss": "chapters/big-ideas.html", "def-moved": "chapters/new.html"},
            "xrefs": {"def-moved": {"page": "chapters/new.html", "title": "A moved term"}}},
}


def label_results():
    """{check name: whether it holds} for links and labels into other sites."""
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        (root / "chapters").mkdir()
        (root / "chapters" / "user.qmd").write_text(LABEL_PAGE)
        (root / "chapters" / "other.qmd").write_text(OTHER_PAGE)
        cache = root / ".quarto" / "cross-site-xrefs"
        fetched = []

        def fetch(site):
            fetched.append(site)
            return json.dumps(INDEXES[site]) if site in INDEXES else ""

        def offline(site):
            fetched.append(site)
            raise urllib.error.URLError("no network")

        def cut_short(site):
            raise http.client.IncompleteRead(b"{")

        def run(fetcher):
            fetched.clear()
            with mock.patch.object(bdg, "fetch_index", fetcher), contextlib.redirect_stderr(io.StringIO()) as err:
                nodes, edges, _, _ = bdg.build(root, "t")
            return nodes, {b for a, b in edges if a == "t/user#def-user"}, sorted(fetched), err.getvalue()

        def age_cache():
            for stamp in cache.glob("*.time"):
                stamp.write_text("0")

        nodes, used, asked, said = run(fetch)
        _, cached_used, cached_asked, _ = run(offline)
        age_cache()
        _, old_used, old_asked, old_said = run(offline)
        age_cache()
        new_asked = run(fetch)[2]
        for f in cache.iterdir():
            f.unlink()
        _, none_used, _, none_said = run(offline)
        cut_used = run(cut_short)[1]
        (cache / "sds.json").write_text("<html>")
        (cache / "sds.time").write_text("99999999999")
        broken_used = run(fetch)[1]
    unmoved = {"lds/big-ideas#def-risk", "lds/big-ideas#def-loss", "lds/copy#def-moved", "t/other#def-other", "t/other#def-self"}
    in_place = unmoved | {"lds/old#def-moved"}
    by_address = unmoved | {"lds/new#def-moved"}
    moved = nodes.get("lds/new#def-moved", {})
    labels = {"sds/estimation#def-bias", "sds/spread#def-variance", "sds/old#def-sigma-algebra"}
    variance = nodes.get("sds/spread#def-variance", {})
    return {
        "a page in a folder is keyed by its own name, a label by the page its site's index gives, and nothing else is an edge":
            used == by_address | labels,
        "an address whose id has moved takes the page, title, and address of the index": moved.get("title") == "A moved term"
            and moved.get("url") == "https://morrison-lab.github.io/lds/chapters/new.html#def-moved",
        "a label's node takes its title and address from the index": variance.get("title") == "Variance of a sample"
            and variance.get("url") == "https://morrison-lab.github.io/sds/chapters/spread.html#def-variance",
        "a label whose index has no title keeps the title made from its id": nodes["sds/estimation#def-bias"]["title"] == "bias",
        "a title with TeX gives way to the words of the id": nodes["sds/old#def-sigma-algebra"]["title"] == "sigma algebra",
        "each site's index is fetched once": asked == ["lds", "nosite", "sds"],
        "a label that the index lacks is named": "@sds:def-gone adds no edge" in said,
        "a prefix that is no site is named": "labels into nosite add no edge" in said,
        "a fresh cached index is reused": cached_used == used and cached_asked == [],
        "an old cached index is fetched again": new_asked == ["lds", "nosite", "sds"],
        "with no network an old cached index still serves": old_used == used and old_asked == ["lds", "nosite", "sds"]
            and "an old cached copy is used" in old_said,
        "with no network and no cache the labels add no edge, and an address keeps its page": none_used == in_place
            and "labels into sds add no edge" in none_said,
        "a reply that is cut short adds no edge, and the build goes on": cut_used == in_place,
        "an index that is not JSON adds no edge": broken_used == by_address,
    }


def http_results():
    """{check name: whether it holds} for reading an index over HTTP."""
    def fail(code):
        return mock.patch.object(bdg.urllib.request, "urlopen",
                                 side_effect=urllib.error.HTTPError("u", code, "m", None, None))

    with fail(404):
        missing = bdg.fetch_index("nosite")
    with fail(503):
        try:
            bdg.fetch_index("sds")
            raised = False
        except OSError:
            raised = True
    with mock.patch.object(bdg.urllib.request, "urlopen", return_value=io.BytesIO(b"{}")) as opened:
        text = bdg.fetch_index("sds")
    return {
        "a 404 means that the site publishes no index": missing == "",
        "another HTTP error is not taken for a missing index": raised,
        "the index is read at the site's address": text == "{}"
            and opened.call_args[0][0] == "https://morrison-lab.github.io/sds/anchor-index.json",
    }


def main() -> int:
    failures = []
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        (root / "chapters" / "_subfiles" / "a").mkdir(parents=True)
        (root / "chapters" / "a.qmd").write_text(PAGE_A)
        (root / "chapters" / "b.qmd").write_text(PAGE_B)
        (root / "chapters" / "c.qmd").write_text(PAGE_C)
        (root / "chapters" / "_subfiles" / "a" / "_def-one.qmd").write_text(SUB)
        (root / "chapters" / "_include.qmd").write_text("::: {#def-hidden}\nHidden\n:::\n")
        with mock.patch.object(bdg, "fetch_index", return_value=""):
            nodes, edges, forward, _ = bdg.build(root, "t")
        cycles = bdg.find_cycles(nodes, edges)
        (root / "_quarto-website.yml").write_text(SIDEBAR)
        mods = bdg.modules(root, "chapters")
        (root / "chapters" / "ruled.qmd").write_text("Text.\n\n---\n\ntitle: Not a title\n\n---\n")
        ruled_title = bdg.page_title(root / "chapters" / "ruled.qmd")
        (root / "chapters" / "ruled.qmd").write_bytes(b"---\ntitle: Page \xe9\n---\n")
        bad_byte_title = bdg.page_title(root / "chapters" / "ruled.qmd")
        (root / "chapters" / "ruled.qmd").unlink()
        tagged = SIDEBAR.replace("website:", "execute:\n  freeze: !expr 'auto'\nwebsite:", 1)
        (root / "_quarto-website.yml").write_text(tagged)
        tagged_mods = bdg.modules(root, "chapters")
        (root / "_quarto-website.yml").write_text("website: [unclosed\n")
        bad_mods = bdg.modules(root, "chapters")
        (root / "_quarto-website.yml").write_text(SOLO_SIDEBAR)
        solo_mods = bdg.modules(root, "chapters")
        (root / "_quarto-website.yml").write_bytes(SOLO_SIDEBAR.encode() + b"# \xe9\n")
        bad_byte_mods = bdg.modules(root, "chapters")
        (root / "_quarto-website.yml").write_text(OWN_PAGE_SIDEBAR)
        own_mods = bdg.modules(root, "chapters")
        (root / "_quarto-website.yml").write_text(OWN_PAGE_NESTED_SIDEBAR)
        own_nested_mods = bdg.modules(root, "chapters")
        (root / "chapters" / "a.qmd").rename(root / "a.qmd")
        (root / "chapters" / "b.qmd").rename(root / "b.qmd")
        (root / "chapters" / "c.qmd").rename(root / "c.qmd")
        (root / "chapters" / "_subfiles").rename(root / "_subfiles")
        root_nodes = bdg.build(root, "t", ".")[0]
    with tempfile.TemporaryDirectory() as tmp:
        # mds's form: a subfile's nested include starts with `/`, the project root.
        root = Path(tmp)
        (root / "_quarto.yml").write_text("project:\n  type: website\n")
        (root / "_subfiles" / "x").mkdir(parents=True)
        (root / "p.qmd").write_text("{{< include _subfiles/x/_outer.qmd >}}\n")
        (root / "_subfiles" / "x" / "_outer.qmd").write_text("{{< include /_subfiles/x/_def-inner.qmd >}}\n")
        (root / "_subfiles" / "x" / "_def-inner.qmd").write_text("::: {#def-inner}\nInner.\n:::\n")
        slash_nodes = bdg.build(root, "t", ".")[0]
    with tempfile.TemporaryDirectory() as tmp:
        # rme's form: a published page includes an old page that the config excludes.
        root = Path(tmp)
        (root / "chapters").mkdir()
        (root / "chapters" / "new.qmd").write_text("{{< include old.qmd >}}\n")
        (root / "chapters" / "old.qmd").write_text("::: {#def-moved}\nMoved.\n:::\n")
        (root / "chapters" / "user.qmd").write_text("::: {#def-user}\nUses @def-moved.\n:::\n")
        both_nodes = bdg.build(root, "t")[0]
        (root / "_quarto-website.yml").write_text(
            'project:\n  render:\n    - "chapters/*.qmd"\n    - "!chapters/old.qmd"\n')
        kept_nodes, kept_edges, _, _ = bdg.build(root, "t")
        (root / "_quarto-website.yml").write_text('project:\n  render:\n    - "!"\n    - "!chapters/ol*.qmd"\n')
        wild_nodes = bdg.build(root, "t")[0]
        (root / "_quarto-website.yml").rename(root / "_quarto.yml")
        base_nodes = bdg.build(root, "t")[0]
    edge_set = set(edges)

    def check(name, ok):
        if not ok:
            failures.append(name)

    for name, ok in {**label_results(), **http_results()}.items():
        check(name, ok)
    check("modules follow the sidebar: a section of sections is not a module, a nested section stays in its module,"
          " a page listed twice stays in its first module, and a missing page is dropped",
          mods == [{"title": "M1", "pages": [{"page": "b", "title": "b"}, {"page": "a", "title": "A"}]},
                   {"title": "M2", "pages": [{"page": "c", "title": "c"}]}])
    check("a Quarto !expr tag in the config does not stop the modules", tagged_mods == mods)
    check("an unparsable config gives no modules instead of failing", bad_mods == [])
    check("a page listed beside the sections is a one-page module, titled by its sidebar text or else its page",
          solo_mods == [{"title": "A", "pages": [{"page": "a", "title": "A"}]},
                        {"title": "Bee", "pages": [{"page": "b", "title": "b"}]}])
    check("a section with a page of its own keeps the pages it lists, its own page first",
          own_mods == [{"title": "M1", "pages": [{"page": "a", "title": "A"}, {"page": "b", "title": "b"}]}])
    check("a section with a page of its own that lists only sections gives a one-page module, then their modules",
          own_nested_mods == [{"title": "Part", "pages": [{"page": "a", "title": "A"}]},
                              {"title": "M1", "pages": [{"page": "b", "title": "b"}, {"page": "c", "title": "c"}]}])
    check("a horizontal rule is not front matter", ruled_title == "ruled")
    check("a byte that is not UTF-8 stops neither a page title nor the modules",
          bad_byte_title == "Page \ufffd" and bad_byte_mods == solo_mods)
    check("a comment that starts on the heading line and ends later is not in the title",
          nodes["t/a#def-early"]["title"] == "Early")
    check("subfile div found with its title, without the comment on its heading line", nodes["t/a#def-one"]["title"] == "One")
    check("@id edge", ("t/a#def-two", "t/a#def-one") in edge_set)
    check("an @id or #id defined on another page of the site resolves to that page, as cross-page-refs.lua links it",
          ("t/b#thm-b", "t/a#def-early") in edge_set and ("t/b#thm-b", "t/a#def-late") in edge_set)
    check("an @id no page defines is no edge", not any("def-nowhere" in b for _, b in edge_set))
    check("page.qmd#id edge", ("t/a#def-two", "t/b#thm-b") in edge_set
          and ("t/b#thm-b", "t/a#def-one") in edge_set)
    check("cross-site edge and stub", ("t/a#def-two", "pds/expectation#def-expectation") in edge_set
          and nodes["pds/expectation#def-expectation"]["external"])
    check("link after a nested div still belongs to the div", ("t/a#def-two", "mds/vectors#def-vector") in edge_set)
    check("cross-site URL keeps its own host",
          nodes["mds/vectors#def-vector"]["url"] == "https://example.org/mds/vectors.html#def-vector")
    check("a proof right after its result adds that result's edges",
          ("t/c#thm-c", "t/a#def-one") in edge_set and ("t/c#thm-c", "t/b#thm-b") in edge_set)
    check("a proof after other text belongs to no result", not any(a == "t/c#thm-d" for a, _ in edge_set))
    check("only the first proof after a result counts",
          ("t/c#thm-e", "t/a#def-one") in edge_set and ("t/c#thm-e", "t/b#thm-b") not in edge_set)
    check("a class that merely contains proof is not a proof",
          not any(a == "t/c#thm-f" for a, _ in edge_set))
    check("a brace-form .proof div is a proof", ("t/c#thm-g", "t/a#def-one") in edge_set)
    check("example reference adds no edge", not any("exm" in b for _, b in edge_set))
    check("syntax shown in a code block of any fence is not a reference", ("t/a#def-two", "t/a#def-late") not in edge_set)
    check("inline code that starts a line opens no code block", ("t/a#def-two", "t/a#def-early") in edge_set)
    check("forward reference", ("t/a#def-early", "t/a#def-late") in forward)
    check("cycle", cycles == [["t/a#def-early", "t/a#def-late"]])
    check("pages at the root with --pages .", set(root_nodes) == set(nodes))
    check("a nested include starting with / resolves against the project root", "t/p#def-inner" in slash_nodes)
    check("a page no config excludes keeps its results", "t/old#def-moved" in both_nodes)
    check("a page that render: excludes is no page, and its results belong to the page that includes it",
          set(kept_nodes) == {"t/new#def-moved", "t/user#def-user"}
          and kept_edges == [("t/user#def-user", "t/new#def-moved")])
    check("an excluded pattern may hold a wildcard, and may sit in _quarto.yml",
          set(wild_nodes) == set(kept_nodes) and set(base_nodes) == set(kept_nodes))
    check("an underscore-prefixed file is an include, not a page", not any("_include" in k or "hidden" in k for k in nodes))
    for f in failures:
        print("FAIL:", f)
    print("ok" if not failures else f"{len(failures)} failed")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
