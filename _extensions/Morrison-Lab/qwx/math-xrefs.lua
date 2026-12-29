-- Number and link a cross-reference written inside a formula.
--
-- Quarto resolves `@id` in prose but not in math, so the reason beside a
-- derivation step, such as `\text{(@thm-spectral)}`, reaches the reader as the
-- raw text "@thm-spectral". This filter counts theorem-type divs and equations
-- in document order, as Quarto numbers them on a page, and rewrites each `@id`
-- in math to its label ("Theorem 59"), linked to the div in HTML and PDF output.
--
-- An id on another page is linked too when a filter that runs before this one
-- names its label and URL in the metadata: `cross-page-refs.lua` in
-- `qwx-math-targets`, or a site's own filter in `page-xrefs-math`.
-- Where both name an id, the site's label wins, because only the site may know its number.
-- A citation that nothing resolves stays as written, with a warning:
-- a figure, a table, a section, a callout, or an equation on another page.
-- The numbers match Quarto's default ones, so a site that sets the `crossref`
-- options `chapters` or a title such as `thm-title` should not use this filter.

local LABELS = {
  thm = "Theorem",
  lem = "Lemma",
  cor = "Corollary",
  prp = "Proposition",
  cnj = "Conjecture",
  def = "Definition",
  exm = "Example",
  exr = "Exercise",
  rem = "Remark",
  sol = "Solution",
  eq = "Equation",
}

-- In order of precedence.
local TARGET_KEYS = { "page-xrefs-math", "qwx-math-targets" }

-- The label of each id on this page, such as "Theorem~59".
local local_labels = {}
local counts = {}
-- The label and URL of each id on another page.
local remote = {}

local function prefix_of(id)
  return id:match("^(%a+)%-")
end

local function note(id)
  local prefix = id and prefix_of(id)
  if prefix and LABELS[prefix] and not local_labels[id] then
    counts[prefix] = (counts[prefix] or 0) + 1
    local_labels[id] = LABELS[prefix] .. "~" .. counts[prefix]
  end
end

-- The TeX that stands for a citation of `id`, or nil when nothing resolves it.
-- `linked` is false where TeX is setting text, where `\href` does not work.
local function shown(id, linked)
  local html = quarto.doc.is_format("html")
  local latex = quarto.doc.is_format("pdf") or quarto.doc.is_format("latex")
  local far = remote[id]
  local text = local_labels[id] or (far and far.label)
  if not text then
    return nil
  end
  if local_labels[id] and latex then
    text = LABELS[prefix_of(id)] .. "~\\ref{" .. id .. "}"
  end
  if not linked then
    return text
  end
  text = "\\text{" .. text .. "}"
  if html then
    -- Quarto turns "x.qmd#id" into "x.html#id" in a Link, but not in math.
    local url = local_labels[id] and "#" .. id or far.url:gsub("%.qmd#", ".html#")
    return "\\href{" .. url .. "}{" .. text .. "}"
  elseif latex and not local_labels[id] then
    return "\\href{" .. far.url:gsub("#", "\\#") .. "}{" .. text .. "}"
  end
  return text
end

-- Commands besides `\text` whose argument TeX sets as text.
local TEXT_COMMANDS = {
  textrm = true, textbf = true, textit = true, textsf = true, texttt = true,
  textnormal = true, textup = true, mbox = true, hbox = true,
  fbox = true, tag = true, ["tag*"] = true,
}

-- Rewrite each `@id` in a TeX string. `modes` holds what each open group sets:
-- "math", "text" for a `\text{...}` directly in math, or "words" for any other
-- text. In "text" the citation closes the text, prints the label and opens the
-- text again, so the label is set in math mode, where `\href` works.
local function rewrite(tex)
  local out, i, modes = {}, 1, { "math" }
  -- The mode that a `$` or `\(` inside text interrupted, by depth.
  local interrupted = {}
  while i <= #tex do
    local mode = modes[#modes]
    local c = tex:sub(i, i)
    local command, name = tex:match("^(\\(%a+%*?)%s*{)", i)
    local step = c
    if command and (name == "text" or TEXT_COMMANDS[name]) then
      step = command
      table.insert(modes, name == "text" and mode == "math" and "text" or "words")
    elseif c == "\\" and not tex:match("^[()]", i + 1) then
      -- An escaped brace, `\{`, opens no group.
      step = tex:sub(i, i + 1)
    elseif c == "{" then
      table.insert(modes, mode == "math" and "math" or "words")
    elseif c == "}" then
      interrupted[#modes] = nil
      table.remove(modes)
    elseif c == "$" or c == "\\" then
      -- `$`, `\(` and `\)` switch between text and math.
      step = c == "$" and c or tex:sub(i, i + 1)
      modes[#modes] = interrupted[#modes] or "math"
      interrupted[#modes] = mode ~= "math" and mode or nil
    end
    local id = c == "@" and tex:match("^@(%a+%-[%w%-_]*%w)", i)
    local label = id and shown(id, mode ~= "words")
    if label then
      table.insert(out, mode == "text" and "}" .. label .. "\\text{" or label)
      i = i + 1 + #id
    else
      if id then
        quarto.log.warning("math-xrefs: cannot resolve @" .. id
          .. " in a formula; cite it in the prose beside the formula instead")
      end
      table.insert(out, step)
      i = i + #step
    end
  end
  return table.concat(out)
end

return {
  -- Pass 1: number this page's divs and equations. Quarto holds theorem-type
  -- divs as Theorem nodes, and remarks and solutions as Proof nodes; an
  -- equation's label is still the text "{#eq-foo}" after its display.
  {
    Meta = function(meta)
      for _, key in ipairs(TARGET_KEYS) do
        for id, target in pairs(meta[key] or {}) do
          remote[id] = remote[id] or {
            label = pandoc.utils.stringify(target.label):gsub(utf8.char(160), "~"),
            url = pandoc.utils.stringify(target.url),
          }
        end
        meta[key] = nil
      end
      return meta
    end,
    Theorem = function(el) note(el.identifier) end,
    Proof = function(el) note(el.identifier) end,
    Inlines = function(inlines)
      for i, el in ipairs(inlines) do
        if el.t == "Math" and el.mathtype == "DisplayMath" then
          local label = inlines[i + 1]
          if label and label.t == "Space" then
            label = inlines[i + 2]
          end
          if label and label.t == "Str" then
            -- With attributes, as in `{#eq-foo alt="..."}`, the brace that
            -- closes the label is in a later element.
            note(label.text:match("^{#(eq%-[%w%-_]*%w)"))
          end
        end
      end
    end,
  },
  -- Pass 2: rewrite the citations.
  {
    Math = function(el)
      if el.text:find("@", 1, true) then
        el.text = rewrite(el.text)
        return el
      end
    end,
  },
}
