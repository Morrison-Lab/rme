-- collapse-all.lua: attach collapse-all.css and collapse-all.js to HTML pages.
--
-- They add a floating button that folds, or opens, every collapsible box on a
-- page (Morrison-Lab/rme#763). Slides get no button.
-- A page or site turns it off with `qwx-collapse-all: false` in its metadata.

local dir = PANDOC_SCRIPT_FILE:match("^(.*)[/\\]") or "."
local extension_version = dofile(dir .. "/version.lua")

function Meta(meta)
  if not quarto.doc.is_format("html:js") or quarto.doc.is_format("revealjs") then
    return nil
  end
  if meta["qwx-collapse-all"] == false then
    return nil
  end
  quarto.doc.add_html_dependency({
    name = "qwx-collapse-all",
    version = extension_version(dir),
    stylesheets = { "collapse-all.css" },
    scripts = { "collapse-all.js" },
  })
  return nil
end
