---- some internal utilities of Quarto's Lua filter
---- can't be directly called, thus copied here

-- copied from quarto-cli/src/resources/filters/common/refs.lua
local refType = function (id)
  if not id then
    return nil
  end
  local match = string.match(id, "^(%a+)%-")
  if match then
    return pandoc.text.lower(match)
  else
    return nil
  end
end

-- copied from quarto-cli/src/resources/filters/customnodes/theorem.lua
local theorem_types = {
  thm = {
    env = "theorem",
    style = "plain",
    title = "Theorem"
  },
  lem = {
    env = "lemma",
    style = "plain",
    title = "Lemma"
  },
  cor = {
    env = "corollary",
    style = "plain",
    title = "Corollary",
  },
  prp = {
    env = "proposition",
    style = "plain",
    title = "Proposition",
  },
  cnj = {
    env = "conjecture",
    style = "plain",
    title = "Conjecture"
  },
  def = {
    env = "definition",
    style = "definition",
    title = "Definition",
  },
  exm = {
    env = "example",
    style = "definition",
    title = "Example",
  },
  exr  = {
    env = "exercise",
    style = "definition",
    title = "Exercise"
  },
  alg = {
    env = "algorithm",
    style = "plain",
    title = "Algorithm"
  }
}

-- copied from quarto-cli/src/resources/filters/customnodes/proof.lua
local proof_types = {
  proof =  {
    env = 'proof',
    title = 'Proof'
  },
  remark =  {
    env = 'remark',
    title = 'Remark'
  },
  solution = {
    env = 'solution',
    title = 'Solution'
  }
}

-- id prefixes Quarto registers as crossref types: the theorem types plus the
-- proof environments (prf, rem, sol)
local numbered_prefixes = {
  thm = true, lem = true, cor = true, prp = true, cnj = true,
  def = true, exm = true, exr = true, alg = true,
  prf = true, rem = true, sol = true
}

---- meta reading stuff

-- recursively iterates through the metadata, stringifying all pandoc.Str elements
local function stringify_meta(meta)
  if type(meta) == 'table' then
    -- check if is a table with only one pandoc.Str element
    if #meta == 1 and meta[1].t == 'Str' then
      return pandoc.utils.stringify(meta)
    end
    for k, v in pairs(meta) do
      meta[k] = stringify_meta(v)
    end
  end
  return meta
end

local callouty_meta = nil

-- "#1B5E20" -> "27, 94, 32"; nil for anything but a six-digit hex color.
local function hex_to_rgb(color)
  local r, g, b = color:match('^#(%x%x)(%x%x)(%x%x)$')
  if not r then return nil end
  return string.format('%d, %d, %d', tonumber(r, 16), tonumber(g, 16), tonumber(b, 16))
end

-- Quarto draws the icon and the fold arrow of its own five callout types only.
local BUILTIN_TYPES = { note = true, tip = true, warning = true, caution = true, important = true }

-- From Bootstrap Icons (MIT): chevron-down, and the outline of
-- exclamation-triangle without its "!", as coatless-quarto/custom-callout drew it.
local CHEVRON_PATH = 'M1.646 4.646a.5.5 0 0 1 .708 0L8 10.293l5.646-5.647a.5.5 0 0 1 .708.708l-6 6'
  .. 'a.5.5 0 0 1-.708 0l-6-6a.5.5 0 0 1 0-.708z'
local TRIANGLE_PATH = 'M7.938 2.016A.13.13 0 0 1 8.002 2a.13.13 0 0 1 .063.016.146.146 0 0 1 .054.057'
  .. 'l6.857 11.667c.036.06.035.124.002.183a.163.163 0 0 1-.054.06.116.116 0 0 1-.066.017H1.146'
  .. 'a.115.115 0 0 1-.066-.017.163.163 0 0 1-.054-.06.176.176 0 0 1 .002-.183L7.884 2.073'
  .. 'a.147.147 0 0 1 .054-.057zm1.044-.45a1.13 1.13 0 0 0-1.96 0L.165 13.233'
  .. 'c-.457.778.091 1.767.98 1.767h13.713c.889 0 1.438-.99.98-1.767L8.982 1.566z'

