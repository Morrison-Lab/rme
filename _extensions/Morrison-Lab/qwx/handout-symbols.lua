--[[
Print, in a PDF handout, characters that the PDF's font lacks.

Latin Modern, the default PDF font, has no archaic koppa (ϙ and Ϙ),
which the lab's shared macros use for ratios (`\ratio`, `\hazratio`, ...),
and no β, λ, ≤, or ≥ outside math.
LaTeX leaves such a character out with only a log message,
so an odds ratio printed as only its hat and its subscript
(Morrison-Lab/qwx#44, after Morrison-Lab/rme#1570).

Each character is still printed in the current font when that font has it.
Otherwise the koppas come from New Computer Modern, which has the same design,
and the rest are printed as math.
Quarto installs New Computer Modern's TeX package when it is missing,
and the font is loaded only where a koppa is printed,
so a page without one does not need it.

`qwx-handout-symbols: strict` also stops the build at any other character that the font lacks,
so that a new one is noticed instead of left out (Morrison-Lab/psw#395).
`qwx-handout-symbols: false` turns the filter off.
]]

if not FORMAT:match("latex") then
  return {}
end

-- pdfLaTeX has neither `\iffontchar` for these characters nor OpenType fonts.
local HEADER = [[
\usepackage{iftex}
\iftutex
\usepackage{fontspec}
\usepackage{newunicodechar}
\newcommand{\qwxkoppa}[1]{{%
  \fontspec{NewCM10-Regular.otf}[
    BoldFont = NewCM10-Bold.otf,
    ItalicFont = NewCM10-Italic.otf,
    BoldItalicFont = NewCM10-BoldItalic.otf]%
  \symbol{#1}}}
\DeclareRobustCommand{\qwxsymbol}[2]{%
  \ifmmode\text{\qwxsymboltext{#1}{#2}}\else\qwxsymboltext{#1}{#2}\fi}
\newcommand{\qwxsymboltext}[2]{\iffontchar\font#1\relax\symbol{#1}\else#2\fi}
\DeclareRobustCommand{\qwxmathsymbol}[2]{%
  \ifmmode#2\else\qwxsymboltext{#1}{\ensuremath{#2}}\fi}
\newunicodechar{ϙ}{\qwxsymbol{"03D9}{\qwxkoppa{"03D9}}}
\newunicodechar{Ϙ}{\qwxsymbol{"03D8}{\qwxkoppa{"03D8}}}
\newunicodechar{β}{\qwxmathsymbol{"03B2}{\beta}}
\newunicodechar{λ}{\qwxmathsymbol{"03BB}{\lambda}}
\newunicodechar{≤}{\qwxmathsymbol{"2264}{\leq}}
\newunicodechar{≥}{\qwxmathsymbol{"2265}{\geq}}
\fi
]]

local STRICT = "\\tracinglostchars=3\n"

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
