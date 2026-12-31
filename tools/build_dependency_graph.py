#!/usr/bin/env python3
# check-one-function-per-file: allow-multiple
"""Build the prerequisite graph of a notes site's definitions and results.

Parses every `#def-`, `#thm-`, `#lem-`, `#prp-` and `#cor-` div in
`<root>/<pages>/*.qmd` (`chapters` by default; following `{{< include >}}` subfiles) and records the
other such divs each one uses, through an `@id` cross-reference or a link to
`page.qmd#id` / `page.html#id` / a cross-site URL.  An edge A -> B means
"A uses B", so B is a prerequisite of A and A is a postrequisite of B.
An `@id` or `#id` whose div is on another page of the site points at that page,
as `cross-page-refs.lua` links it.

Writes JSON (default `<root>/dependency-graph.json`) and prints cycles and
forward references (a div that uses one defined later on the same page).
It also records the site's modules, the sidebar sections of `<root>/_quarto-website.yml`
in reading order, so the site-wide tree can group its boxes by module and page.
A page that the `render:` list of `<root>/_quarto.yml` or `<root>/_quarto-website.yml`
excludes with `"!path.qmd"` is left out, since the site does not publish it.
Stdlib only, so it can run in any notes repo's pre-render step; reading the
modules and the excluded pages needs PyYAML, and without it the graph is written
with no modules and with every page.

    python3 tools/build_dependency_graph.py [--root .] [--pages chapters] [--out FILE] [--site lds] [--fail]
"""
import argparse
import json
import os
import re
import sys
from pathlib import Path

KINDS = ("def", "thm", "lem", "prp", "cor")
DIV_OPEN = re.compile(r"^(:{3,})\s*\{[^}]*#((?:%s)-[A-Za-z0-9_-]+)[^}]*\}\s*$" % "|".join(KINDS))
DIV_ANY = re.compile(r"^(:{3,})(?:\s*\{.*\}|\s*\S+)?\s*$")
INCLUDE = re.compile(r"\{\{<\s*include\s+(\S+?)\s*>\}\}")
FENCE = re.compile(r"\s*(`{3,}|~{3,})(.*)$")
AT_REF = re.compile(r"(?<![\w@/.])@((?:%s)-[A-Za-z0-9_-]+)" % "|".join(KINDS))
LINK = re.compile(r"\]\(\s*<?([^)\s>]*?)#((?:%s)-[A-Za-z0-9_-]+)>?[^)]*\)" % "|".join(KINDS))
URL_SITE = re.compile(r"https?://[^/]+/([^/]+)/([^/#?]+?)\.(?:html|qmd)$")
PROOF_OPEN = re.compile(r"^:{3,}\s*(?:proof|(\{[^}]*\}))\s*$")
PROOF_CLASS = re.compile(r"[{\s]\.proof(?![\w-])")
QUOTED = re.compile(r"\"[^\"]*\"|'[^']*'")


def is_proof_open(line):
    """True for a bare `::: proof` or a brace form with an exact .proof class token."""
    m = PROOF_OPEN.match(line)
    if not m:
        return False
    attrs = m.group(1)
    return attrs is None or bool(PROOF_CLASS.search(QUOTED.sub('""', attrs)))
HEADING = re.compile(r"^#{2,6}\s+(.*?)\s*(?:\{.*\})?\s*$")
# A comment, or the part of one on this line when it closes on a later line.
COMMENT = re.compile(r"<!--.*?(?:--!?>|\Z)", re.S)
TITLE = re.compile(r"^title:\s*(.+?)\s*$", re.M)
# Front matter opens on the file's first line; a later "---" is a horizontal rule.
FRONT_MATTER = re.compile(r"---[ \t]*\r?\n(.*?)\r?\n---[ \t]*(?:\r?\n|$)", re.S)


def page_title(qmd):
    """The page's front-matter title, without its quotes, or its file stem."""
    front = FRONT_MATTER.match(qmd.read_text(encoding="utf-8", errors="replace"))
    m = TITLE.search(front.group(1)) if front else None
    return m.group(1).strip("\"'") if m else qmd.stem


