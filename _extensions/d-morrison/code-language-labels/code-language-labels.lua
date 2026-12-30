-- Label each highlighted code block with its language.
--
-- In HTML formats (html, revealjs) all the work is done in CSS, keyed on the
-- language class Pandoc puts on <pre class="sourceCode LANG">; this filter
-- only attaches the stylesheet.
--
-- In every other format (PDF, docx, typst, ...) no stylesheet applies, so the
-- filter writes the label as a small line directly above each code block.
-- Keep LABELS in step with the content rules in code-language-labels.css.
-- Output blocks carry no language class and stay unlabeled.

local LABELS = {
  r = "R",
  racket = "Racket",
  scheme = "Scheme",
  python = "Python",
  julia = "Julia",
  stan = "Stan",
  sql = "SQL",
  sh = "Shell",
  bash = "Shell",
  zsh = "Shell",
  powershell = "PowerShell",
  yaml = "YAML",
  json = "JSON",
  toml = "TOML",
  markdown = "Markdown",
  md = "Markdown",
  qmd = "Quarto",
  quarto = "Quarto",
  latex = "LaTeX",
  tex = "LaTeX",
  html = "HTML",
  css = "CSS",
  scss = "SCSS",
  javascript = "JavaScript",
  js = "JavaScript",
  ojs = "Observable JS",
  typescript = "TypeScript",
  lua = "Lua",
  c = "C",
  cpp = "C++",
  java = "Java",
  rust = "Rust",
  go = "Go",
  matlab = "MATLAB",
  sas = "SAS",
  stata = "Stata",
  dockerfile = "Dockerfile",
  diff = "Diff",
}

-- Whether this format prints Quarto's filename header above a block that
-- sets `filename`. LaTeX (PDF, beamer), EPUB and Markdown do; Word and Typst
-- print none, so there a block keeps its language label.
local function shows_filename_header()
  return quarto.doc.is_format("latex")
    or quarto.doc.is_format("epub")
    or quarto.doc.is_format("markdown")
end

-- The label for a code block, or nil when it gets none: no known language,
-- the opt-out class, or a filename header shown in its place, as in the CSS.
local function label_for(block)
  if block.attributes["filename"] ~= nil and shows_filename_header() then
    return nil
  end
  local name = nil
  for _, class in ipairs(block.classes) do
    if class == "no-language-label" then
      return nil
    end
    if name == nil then
      name = LABELS[class]
    end
  end
  return name
end

local function latex_label(name)
  -- \needspace starts a new page unless the label and the block's first
  -- lines fit on this one, so a label never sits alone at a page's foot;
  -- \nopagebreak alone does not stop a break before a verbatim block.
  -- 6 lines covers the label, the shaded box's padding and two code lines:
  -- with 4, the example's three-line Quarto block still left its label alone
  -- at the foot of page 1.
  quarto.doc.use_latex_package("needspace")
  return pandoc.RawBlock(
    "latex",
    "\\needspace{6\\baselineskip}"
      .. "\\noindent{\\footnotesize\\textsf{" .. name .. "}}\\par\\nopagebreak"
  )
end

-- Quarto's layout (`layout-ncol` and its kin) gives every block a cell of its
-- own, except the ones it lifts above the panel: an executed chunk's code and
-- a div of class `cell-annotation`. So the label of a chunk's code takes that
-- class, or it fills the first cell and moves each figure one cell on; and a
-- plain fence shares a div, so a cell, with its label.
local function label_blocks(block)
  local name = label_for(block)
  if name == nil then
    return nil
  end
  local label = quarto.doc.is_format("latex") and latex_label(name)
    or pandoc.Plain({ pandoc.Emph({ pandoc.Str(name) }) })
  if block.classes:includes("cell-code") then
    return { pandoc.Div({ label }, pandoc.Attr("", { "cell-annotation" })), block }
  end
  -- `false` stops the walk, which would label the block inside the div again.
  return pandoc.Div({ label, block }), false
end

-- EPUB counts as an HTML format to Quarto, but the stylesheet dependency
-- does not reach it, so it takes the written-label path below.
if quarto.doc.is_format("html") and not quarto.doc.is_format("epub") then
  return {
    {
      Pandoc = function(doc)
        quarto.doc.add_html_dependency({
          name = "code-language-labels",
          version = "1.2.2",
          stylesheets = { "code-language-labels.css" }
        })
        return doc
      end
    }
  }
end

-- Walk top-down so the block Quarto makes of an executed chunk that sets
-- `#| filename:` (a DecoratedCodeBlock node) can stop the walk before its
-- code block where Quarto's own filename header replaces the label.
-- Tested with Quarto 1.11.9.
return {
  {
    traverse = "topdown",
    DecoratedCodeBlock = function(node)
      if node.filename ~= nil and shows_filename_header() then
        return node, false
      end
    end,
    CodeBlock = label_blocks,
  }
}
