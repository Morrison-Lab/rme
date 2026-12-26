#!/usr/bin/env python3
"""Self-test for pdf_pages_to_check.py, on a tiny site: each case in main().

Run it with ``python3 tools/tests/test_pdf_pages_to_check.py``; no pytest.
"""
from __future__ import annotations

import contextlib
import io
import re
import subprocess
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

from pdf_pages_to_check import is_global, pages_to_check, render_list  # noqa: E402

WEBSITE = """\
project:
  render:
    # the pages
    - chapters/a.qmd
    - "chapters/b.qmd" # trailing comment
    # files to leave out
    - "!chapters/c.qmd"
    - '!chapters/d.qmd'

  output-dir: _site
"""


def build(root: Path) -> None:
    (root / "chapters" / "_subfiles" / "a").mkdir(parents=True)
    (root / "_quarto-website.yml").write_text(WEBSITE)
    (root / "chapters" / "a.qmd").write_text(
        "# A\n\n{{< include _subfiles/a/_outer.qmd >}}\n"
    )
    (root / "chapters" / "_subfiles" / "a" / "_outer.qmd").write_text(
        "{{< include _inner.qmd >}}\n"
        "{{< include _subfiles/a/_from-page.qmd >}}\n"
        "{{< include /chapters/_subfiles/a/_from-root.qmd >}}\n"
    )
    (root / "chapters" / "_subfiles" / "a" / "_inner.qmd").write_text("inner\n")
    (root / "chapters" / "_subfiles" / "a" / "_from-page.qmd").write_text(
        "{{< include _subfiles/a/_deep.qmd >}}\n"
    )
    (root / "chapters" / "_subfiles" / "a" / "_from-root.qmd").write_text("from the root\n")
    (root / "chapters" / "_subfiles" / "a" / "_deep.qmd").write_text(
        "{{< include _subfiles/a/_missing.qmd >}}\n"
    )
    (root / "chapters" / "b.qmd").write_text(
        '# B\n\n```{r}\nread.csv("data/hers.csv")\n```\n'
    )


def publish_render_list(root: Path) -> list[str]:
    """The pages that publish.yml's own awk program reads from the site at `root`."""
    repo = Path(__file__).resolve().parents[2]
    workflow = (repo / ".github" / "workflows" / "publish.yml").read_text(encoding="utf-8")
    program = re.search(r"awk '(.*?)' _quarto-website\.yml", workflow, re.S).group(1)
    return subprocess.run(
        ["awk", program, "_quarto-website.yml"],
        cwd=root, capture_output=True, text=True, check=True,
    ).stdout.split()


def pdf_header_files() -> set[str]:
    """The `.tex` files that the site's configuration puts in every PDF."""
    repo = Path(__file__).resolve().parents[2]
    config = (repo / "_quarto-website.yml").read_text(encoding="utf-8")
    return set(re.findall(r"- file: (\S+\.tex)", config))


def check(label: str, got: list[str], want: list[str], failures: list[str]) -> None:
    if got != want:
        failures.append(f"{label}: got {got}, want {want}")


def main() -> int:
    failures: list[str] = []
    messages = io.StringIO()
    with tempfile.TemporaryDirectory() as tmp, contextlib.redirect_stderr(messages):
        root = Path(tmp).resolve()
        build(root)
        both = ["chapters/a.qmd", "chapters/b.qmd"]
        check("render list", render_list(root), both, failures)
        check("render list in publish.yml", publish_render_list(root), both, failures)
        check("changed page", pages_to_check(["chapters/b.qmd"], root),
              ["chapters/b.qmd"], failures)
        check("nested subfile",
              pages_to_check(["chapters/_subfiles/a/_inner.qmd"], root),
              ["chapters/a.qmd"], failures)
        for name in ("_from-page.qmd", "_deep.qmd", "_from-root.qmd"):
            check(f"subfile {name}",
                  pages_to_check([f"chapters/_subfiles/a/{name}"], root),
                  ["chapters/a.qmd"], failures)
        check("data file", pages_to_check(["data/hers.csv"], root),
              ["chapters/b.qmd"], failures)
        check("unrelated", pages_to_check(["README.md"], root), [], failures)
        check("global path", pages_to_check(["latex-macros"], root), both, failures)
        check("global dir", pages_to_check(["filters/x.lua"], root), both, failures)
    if "_missing.qmd" not in messages.getvalue():
        failures.append("missing include: no message on stderr")
    headers = pdf_header_files()
    if not headers:
        failures.append("PDF header files: none found in _quarto-website.yml")
    check("PDF header files", sorted(h for h in headers if not is_global(h)), [], failures)
    print("\n".join(f"FAIL {f}" for f in failures) or "ok")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