def sidebar_ref(item):
    """The page path of one sidebar entry (a string, or a dict with href or file), or ""."""
    ref = item if isinstance(item, str) else (item.get("href") or item.get("file")) if isinstance(item, dict) else ""
    return ref if isinstance(ref, str) and ref.endswith(".qmd") else ""


def sidebar_pages(contents):
    """The .qmd paths listed in sidebar `contents`, nested sections included, in order."""
    out = []
    for c in contents if isinstance(contents, list) else []:
        if sidebar_ref(c):
            out.append(sidebar_ref(c))
        if isinstance(c, dict):
            out.extend(sidebar_pages(c.get("contents")))
    return out


def sidebar_modules(contents):
    """[(title, [page paths])] for each sidebar section that lists a page directly.

    A section that lists only sections (lds's "Notes") is not a module: its sections are.
    A section nested in a module (lds's "Notation across sources") stays part of it.
    A page listed beside the sections is a one-page module, since the one-page rule links
    such a module directly rather than in a section of its own (psw, "Navigation groups").
    A section with a page of its own (`href:` beside `contents:`, as in mds) has that page
    first in its module; when it lists only sections, that page is a one-page module instead.
    """
    out = []
    for c in contents if isinstance(contents, list) else []:
        item = c if isinstance(c, dict) else {}
        title = str(item.get("section") or item.get("text") or "")
        own = [sidebar_ref(c)] if sidebar_ref(c) else []
        nested = item.get("contents") if isinstance(item.get("contents"), list) else []
        if any(sidebar_ref(x) for x in nested):
            out.append((title, own + sidebar_pages(nested)))
            continue
        if own:
            out.append((title, own))
        out.extend(sidebar_modules(nested))
    return out


def read_config(config, loses):
    """The mapping in one Quarto config file, or {} when it is missing or unreadable.

    `loses` ends the warning that says what the graph goes without.
    """
    if not config.exists():
        return {}
    try:
        import yaml
    except ImportError:
        print(f"warning: no PyYAML, so {loses}", file=sys.stderr)
        return {}

    class Loader(yaml.SafeLoader):
        """A safe loader that reads a Quarto tag such as `!expr` as no value instead of failing."""

    Loader.add_multi_constructor("!", lambda loader, suffix, node: None)
    try:
        config_data = yaml.load(config.read_text(encoding="utf-8", errors="replace"), Loader=Loader) or {}
    except yaml.YAMLError as e:
        print(f"warning: cannot parse {config}, so {loses}: {e}", file=sys.stderr)
        return {}
    return config_data if isinstance(config_data, dict) else {}


def excluded_pages(root):
    """The paths, relative to `root`, that a `render:` list excludes with `"!path"`.

    A pattern may hold wildcards, as in Quarto's own `render:` list.
    """
    out = set()
    for name in ("_quarto.yml", "_quarto-website.yml"):
        project = read_config(root / name, "the graph keeps pages that it excludes").get("project")
        render = project.get("render") if isinstance(project, dict) else None
        for item in render if isinstance(render, list) else []:
            pattern = item[1:].strip().lstrip("/") if isinstance(item, str) and item.startswith("!") else ""
            if pattern:  # Path.glob raises on an empty pattern
                out.update(p.resolve() for p in root.glob(pattern))
    return out


def modules(root, pages_dir):
    """The site's modules, from the sidebar of `<root>/_quarto-website.yml`, as JSON records.

    Only pages directly under `pages_dir` count, named by stem as graph nodes are; a page
    listed twice stays in its first module.  [] when there is no config or no PyYAML.
    """
    website = read_config(root / "_quarto-website.yml", "the graph records no modules").get("website")
    sidebar = website.get("sidebar") if isinstance(website, dict) else None
    sidebars = sidebar if isinstance(sidebar, list) else [sidebar or {}]
    contents = [x for sb in sidebars if isinstance(sb, dict) for x in sb.get("contents") or []]
    prefix = "" if pages_dir == "." else pages_dir.strip("/") + "/"
    seen, out = set(), []
    for title, paths in sidebar_modules(contents):
        pages = []
        for p in paths:
            p = p[2:] if p.startswith("./") else p
            if not p.startswith(prefix) or "/" in p[len(prefix):]:
                continue
            qmd = root / p
            if qmd.stem in seen or not qmd.exists():
                continue
            seen.add(qmd.stem)
            pages.append({"page": qmd.stem, "title": page_title(qmd)})
        if pages:
            out.append({"title": title or pages[0]["title"], "pages": pages})
    return out


