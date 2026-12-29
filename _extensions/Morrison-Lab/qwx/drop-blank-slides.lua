-- Drop slide breaks that would make a blank slide in a revealjs deck (pds#652).
--
-- Two sources make a blank slide:
--   * two breaks in a row, such as the one that
--     revealjs-level1-slide-breaks.lua adds after a heading, followed by a
--     {{< slidebreak >}};
--   * blocks that print nothing (macros, comments, empty anchors, speaker
--     notes) alone on a slide: between two breaks, or before a heading that
--     starts a slide.
--
-- Run this filter `at: post-quarto`, last: before that, a {{< slidebreak >}}
-- is still an unresolved shortcode, not a HorizontalRule. An object-form entry
-- in _extension.yml breaks Quarto before 1.10, so a site lists it by path.
--
-- Blocks that print nothing are kept, since an empty anchor such as
-- []{#sec-mvn} is a link target and the presenter reads the notes. They join
-- the next slide; before a heading, they move to just after it.

-- Raw TeX prints nothing in a revealjs deck. Raw HTML may print anything
-- except comments.
local function raw_is_invisible(el)
  if el.format:match("tex") then
    return true
  end
  local without_comments = el.text:gsub("<!%-%-.-%-%->", "")
  return el.format:match("html") ~= nil and not without_comments:find("%S")
end

-- Speaker notes show only in the presenter's view. Quarto adds the other two
-- after the last block of the deck, for its footer and its metadata.
local unseen_classes = {
  notes = true,
  hidden = true,
  ["quarto-auto-generated-content"] = true,
}

local invisible_inlines = { Space = true, SoftBreak = true, LineBreak = true }

local function is_invisible(el)
  local t = el.t
  if t == "RawBlock" or t == "RawInline" then
    return raw_is_invisible(el)
  end
  if t == "Div" and el.classes:find_if(function(c) return unseen_classes[c] end) then
    return true
  end
  -- Any other Div or Span with a class may be styled, or filled in by a
  -- script.
  local is_container = t == "Para" or t == "Plain"
    or ((t == "Div" or t == "Span") and #el.classes == 0)
  if not is_container then
    return invisible_inlines[t] == true
  end
  for _, child in ipairs(el.content) do
    if not is_invisible(child) then
      return false
    end
  end
  return true
end

-- The lab's decks set `shift-heading-level-by: 1` and `slide-level: 2`, and
-- Quarto shifts headings only after this filter. So a `#` heading here becomes
-- a slide-level heading, and a `##` heading does not start a slide. A filter
-- cannot read the shift, so in a deck without it, blocks that print nothing
-- just before a `##` heading keep their blank slide.
local function starts_slide(block)
  return block.t == "Header" and block.level == 1
end

function Pandoc(doc)
  if not string.match(FORMAT, "revealjs") then
    return doc
  end

  local kept = pandoc.List()
  -- The break that starts the current slide, and the blocks after it that
  -- print nothing, held until something visible follows.
  local held = pandoc.List()
  -- The first slide needs no break, because the title slide comes before it.
  local slide_is_blank = true

  for _, block in ipairs(doc.blocks) do
    local is_break = block.t == "HorizontalRule"
    if is_break and not slide_is_blank then
      held:insert(block)
      slide_is_blank = true
    elseif is_break then
      -- The slide is still blank, so this break would leave it blank: drop it.
    elseif slide_is_blank and is_invisible(block) then
      held:insert(block)
    else
      if slide_is_blank and starts_slide(block) then
        kept:insert(block)
        kept:extend(held:filter(function(b) return b.t ~= "HorizontalRule" end))
      else
        kept:extend(held)
        kept:insert(block)
      end
      held = pandoc.List()
      slide_is_blank = false
    end
  end

  -- Nothing visible follows the last break, so drop it and keep any anchors.
  kept:extend(held:filter(function(b) return b.t ~= "HorizontalRule" end))

  return pandoc.Pandoc(kept, doc.meta)
end
