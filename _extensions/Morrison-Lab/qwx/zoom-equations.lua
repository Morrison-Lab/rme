-- zoom-equations.lua: attach zoom-equations.css and zoom-equations.js to HTML
-- pages.
--
-- They open a display equation in a larger view when a reader selects it, as
-- Quarto's lightbox does for an image (Morrison-Lab/rme#745).
-- Slides are left as they are.
-- A page or site turns it off with `qwx-zoom-equations: false` in its metadata.

local dir = PANDOC_SCRIPT_FILE:match("^(.*)[/\\]") or "."
local extension_version = dofile(dir .. "/version.lua")

function Meta(meta)
  if not quarto.doc.is_format("html:js") or quarto.doc.is_format("revealjs") then
    return nil
  end
  if meta["qwx-zoom-equations"] == false then
    return nil
  end
  quarto.doc.add_html_dependency({
    name = "qwx-zoom-equations",
    version = extension_version(dir),
    stylesheets = { "zoom-equations.css" },
    scripts = { "zoom-equations.js" },
  })
  return nil
end
