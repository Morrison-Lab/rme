-- zoom-equations.lua: attach zoom-equations.css and zoom-equations.js to HTML
-- pages.
--
-- They open a display equation in a larger view when a reader selects it, as
-- Quarto's lightbox does for an image (Morrison-Lab/rme#745).
-- Slides are left as they are.
-- A page or site turns it off with `qwx-zoom-equations: false` in its metadata.

-- The dependency's version is read from _extension.yml beside this file,
-- so it cannot drift from the extension's own version (qwx#10).
local function extension_version()
  local dir = PANDOC_SCRIPT_FILE:match("^(.*)[/\\]") or "."
  local path = dir .. "/_extension.yml"
  local file = io.open(path, "r")
  if not file then
    error("zoom-equations.lua: cannot open " .. path .. " to read the qwx version")
  end
  local text = "\n" .. file:read("a")
  file:close()
  local version = text:match("\nversion:%s*([%w%.%-]+)")
  if not version then
    error("zoom-equations.lua: no version line in " .. path)
  end
  return version
end

function Meta(meta)
  if not quarto.doc.is_format("html:js") or quarto.doc.is_format("revealjs") then
    return nil
  end
  if meta["qwx-zoom-equations"] == false then
    return nil
  end
  quarto.doc.add_html_dependency({
    name = "qwx-zoom-equations",
    version = extension_version(),
    stylesheets = { "zoom-equations.css" },
    scripts = { "zoom-equations.js" },
  })
  return nil
end
