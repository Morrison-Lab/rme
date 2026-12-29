-- Cross-reference a label on another of the lab's notes sites by the site's
-- name and the label: `@mcs:def-function` (qwt#230).
--
-- Pandoc reads `@mcs:def-function` as a citation whose key is `mcs:def-function`,
-- since a citation key may hold a colon, and Quarto's crossref filter leaves it
-- alone. This filter runs first and, for a prefix that names a site that
-- publishes an `anchor-index.json` (written by qwt's `anchor-index.py`), turns it into
-- a link to the page of that site that holds the id, labeled the way Quarto
-- labels a reference, then the page and the site:
--
--   @mcs:def-function          Definition 1 in Functions (Math for Computer Science)
--   [-@mcs:def-function]       1 in Functions (Math for Computer Science)
--   [Def. @mcs:def-function]   Def. 1 in Functions (Math for Computer Science)
--   [function](@mcs:def-function)   function, linked
--
-- The index is fetched from `<url>anchor-index.json`, where `url` is
-- `https://morrison-lab.github.io/<site>/` unless the document's metadata sets
--
--   cross-site-xrefs:
--     url: "https://example.org/{site}/"   # {site} is replaced by the prefix
--     max-age: 3600                        # seconds a fetched index is reused
--     fallback-sites: [mcs, dsc]           # sites searched for a moved id
--
-- Each index is cached in `.quarto/cross-site-xrefs/`, so a render fetches a
-- site once, not once per page.
--
-- - Only a key shaped `site:kind-id` that the bibliography does not hold is
--   looked up, so a bibliography key such as `smith:2020` still cites. A prefix whose URL serves no index is left alone,
--   with a warning.
-- - With no network, a cached index of any age is used; with none cached, the
--   reference is left alone and a warning names the site.
-- - An id the site's index lacks is looked up on the `fallback-sites`. When
--   exactly one of them holds it, the id moved there: the reference links to
--   that site, with a warning that names the prefix to write instead. When
--   none or several hold it, a citation `@mcs:def-x` is left as an unresolved
--   reference (citeproc prints "mcs:def-x?"), and a link
--   `[text](@mcs:def-x)` points at the named site's page for the id, where
--   anchor-landing.html can follow it; either way a warning names the case.
-- - An id that no site holds, such as a typo, fetches the index of every
--   fallback site once per render (then the cache holds them), so a render
--   with no network may warn once for each fallback site it cannot reach.

local NBSP = utf8.char(160)

local LABELS = {
  def = "Definition", thm = "Theorem", lem = "Lemma", cor = "Corollary",
  prp = "Proposition", cnj = "Conjecture", exm = "Example", exr = "Exercise",
  sol = "Solution", rem = "Remark", alg = "Algorithm",
  fig = "Figure", tbl = "Table", lst = "Listing", eq = "Equation", sec = "Section",
}

local URL = "https://morrison-lab.github.io/{site}/"
local MAX_AGE = 3600

-- The lab sites searched for an id that the named site lacks.
local FALLBACK_SITES = {
  "mcs", "dsc", "ifp", "acc", "mds", "lads", "vcods", "pds", "sds", "lds",
  "rme", "itds", "csci201",
}

local url_template = URL
local fallback_sites = FALLBACK_SITES
local max_age = MAX_AGE
local cache_dir = nil
local sites = {} -- prefix -> decoded index, or false when the prefix is no site
local warned = {}
local bibkeys = {} -- the document's bibliography keys

local function warn(message)
  if warned[message] then return end
  warned[message] = true
  quarto.log.warning("cross-site-xrefs: " .. message)
end

local function read_file(file)
  local f = io.open(file, "r")
  if not f then return nil end
  local text = f:read("a")
  f:close()
  return text
end

local function write_file(file, text)
  local f = io.open(file, "w")
  if not f then return end
  f:write(text)
  f:close()
end

local function site_url(site)
  return (url_template:gsub("{site}", site))
end

-- The cached copy of a site's index: its text ("" for no site) and its age.
local function cached(site)
  if not cache_dir then return nil end
  local base = pandoc.path.join({ cache_dir, site })
  local text = read_file(base .. ".json")
  local stamp = tonumber(read_file(base .. ".time") or "")
  if not text or not stamp then return nil end
  return text, os.time() - stamp
end

local function store(site, text)
  if not cache_dir then return end
  pandoc.system.make_directory(cache_dir, true)
  local base = pandoc.path.join({ cache_dir, site })
  write_file(base .. ".json", text)
  write_file(base .. ".time", tostring(os.time()))
end

local function decode(text)
  if text == "" then return false end
  local ok, index = pcall(quarto.json.decode, text)
  if ok and type(index) == "table" and type(index.ids) == "table" then return index end
  return false
end

-- The index of `site`, or false when the prefix names no site or none is reachable.
local function site_index(site)
  if sites[site] ~= nil then return sites[site] end
  local text, age = cached(site)
  if not text or age > max_age then
    local url = site_url(site) .. "anchor-index.json"
    local ok, mime, body = pcall(pandoc.mediabag.fetch, url)
    -- A 404, or a page that is not JSON, means the prefix names no site;
    -- any other failure, such as no network, says nothing about it.
    local missing = not ok and tostring(mime):match("statusCode = 404")
    if ok or missing then
      text = ok and (mime or ""):match("json") and body or ""
      store(site, text)
    elseif text then
      warn("could not fetch " .. url .. "; using the copy cached " .. age .. " s ago")
    else
      warn("could not fetch " .. url .. ", and no copy is cached")
      text = nil
    end
  end
  sites[site] = text and decode(text) or false
  return sites[site]
end

-- The target of `site:id`: { page, number, title } or nil.
local function lookup(index, id)
  local x = index.xrefs and index.xrefs[id]
  if x then return x end
  local page = index.ids[id]
  if page then return { page = page } end
  return nil
end

-- Split text holding `\(...\)` math into inlines.
local function inlines(text)
  local out = pandoc.Inlines {}
  local pos = 1
  while true do
    local s, e, math = text:find("\\%((.-)\\%)", pos)
    local plain = text:sub(pos, s and s - 1 or #text)
    if plain ~= "" then out:extend(pandoc.Inlines(plain)) end
    if not s then break end
    out:insert(pandoc.Math("InlineMath", math))
    pos = e + 1
  end
  return out
end

local function label(index, x, id, c, prefix)
  local kind = id:match("^(%a+)%-")
  local word = LABELS[kind] or kind
  local text
  if not x.number then
    -- An unnumbered section is referred to by its heading.
    text = (kind == "sec" and x.title) or word
  elseif c.mode == "SuppressAuthor" then
    text = x.number
  elseif #c.prefix > 0 then
    text = pandoc.utils.stringify(c.prefix) .. NBSP .. x.number
  else
    text = word .. NBSP .. x.number
  end
  local page = index.pages and index.pages[x.page]
  local where = page and (" in " .. page) or ""
  -- An index from before version 2 has no titles: name the site by its prefix.
  local site = " (" .. (index.title or prefix) .. ")"
  return inlines(text .. where .. site)
end

-- `site:id` split, or nil when the key has no lowercase site prefix.
local function split(key)
  return key:match("^(%l[%l%d]*):(%a+%-.+)$")
end

-- The other sites that hold `id`, each as { site, index, x }.
local function holders(site, id)
  local found = {}
  for _, other in ipairs(fallback_sites) do
    if other ~= site then
      local index = site_index(other)
      local x = index and lookup(index, id)
      if x then table.insert(found, { site = other, index = index, x = x }) end
    end
  end
  return found
end

-- The index, the target and the site that holds `id`. When `site` lacks the
-- id and exactly one other lab site holds it (the id moved there), link to
-- that site and warn, so the source can be corrected; when several hold it,
-- the id is ambiguous and stays unresolved.
local function resolve(site, id)
  local index = site_index(site)
  if not index then
    warn("no anchor index for " .. site .. " at " .. site_url(site)
      .. "anchor-index.json; @" .. site .. ":" .. id .. " is left alone")
    return nil
  end
  local x = lookup(index, id)
  if x then return index, x, site end
  local found = holders(site, id)
  if #found == 1 then
    local f = found[1]
    warn(site .. " has no #" .. id .. "; linking to " .. f.site
      .. ", the one other site that holds it. Write @" .. f.site .. ":" .. id)
    return f.index, f.x, f.site
  end
  if #found > 1 then
    local names = {}
    for _, f in ipairs(found) do table.insert(names, f.site) end
    warn(site .. " has no #" .. id .. ", and " .. table.concat(names, ", ")
      .. " each hold it, so @" .. site .. ":" .. id .. " is left unresolved")
  else
    warn(site .. " has no #" .. id .. " in its anchor index")
  end
  return index, nil, site
end

local function cite(el)
  local any = false
  local targets = {}
  for i, c in ipairs(el.citations) do
    -- A key the bibliography holds is a citation, whatever its shape.
    local site, id = nil, nil
    if not bibkeys[c.id] then site, id = split(c.id) end
    if site then
      local index, x, holder = resolve(site, id)
      if x then
        targets[i] = { index = index, x = x, id = id, site = holder }
        any = true
      end
    end
  end
  if not any then return nil end
  -- Each resolved reference becomes a link that keeps its locator ("p. 4");
  -- each run of other citations stays one citation group.
  local out = pandoc.Inlines {}
  local run = {}
  local function flush()
    if #run == 0 then return end
    local text = {}
    for _, c in ipairs(run) do table.insert(text, "@" .. c.id) end
    out:insert(pandoc.Cite({ pandoc.Str(table.concat(text, "; ")) }, run))
    run = {}
  end
  for i, c in ipairs(el.citations) do
    local t = targets[i]
    if t then
      flush()
      if #out > 0 then
        out:insert(pandoc.Str(";"))
        out:insert(pandoc.Space())
      end
      local text = label(t.index, t.x, t.id, c, t.site)
      if #c.suffix > 0 then text:extend(c.suffix) end
      local href = site_url(t.site) .. t.x.page .. "#" .. t.id
      out:insert(pandoc.Link(text, href, "", pandoc.Attr("", { "cross-site-xref" })))
    else
      if #run == 0 and #out > 0 then
        out:insert(pandoc.Str(";"))
        out:insert(pandoc.Space())
      end
      table.insert(run, c)
    end
  end
  flush()
  return out
end

-- `[text](@mcs:def-function)`: the writer's own text, linked to the id.
local function link(el)
  local key = el.target:match("^@(.+)$")
  if not key then return nil end
  local site, id = split(key)
  if not site then return nil end
  local index, x, holder = resolve(site, id)
  if not index then return nil end
  -- An unknown id still points at the site, whose anchor-landing.html
  -- sends the reader on if the id turns up on some page later.
  el.target = site_url(holder) .. (x and x.page or "") .. "#" .. id
  el.classes:insert("cross-site-xref")
  return el
end

function Pandoc(doc)
  local meta = doc.meta["cross-site-xrefs"]
  if type(meta) == "table" then
    if meta.url then url_template = pandoc.utils.stringify(meta.url) end
    if meta["max-age"] then
      max_age = tonumber(pandoc.utils.stringify(meta["max-age"])) or MAX_AGE
    end
    local list = meta["fallback-sites"]
    if list ~= nil then
      fallback_sites = {}
      -- A YAML list gives a List; a scalar such as `mcs, dsc` gives inlines,
      -- so split its text on commas and spaces.
      local items = pandoc.utils.type(list) == "List" and list or { list }
      for _, s in ipairs(items) do
        for name in pandoc.utils.stringify(s):gmatch("[^,%s]+") do
          table.insert(fallback_sites, name)
        end
      end
    end
  end
  local root = quarto.project.directory
  if root then
    cache_dir = pandoc.path.join({ root, ".quarto", "cross-site-xrefs" })
  end
  local ok, refs = pcall(pandoc.utils.references, doc)
  if ok then
    for _, ref in ipairs(refs) do bibkeys[ref.id] = true end
  end
  return doc:walk({ Cite = cite, Link = link })
end
