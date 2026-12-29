--[[
Keep wide display equations on the page in PDF output, slides included.

A derivation in an `aligned` block that gives a reason beside each step
(`&= x && \text{(reason)}`) is as wide as its widest step plus its widest reason,
so a long one runs past the right margin and the PDF cuts the reasons off
(Morrison-Lab/rme#1154).
HTML scrolls instead, so nothing shows there.

This filter lets LaTeX choose, by measuring each display when it typesets it:

1. the display as written, if it fits the line;
2. otherwise the same display with each reason on its own row under its step;
3. if that is too wide as well, version 2 scaled down to the line width.

A display that fits is typeset exactly as before.
A display that numbers or labels its own rows is left alone,
because typesetting it inside a box would lose the numbers.
So is one that holds a footnote, which measuring would count twice,
or `\verb`, which cannot sit inside a macro's argument.
`qwx-fit-equations: false` in a page's front matter turns the filter off.
]]

local HEADER = [[
\usepackage{graphicx}
\newsavebox{\qwxeqbox}
\newcommand{\qwxfiteq}[2]{%
  \sbox{\qwxeqbox}{$\displaystyle #1$}%
  \ifdim\wd\qwxeqbox>\linewidth
    \sbox{\qwxeqbox}{$\displaystyle #2$}%
    \ifdim\wd\qwxeqbox>\linewidth
      \resizebox{\linewidth}{!}{\usebox{\qwxeqbox}}%
    \else
      #2%
    \fi
  \else
    #1%
  \fi
}
]]

-- Commands that number a row, define something, count something or read their argument verbatim,
-- and environments that are displays themselves.
local UNBOXABLE = {
  "\\verb", "\\footnote", "\\tag", "\\label", "\\intertext", "\\def%A", "\\newcommand", "\\renewcommand",
  "\\begin{align}", "\\begin{align%*}", "\\begin{alignat", "\\begin{equation",
  "\\begin{gather}", "\\begin{gather%*}",
  "\\begin{multline", "\\begin{flalign", "\\begin{eqnarray",
}

local function is_boxable(text)
  for _, pattern in ipairs(UNBOXABLE) do
    if text:find(pattern) then
      return false
    end
  end
  return true
end

-- Drop LaTeX comments, which would hide the rest of their line from split_rows,
-- along with the line break and indentation that LaTeX skips after one.
local function strip_comments(text)
  local out, i = {}, 1
  while i <= #text do
    local char = text:sub(i, i)
    if char == "\\" then
      table.insert(out, text:sub(i, i + 1))
      i = i + 2
    elseif char == "%" then
      local _, line_end = text:find("^[^\n]*\n?[ \t]*", i)
      i = line_end + 1
    else
      table.insert(out, char)
      i = i + 1
    end
  end
  return table.concat(out)
end

-- Split the body of an aligned block into rows, each a list of cells with the
-- row separator that ends it. Braces and inner environments are kept whole.
local function split_rows(body)
  local rows, cells, start, depth, i = {}, {}, 1, 0, 1
  while i <= #body do
    local char = body:sub(i, i)
    local step = 1
    if char == "\\" then
      step = 2
      if body:find("^\\begin%s*{", i) then
        depth = depth + 1
        step = 6
      elseif body:find("^\\end%s*{", i) then
        depth = depth - 1
        step = 4
      elseif depth == 0 and body:sub(i, i + 1) == "\\\\" then
        local separator = body:match("^\\\\%*?%[[^%]]*%]", i) or body:match("^\\\\%*?", i)
        table.insert(cells, body:sub(start, i - 1))
        table.insert(rows, { cells = cells, separator = separator })
        cells = {}
        step = #separator
        start = i + step
      end
    elseif char == "{" then
      depth = depth + 1
    elseif char == "}" then
      depth = depth - 1
    elseif char == "&" and depth == 0 then
      table.insert(cells, body:sub(start, i - 1))
      start = i + 1
    end
    i = i + step
  end
  table.insert(cells, body:sub(start))
  table.insert(rows, { cells = cells, separator = "" })
  return rows
end

-- The display with each reason (the fourth cell, after an empty third) on its own row.
local function stack_reasons(text)
  local before, open, body, close, after =
    text:match("^(.-)(\\begin{aligned}%s*%[?[tbc]?%]?)(.*)(\\end{aligned})(.*)$")
  if not open or body:find("\\begin{aligned}", 1, true) then
    return text
  end
  local out = {}
  for _, row in ipairs(split_rows(body)) do
    local cells = row.cells
    if #cells == 4 and cells[3]:match("^%s*$") and cells[4]:match("%S") then
      table.insert(out, cells[1] .. "&" .. cells[2] .. "\\\\ &\\quad " .. cells[4] .. row.separator)
    else
      table.insert(out, table.concat(cells, "&") .. row.separator)
    end
  end
  return before .. open .. table.concat(out) .. close .. after
end

if not (FORMAT:match("latex") or FORMAT:match("beamer")) then
  return {}
end

local enabled = true
local changed = false

return {
  {
    Meta = function(meta)
      enabled = meta["qwx-fit-equations"] ~= false
    end,
  },
  {
    Math = function(math)
      if not enabled or math.mathtype ~= "DisplayMath" or not is_boxable(math.text) then
        return nil
      end
      changed = true
      local text = strip_comments(math.text)
      math.text = "\\qwxfiteq{" .. text .. "}{" .. stack_reasons(text) .. "}"
      return math
    end,
  },
  {
    Pandoc = function()
      if changed then
        quarto.doc.include_text("in-header", HEADER)
      end
    end,
  },
}
