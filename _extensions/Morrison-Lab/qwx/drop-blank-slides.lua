-- Drop slide breaks that would make a blank slide in a revealjs deck (pds#652).
--
-- Two sources make a blank slide:
--   * two breaks in a row, such as the one that
--     revealjs-level1-slide-breaks.lua adds after a heading, followed by a
--     {{< slidebreak >}};
--   * blocks that print nothing (macros, comments, style sheets, empty
--     anchors, speaker notes) alone on a slide: between two breaks, or before
--     a heading that starts a slide.
--
-- Run this filter `at: post-quarto`, last: before that, a {{< slidebreak >}}
-- is still an unresolved shortcode, not a HorizontalRule. An object-form entry
-- in _extension.yml breaks Quarto before 1.10, so a site lists it by path.
--
-- Blocks that print nothing are kept, since an empty anchor such as
-- []{#sec-mvn} is a link target and the presenter reads the notes. They join
-- the next slide; before a heading, they move to just after it, or after the
-- `##` heading that directly follows a `#` heading.

-- Raw TeX prints nothing in a revealjs deck. Raw HTML may print anything
-- except comments and style sheets.
local function raw_is_invisible(el)
  if el.format:match("tex") then
    return true
  end
  local rest = el.text:lower():gsub("<!%-%-.-%-%->", "")
  rest = rest:gsub("<style[^>]*>.-</style>", "")
  return el.format:match("html") ~= nil and not rest:find("%S")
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

-- The lab's decks set `slide-level: 2`, and some also set
-- `shift-heading-level-by: 1`, which Quarto applies only after this filter and
-- which a filter cannot read. So a `#` heading always starts a slide, and a
-- `##` heading starts one only in a deck without the shift. Before a `##`
-- heading the break therefore stays: with the shift it is what starts the
-- slide, and without it Pandoc merges the break into the heading's own.
local function may_start_slide(block)
  return block.t == "Header" and block.level <= 2
end

local function is_slide_break(block)
  return block.t == "HorizontalRule"
end

function Pandoc(doc)
  if not string.match(FORMAT, "revealjs") then
    return doc
  end

  local function prints_nothing(block)
    return not is_slide_break(block)
  end

  local kept = pandoc.List()
  -- The break that starts the current slide, and the blocks after it that
  -- print nothing, held until something visible follows.
  local held = pandoc.List()
  -- The first slide needs no break, because the title slide comes before it.
  local slide_is_blank = true

  for i, block in ipairs(doc.blocks) do
    local is_break = is_slide_break(block)
    if is_break and not slide_is_blank then
      held:insert(block)
      slide_is_blank = true
    elseif is_break then
      -- The slide is still blank, so this break would leave it blank: drop it.
    elseif slide_is_blank and is_invisible(block) then
      held:insert(block)
    else
      if slide_is_blank and may_start_slide(block) then
        if block.level == 2 then
          kept:extend(held:filter(is_slide_break))
        end
        kept:insert(block)
        held = held:filter(prints_nothing)
        -- In a deck without the shift, blocks between a `#` heading and a `##`
        -- heading would get a slide of their own, so hold them for the `##`.
        local next_block = doc.blocks[i + 1]
        slide_is_blank = block.level == 1 and next_block ~= nil
          and next_block.t == "Header" and next_block.level == 2
      else
        kept:extend(held)
        kept:insert(block)
        held = pandoc.List()
        slide_is_blank = false
      end
      if not slide_is_blank then
        kept:extend(held)
        held = pandoc.List()
      end
    end
  end

  -- Nothing visible follows the last break, so drop it and keep any anchors.
  kept:extend(held:filter(prints_nothing))

  return pandoc.Pandoc(kept, doc.meta)
end
