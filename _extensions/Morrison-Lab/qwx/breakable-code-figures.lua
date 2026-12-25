-- PDF output: let a figure that shows its code break across pages.
--
-- LaTeX sets a figure as one unbreakable box.
-- A figure whose div holds code chunks, such as an R and a Python tab
-- that each show their code above their plot,
-- is often taller than the space left on the page, or than a whole page.
-- LaTeX cannot split it, so it runs past the bottom margin
-- and is cut off, caption and all (Morrison-Lab/lds#2471, Morrison-Lab/sds#764).
--
-- This filter swaps the `figure` environment of each figure that contains
-- a code block for `codefigure`, which PREAMBLE below defines.
-- `codefigure` is not a float:
-- its contents are ordinary text that breaks between lines,
-- inside a breakable example box as well as outside one,
-- while \caption, \subcaption and \label still number and label it as a figure.
-- A figure with no code, such as a single plot,
-- keeps its unbreakable `figure` environment, so its caption stays with its image.
--
-- It also asks for room before each tab heading of a `.panel-tabset`
-- outside a figure, so a heading stays with its code (Morrison-Lab/lds#2495),
-- and leaves the section number off every tab heading (Morrison-Lab/sds#765).
--
-- A data div (`#dat-`) is a custom float, `datasetfloat`,
-- which a site can declare under `crossref: custom:`.
-- A preview tabset can make it taller than a page,
-- and LaTeX then moves it to the end of the document
-- and cuts it off there (Morrison-Lab/lds#3160).
-- Every data div becomes `codedataset`, the same non-float environment
-- with the dataset caption type, whether or not it holds code,
-- so each one is set where it is written.
--
-- A site lists this filter by path, at `post-render`,
-- because it needs each figure as the raw LaTeX that Quarto writes
-- between a \begin{figure} and an \end{figure} raw block.
-- Quarto gives those blocks its own format, `latex-merge`,
-- so any `latex` format is accepted,
-- and each replacement keeps the format of the block it replaces.

if not FORMAT:match('latex') then
  return {}
end

-- The Shaded part is for code inside a callout.
-- A code block is a `framed` snugshade box,
-- which breaks across pages only on the main page.
-- Inside a callout (a breakable tcolorbox) it is one box that cannot break,
-- so a long chunk in an example or solution ran off the page
-- (Morrison-Lab/lds#2497).
-- Inside any box, code is shaded line by line instead,
-- so the callout can break it like ordinary text.
-- A page with no code block has no Shaded to redefine.
local PREAMBLE = [[
\newenvironment{codefigure}%
  {\par\addvspace{\intextsep}\captionsetup{type=figure}}%
  {\par\addvspace{\intextsep}}
\newenvironment{codedataset}%
  {\par\addvspace{\intextsep}\captionsetup{type=datasetfloat}}%
  {\par\addvspace{\intextsep}}
\makeatletter
\newif\ifqwx@shadedlines
\newcommand{\qwx@shadedline}[1]{%
  \colorbox{shadecolor}{\makebox[\dimexpr\linewidth-2\fboxsep\relax][l]{\strut#1}}}
\@ifundefined{Shaded}{}{%
  \renewenvironment{Shaded}%
    {\ifinner\qwx@shadedlinestrue\else\qwx@shadedlinesfalse\fi
     \ifqwx@shadedlines
       \par\setlength{\fboxsep}{0pt}\let\FancyVerbFormatLine\qwx@shadedline
     \else\begin{snugshade}\fi}%
    {\ifqwx@shadedlines\par\else\end{snugshade}\fi}}
\makeatother
]]

local BEGIN_FIGURE = '^\\begin{figure}'
local END_FIGURE = '^\\end{figure}'
local BEGIN_DATASET = '^\\begin{datasetfloat}'
local END_DATASET = '^\\end{datasetfloat}'

local function has_code(blocks)
  local found = false
  pandoc.Blocks(blocks):walk({
    CodeBlock = function()
      found = true
    end,
  })
  return found
end

local function is_raw_latex(block, pattern)
  return block and block.t == 'RawBlock'
    and (block.format:match('^latex') or block.format == 'tex')
    and block.text:match(pattern) ~= nil
end

-- A figure's language tabs print as headings ("R", "Python") inside it.
-- Now that the figure can break,
-- a heading could end a page with its code on the next,
-- so each heading first asks for room for ten lines
-- (six left a heading alone at the foot of a page in the lds notes).
local NEEDSPACE = '\\needspace{10\\baselineskip}'

local function is_needspace(block)
  return block and block.t == 'RawBlock' and block.text == NEEDSPACE
end

local function keep_heading_with_code(blocks)
  local out = pandoc.Blocks({})
  for _, block in ipairs(blocks) do
    -- A tabset inside the figure has already given its headings one.
    if block.t == 'Header' and not is_needspace(out[#out]) then
      out:insert(pandoc.RawBlock('latex', NEEDSPACE))
    end
    out:insert(block)
  end
  return out
end

-- Quarto keeps each tabset as a `.panel-tabset` div
-- whose tab headings are its direct children,
-- so in a tabset outside a figure, such as the R and Python tabs of a solution,
-- each of those headings asks for the same room.
-- A tab heading names a language, not a section,
-- so it also loses the section number that `number-sections` would print,
-- such as "4.0.0.2 Python" (Morrison-Lab/sds#765).
local function label_tabs(div)
  for _, block in ipairs(div.content) do
    if block.t == 'Header' and not block.classes:includes('unnumbered') then
      block.classes:insert('unnumbered')
    end
  end
  div.content = keep_heading_with_code(div.content)
  return div
end

local function break_div(div)
  if div.classes:includes('panel-tabset') then
    return label_tabs(div)
  end
  local first = div.content[1]
  local last = div.content[#div.content]
  local env
  if is_raw_latex(first, BEGIN_FIGURE) and is_raw_latex(last, END_FIGURE) then
    if not has_code(div.content) then
      return nil
    end
    env = 'codefigure'
  elseif is_raw_latex(first, BEGIN_DATASET) and is_raw_latex(last, END_DATASET) then
    env = 'codedataset'
  else
    return nil
  end
  div.content[1] = pandoc.RawBlock(first.format, '\\begin{' .. env .. '}')
  div.content[#div.content] = pandoc.RawBlock(last.format, '\\end{' .. env .. '}%')
  div = div:walk({ Blocks = keep_heading_with_code })
  -- Quarto writes the caption as the block just before the end of the
  -- environment (\end{figure} or \end{datasetfloat}).
  -- Forbid a page break before it, so the caption stays with the last
  -- panel it describes instead of opening the next page alone.
  div.content:insert(#div.content - 1, pandoc.RawBlock('latex', '\\nopagebreak'))
  return div
end

local function add_preamble()
  quarto.doc.use_latex_package('needspace')
  quarto.doc.include_text('in-header', PREAMBLE)
end

return {
  { Div = break_div, Pandoc = add_preamble }
}
