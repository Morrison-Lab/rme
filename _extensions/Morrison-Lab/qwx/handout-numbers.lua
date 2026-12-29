--[[
Number definitions, theorems, exercises, and the like in a PDF handout
as the web page numbers them: 1, 2, 3, ... through the whole page.

Quarto declares each LaTeX theorem environment to count within a section,
so a handout restarts every count at each section
and can hold several different results all called "Theorem 0.1"
(Morrison-Lab/qwx#38).

This filter takes the section out of those counters in the preamble.
It leaves alone:

- a book, or any page that sets the `crossref` option `chapters`,
  because the web page counts within a chapter there too;
- a counter that the document does not declare.

`qwx-handout-numbers: false` in a page's front matter turns the filter off.
]]

if not FORMAT:match("latex") then
  return {}
end

-- Quarto's counters, one for each type of div it numbers.
-- `refremark` and `refsolution` are its names for `#rem-` and `#sol-` divs.
local COUNTERS = {
  "theorem", "lemma", "corollary", "proposition", "conjecture", "definition",
  "example", "exercise", "algorithm", "refremark", "refsolution",
}

local HEADER = [[
\makeatletter
\AtBeginDocument{%
  \@for\qwx@type:=COUNTERS\do{%
    \@ifundefined{c@\qwx@type}{}{%
      \expandafter\counterwithout\expandafter{\qwx@type}{section}}}}
\makeatother
]]

local function numbers_within_chapters(meta)
  return type(meta.crossref) == "table" and meta.crossref.chapters == true
end

return {
  {
    Meta = function(meta)
      if meta["qwx-handout-numbers"] == false or numbers_within_chapters(meta) then
        return
      end
      local header = HEADER:gsub("COUNTERS", table.concat(COUNTERS, ","))
      quarto.doc.include_text("in-header", header)
    end,
  },
}
