--[[
Print, in a PDF handout, characters that the PDF's font lacks.

Latin Modern, the default PDF font, has no archaic koppa (ϙ and Ϙ),
which the lab's shared macros use for ratios (`\ratio`, `\hazratio`, ...).
It also has no ✅, ❌, ⚠, ⌘, 😊, 😞, or 🤖, no lines for a folder tree (├── and │),
and no β or ≤ outside math.
LaTeX leaves such a character out with only a log message,
so an odds ratio printed as only its hat and its subscript
(Morrison-Lab/qwx#44, after Morrison-Lab/rme#1570),
and a table of ✅ and ❌ printed as empty cells (Morrison-Lab/psw#395).

Each character is still printed in the current font when that font has it.
Otherwise it comes from one of the tables below:
another font, a LaTeX command, or math.
Quarto installs the TeX package of a font when it is missing,
and a font is loaded only where one of its characters is printed,
so a page without those characters does not need that font.

`qwx-handout-symbols: strict` also stops the build at any other character that the font lacks,
so that a new one is noticed instead of left out (Morrison-Lab/psw#395).
`qwx-handout-symbols: false` turns the filter off.
]]

if not FORMAT:match("latex") then
  return {}
end

-- The value is the LaTeX command that prints the character in math, or in text through `\ensuremath`.
local MATH = {
  ["β"] = "\\beta",
  ["λ"] = "\\lambda",
  ["μ"] = "\\mu",
  ["ν"] = "\\nu",
  ["≤"] = "\\leq",
  ["≥"] = "\\geq",
  ["≠"] = "\\neq",
  ["≈"] = "\\approx",
  ["∘"] = "\\circ",
  ["ℕ"] = "\\mathbb{N}",
  ["ℍ"] = "\\mathbb{H}",
}

-- The value is a LaTeX command that prints the character in text.
local TEXT = {
  ["ϙ"] = "\\qwxkoppa{\"03D9}",
  ["Ϙ"] = "\\qwxkoppa{\"03D8}",
  ["✅"] = "\\textcolor{green!50!black}{\\qwxding{51}}",
  ["❌"] = "\\textcolor{red!70!black}{\\qwxding{55}}",
  ["⚠"] = "\\qwxfont{FontAwesome5Free-Solid-900.otf}{\"F071}",
  -- In black, the two faces are hard to tell apart at text size.
  ["😊"] = "\\textcolor{green!50!black}{\\qwxfont{FontAwesome5Free-Solid-900.otf}{\"F118}}",
  ["😞"] = "\\textcolor{red!70!black}{\\qwxfont{FontAwesome5Free-Solid-900.otf}{\"F119}}",
  ["🤖"] = "\\qwxfont{FontAwesome5Free-Solid-900.otf}{\"F544}",
  ["⌘"] = "\\qwxfont{NewCMMath-Regular.otf}{\"2318}",
  -- The narrow no-break space, and the mark that asks for the emoji form of the character before it.
  ["\u{202F}"] = "\\,",
  ["\u{FE0F}"] = "",
}

-- The lines of a folder tree or a text table, from a font as wide as Latin Modern Mono.
for _, code in utf8.codes("─│┌┐└┘├┤┬┴┼") do
  TEXT[utf8.char(code)] = string.format('\\qwxfont{NewCMMono10-Regular.otf}{"%04X}', code)
end

-- pdfLaTeX has neither `\iffontchar` for these characters nor OpenType fonts.
-- `IgnoreFontspecFile`: some fonts come with a file of settings, which `\fontspec` reads at their first use.
-- Inside a code block, LaTeX would print that file instead of obeying it.
local COMMANDS = [[
\usepackage{iftex}
\iftutex
\usepackage{fontspec}
\usepackage{newunicodechar}
\newcommand{\qwxkoppa}[1]{{%
  \fontspec{NewCM10-Regular.otf}[IgnoreFontspecFile,
    BoldFont = NewCM10-Bold.otf,
    ItalicFont = NewCM10-Italic.otf,
    BoldItalicFont = NewCM10-BoldItalic.otf]%
  \symbol{#1}}}
% The pifont package's \ding, without loading the package on every page.
\newcommand{\qwxding}[1]{{\usefont{U}{pzd}{m}{n}\symbol{#1}}}
\newcommand{\qwxfont}[2]{{\normalfont\fontspec{#1}[IgnoreFontspecFile]\symbol{#2}}}
\DeclareRobustCommand{\qwxsymbol}[2]{%
  \ifmmode\text{\qwxsymboltext{#1}{#2}}\else\qwxsymboltext{#1}{#2}\fi}
\newcommand{\qwxsymboltext}[2]{\iffontchar\font#1\relax\symbol{#1}\else#2\fi}
\DeclareRobustCommand{\qwxmathsymbol}[2]{%
  \ifmmode#2\else\qwxsymboltext{#1}{\ensuremath{#2}}\fi}
]]

local STRICT = "\\tracinglostchars=3\n"

--- One `\newunicodechar` line for each character of a table, in code point order.
local function definitions(command, characters)
  local lines = {}
  for character, replacement in pairs(characters) do
    table.insert(lines, string.format(
      '\\newunicodechar{%s}{\\%s{"%04X}{%s}}\n',
      character, command, utf8.codepoint(character), replacement
    ))
  end
  table.sort(lines)
  return table.concat(lines)
end

local HEADER = COMMANDS
  .. definitions("qwxmathsymbol", MATH)
  .. definitions("qwxsymbol", TEXT)
  .. "\\fi\n"

return {
  {
    Meta = function(meta)
      local option = meta["qwx-handout-symbols"]
      if option == false then
        return
      end
      quarto.doc.include_text("in-header", HEADER)
      if option and pandoc.utils.stringify(option) == "strict" then
        quarto.doc.include_text("in-header", STRICT)
      end
    end,
  },
}
