-- Turn a cross-reference to a div on another page into a link to that page.
--
-- Quarto resolves `@def-foo` only when `#def-foo` is on the page being
-- rendered; on a website it renders any other `@def-foo` as "?@def-foo".
-- The shared definitions included from another site's submodule cite each other
-- this way (`_def-quantifier.qmd` cites @def-predicate), and a chapter that
-- includes one definition rarely includes the definitions it cites.
--
-- This filter runs before Quarto's own cross-reference filter. It indexes
-- the ids that every rendered page of the site defines, following includes,
-- and replaces a citation of an id that is not on the current page, but is
-- on another page, with a link such as "Definition: Predicate". The text around
-- the id stays around the link, as in `[see @def-foo, part 2]`, and
-- `[-@def-foo]` leaves out the word "Definition". Citations of
-- ids on the current page, and of bibliography keys, are left to Quarto.
--
-- The included definitions also link to each other as `[text](#def-foo)`,
-- and to other pages of their own site as `[text](functions.qmd#def-foo)`.
-- Those links break here too, so the filter points each at the page of this
-- site that defines the id. It does the same for a link to a page of this site
-- that no longer holds the id, so a div can move to another page without an edit
-- to every link that named its old one. An id that no page here defines, cited or linked,
-- goes to the published page of the first site in the `fallbacks` list that defines it,
-- which the filter finds by indexing that site's submodule the same way.
--
-- The same file serves mcs, fp and dsc; each names its submodules in
-- `_quarto.yml`:
--
--   cross-page-refs:
--     fallbacks: [mcs, mds]
--
-- Without that key the only fallback is `mds`, as in mcs.
--
-- In a PDF or Word handout, a link to another page or file of this site,
-- `[text](page.qmd#id)` or `[text](data/x.csv)`, gets its full address under the
-- `site-url`, since a handout is read away from the site.

local path = pandoc.path

-- The folders of a site that hold its rendered pages.
local PAGE_DIRS = { "", "chapters" }

local PREFIXES = {
  def = "Definition",
  thm = "Theorem",
  lem = "Lemma",
  cor = "Corollary",
  prp = "Proposition",
  cnj = "Conjecture",
  exm = "Example",
  exr = "Exercise",
  rem = "Remark",
  sol = "Solution",
  sec = "Section",
  fig = "Figure",
  tbl = "Table",
}

-- The prefixes that `scan` sees wherever they are defined, so a link to an
-- unknown id that starts with one is dead. A chunk label can define the others.
local WARN_WHEN_DEAD = {}
for prefix in pairs(PREFIXES) do
  WARN_WHEN_DEAD[prefix] = prefix ~= "fig" and prefix ~= "tbl"
end

local function warn(message)
  quarto.log.warning("cross-page-refs: " .. message)
end

local function read_file(file)
  local f = io.open(file, "r")
  if not f then
    return nil
  end
  local text = f:read("a")
  f:close()
  return text
end

-- The `output-file` a page names for its HTML output in its front matter: a
-- top-level key, or the one under `format: html:`. One under `pdf:` or any
-- other format does not rename the HTML page.
local function html_output_file(front)
  local section, format_name, format_indent
  for line in front:gmatch("[^\n]+") do
    local indent = #line:match("^ *")
    local key, value = line:match("^%s*([%w%-]+):%s*(.-)%s*$")
    if key then
      if indent == 0 then
        section, format_name = key, nil
        if key == "output-file" and value ~= "" then
          return (value:gsub("^[\"']", ""):gsub("[\"']$", ""))
        end
      elseif section == "format" and (format_name == nil or indent <= format_indent) then
        format_name, format_indent = key, indent
      elseif section == "format" and format_name == "html" and key == "output-file"
        and value ~= "" then
        return (value:gsub("^[\"']", ""):gsub("[\"']$", ""))
      end
    end
  end
  return nil
end

