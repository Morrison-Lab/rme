// WCAG 2.1 AA fixes for Quarto's HTML output (Morrison-Lab/csci201#203).
//
// A collapsible callout's header is a <div> that Bootstrap toggles on click.
// It carries aria-expanded, which a <div> without a role may not have
// (axe rule aria-allowed-attr, WCAG 4.1.2), and it takes no keyboard focus,
// so a keyboard user cannot open the callout (WCAG 2.1.1 Keyboard).
// Upstream: https://github.com/quarto-dev/quarto-cli/issues/4934
//
// When the header holds no link or other control, it becomes the button,
// named by its visible title (so its name contains its label, WCAG 2.5.3).
// When it does hold one, a button may not contain it (axe nested-interactive),
// so the toggle icon at the header's end becomes the button instead, and a
// click on the rest of the header still toggles the callout.
(function () {
  "use strict";

  var CONTROLS = "a[href], button, input, select, textarea, [tabindex]";
  var MOVED = ["data-bs-toggle", "data-bs-target", "aria-controls", "aria-expanded"];

  function activateOnKeys(el) {
    el.addEventListener("keydown", function (event) {
      if (event.key === "Enter" || event.key === " ") {
        event.preventDefault();
        el.click();
      }
    });
  }

  // The title as shown: Quarto puts the callout's type before it for screen
  // readers only, which would name the toggle "Toggle SolutionSolution 4".
  function titleText(header) {
    var title = header.querySelector(".callout-title-container");
    if (!title) return "";
    var shown = title.cloneNode(true);
    shown.querySelectorAll(".screen-reader-only").forEach(function (el) { el.remove(); });
    return shown.textContent.replace(/\s+/g, " ").trim();
  }

  function fixHeader(header) {
    var hasControl = Array.prototype.some.call(
      header.querySelectorAll(CONTROLS),
      function (el) { return el !== header; }
    );
    var toggle = header.querySelector(".callout-btn-toggle");

    if (!hasControl || !toggle) {
      header.removeAttribute("aria-label");
      header.setAttribute("role", "button");
      if (!header.hasAttribute("tabindex")) header.setAttribute("tabindex", "0");
      activateOnKeys(header);
      return;
    }

    MOVED.forEach(function (name) {
      if (header.hasAttribute(name)) {
        toggle.setAttribute(name, header.getAttribute(name));
        header.removeAttribute(name);
      }
    });
    header.removeAttribute("aria-label");
    toggle.setAttribute("role", "button");
    toggle.setAttribute("tabindex", "0");
    toggle.setAttribute("aria-label", "Toggle " + (titleText(header) || "callout"));
    activateOnKeys(toggle);
    // Only a control inside the header keeps its own click: closest() climbs past
    // the header, and Quarto's <main> carries tabindex="-1", so testing the whole
    // ancestry matched <main> and no click on the title ever toggled the callout
    // (Morrison-Lab/csci201#231).
    header.addEventListener("click", function (event) {
      var control = event.target.closest(CONTROLS);
      if (control && control !== header && header.contains(control)) return;
      if (toggle.contains(event.target)) return;
      toggle.click();
    });
  }

  function fixCalloutHeaders() {
    document
      .querySelectorAll('.callout-header[data-bs-toggle="collapse"]')
      .forEach(fixHeader);
  }

  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", fixCalloutHeaders);
  } else {
    fixCalloutHeaders();
  }
})();