local function svg_url(path, fill)
  return string.format(
    "url('data:image/svg+xml,<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"16\" height=\"16\""
      .. " fill=\"%s\" viewBox=\"0 0 16 16\"><path fill-rule=\"evenodd\" d=\"%s\"/></svg>')",
    (fill:gsub('#', '%%23')), path)
end

-- The icon, in the type's color, and the fold arrow of a type Quarto does not
-- know. The arrow is a mask over the text color, so it shows in light and dark
-- themes alike.
local function glyph_css(ctype, color)
  local chevron = svg_url(CHEVRON_PATH, 'black')
  return string.format(
    'div.callout-%s.callout .callout-icon::before { background-image: %s; }\n',
    ctype, svg_url(TRIANGLE_PATH, color))
    .. string.format(
      'div.callout-%s.callout > .callout-header .callout-toggle::before'
        .. ' { background-image: none; background-color: currentColor;'
        .. ' -webkit-mask: %s center / contain no-repeat; mask: %s center / contain no-repeat; }\n',
      ctype, chevron, chevron)
end

-- A `color` under a type's `callout:` colors that callout type: its left border,
-- and a tint of it behind the title bar. It is taken out of the callout table,
-- since quarto.Callout has no such field. HTML and RevealJS only.
local function take_callout_colors(cfg)
  local css = {}
  local seen = {}
  for _, typ_cfg in pairs(cfg) do
    local callout = type(typ_cfg) == 'table' and typ_cfg['callout'] or nil
    if type(callout) == 'table' and callout.color ~= nil then
      -- Lower-cased, so "#1565C0" and "#1565c0" count as one color below.
      local color = pandoc.utils.stringify(callout.color):lower()
      callout.color = nil
      -- A type's `callout:` table replaces the filter's {type = "note"} default
      -- wholesale. Quarto 1.11 still renders a typeless callout as a note, but
      -- naming the type here keeps the color rule below and the callout in
      -- step without relying on that.
      if callout.type == nil then callout.type = 'note' end
      local ctype = pandoc.utils.stringify(callout.type)
      local rgb = hex_to_rgb(color)
      if not rgb then
        error('callouty-theorem: color "' .. color .. '" for callout type "' .. ctype
          .. '" is not a six-digit hex color such as "#1B5E20"')
      end
      if seen[ctype] and seen[ctype] ~= color then
        error('callouty-theorem: callout type "' .. ctype .. '" is given two colors, '
          .. seen[ctype] .. ' and ' .. color)
      end
      if not seen[ctype] then
        seen[ctype] = color
        table.insert(css, string.format(
          'div.callout-%s.callout { border-left-color: %s; }\n'
          .. 'div.callout-%s.callout-style-default > .callout-header'
          .. ' { background-color: rgba(%s, 0.13); }\n',
          ctype, color, ctype, rgb))
        if not BUILTIN_TYPES[ctype] then table.insert(css, glyph_css(ctype, color)) end
        -- RevealJS puts the title in a .callout-title, and its own rules
        -- (.reveal div.callout.callout-<type> ...) are more specific than the
        -- two above, so slides get rules of their own. The doubled .callout
        -- outranks Quarto's selectors wherever the stylesheets fall in <head>.
        -- Quarto 1.6 marks its own types' slide border !important, so ours is too.
        table.insert(css, string.format(
          '.reveal div.callout.callout.callout-%s { border-left-color: %s !important; }\n'
          .. '.reveal div.callout.callout.callout-%s.callout-style-default > .callout-body > .callout-title'
          .. ' { background-color: rgba(%s, 0.13); }\n',
          ctype, color, ctype, rgb))
      end
    end
  end
  table.sort(css)
  return table.concat(css)
end

-- The version in _extension.yml, so that a release changes it in one place.
local function extension_version()
  local path = quarto.utils.resolve_path('_extension.yml')
  local file = assert(io.open(path, 'r'))
  local text = file:read('a')
  file:close()
  local version = ('\n' .. text):match('\nversion:%s*["\']?([%d%.]+)')
  return assert(version, 'callouty-theorem: no version in ' .. path)
end

-- reads the metadata
local function read_meta(meta)
  callouty_meta = stringify_meta(meta['callouty-theorem'])
  quarto.doc.add_html_dependency({
    name = 'callouty-theorem',
    version = extension_version(),
    stylesheets = {'callouty-theorem.css'},
    scripts = {'callouty-theorem.js'}
  })
  if type(callouty_meta) == 'table' then
    local css = take_callout_colors(callouty_meta)
    if css ~= '' and quarto.doc.is_format('html') then
      quarto.doc.include_text('in-header', '<style>\n' .. css .. '</style>')
    end
  end
