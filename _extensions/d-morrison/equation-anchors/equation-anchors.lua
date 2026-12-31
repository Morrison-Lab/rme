local function in_html_output()
  if quarto and quarto.doc and quarto.doc.is_format then
    return quarto.doc.is_format("html") or quarto.doc.is_format("revealjs")
  end

  return false
end

local function anchor_script()
  return [[
<script>
function getQuartoHeadingAnchorIcon() {
  const afterBodyScript = document.getElementById("quarto-html-after-body");
  if (!afterBodyScript) {
    return null;
  }

  const match = afterBodyScript.textContent.match(/const icon = ["']([^"']+)["']/);
  return match ? match[1] : null;
}

// Quarto chain-link glyph from Bootstrap Icons.
const chainLinkIconFallback = "\ue9cb";
const headingAnchorIcon = getQuartoHeadingAnchorIcon();
const defaultAnchorIconFallback =
  headingAnchorIcon && headingAnchorIcon !== "#" ? headingAnchorIcon : chainLinkIconFallback;

function getDefaultAnchorTemplate() {
  // Prefer Quarto heading anchors first so the visible chain-link icon is reused.
  const defaultAnchor =
    document.querySelector(".anchored > a.anchorjs-link") ||
    document.querySelector("a.anchorjs-link[data-anchorjs-icon]");
  if (!defaultAnchor) {
    return null;
  }

  return {
    // Detect icon value from the template anchor's attribute or text.
    icon: defaultAnchor.getAttribute("data-anchorjs-icon") || defaultAnchor.textContent.trim(),
    hasDataIcon: defaultAnchor.hasAttribute("data-anchorjs-icon"),
    style: defaultAnchor.getAttribute("style")
  };
}

function normalizeAnchorIcon(icon) {
  if (!icon || icon === "#") {
    return defaultAnchorIconFallback;
  }

  return icon;
}

function createChainLinkSvgIcon() {
  const svgNs = "http://www.w3.org/2000/svg";
  const svg = document.createElementNS(svgNs, "svg");
  svg.setAttribute("viewBox", "0 0 16 16");
  svg.setAttribute("fill", "currentColor");
  svg.setAttribute("aria-hidden", "true");
  svg.setAttribute("focusable", "false");
  svg.setAttribute("class", "equation-anchor-icon");

  [
    "M6.354 5.5H4a3 3 0 0 0 0 6h3a3 3 0 0 0 2.83-2H11a4 4 0 0 1-4 3H4a4 4 0 0 1 0-8h2.354z",
    "M9.646 10.5H12a3 3 0 1 0 0-6H9a3 3 0 0 0-2.83 2H5a4 4 0 0 1 4-3h3a4 4 0 0 1 0 8H9.646z",
    "M5.5 8a.5.5 0 0 1 .5-.5h4a.5.5 0 0 1 0 1H6a.5.5 0 0 1-.5-.5"
  ].forEach(function (pathData) {
    const path = document.createElementNS(svgNs, "path");
    path.setAttribute("d", pathData);
    svg.appendChild(path);
  });

  return svg;
}

function alignEquationAnchorWithDefault(anchor, template) {
  if (!anchor) {
    return;
  }

  anchor.classList.remove("external");
  anchor.classList.add("no-external");

  const normalizedIcon = normalizeAnchorIcon(template && template.icon);
  if (normalizedIcon === chainLinkIconFallback) {
    anchor.removeAttribute("data-anchorjs-icon");
    anchor.textContent = "";
    anchor.appendChild(createChainLinkSvgIcon());
  } else if (template && template.hasDataIcon) {
    anchor.setAttribute("data-anchorjs-icon", normalizedIcon);
    anchor.textContent = normalizedIcon;
  } else {
    anchor.removeAttribute("data-anchorjs-icon");
    anchor.textContent = normalizedIcon;
  }

  if (template && template.style) {
    anchor.setAttribute("style", template.style);
  } else {
    anchor.removeAttribute("style");
  }
}

function alignEquationAnchorsWithDefault() {
  const template = getDefaultAnchorTemplate();
  document.querySelectorAll("a.equation-anchor").forEach(function (anchor) {
    alignEquationAnchorWithDefault(anchor, template);
  });
}

function markCollapseTogglesExpanded(collapseEl) {
  const toggleTargets = [];
  if (collapseEl.id) {
    toggleTargets.push("#" + collapseEl.id);
  }

  const genericCollapseClasses = new Set(["collapse", "show", "collapsing", "callout-collapse", "navbar-collapse"]);
  collapseEl.classList.forEach(function (className) {
    if (!genericCollapseClasses.has(className)) {
      toggleTargets.push("." + className);
    }
  });

  document.querySelectorAll("[data-bs-target], [href]").forEach(function (toggle) {
    if (
      toggleTargets.includes(toggle.getAttribute("data-bs-target")) ||
      toggleTargets.includes(toggle.getAttribute("href"))
    ) {
      toggle.classList.remove("collapsed");
      toggle.setAttribute("aria-expanded", "true");
    }
  });
}

// Returns whether it opened anything.
function expandCollapsedAncestors(target) {
  if (!target) {
    return false;
  }

  const collapsedAncestors = [];
  let current = target.parentElement;
  while (current) {
    if (current.classList && current.classList.contains("collapse") && !current.classList.contains("show")) {
      collapsedAncestors.unshift(current);
    }
    current = current.parentElement;
  }

  collapsedAncestors.forEach(function (collapseEl) {
    if (window.bootstrap && window.bootstrap.Collapse) {
      window.bootstrap.Collapse.getOrCreateInstance(collapseEl, { toggle: false }).show();
    } else {
      collapseEl.classList.add("show");
      collapseEl.style.height = "";
    }

    markCollapseTogglesExpanded(collapseEl);
  });

  return collapsedAncestors.length > 0;
}

// Version 1.0.0 numbered unlabeled equations `eq-anchor-1`, `eq-anchor-2`, ...
// in page order. A link saved from then still lands on the Nth unlabeled
// equation, which is the one it named if no equation was added above it.
function legacyCounterTarget(id) {
  const match = id.match(/^eq-anchor-(\d+)$/);
  if (!match) {
    return null;
  }

  const autoTargets = document.querySelectorAll(".equation-anchor-auto[id]");
  return autoTargets[Number(match[1]) - 1] || null;
}

let revealTimer = null;

// The browser already lands a link to a heading or to an open box, and the
// site's own styles say where. So scroll only for an equation, or for a target
// that the browser could not reach because it was inside a closed box.
// Centering every target put a long section's heading far above the window.
function revealEquationHashTarget() {
  if (!window.location.hash) {
    return;
  }

  const rawId = window.location.hash.slice(1);
  let id = rawId;
  try {
    id = decodeURIComponent(rawId);
  } catch (error) {
    // A malformed percent-escape: look the hash up as written.
  }
  if (!id) {
    return;
  }

  const target = document.getElementById(id) || legacyCounterTarget(id);
  if (!target) {
    return;
  }

  const opened = expandCollapsedAncestors(target);
  const isEquation = target.classList.contains("equation-anchor-target");
  if (!opened && !isEquation) {
    return;
  }

  window.clearTimeout(revealTimer);
  revealTimer = window.setTimeout(function () {
    target.scrollIntoView({ block: isEquation ? "center" : "start" });
  }, 400);
}

function ensureEquationAnchorStyles() {
  if (document.getElementById("equation-anchor-styles")) {
    return;
  }

  const style = document.createElement("style");
  style.id = "equation-anchor-styles";
  style.textContent = `
    .equation-anchor-target {
      --equation-anchor-offset: 1.2rem;
      position: relative;
      display: block;
    }
    .equation-anchor {
      position: absolute;
      left: calc(-1 * var(--equation-anchor-offset));
      /* An older site stylesheet may set the right offset too,
         which would stretch the link over the equation. */
      right: auto;
      top: 50%;
      transform: translateY(-50%);
      text-decoration: none;
      opacity: 0.7;
      font-size: 0.9em;
    }
    .equation-anchor:hover {
      opacity: 1;
    }
    .equation-anchor-icon {
      width: 0.9em;
      height: 0.9em;
      vertical-align: -0.125em;
    }
    /* In a default or minimal callout, the text starts too close to the
       colored border for the icon.
       So in every callout the icon is smaller,
       and the equation is indented 0.45em to make room for it.
       The !important rules override the inline style copied from Quarto's
       heading anchors, and the longer selector overrides the position that
       slide themes give every link. */
    .callout .equation-anchor-target {
      padding-left: 0.45em;
    }
    .callout .equation-anchor-target .equation-anchor {
      position: absolute;
      left: 0.3em;
      right: auto;
      transform: translate(-100%, -50%);
      margin: 0 !important;
      padding: 0 !important;
    }
    .callout .equation-anchor-icon {
      width: 0.7em;
      height: 0.7em;
    }
  `;
  document.head.appendChild(style);
}

document.addEventListener("DOMContentLoaded", function () {
  ensureEquationAnchorStyles();

  let counter = 0;

  document.querySelectorAll(".math.display").forEach(function (mathEl) {
    // For labeled equations, Quarto wraps the math display span in an eq-* span.
    // For unlabeled equations, the Lua filter wraps it in a span whose id is
    // a hash of the equation's TeX, so the id survives reordering.
    // Only output this filter did not process falls back to the parent element.
    const labeledContainer =
      mathEl.closest("[id^='eq-']") || mathEl.closest(".equation-anchor-auto[id]");
    const target = labeledContainer || mathEl.parentElement;

    if (!target) {
      return;
    }

    // Skip if already processed.
    if (target.querySelector(".equation-anchor")) {
      return;
    }

    // Use the labeled container's id, or assign an auto-generated id.
    let id = labeledContainer ? labeledContainer.id : target.id;
    if (!id) {
      counter++;
      id = "eq-anchor-" + counter;
      target.id = id;
    }

    target.classList.add("equation-anchor-target");

    const anchor = document.createElement("a");
    anchor.className = "equation-anchor anchorjs-link";
    anchor.href = "#" + id;
    anchor.setAttribute("aria-label", "Permalink to this equation");
    target.appendChild(anchor);
  });

  alignEquationAnchorsWithDefault();
  revealEquationHashTarget();
});

window.addEventListener("load", function () {
  alignEquationAnchorsWithDefault();
  revealEquationHashTarget();
});
window.addEventListener("hashchange", function () {
  // A new link cancels the scroll still waiting for the last one.
  window.clearTimeout(revealTimer);
  revealEquationHashTarget();
});
</script>
]]
end

