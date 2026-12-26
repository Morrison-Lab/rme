#!/usr/bin/env python3
# check-one-function-per-file: allow-multiple
"""List the website pages whose PDF a pull request can break.

`check-pdf.yml` renders these pages to PDF, one per `quarto render` call,
so a change that MathJax accepts and LaTeX rejects fails on the PR (#1152,
#1160) rather than in `publish.yml` after it merges.

A page is listed when it or a file it includes (directly or through another
include) changed, or when one of those names a changed non-page file, such as
a data file. A change to a path in `GLOBAL` can affect every page, so it lists
them all. Pages come from the `render:` list of `_quarto-website.yml`, read
the way `publish.yml` reads it. Standard library only.

    python3 tools/pdf_pages_to_check.py BASE [--root .]   # one page per line
"""
import argparse
import fnmatch
import re
import subprocess
import sys
from pathlib import Path

# {{< include path >}}, bare or quoted (gha's preview/prune-stale-freeze.py).
INCLUDE_RE = re.compile(
    r"""\{\{<\s*include\s+(?:"([^"]+)"|'([^']+)'|([^"'>\s]+))\s*>\}\}"""
)
PAGE_SUFFIXES = {".qmd", ".rmd", ".ipynb", ".md"}

# Paths that can alter every page's LaTeX (keep in step with check-pdf.yml's
# `paths:`). A trailing `/` matches a directory prefix, the others are
# file names or `*` patterns.
GLOBAL = (
    "_quarto.yml", "_quarto-website.yml", "pdf-*.tex",
    "_extensions/", "filters/",
    "latex-macros", "latex-macros/", "references.bib", "renv.lock",
    "DESCRIPTION", "NAMESPACE", "R/",
    ".github/workflows/check-pdf.yml", "tools/pdf_pages_to_check.py",
)


def render_list(root):
    """The pages in the `render:` list of `_quarto-website.yml`, as publish.yml reads it.

    An entry that starts with `!` tells Quarto to leave a file out, so it is not a page.
    """
    pages, in_render = [], False
    for line in (root / "_quarto-website.yml").read_text(encoding="utf-8").splitlines():
        if re.match(r"^  render:", line):
            in_render = True
        elif in_render and (item := re.match(r"^    - (.*)$", line)):
            entry = re.sub(r"[ \t]+#.*$", "", item.group(1)).strip()
            entry = re.sub(r"[\"']", "", entry)
            if not entry.startswith("!"):
                pages.append(entry)
        elif in_render and not re.match(r"^[ \t]*(#.*)?$", line):
            in_render = False
    return pages


def included_file(target, including, page_dir, root):
    """The file an include path names, or None when no file has that name.

    Quarto resolves a leading `/` against the project root,
    and any other path against the folder of the page being rendered,
    even when the include sits in a subfile (#1804).
    A file beside the including file counts too,
    because listing a page too many only costs a render.
    """
    if target.startswith("/"):
        candidates = [root / target.lstrip("/")]
    else:
        candidates = [page_dir / target, including.parent / target]
    return next((path.resolve() for path in candidates if path.is_file()), None)


def dependencies(page, root):
    """The page plus every file it includes, recursively, as resolved paths."""
    page_dir = page.parent
    seen, queue = set(), [page.resolve()]
    while queue:
        current = queue.pop()
        if current in seen:
            continue
        seen.add(current)
        try:
            text = current.read_text(encoding="utf-8")
        except (OSError, UnicodeDecodeError):
            continue
        for match in INCLUDE_RE.finditer(text):
            target = next(g for g in match.groups() if g)
            included = included_file(target, current, page_dir, root)
            if included is not None:
                queue.append(included)
            elif not is_global(target.lstrip("/")):  # CI doesn't check out latex-macros/
                print(f"{current}: no file found for the include {target}", file=sys.stderr)
    return seen


def is_global(path):
    return any(
        path.startswith(e) if e.endswith("/") else fnmatch.fnmatchcase(path, e) for e in GLOBAL
    )


def names_changed_file(deps, changed_names):
    for dep in deps:
        try:
            text = dep.read_text(encoding="utf-8")
        except (OSError, UnicodeDecodeError):
            continue
        if any(name in text for name in changed_names):
            return True
    return False


def pages_to_check(changed, root):
    pages = render_list(root)
    if any(is_global(path) for path in changed):
        return pages
    changed_abs = {(root / path).resolve() for path in changed}
    changed_names = {Path(p).name for p in changed if Path(p).suffix.lower() not in PAGE_SUFFIXES}
    selected = []
    for page in pages:
        deps = dependencies(root / page, root)
        if deps & changed_abs or names_changed_file(deps, changed_names):
            selected.append(page)
    return selected


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("base", help="the commit to diff against (its merge base with HEAD)")
    parser.add_argument("--root", default=".", type=Path)
    args = parser.parse_args()
    root = args.root.resolve()
    diff = subprocess.run(
        ["git", "diff", "--name-only", "--no-renames", f"{args.base}...HEAD"],
        cwd=root, capture_output=True, text=True, check=True,
    ).stdout.split()
    for page in pages_to_check(diff, root):
        print(page)


if __name__ == "__main__":
    sys.exit(main())