def project_root(path):
    """The nearest directory at or above `path` holding `_quarto.yml`, as Quarto finds it."""
    for parent in path.parents:
        if (parent / "_quarto.yml").exists():
            return parent
    return path.parent


def expand(path, seen=()):
    """Yield (line, source_path) of a .qmd with includes expanded in place."""
    for line, source, _ in expand_numbered(path, seen):
        yield line, source


def expand_numbered(path, seen=()):
    """Yield (line, source_path, line_number) of a .qmd with includes expanded in place.

    The line number is 1-based in `source_path`, so a check that reads the expanded page
    can report a finding at the subfile line that holds it (check-forward-crossrefs).
    """
    for line, source, number, _ in expand_traced(path, seen):
        yield line, source, number


def source_lines(path):
    """A file's lines as git numbers them, split at newlines only.

    `str.splitlines` also splits at a form feed or U+2028, which would shift every
    later line number. A byte that is not UTF-8 is replaced instead of raising, so
    one badly encoded page does not stop a check that reads the whole site.
    """
    lines = path.read_text(encoding="utf-8", errors="replace").split("\n")
    if lines[-1] == "":
        lines.pop()  # the newline ending the file does not start a line
    return lines


def next_fence(line, fence):
    """The fence of the code block still open after `line`, or "" outside a block.

    `fence` is the run of backticks or tildes that opened the block before `line`, or "".
    Only a bare run of the same character, at least as long, closes a block.
    """
    mark = FENCE.match(line)
    if not mark:
        return fence
    run, rest = mark.groups()
    if fence:
        return "" if run.startswith(fence) and not rest.strip() else fence
    # A backtick later on the line makes it inline code, not a fence.
    return "" if run[0] == "`" and "`" in rest else run


def expand_traced(path, seen=(), via=()):
    """Like `expand_numbered`, with a fourth item: the include lines the line came through.

    `via` is a tuple of (source_path, line_number), outermost first, one per
    `{{< include >}}` shortcode that brought the line into the page, so a diff that
    adds or moves an include line can be traced to every line it brings in.
    """
    seen = seen or (path,)
    fence = ""
    for number, line in enumerate(source_lines(path), start=1):
        fence = next_fence(line, fence)
        m = None if fence else INCLUDE.search(line)
        if m and not line.lstrip().startswith("<!--"):
            # Quarto resolves a leading `/` against the project root, and a
            # nested relative include against the page, not the subfile.
            target = m.group(1)
            if target.startswith("/"):
                sub = (project_root(seen[0]) / target.lstrip("/")).resolve()
            else:
                sub = (path.parent / target).resolve()
            if not sub.is_file() and not target.startswith("/"):
                sub = (seen[0].parent / target).resolve()
            if sub.is_file() and sub not in seen:
                yield from expand_traced(sub, seen + (sub,), via + ((path, number),))
                continue
            if not sub.is_file():
                print(f"warning: {path}: include target not found: {m.group(1)}", file=sys.stderr)
        yield line, path, number, via