end

---- main logic

-- A citation of an element's own id; Quarto's crossref stage resolves it to the
-- numbered label ("Example 1", "Solution 3").
local function label_cite(identifier)
  return pandoc.Cite(
    {pandoc.Str("@" .. identifier)},
    {pandoc.Citation(identifier, "AuthorInText")})
end

local function spawn_callout_title(type_title, name, identifier)
  local my_name = pandoc.List({type_title})
  if identifier then
    -- A numbered element: "Solution 3 (name)", not the bare type label.
    my_name = pandoc.List({label_cite(identifier)})
  end
  if name then
    -- A name that already opens with the type label ("Proof of ...") is the
    -- title on its own; prefixing the label would double it ("Proof (Proof of ...)").
    -- A numbered element keeps its number, so the name follows it as usual.
    local name_text = pandoc.utils.stringify(name)
    if not identifier and pandoc.text.lower(name_text):sub(1, #type_title) == pandoc.text.lower(type_title) then
      return pandoc.utils.blocks_to_inlines(pandoc.Blocks(name))
    end
    my_name:insert(" (")
    my_name:extend(pandoc.utils.blocks_to_inlines(pandoc.Blocks(name)))
    my_name:insert(")")
  end
  return my_name
end

local function shallow_copy(tbl)
  local copy = {}
  for k, v in pairs(tbl) do
    copy[k] = v
  end
  return copy
end

local function parse_boolean_attr(value, field)
  if value == nil then
    return nil
  end
  if type(value) == "boolean" then
    return value
  end
  if type(value) == "string" then
    local lowered = pandoc.text.lower(value)
    if lowered == "true" then
      return true
    elseif lowered == "false" then
      return false
    end
  end
  quarto.log.warning("callouty-theorem: unrecognized " .. field .. " value '" .. pandoc.utils.stringify(value) .. "'; expected 'true' or 'false'")
  return nil
end

local function apply_div_callout_overrides(callout_tbl, source_attr)
  if not source_attr or not source_attr.attributes then
    return
  end

  local attr = pandoc.Attr("", source_attr.classes)
  for key, value in pairs(source_attr.attributes) do
    if key == "type" or key == "appearance" then
      callout_tbl[key] = value
    elseif key == "collapse" or key == "icon" then
      local parsed = parse_boolean_attr(value, key)
      if parsed ~= nil then
        callout_tbl[key] = parsed
      end
    else
      attr.attributes[key] = value
    end
  end
  callout_tbl.attr = attr

  -- Remove the classes and attributes now transferred to the callout.
  -- Leave the theorem's identifier and name unchanged.
  source_attr.classes = pandoc.List()
  source_attr.attributes = {}
end

-- LaTeX cannot nest tcolorbox callouts: Quarto prints an inner one as a block quote
-- headed by its type name ("Tbl"), so in PDF a float already inside a callout
-- (an example, say) stays plain.
-- A callout is seen before its content, so it can mark the floats inside it.
local nested_floats = {}

local function mark_nested_floats(blocks)
  if not blocks or not quarto.doc.is_format("latex") then
    return
  end
  -- Inside a callout's content a custom node is still its serialized Div.
  pandoc.Blocks(blocks):walk({
    Div = function(div)
      if div.attributes["__quarto_custom_type"] == "FloatRefTarget" then
        nested_floats[div.attributes["__quarto_custom_id"]] = true
      end
    end
  })
end

local function calloutify(el, is_proof)
  local typ, my_types, theorem_ctor
  if is_proof then
    typ = el.type:lower()
    my_types = proof_types
    theorem_ctor = quarto.Proof
  else
    typ = refType(el.identifier)
    my_types = theorem_types
    theorem_ctor = quarto.Theorem
  end

  if not typ then
    return el
  end

  if not callouty_meta or not callouty_meta[typ] then -- metadata not given, return as is
    return el
  end

  -- Defaults: the type, number and name sit on a title bar, apart from the body,
  -- and the callout folds (open) -- unless the metadata says otherwise.
  local override_title = true
  local title_ref = false
  local callout_tbl = {type = "note"}
  if type(callouty_meta[typ]) == "table" then
    local ot = callouty_meta[typ]["override-title"]
    if ot ~= nil then
      override_title = ot == true or ot == "true"
    end
    title_ref = callouty_meta[typ]["title-ref"] == true
      or callouty_meta[typ]["title-ref"] == "true"
    if type(callouty_meta[typ]["callout"]) == "table" then
      callout_tbl = shallow_copy(callouty_meta[typ]["callout"])
    end
  end
  if callout_tbl.appearance == nil then callout_tbl.appearance = "default" end
  if callout_tbl.collapse == nil then callout_tbl.collapse = false end

  local source_attr = (el.div and el.div.attr) or el.attr
  -- Numbered elements (theorem types, and proofs, remarks and solutions that
  -- carry a #rem-/#sol-/#prf- id) can cite their own label.
  -- Only ids whose prefix Quarto registers as a crossref type resolve; any
  -- other id ({.solution #my-answer}) stays an unnumbered element.
  local ref_prefix = refType(el.identifier)
  local numbered_id = ref_prefix and numbered_prefixes[ref_prefix] and el.identifier or nil
  if my_types[typ] and not is_proof and not quarto.doc.is_format('html') then
    -- Outside HTML a theorem-type body prints its own "Definition 1.1 (name)" line,
    -- and the stylesheet that hides it has no PDF or Word counterpart. A title bar
    -- would repeat it, and any other appearance would draw a bar with a default
    -- "Note" title above it, so the callout is always a minimal box with the body's
    -- heading, whatever the metadata sets for appearance or override-title.
    callout_tbl.appearance = "minimal"
  elseif override_title and my_types[typ] then
    local header_id = quarto.doc.is_format('html') and numbered_id or nil
    callout_tbl.title = spawn_callout_title(my_types[typ].title, el.name, header_id)
  elseif title_ref and numbered_id and quarto.doc.is_format('html') then
    -- Put the numbered label ("Example 1 (name)") in the callout header.
    -- A citation of the element's own id resolves to "Example 1" in the
    -- crossref stage; the body keeps the Theorem node, so numbering is unchanged.
    -- HTML only: the stylesheet that hides the body's repeat of the label has no
    -- PDF or Word counterpart, so there the header would print the label twice.
    local title = pandoc.List({label_cite(numbered_id)})
    if el.name then
      title:insert(pandoc.Str(" ("))
      title:extend(pandoc.utils.blocks_to_inlines(pandoc.Blocks(el.name)))
      title:insert(pandoc.Str(")"))
    end
    callout_tbl.title = title
  end

  apply_div_callout_overrides(callout_tbl, source_attr)

  -- Per-div attributes cannot bring back a bar that has nothing to say:
  -- outside HTML a theorem-type body prints its own heading, and a callout with no
  -- title (override-title off, no title-ref) would draw a bar titled "Note" over the
  -- body's own heading. Both stay a minimal box, whatever the div sets.
  local outside_html_theorem = my_types[typ] and not is_proof and not quarto.doc.is_format('html')
  if outside_html_theorem
    or (not callout_tbl.title and callout_tbl.appearance ~= "simple") then
    callout_tbl.appearance = "minimal"
  end

  -- The header now names the element, so mark the callout for the stylesheet
  -- to drop the body's repeat of it.
  if callout_tbl.title then
    -- Add to the attributes the div's own were transferred into, not replace them.
    local attr = callout_tbl.attr or pandoc.Attr()
    attr.classes:insert('callouty-titled')
    callout_tbl.attr = attr
    -- Quarto puts the body's title at the start of its first block when that block
    -- is a paragraph. Otherwise (an HTML comment, a list, a code chunk) it adds a
    -- paragraph holding only the title (and, for a theorem type, a no-break space),
    -- and once the stylesheet hides the title, that paragraph shows as a blank first line. Give Quarto a
    -- paragraph of our own to put the title in, which the stylesheet hides whole.
    local blocks = (el.div and el.div.content) or el.content
    if quarto.doc.is_format('html') and blocks and (#blocks == 0 or blocks[1].t ~= 'Para') then
      blocks:insert(1, pandoc.Para({pandoc.Span({}, pandoc.Attr('', {'callouty-title-only'}))}))
    end
  end

  mark_nested_floats((el.div and el.div.content) or el.content)
  callout_tbl.content = theorem_ctor(el)
  return quarto.Callout(callout_tbl)
end

-- Figures and tables: Quarto parses a `::: {#fig-x}` div and a `: caption {#tbl-x}`
-- table into a FloatRefTarget node, which is neither a theorem nor a proof.
-- The callout only wraps it, so Quarto still numbers it and resolves `@fig-x`.
-- The caption already carries "Figure 1", so there is no title override or `title-ref`.
-- Any float type configured under `callouty-theorem:` is wrapped, so a custom type
-- declared with `crossref: custom:` (`kind: float`) gets a callout like `fig` and `tbl`.

local function calloutify_float(el)
  -- In LaTeX the callout is a tcolorbox, and footnotes inside one (a table of links
  -- with links-as-notes) run the footnote counter past 26 with "Counter too large".
  -- A figure or table already stands out by its caption, so PDF keeps it plain.
  if quarto.doc.is_format("latex") then
    return el
  end
  local typ = refType(el.identifier)
  if not typ then
    return el
  end
  if not callouty_meta or not callouty_meta[typ] then
    return el
  end
  -- Quarto moves a margin float out of its container, which would leave the
  -- callout empty in the main column, so a margin float stays as it is.
  if el.classes and el.classes:includes("column-margin") then
    return el
  end
  local node = el.__quarto_custom_node
  if not node or nested_floats[node.attributes["__quarto_custom_id"]] then
    return el
  end
  local callout_tbl = {type = "note"}
  if type(callouty_meta[typ]) == "table" and type(callouty_meta[typ]["callout"]) == "table" then
    callout_tbl = shallow_copy(callouty_meta[typ]["callout"])
  end
  apply_div_callout_overrides(callout_tbl, {attributes = el.attributes})

  -- `title-from-caption: true` puts the float's numbered label and caption on a title
  -- bar ("Dataset 1: The WCGS data"), which folds like a theorem's, and the stylesheet
  -- drops the float's own copy of the caption. HTML only: the PDF keeps the plain float.
  local meta_typ = type(callouty_meta[typ]) == "table" and callouty_meta[typ] or {}
  -- The caption is one Plain block, or a list of blocks.
  local caption = el.caption_long
  if caption and caption.t then
    caption = pandoc.Blocks({caption})
  end
  local title_from_caption = meta_typ["title-from-caption"] == true
    or meta_typ["title-from-caption"] == "true"
  -- A heading that opens the float is its caption, as a heading is a theorem's title.
  -- Quarto took the div's last paragraph as the caption, so that paragraph goes back to
  -- the end of the body.
  local body = el.content
  if title_from_caption and body and body.t then
    body = pandoc.Blocks({body})
  end
  if title_from_caption and body and #body > 0 and body[1].t == "Header" then
    local header = body:remove(1)
    if caption and #caption > 0 then
      body:extend(caption)
    end
    caption = pandoc.Blocks({pandoc.Plain(header.content)})
    el.content = body
    el.caption_long = caption
  end
  if quarto.doc.is_format("html") and title_from_caption and caption and #caption > 0 then
    local title = pandoc.List({label_cite(el.identifier), pandoc.Str(":"), pandoc.Space()})
    title:extend(pandoc.utils.blocks_to_inlines(caption))
    callout_tbl.title = title
    local attr = callout_tbl.attr or pandoc.Attr()
    attr.classes:insert("callouty-float-titled")
    callout_tbl.attr = attr
  end

  -- The filter receives the node's data table; the node itself, which carries every
  -- field (caption, subfigures, layout), is its `__quarto_custom_node`.
  -- Rebuilding it field by field would drop whatever the list missed.
  callout_tbl.content = pandoc.Blocks({el.__quarto_custom_node})
  -- Top-down, and do not descend: a subfigure ("(a)" in a panel) stays plain
  -- inside its panel's callout.
  return quarto.Callout(callout_tbl), false
end

-- Run in three passes so we process metadata
-- and then process the divs
return {
  { Meta = read_meta },
  { Theorem = function(el) return calloutify(el, false) end,
    Proof = function(el) return calloutify(el, true) end
  },
  { traverse = 'topdown',
    Callout = function(callout) mark_nested_floats(callout.content) end,
    FloatRefTarget = calloutify_float
  }
}
