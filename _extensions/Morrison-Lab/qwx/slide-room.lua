-- slide-room.lua: attach slide-room.js to reveal.js slides.
--
-- A slide that scrolls ends flush with the bottom of the window,
-- under the menu button, the theme picker and the slide number (qwx#46).
-- The script gives each such slide some room below its last line.
-- A deck turns it off with `qwx-slide-room: false` in its metadata.

local dir = PANDOC_SCRIPT_FILE:match("^(.*)[/\\]") or "."
local extension_version = dofile(dir .. "/version.lua")

function Meta(meta)
  if not quarto.doc.is_format("revealjs") then
    return nil
  end
  if meta["qwx-slide-room"] == false then
    return nil
  end
  quarto.doc.add_html_dependency({
    name = "qwx-slide-room",
    version = extension_version(dir),
    scripts = { "slide-room.js" },
  })
  return nil
end