def parse_page(qmd, site):
    """Return the ordered list of div records of one page."""
    page = qmd.stem
    divs, stack, cur = [], [], None
    closed = None  # (stack index, div record) of a definition div that just closed, for its proof
    code = ""  # the fence of the code block the line is in
    for line, src in expand(qmd, (qmd.resolve(),)):
        code = next_fence(line, code)
        if code:  # example syntax in a code block is not a reference
            continue
        m = DIV_OPEN.match(line)
        if m:
            cur = {"site": site, "page": page, "id": m.group(2), "title": "", "text": [],
                   "file": str(src), "depth": len(stack)}
            divs.append(cur)
            stack.append((len(m.group(1)), cur, False))
            closed = None
            continue
        m = DIV_ANY.match(line)
        if m:
            fence = len(m.group(1))
            if line.strip().strip(":") == "":  # closing fence
                closed = None
                for i in range(len(stack) - 1, -1, -1):
                    if stack[i][0] == fence:
                        # A closing proof does not make the result accept a second proof.
                        if stack[i][1] is not None and stack[i][1]["depth"] == i and not stack[i][2]:
                            closed = (i, stack[i][1])
                        del stack[i:]
                        break
            elif is_proof_open(line) and closed and closed[0] == len(stack):
                # A proof written right after its result belongs to it: what the proof
                # cites is what the result depends on.
                stack.append((fence, closed[1], True))
                closed = None
            else:  # a nested, non-definition div
                stack.append((fence, None, False))
                closed = None
            cur = next((d for _, d, _ in reversed(stack) if d), None)
            continue
        if line.strip():
            closed = None
        if cur is not None:
            if not cur["title"]:
                # A check's allow comment is not part of the title.
                h = HEADING.match(COMMENT.sub("", line))
                if h:
                    cur["title"] = h.group(1)
            cur["text"].append(line)
    return divs


def key(site, page, id_):
    return f"{site}/{page}#{id_}"


def build(root, site, pages_dir="chapters"):
    # A `_`-prefixed file is an include, never a page: Quarto does not render it.
    # Nor does it render a page that the config excludes, so a link to one would be dead.
    excluded = excluded_pages(root)
    chapters = sorted(p for p in (root / pages_dir).glob("*.qmd")
                      if not p.name.startswith("_") and p.resolve() not in excluded)
    pages = {}
    for qmd in chapters:
        pages[qmd.stem] = parse_page(qmd, site)
    nodes, order = {}, {}
    for page, divs in pages.items():
        for i, d in enumerate(divs):
            k = key(site, page, d["id"])
            # "position": the div's place on its page, so a list of divs can follow reading order.
            nodes[k] = {"id": k, "site": site, "page": page, "div": d["id"], "kind": d["id"].split("-")[0],
                        "title": d["title"] or d["id"], "external": False, "position": i}
            order[k] = i
    # The page of the site that holds each id (the first, in file order), for an `@id` or `#id`
    # whose div is on another page: cross-page-refs.lua links those to that page.
    home = {}
    for page, divs in pages.items():
        for d in divs:
            home.setdefault(d["id"], page)
    edges = set()
    for page, divs in pages.items():
        here = {d["id"] for d in divs}
        for d in divs:
            src = key(site, page, d["id"])
            body = "\n".join(d["text"])
            targets = {}  # (site, page, id) -> the link's own URL, for a cross-site one
            for ref in AT_REF.findall(body):
                targets[(site, page if ref in here else home.get(ref, page), ref)] = ""
            for href, ref in LINK.findall(body):
                href = href.strip()
                um = URL_SITE.match(href)
                url = ""
                if um and not href.startswith("#"):
                    t_site, t_page = um.group(1), um.group(2)
                    url = re.sub(r"\.qmd$", ".html", href) + "#" + ref
                elif href == "":
                    t_site, t_page = site, page if ref in here else home.get(ref, page)
                else:
                    t_site = site
                    t_page = re.sub(r"\.(qmd|html)$", "", href.split("/")[-1])
                targets[(t_site, t_page, ref)] = url
            for (t_site, t_page, ref), url in targets.items():
                tk = key(t_site, t_page, ref)
                if tk == src:
                    continue
                if tk not in nodes:
                    if t_site == site:
                        continue  # a dangling local reference is not a graph edge; the link checkers report it
                    nodes[tk] = {"id": tk, "site": t_site, "page": t_page, "div": ref, "kind": ref.split("-")[0],
                                 "title": ref.split("-", 1)[1].replace("-", " "), "external": True,
                                 "url": url}
                edges.add((src, tk))
    forward = sorted((a, b) for a, b in edges
                     if a in order and b in order and nodes[a]["page"] == nodes[b]["page"] and order[b] > order[a])
    return nodes, sorted(edges), forward, order


