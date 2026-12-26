-- Opt-in companion of callouty-theorem: hover previews for links to numbered
-- elements on other pages and on the lab's other sites.
--
-- Quarto previews a reference on hover only when the link has the class
-- `quarto-xref`, which it gives to the links its own crossref stage writes
-- (`@def-function`). Its hover code already fetches another page, finds the
-- element by id and shows it, with Esc and focus handling (quarto-cli's
-- quarto-html-after-body.ejs). A link written by hand (`[function](functions.qmd#def-function)`),
-- or written by a filter such as cross-page-refs.lua or cross-site-xrefs.lua,
-- has no such class, so it shows nothing.
--
-- This filter only loads xref-previews.js and passes it the options below.
-- The script gives the class to each such link in the browser, before Quarto's
-- hover code looks for it, and typesets the math in a fetched preview. Doing it
-- in the browser sees every link in its final form, whichever filter wrote it,
-- without a post-render filter entry, which Quarto before 1.10 rejects in
-- _extension.yml.
--
-- Opt in with `xref-previews: true` in the project or page metadata, or give a map:
--
--   xref-previews:
--     sites: ["https://morrison-lab.github.io/"]  # URL prefixes whose pages are previewed
--     kinds: [dat]                                # id prefixes added to the built-in ones
--
-- A link to the page's own origin is always previewed. A link to any other
-- origin is previewed only when it starts with one of `sites`, since the
-- browser refuses a cross-origin fetch the server does not allow.
-- HTML only: reveal.js decks, PDF and Word are unchanged.

local KINDS = {
  "def", "thm", "lem", "cor", "prp", "cnj", "exm", "exr", "sol", "rem", "alg",
  "fig", "tbl", "lst", "eq", "sec",
}
local SITES = { "https://morrison-lab.github.io/" }

local function list(value)
  local out = {}
  if type(value) ~= "table" then return out end
  for _, item in ipairs(value) do
    table.insert(out, pandoc.utils.stringify(item))
  end
  return out
end

function Meta(meta)
  if not quarto.doc.is_format("html") or quarto.doc.is_format("revealjs") then
    return nil
  end
  local option = meta["xref-previews"]
  if option == nil then return nil end
  if type(option) ~= "table" or option.t == "MetaInlines" or option.t == "MetaBool" then
    if pandoc.utils.stringify(option) ~= "true" then return nil end
    option = {}
  end
  local kinds = { table.unpack(KINDS) }
  for _, kind in ipairs(list(option.kinds)) do table.insert(kinds, kind) end
  local sites = option.sites and list(option.sites) or { table.unpack(SITES) }
  local config = quarto.json.encode({ kinds = kinds, sites = sites })
  -- `</` cannot appear in the JSON's strings, but escape it so the script element cannot end early.
  config = config:gsub("</", "<\\/")
  quarto.doc.include_text("in-header",
    '<script type="application/json" id="xref-previews-config">' .. config .. "</script>")
  quarto.doc.add_html_dependency({
    name = "xref-previews",
    version = "1.0.0",
    scripts = { "xref-previews.js" },
  })
  return nil
end
