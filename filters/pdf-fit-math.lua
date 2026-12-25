-- PDF only: shrink a displayed equation that is wider than the text, so that its
-- last column (often the reason for each step) stays on the page
-- (https://github.com/Morrison-Lab/rme/issues/1154).
-- HTML and slides scroll a wide equation, so they are left alone.
--
-- This filter wraps each displayed equation in \fitmath, which pdf-fit-math.tex
-- defines. LaTeX measures the equation there, since only LaTeX knows its width.
if not quarto.doc.is_format("latex") then
  return {}
end

-- These environments build their own display, so they cannot go inside a box.
-- `aligned` and `gathered` can.
local own_display = {
  align = true, alignat = true, equation = true,
  flalign = true, gather = true, multline = true,
}

local function can_box(text)
  for name in text:gmatch("\\begin%s*{(%a+)%*?}") do
    if own_display[name] then
      return false
    end
  end
  -- \tag numbers the display that it sits in, and \fitmath would read \label twice.
  return not (text:find("\\tag%s*{") or text:find("\\label%s*{"))
end

return {
  {
    Math = function(el)
      if el.mathtype == "DisplayMath" and can_box(el.text) then
        el.text = "\\fitmath{" .. el.text .. "}"
        return el
      end
    end,
    -- R packages such as equatiomatic print a whole `equation` environment,
    -- which Pandoc reads as inline TeX, not as math.
    RawInline = function(el)
      local body = el.format:match("tex$") and
        el.text:match("^%s*\\begin{equation}(.*)\\end{equation}%s*$")
      if body and can_box(body) then
        el.text = "\\begin{equation}\\fitmath{" .. body .. "}\\end{equation}"
        return el
      end
    end,
  },
}
