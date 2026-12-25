--[[
Print the apostrophe in `[Name](url)'s` as an apostrophe.

Pandoc reads a single quote that comes right after a link, emphasis, code or
math as an opening quote when more single quotes follow in the paragraph,
so `[Hutchinson](url)'s` prints with the wrong mark (Morrison-Lab/lds#4245).
When a later quote can close it, as in `[Hutchinson](url)'s students' work`,
Pandoc reads the text between them as a quotation, and both marks are wrong.

A quotation does not start right after such an element with no space between,
so this filter turns the mark into an apostrophe.

In `[Hutchinson](url)'s 'quoted' word`, that misread quotation ends at the
real one's closing mark, and Pandoc has made the real opening mark an
apostrophe. The filter turns it back.
]]

local OPENING = "\u{2018}"
local APOSTROPHE = "\u{2019}"

local MARKUP = {
  Cite = true, Code = true, Emph = true, Link = true, Math = true,
  SmallCaps = true, Span = true, Strikeout = true, Strong = true,
  Subscript = true, Superscript = true, Underline = true,
}

-- Words that drop their first letters, so the mark before them is an apostrophe.
local CLIPPED = {
  bout = true, cause = true, em = true, gainst = true, n = true, neath = true,
  round = true, til = true, tis = true, twas = true, tween = true,
}

local SPACE = { Space = true, SoftBreak = true, LineBreak = true }

-- Where a quotation could open in a word: at its start, or after an opening
-- bracket or a dash. Nil when the word has no such place, or when what follows
-- is a year such as '90s or a clipped word such as 'til.
local function opening_position(text, after_space)
  local first, last = text:find(APOSTROPHE, 1, true)
  while first do
    local before, rest = text:sub(1, first - 1), text:sub(last + 1)
    local opens = (before == "" and after_space) or before:match("[%(%[]$")
      or before:match("\u{2014}$") or before:match("\u{2013}$")
    local year = rest:match("^%d%ds?$") or rest:match("^%d%ds?[^%w%.]")
    local clipped = CLIPPED[(rest:match("^%a+") or ""):lower()]
    if opens and not year and not clipped then return first, last end
    first, last = text:find(APOSTROPHE, last + 1, true)
  end
  return nil
end

-- Reopen the real quotation inside a misread one: the last word that could
-- open it.
local function reopen_quotation(content)
  for i = #content, 2, -1 do
    local el = content[i]
    if el.t == "Str" then
      local first, last = opening_position(el.text, SPACE[content[i - 1].t])
      if first then
        el.text = el.text:sub(1, first - 1) .. OPENING .. el.text:sub(last + 1)
        content[i] = el
        return
      end
    end
  end
end

function Inlines(inlines)
  local result = pandoc.Inlines({})
  local changed = false
  local previous = nil
  for _, el in ipairs(inlines) do
    local after_markup = previous and MARKUP[previous.t]
    if after_markup and el.t == "Str" and el.text:sub(1, #OPENING) == OPENING then
      result:insert(pandoc.Str(APOSTROPHE .. el.text:sub(#OPENING + 1)))
      changed = true
    elseif after_markup and el.t == "Quoted" and el.quotetype == "SingleQuote" then
      reopen_quotation(el.content)
      result:insert(pandoc.Str(APOSTROPHE))
      result:extend(el.content)
      result:insert(pandoc.Str(APOSTROPHE))
      changed = true
    else
      result:insert(el)
    end
    previous = el
  end
  if changed then return result end
end
