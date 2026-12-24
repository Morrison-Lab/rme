-- PDF only: let long code break across pages, so that no code or plot runs off
-- the bottom of a page (https://github.com/Morrison-Lab/rme/issues/1566).
-- HTML and slides scroll and fold their code, so they are left alone.
if not quarto.doc.is_format("latex") then
  return {}
end

-- 1. A chunk inside a `::: {#fig-x}` div puts its echoed code and its plot in one
--    LaTeX float, which cannot break. Print the code before the float instead,
--    so that the float holds only the plot (or table) and its caption.
local float_types = { fig = true, tbl = true }

-- With `collapse: true`, knitr puts a chunk's printed output in the same block as
-- its code, on lines that start with `#>`. That output can be what the float shows,
-- so only the code before the first line of output moves.
-- Returns the code to move and the block to keep in the float (either can be nil).
local function split_at_output(block)
  local start = ("\n" .. block.text):find("\n#>")
  if not start then
    return block, nil
  end
  local code = block.text:sub(1, start - 1):gsub("%s+$", "")
  if code == "" then
    return nil, block
  end
  return pandoc.CodeBlock(code, block.attr),
    pandoc.CodeBlock(block.text:sub(start), block.attr)
end

local function is_empty(blocks)
  local empty = true
  local function found()
    empty = false
  end
  blocks:walk({
    Str = found, Math = found, Image = found, RawInline = found,
    Table = found, CodeBlock = found, RawBlock = found,
  })
  return empty
end

local function move_code_before(el)
  local float_type = (el.identifier or ""):match("^(%a+)%-")
  if not float_types[float_type] or not el.content then
    return nil
  end

  local content = el.content
  if pandoc.utils.type(content) ~= "Blocks" then
    content = pandoc.Blocks({ content })
  end

  local code = pandoc.Blocks({})
  content = content:walk({
    CodeBlock = function(block)
      if block.classes:includes("cell-code") then
        local moved, kept = split_at_output(block)
        if moved then
          code:insert(moved)
        end
        return kept or {}
      end
    end,
  })
  -- Quarto drops a float that has no content, along with its caption and number.
  if #code == 0 or is_empty(content) then
    return nil
  end

  el.content = content
  code:insert(el.__quarto_custom_node)
  -- Do not descend: the walk has already taken the code out of any subfigures.
  return code, false
end

-- 2. LaTeX prints highlighted code on a shaded background (the `Shaded`
--    environment). Inside an example, solution or other callout, which is a
--    tcolorbox, that background cannot break. Leave it out there when the code is
--    long; the code then breaks with the callout. `tcblayer` counts the open boxes,
--    and exists only on a page that loads tcolorbox.
local max_shaded_lines = 30
local open_unshaded = "\\begingroup\\ifcsname c@tcblayer\\endcsname"
  .. "\\ifnum\\value{tcblayer}>0\\relax"
  .. "\\def\\Shaded{\\par}\\def\\endShaded{\\par}\\fi\\fi"

local function unshade_long_code(block)
  local _, line_breaks = block.text:gsub("\n", "")
  if line_breaks < max_shaded_lines then
    return nil
  end
  -- Quarto matches code annotations (`# <1>`) to the list right after the block,
  -- so nothing may come between them.
  if block.text:find("#%s*<%d+>") then
    return nil
  end
  return {
    pandoc.RawBlock("latex", open_unshaded),
    block,
    pandoc.RawBlock("latex", "\\endgroup"),
  }
end

return {
  { traverse = "topdown", FloatRefTarget = move_code_before },
  { CodeBlock = unshade_long_code },
}
