-- a11y.lua: attach a11y.css and a11y.js to HTML output.
--
-- They fix the WCAG 2.1 AA failures axe-core found on the lab's notes sites
-- (Morrison-Lab/csci201#203): collapsible callout headers that a keyboard
-- cannot open, links in running text marked by colour alone, and grey page
-- labels, breadcrumbs and table-of-contents entries below 4.5:1 contrast.
-- A page or site turns them off with `qwx-a11y: false` in its metadata.

-- The dependency's version is read from _extension.yml beside this file,
-- so it cannot drift from the extension's own version (qwx#10).
local function extension_version()
  local dir = PANDOC_SCRIPT_FILE:match("^(.*)[/\\]") or "."
  local path = dir .. "/_extension.yml"
  local file = io.open(path, "r")
  if not file then
    error("a11y.lua: cannot open " .. path .. " to read the qwx version")
  end
  local text = "\n" .. file:read("a")
  file:close()
  local version = text:match("\nversion:%s*([%w%.%-]+)")
  if not version then
    error("a11y.lua: no version line in " .. path)
  end
  return version
end

function Meta(meta)
  if not quarto.doc.is_format("html:js") then
    return nil
  end
  if meta["qwx-a11y"] == false then
    return nil
  end
  quarto.doc.add_html_dependency({
    name = "qwx-a11y",
    version = extension_version(),
    stylesheets = { "a11y.css" },
    scripts = { "a11y.js" },
  })
  return nil
end
