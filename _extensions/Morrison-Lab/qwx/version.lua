-- version.lua: the qwx version, for the filters that attach a script or style
-- sheet. It is read from _extension.yml beside this file, so a dependency's
-- version cannot drift from the extension's own (qwx#10).
--
-- This is a module, not a filter: a filter in this folder loads it with
--   local dir = PANDOC_SCRIPT_FILE:match("^(.*)[/\\]") or "."
--   local extension_version = dofile(dir .. "/version.lua")
-- and calls extension_version(dir).
return function(dir)
  local path = dir .. "/_extension.yml"
  local file = io.open(path, "r")
  if not file then
    error("qwx: cannot open " .. path .. " to read the qwx version")
  end
  local text = "\n" .. file:read("a")
  file:close()
  local version = text:match("\nversion:%s*([%w%.%-]+)")
  if not version then
    error("qwx: no version line in " .. path)
  end
  return version
end
