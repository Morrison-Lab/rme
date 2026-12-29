-- slide-room.lua: attach slide-room.js to reveal.js slides.
--
-- A slide that scrolls ends flush with the bottom of the window,
-- under the menu button, the theme picker and the slide number (qwx#46).
-- The script gives each such slide some room below its last line.
-- A deck turns it off with `qwx-slide-room: false` in its metadata.

-- The dependency's version is read from _extension.yml beside this file,
-- so it cannot drift from the extension's own version (qwx#10).
local function extension_version()
  local dir = PANDOC_SCRIPT_FILE:match("^(.*)[/\\]") or "."
  local path = dir .. "/_extension.yml"
  local file = io.open(path, "r")
  if not file then
    error("slide-room.lua: cannot open " .. path .. " to read the qwx version")
  end
  local text = "\n" .. file:read("a")
  file:close()
  local version = text:match("\nversion:%s*([%w%.%-]+)")
  if not version then
    error("slide-room.lua: no version line in " .. path)
  end
  return version
end

function Meta(meta)
  if not quarto.doc.is_format("revealjs") then
    return nil
  end
  if meta["qwx-slide-room"] == false then
    return nil
  end
  quarto.doc.add_html_dependency({
    name = "qwx-slide-room",
    version = extension_version(),
    scripts = { "slide-room.js" },
  })
  return nil
end