-- An unlabeled display equation gets the id `eqn-` followed by the first
-- 8 hex digits of the SHA-1 of its TeX, with whitespace runs collapsed.
-- The id depends only on the equation itself, so adding, removing or
-- moving other equations never changes it; editing the equation does.
-- A repeat of the same TeX on one page gets `-2`, `-3`, ... in page order.
-- The prefix is not `eq-`, so Quarto's crossref never treats it as a label.
local AUTO_ID_PREFIX = "eqn-"
local AUTO_ID_HASH_LENGTH = 8

local function normalize_tex(text)
  local collapsed = text:gsub("%s+", " ")
  local trimmed = collapsed:gsub("^ ", ""):gsub(" $", "")
  return trimmed
end

local function is_label(inline)
  return inline ~= nil and inline.t == "Str" and inline.text:match("^{#eq%-") ~= nil
end

-- A Quarto label is still the literal text `{#eq-...}` when this filter runs,
-- after the math and at most one Space.
local function has_label(inlines, i)
  local next_inline = inlines[i + 1]
  if is_label(next_inline) then
    return true
  end
  return next_inline ~= nil and next_inline.t == "Space" and is_label(inlines[i + 2])
end

local function auto_id(text, seen)
  local hash = pandoc.utils.sha1(normalize_tex(text)):sub(1, AUTO_ID_HASH_LENGTH)
  local base = AUTO_ID_PREFIX .. hash
  local count = (seen[base] or 0) + 1
  seen[base] = count
  if count == 1 then
    return base
  end
  return base .. "-" .. count
end

local function wrap_unlabeled_equations(doc)
  local seen = {}
  -- Only a paragraph's own inlines: math in a heading would carry its id
  -- into the table of contents too, and math inside a span such as
  -- `[$$x$$]{#eq-x}` already has a target.
  local function wrap(block)
    for i, inline in ipairs(block.content) do
      local unlabeled = inline.t == "Math" and inline.mathtype == "DisplayMath"
        and not has_label(block.content, i)
      if unlabeled then
        local attr = pandoc.Attr(auto_id(inline.text, seen), { "equation-anchor-auto" })
        block.content[i] = pandoc.Span({ inline }, attr)
      end
    end
    return block
  end
  return doc:walk({ Para = wrap, Plain = wrap })
end

function Pandoc(doc)
  if not in_html_output() then
    return nil
  end

  doc = wrap_unlabeled_equations(doc)

  -- Slides keep the ids but get no icon. After a click on the icon, reveal.js
  -- replaces the equation's address with the slide's, so a reader cannot copy
  -- it from the address bar. Slide themes also put the icon on a line of its
  -- own, which makes slides taller.
  if quarto.doc.is_format("revealjs") then
    return doc
  end

  table.insert(doc.blocks, pandoc.RawBlock("html", anchor_script()))
  return doc
end