-- `file`, as a link on the page `current` writes it, as a path from the site
-- root: `../a.qmd` on `chapters/b.qmd` is `a.qmd`. nil outside the site.
local function from_root(file, current)
  local parts = {}
  local full = file:match("^/") and file or (current:match("^(.*/)") or "") .. file
  for part in full:gmatch("[^/]+") do
    if part == ".." then
      if #parts == 0 then
        return nil
      end
      table.remove(parts)
    elseif part ~= "." then
      table.insert(parts, part)
    end
  end
  return table.concat(parts, "/")
end

local function exists(file)
  local f = io.open(file, "r")
  if f then
    f:close()
  end
  return f ~= nil
end

-- The ids a div's `aliases` attribute names, such as
-- `::: {#def-nonnegative-integers aliases="def-natural-numbers"}`.
local function alias_list(value)
  local out = {}
  for name in (value or ""):gmatch("[^%s,]+") do
    table.insert(out, name)
  end
  return out
end

-- `line` without its code spans. A run of backticks opens a code span that
-- the next run of the same length closes.
local function without_code(line)
  local out = {}
  local at = 1
  while true do
    local from, to = line:find("`+", at)
    if not from then
      break
    end
    local width = to - from + 1
    local close_from, close_to = line:find("`+", to + 1)
    while close_from and close_to - close_from + 1 ~= width do
      close_from, close_to = line:find("`+", close_to + 1)
    end
    table.insert(out, line:sub(at, from - 1))
    if close_from then
      at = close_to + 1
    else
      table.insert(out, line:sub(from, to))
      at = to + 1
    end
  end
  table.insert(out, line:sub(at))
  return table.concat(out)
end