def find_cycles(nodes, edges):
    adj = {}
    for a, b in edges:
        adj.setdefault(a, []).append(b)
    index, low, on, stack, out, n = {}, {}, set(), [], [], [0]

    def strong(v):  # iterative Tarjan
        work = [(v, iter(adj.get(v, [])))]
        index[v] = low[v] = n[0]
        n[0] += 1
        stack.append(v)
        on.add(v)
        while work:
            u, it = work[-1]
            for w in it:
                if w not in index:
                    index[w] = low[w] = n[0]
                    n[0] += 1
                    stack.append(w)
                    on.add(w)
                    work.append((w, iter(adj.get(w, []))))
                    break
                if w in on:
                    low[u] = min(low[u], index[w])
            else:
                work.pop()
                if work:
                    low[work[-1][0]] = min(low[work[-1][0]], low[u])
                if low[u] == index[u]:
                    comp = []
                    while True:
                        w = stack.pop()
                        on.discard(w)
                        comp.append(w)
                        if w == u:
                            break
                    if len(comp) > 1:
                        out.append(sorted(comp))

    for v in nodes:
        if v not in index:
            strong(v)
    return out


def pages_prefix(pages: Path, out: Path) -> str:
    """The path from `out`'s folder to `pages`, as a URL prefix: "" or ending in "/"."""
    rel = Path(os.path.relpath(pages.resolve(), out.parent.resolve())).as_posix()
    return "" if rel == "." else rel + "/"


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--root", default=".")
    ap.add_argument("--out")
    ap.add_argument("--site", help="this site's name in cross-site keys (default: the root directory's name)")
    ap.add_argument("--pages", default="chapters",
                    help="directory under --root holding the pages (default: chapters; . for pages at the root)")
    ap.add_argument("--fail", action="store_true", help="exit 1 on a cycle")
    ap.add_argument("--group-noun", default="module",
                    help="what the site calls a sidebar section in the tree's menu and captions (default: module)")
    a = ap.parse_args()
    root = Path(a.root).resolve()
    a.site = a.site or root.name
    nodes, edges, forward, order = build(root, a.site, a.pages)
    cycles = find_cycles(nodes, edges)
    out = Path(a.out) if a.out else root / "dependency-graph.json"
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps({
        "site": a.site,
        # The pages' folder relative to this file, which the script resolves against its own
        # folder, so a node's link works wherever the page showing the graph sits (mcs#390).
        "pages": pages_prefix(root / a.pages, out),
        # Where the pages are published, so a tree of several sites can link a node to its page.
        "base": f"https://morrison-lab.github.io/{a.site}/" + ("" if a.pages == "." else a.pages.strip("/") + "/"),
        "meaning": "edge [A, B] means A uses B: B is a prerequisite of A, A a postrequisite of B",
        # Sidebar sections in reading order, each with its pages: the site tree's grouping.
        "modules": modules(root, a.pages),
        # The word the tree's menu and captions use for one of those sections (gha#3311).
        "groupNoun": a.group_noun,
        "nodes": sorted(nodes.values(), key=lambda n: n["id"]),
        "edges": [list(e) for e in edges],
        "cycles": cycles,
        "forwardReferences": [list(e) for e in forward],
    }, indent=1) + "\n", encoding="utf-8")
    print(f"{len(nodes)} nodes, {len(edges)} edges, {len(cycles)} cycles, {len(forward)} forward references -> {out}")
    for c in cycles:
        print("cycle:", " <-> ".join(c))
    for x, y in forward:
        print(f"forward reference: {x} uses {y}, defined later on the page")
    return 1 if (cycles and a.fail) else 0


if __name__ == "__main__":
    sys.exit(main())
