-- a11y.lua: attach a11y.css and a11y.js to HTML output.
--
-- They fix the WCAG 2.1 AA failures axe-core found on the lab's notes sites
-- (Morrison-Lab/csci201#203): collapsible callout headers that a keyboard
-- cannot open, links in running text marked by colour alone, and grey page
-- labels, breadcrumbs and table-of-contents entries below 4.5:1 contrast.
-- A page or site turns them off with `qwx-a11y: false` in its metadata.

local dir = PANDOC_SCRIPT_FILE:match("^(.*)[/\\]") or "."
local extension_version = dofile(dir .. "/version.lua")

function Meta(meta)
  if not quarto.doc.is_format("html:js") then
    return nil
  end
  if meta["qwx-a11y"] == false then
    return nil
  end
  quarto.doc.add_html_dependency({
    name = "qwx-a11y",
    version = extension_version(dir),
    stylesheets = { "a11y.css" },
    scripts = { "a11y.js" },
  })
  return nil
end
