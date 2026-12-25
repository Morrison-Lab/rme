-- collapse-all.lua: attach collapse-all.css and collapse-all.js to HTML pages.
--
-- They add a floating button that folds, or opens, every collapsible box on a
-- page (Morrison-Lab/rme#763). Slides get no button.
-- A page or site turns it off with `qwx-collapse-all: false` in its metadata.

-- The dependency's version is read from _extension.yml beside this file,
-- so it cannot drift from the extension's own version (qwx#10).
local function extension_version()
  local dir = PANDOC_SCRIPT_FILE:match("^(.*)[/\\]") or "."
  local path = dir .. "/_extension.yml"
  local file = io.open(path, "r")
  if not file then
    error("collapse-all.lua: cannot open " .. path .. " to read the qwx version")
  end
  local text = "\n" .. file:read("a")
  file:close()
  local version = text:match("\nversion:%s*([%w%.%-]+)")
  if not version then
    error("collapse-all.lua: no version line in " .. path)
  end
  return version
end

function Meta(meta)
  if not quarto.doc.is_format("html:js") or quarto.doc.is_format("revealjs") then
    return nil
  end
  if meta["qwx-collapse-all"] == false then
    return nil
  end
  quarto.doc.add_html_dependency({
    name = "qwx-collapse-all",
    version = extension_version(),
    stylesheets = { "collapse-all.css" },
    scripts = { "collapse-all.js" },
  })
  return nil
end