-- Record each id that `file` defines, with its title, as found on `page`,
-- in `inline` each id on inline text, such as `[A **gap**]{#def-gap}`,
-- and in `aliases` each other id that names the same div.
-- Includes are followed relative to the file that holds them, or else
-- relative to the page, which is how the mds pages write theirs
-- (`mds/_subfiles/...`, through mds's `mds -> .` link). An include that
-- starts with "/" is relative to `site_root`, the root of the site whose
-- page this is, as Quarto reads it (mds writes `/mds/_subfiles/...`).
local function scan(file, page, found, inline, seen, page_dir, site_root, aliases)
  page_dir = page_dir or path.directory(file)
  if seen[file] then
    return
  end
  seen[file] = true
  local text = read_file(file)
  if not text then
    warn("cannot read " .. file .. ", included from " .. page
      .. "; is a submodule missing?")
    return
  end
  -- A commented-out include, such as an outtake, is not on the page.
  text = text:gsub("<!%-%-.-%-%->", "")
  local here = path.directory(file)
  local lines = {}
  for line in (text .. "\n"):gmatch("(.-)\n") do
    table.insert(lines, line)
  end
  -- A div in a fenced code block is an example of Markdown, not a definition.
  local fence
  for i, line in ipairs(lines) do
    local mark = line:match("^%s*(```+)") or line:match("^%s*(~~~+)")
    if fence then
      if mark and mark:sub(1, 1) == fence:sub(1, 1) and #mark >= #fence
        and line:match("^%s*[`~]+%s*$") then
        fence = nil
      end
      goto continue
    elseif mark then
      fence = mark
      goto continue
    end
    local include = line:match("{{<%s*include%s+(%S+)%s*>}}")
    -- The math macros define no ids, and mds's own copy is a nested
    -- submodule that a non-recursive checkout leaves empty.
    if include and not include:match("latex%-macros/") then
      local target
      if include:sub(1, 1) == "/" and site_root then
        target = path.normalize(path.join({ site_root, include:sub(2) }))
      else
        target = path.normalize(path.join({ here, include }))
      end
      if not exists(target) then
        target = path.normalize(path.join({ page_dir, include }))
      end
      scan(target, page, found, inline, seen, page_dir, site_root, aliases)
    end
    -- A class or another attribute may come before the id. Quoted values are
    -- emptied first, so a "#" or "}" in one is not taken for the id or the end.
    local bare = line:gsub('"[^"]*"', '""')
    local id = bare:match("^%s*:::+%s*{[^}#]-#(%a+%-[%w%-_]+)")
    local title
    if id then
      for _, alias in ipairs(alias_list(line:match('aliases="([^"]*)"'))) do
        if aliases[alias] and aliases[alias] ~= id then
          warn(alias .. " is an alias of both " .. aliases[alias] .. " and " .. id)
        end
        aliases[alias] = aliases[alias] or id
      end
      title = line:match('title="([^"]*)"')
      -- The title heading may follow blank lines. Quarto takes no title past anything else.
      local j = i + 1
      while lines[j] and lines[j]:match("^%s*$") do
        j = j + 1
      end
      if not title and lines[j] then
        title = lines[j]:match("^#+%s+(.-)%s*$")
      end
    else
      local hid = bare:match("^#+%s+.-%s*{[^}#]-#(sec%-[%w%-_]+)")
      if hid then
        id, title = hid, line:match("^#+%s+(.-)%s*{[^{]*$")
      end
    end
    if id and not found[id] then
      found[id] = title or ""
    end
    -- An id inside inline code or a quoted value is an example, not a label.
    -- Only a value after "=" is emptied, because prose may quote a label.
    local prose = without_code(line):gsub('="[^"]*"', '=""')
    for span_id in prose:gmatch("%]{[^}#]-#(%a+%-[%w%-_]+)") do
      inline[span_id] = true
    end
    ::continue::
  end
end

-- The pages the project or website config excludes from the render, such as
-- `- "!references.qmd"`; an id on one of them has no page to link to.
local function excluded_pages(root)
  local out = {}
  for _, config in ipairs({ "_quarto.yml", "_quarto-website.yml" }) do
    local text = read_file(path.join({ root, config })) or ""
    -- A block list entry (`- "!x.qmd"`) or an item of a flow list (`["*.qmd", "!x.qmd"]`).
    for name in text:gmatch("[%-%[,]%s*[\"']?!([^\"'%s,%]]+%.qmd)") do
      out[name] = true
    end
  end
  return out
end

-- Index every rendered page in `dirs` under `root`. An id defined on more
-- than one page maps to all of them, so a citation can say so. The second
-- result maps each alias to the id of the div that names it.
-- An id on inline text counts only when no div, section or alias has it:
-- a page keeps an empty `[]{#def-foo}` for old links to a div that moved.
local function build_index(root, dirs)
  local index = {}
  local inline_index = {}
  local aliases = {}
  local skip = excluded_pages(root)
  for _, dir in ipairs(dirs) do
    local full = dir == "" and root or path.join({ root, dir })
    local ok, entries = pcall(pandoc.system.list_directory, full)
    if not ok then
      entries = {}
    end
    table.sort(entries)
    for _, name in ipairs(entries) do
      local page = dir == "" and name or (dir .. "/" .. name)
      if name:match("%.qmd$") and not name:match("^_") and not skip[page] then
        local found, inline = {}, {}
        local file = path.normalize(path.join({ root, page }))
        scan(file, page, found, inline, {}, nil, root, aliases)
        -- A page may name its own output file in its front matter.
        local front = (read_file(file) or ""):match("^%-%-%-\n(.-)\n%-%-%-")
        local out = front and html_output_file(front)
        for id, title in pairs(found) do
          index[id] = index[id] or {}
          table.insert(index[id], { page = page, title = title, out = out })
        end
        for id in pairs(inline) do
          inline_index[id] = inline_index[id] or {}
          table.insert(inline_index[id], { page = page, title = "", out = out })
        end
      end
    end
  end
  -- An alias that is also a real id is that id, not an alias.
  for alias in pairs(aliases) do
    if index[alias] then
      warn(alias .. " is both an alias of " .. aliases[alias] .. " and an id; keeping the id")
      aliases[alias] = nil
    end
  end
  for id, pages in pairs(inline_index) do
    if not index[id] and not aliases[id] then
      index[id] = pages
    end
  end
  return index, aliases
end

-- The site-url, read from the project files: a filter does not see the
-- project's `website:` keys. The address may follow a YAML anchor's name
-- (`site-url: &site-url https://...`).
local function site_url(root)
  for _, name in ipairs({ "_quarto-website.yml", "_quarto.yml" }) do
    local text = read_file(path.join({ root, name }))
    local value = text and text:match("\n%s*site%-url:%s*([^\n]+)")
    local url = value and value:gsub("^&%S+%s+", ""):match("^[\"']?([^%s\"']+)")
    if url then
      return (url:gsub("/*$", "/"))
    end
  end
  return nil
end

function Pandoc(doc)
  local root = quarto.project.directory
  local input = quarto.doc.input_file
  if not root then
    -- A single file rendered outside the project has no other pages.
    return doc
  end
  root = path.normalize(root)
  -- Pages are named with "/" in links, whatever the platform.
  local separator = path.separator:gsub("%p", "%%%0")
  local current = path.make_relative(path.normalize(input), root)
    :gsub(separator, "/")
  local index, aliases = build_index(root, PAGE_DIRS)
  -- The lab sites this one includes subfiles from, each a submodule of
  -- this repository, in the order they are tried. A submodule that is not
  -- checked out is skipped.
  local names = { "mds" }
  local config = doc.meta["cross-page-refs"]
  if config and config.fallbacks then
    names = {}
    -- Quarto rewrites a metadata string that names a file or folder
    -- relative to the page ("mcs" becomes "../mcs" on a chapter), so keep
    -- only the last part: the submodules sit at the project root.
    for _, name in ipairs(config.fallbacks) do
      table.insert(names, path.filename(pandoc.utils.stringify(name)))
    end
  end
  local fallbacks = {}
  for _, name in ipairs(names) do
    local froot = path.join({ root, name })
    if exists(path.join({ froot, "_quarto.yml" })) then
      table.insert(fallbacks, {
        name = name,
        index = build_index(froot, PAGE_DIRS),
        site = site_url(froot),
      })
    end
  end

  local here = {}
  local function note(el)
    if el.identifier and el.identifier ~= "" then
      here[el.identifier] = true
    end
  end
  -- An empty label such as `[]{#def-foo}` keeps old links to a div that moved.
  -- When the index has the id, the index says whether this page is its home.
  local function note_span(el)
    if #el.content > 0 or not index[el.identifier] then
      note(el)
    end
  end
  local function note_raw(el)
    for id in el.text:gmatch("%sid%s*=%s*[\"']([^\"']+)") do
      here[id] = true
    end
  end
  doc:walk({
    Div = note, Header = note, Span = note_span, Image = note,
    RawBlock = note_raw, RawInline = note_raw,
  })

  -- `here` misses theorem-type divs, which Quarto has already made custom
  -- nodes, so also ask the index whether this page has the id.
  local function on_this_page(id)
    if here[id] then
      return true
    end
    for _, p in ipairs(index[id] or {}) do
      if p.page == current then
        return true
      end
    end
    return false
  end

  -- A PDF or Word handout is read away from the site, so it links to the
  -- published page; a web page or slide deck links relatively.
  local html = FORMAT:match("html") or FORMAT:match("revealjs")
  local site = site_url(root)
  local depth = select(2, current:gsub("/", ""))

  -- The page that defines `id`, here or else on another site, and the link
  -- to it. `named` is the page a link names, such as "algebra.qmd"; a site includes
  -- one subfile on several pages, so the named page wins when it has the id.
  local function resolve(id, named)
    local pages = index[id]
    local base
    if pages then
      -- A reference page at the site root (growth-rates.qmd) includes the
      -- same subfiles as the course chapter on its topic, so both define
      -- the id. A citation goes to the course chapter, as it did before the
      -- reference page existed; the reference page is for links from
      -- other sites.
      local course = {}
      for _, p in ipairs(pages) do
        if p.page:match("^chapters/") then
          table.insert(course, p)
        end
      end
      if #course > 0 then
        pages = course
      end
      base = (html or not site) and string.rep("../", depth) or site
      if #pages > 1 then
        local names = {}
        for _, p in ipairs(pages) do
          table.insert(names, p.page)
        end
        warn(id .. " is defined on several pages (" .. table.concat(names, ", ")
          .. "); linking to " .. pages[1].page)
      end
    else
      for _, f in ipairs(fallbacks) do
        if f.index[id] then
          pages = f.index[id]
          base = f.site
          -- Another site's reference page (functions.qmd), not its course
          -- chapter, is the page meant for links from other sites.
          local reference = {}
          for _, p in ipairs(pages) do
            if not p.page:match("^chapters/") then
              table.insert(reference, p)
            end
          end
          if #reference > 0 then
            pages = reference
          end
          break
        end
      end
    end
    if not pages or not base then
      return nil
    end
    local entry = pages[1]
    for _, p in ipairs(pages) do
      if p.page == named then
        entry = p
      end
    end
    local target = entry.out
      and (entry.page:match("^(.*/)") or "") .. entry.out
      or entry.page:gsub("%.qmd$", ".html")
    return base .. target .. "#" .. id, entry
  end

  -- A citation of another site is followed only for the div types the scan
  -- sees in full here too; an id such as a chunk-labelled figure on this
  -- site would otherwise be taken for another site's one of the same name.
  local function in_fallback(id)
    local prefix = id:match("^(%a+)%-")
    if prefix == "fig" or prefix == "tbl" or prefix == "sec" then
      return false
    end
    for _, f in ipairs(fallbacks) do
      if f.index[id] then
        return true
      end
    end
    return false
  end

  -- A key the bibliography holds is a citation, whatever its shape.
  local bibkeys = {}
  local ok, refs = pcall(pandoc.utils.references, doc)
  if ok and refs then
    for _, ref in ipairs(refs) do
      bibkeys[ref.id] = true
    end
  end

  -- A div may name other ids it answers to: `aliases="def-old"`. A
  -- citation of or link to an alias goes to the div, as if it named the
  -- div's own id, so `@def-old` is numbered like `@def-new`; and an empty
  -- span with the alias id lands an old `#def-old` URL on the div. The span's
  -- `data-alias-of` tells the anchor index which id it stands for.
  -- `Div` is enough for a theorem-type div too, although Quarto has made it a
  -- custom node: tests/check.sh asserts the span on a rendered `#def-` div.
  doc = doc:walk({
    Div = function(div)
      local value = div.attributes.aliases
      if not value then
        return nil
      end
      div.attributes.aliases = nil
      local spans = {}
      for _, alias in ipairs(alias_list(value)) do
        local canonical = aliases[alias]
        if canonical then
          table.insert(spans, pandoc.Span({}, { id = alias, ["data-alias-of"] = canonical }))
        end
      end
      if #spans > 0 then
        div.content:insert(1, pandoc.Plain(spans))
      end
      return div
    end,
    Cite = function(cite)
      local changed = false
      for _, c in ipairs(cite.citations) do
        if aliases[c.id] and not bibkeys[c.id] then
          c.id = aliases[c.id]
          changed = true
        end
      end
      return changed and cite or nil
    end,
    Link = function(link)
      local file, id = link.target:match("^([^#]*)#(.+)$")
      -- An id in a link to another site is that site's, whatever its name.
      if id and aliases[id] and not file:match("^%a[%w+.-]*:") and not file:match("^//") then
        link.target = file .. "#" .. aliases[id]
        return link
      end
      return nil
    end,
  })

  -- "Definition: Title", or the title alone for `[-@id]`. An untitled div has
  -- only its word to show, so it keeps it. An id with another prefix, such as
  -- a callout's `nte-`, has no word, so its link says "See".
  local function link_text(id, title, mode)
    local word = PREFIXES[id:match("^(%a+)%-")] or "See"
    if title == "" then
      return pandoc.Inlines(word)
    end
    -- A title can hold markup, such as math in "$\sqrt{2}$ is irrational",
    -- so read the label as Markdown rather than keep it as one string.
    -- Reading it with its word first keeps a title such as "1. Base case"
    -- from being read as a list.
    local parsed = pandoc.read(word .. ": " .. title, "markdown").blocks[1]
    if not parsed or parsed.t ~= "Para" then
      return pandoc.Inlines(mode == "SuppressAuthor" and title or word .. ": " .. title)
    end
    local text = parsed.content
    if mode == "SuppressAuthor" then
      text:remove(1)
      text:remove(1)
    end
    return text
  end

  -- `link` with the text that the writer put around the id. The text after it
  -- needs brackets when it brings no space or punctuation of its own, as in
  -- `@def-foo [part 2]`.
  local function with_affixes(link, citation)
    local out = pandoc.Inlines({})
    if #citation.prefix > 0 then
      out:extend(citation.prefix)
      if not pandoc.utils.stringify(citation.prefix):match("[%(%[]$") then
        out:insert(pandoc.Space())
      end
    end
    out:insert(link)
    local after = pandoc.utils.stringify(citation.suffix)
    if after ~= "" and not after:match("^[%s%p]") then
      out:insert(pandoc.Space())
      out:insert(pandoc.Str("("))
      out:extend(citation.suffix)
      out:insert(pandoc.Str(")"))
    else
      out:extend(citation.suffix)
    end
    return out
  end

  -- The label a formula shows for an id on another page. A reason beside a
  -- derivation step has little room, and TeX gives a meaning to most symbols,
  -- so a long title, or one that holds a symbol, is left out.
  local function math_label(id, title)
    local word = PREFIXES[id:match("^(%a+)%-")] or "See"
    if title ~= "" and #title <= 40 and title:match("^[%w%s%-,']+$") then
      return word .. ": " .. title
    end
    return word .. " on another page"
  end

  -- `math-xrefs.lua` cites theorem-type divs only.
  local NOT_IN_MATH = { sec = true, fig = true, tbl = true }

  -- What each id cited in a formula links to, for `math-xrefs.lua`.
  local math_targets = {}

  doc = doc:walk({
    Math = function(math)
      if not math.text:find("@", 1, true) then
        return nil
      end
      math.text = math.text:gsub("@(%a+%-[%w%-_]*%w)", function(id)
        id = aliases[id] or id
        local prefix = id:match("^%a+")
        if PREFIXES[prefix] and not NOT_IN_MATH[prefix]
            and (index[id] or in_fallback(id)) and not on_this_page(id) then
          local href, entry = resolve(id)
          if href then
            math_targets[id] = { label = math_label(id, entry.title), url = href }
          end
        end
        return "@" .. id
      end)
      return math
    end,

    Cite = function(cite)
      local away = {}
      for _, c in ipairs(cite.citations) do
        if not bibkeys[c.id] and (index[c.id] or in_fallback(c.id)) and not on_this_page(c.id) then
          table.insert(away, c.id)
        end
      end
      if #away == 0 then
        return nil
      end
      if #cite.citations ~= 1 then
        warn("cannot link " .. table.concat(away, ", ") .. " in a citation"
          .. " with several keys; cite each id on its own")
        return nil
      end
      local id = away[1]
      local href, entry = resolve(id)
      if not href then
        warn("cannot link " .. id .. ": the site that defines it has no site-url")
        return nil
      end
      local citation = cite.citations[1]
      local link = pandoc.Link(link_text(id, entry.title, citation.mode), href)
      return with_affixes(link, citation)
    end,

    -- A link to `#id` that this page lacks, or to `page.qmd#id` where
    -- `page.qmd` does not exist beside the current page: in practice both
    -- come from another site's text included here. A link to a `page.qmd` that
    -- does exist changes only when other pages of this site define the id and
    -- that one does not: the id moved. An unresolved `#id` is left alone,
    -- with a warning when its prefix is one that a div, a section or inline
    -- text carries. The scan does not see every other kind of anchor
    -- (`#refs`, a figure's or table's chunk label).
    Link = function(link)
      local file, id = link.target:match("^([^#]*)#(.+)$")
      if not id then
        return nil
      end
      if file == "" then
        if on_this_page(id) then
          return nil
        end
      elseif not file:match("%.qmd$") or file:match("^%a+:") then
        return nil
      else
        local named = from_root(file, current)
        if named and exists(path.join({ root, named })) then
          -- The index holds only pages in PAGE_DIRS, so it cannot say that a
          -- page in another folder lacks the id.
          local scanned = false
          for _, name in ipairs(PAGE_DIRS) do
            scanned = scanned or name == (named:match("^(.*)/") or "")
          end
          if not index[id] or not scanned then
            return nil
          end
          for _, p in ipairs(index[id]) do
            if p.page == named then
              return nil
            end
          end
          -- The id moved to the page being rendered, so the link stays on it.
          if on_this_page(id) then
            link.target = "#" .. id
            return link
          end
        end
      end
      local href = resolve(id, file ~= "" and file or nil)
      if not href then
        if file ~= "" then
          warn("cannot resolve the link to " .. link.target
            .. " on any page of this site or of the sites it includes")
        elseif WARN_WHEN_DEAD[id:match("^(%a+)%-")] then
          warn("the link to #" .. id .. " goes nowhere: no page of this site,"
            .. " or of the sites it includes, defines that id")
        end
        return nil
      end
      link.target = href
      return link
    end,
  })
  if next(math_targets) then
    doc.meta["qwx-math-targets"] = math_targets
  end

  -- Quarto turns `page.qmd` into `page.html` only on a web page, so a handout
  -- would print the source path and link to nothing. Give each link to a page
  -- or file of this site its full address.
  if not html and site then
    local skip = excluded_pages(root)

    -- The full address of a link's `target`, or nil to leave it as written.
    local function published(target)
      local file, rest = target:match("^([^#?]*)(.*)$")
      if file == "" or file:match("^%a[%w+.-]*:") or file:match("^//") then
        return nil
      end
      local named = from_root(file, current)
      if not named then
        return nil
      end
      if named == current and on_this_page(rest:sub(2)) then
        return rest
      end
      if named:match("%.qmd$") then
        local text = not skip[named] and read_file(path.join({ root, named }))
        if not text then
          return nil
        end
        local front = text:match("^%-%-%-\n(.-)\n%-%-%-")
        local out = front and html_output_file(front)
        named = out and (named:match("^(.*/)") or "") .. out
          or named:gsub("%.qmd$", ".html")
      elseif file:match("/$") and named ~= "" then
        named = named .. "/"
      end
      return site .. named .. rest
    end

    doc = doc:walk({
      Link = function(link)
        link.target = published(link.target) or link.target
        return link
      end,
    })
    -- The links that math-xrefs.lua will write inside formulas, where a site's
    -- own filter named the targets.
    local targets = doc.meta["page-xrefs-math"]
    if targets then
      for _, target in pairs(targets) do
        local url = target.url and pandoc.utils.stringify(target.url)
        target.url = url and published(url) or url
      end
      doc.meta["page-xrefs-math"] = targets
    end
  end
  return doc
end
