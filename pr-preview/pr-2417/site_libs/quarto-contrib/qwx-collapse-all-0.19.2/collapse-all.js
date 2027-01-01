// A floating button that folds, or opens, every collapsible box on the page
// (Morrison-Lab/rme#763): collapsible callouts and <details> blocks, such as
// folded code, inside the page's main content.
//
// The button offers "Collapse all" while any box is open, and "Expand all"
// once every box is folded. A page with no box gets no button.
(function () {
  "use strict";

  function root() {
    return document.querySelector("main") || document.body;
  }

  function callouts() {
    return Array.from(root().querySelectorAll(".callout-collapse"));
  }

  function details() {
    return Array.from(root().querySelectorAll("details"));
  }

  function anyOpen() {
    return (
      callouts().some(function (el) { return el.classList.contains("show"); }) ||
      details().some(function (el) { return el.open; })
    );
  }

  var BLOCKS = "h1, h2, h3, h4, h5, h6, p, li, pre, table, figure, .callout, details";

  // Whether this element folds: a <details>, or a callout with a fold toggle.
  // A plain callout stays as it is, so it is no place to hold.
  function folds(el) {
    return el.matches("details") ||
      (el.matches(".callout") && !!el.querySelector(":scope > .callout-collapse"));
  }

  // The outermost folding box that holds an element, or null.
  function boxOf(el) {
    var outer = null;
    while (el && el !== root()) {
      if (folds(el)) outer = el;
      el = el.parentElement;
    }
    return outer;
  }

  // What the page holds still while boxes change above it. The first block in
  // the upper half of the view that will still show is the best choice. A
  // reader with only box contents there gets that box's header instead.
  function placeInView() {
    var header = document.querySelector("#quarto-header");
    var top = header ? Math.max(0, header.getBoundingClientRect().bottom) : 0;
    var blocks = root().querySelectorAll(BLOCKS);
    var held = null;
    for (var i = 0; i < blocks.length; i++) {
      var block = blocks[i];
      var rect = block.getBoundingClientRect();
      if (!rect.height || rect.bottom <= top + 1) continue;
      // Chromium still measures what a closed <details> hides.
      if (block.parentElement.closest("details:not([open])")) continue;
      // A list item or table that holds other blocks keeps its own top while
      // the text inside it moves, so look further in.
      if (rect.top < top && block.querySelector(BLOCKS)) continue;
      if (held && rect.top > window.innerHeight / 2) break;
      var box = boxOf(block);
      // A box whose header is in view keeps its header when it folds.
      var stays = !box || (box === block && rect.top >= top);
      if (stays && rect.top < window.innerHeight / 2) {
        held = block;
        break;
      }
      if (!held) held = box || block;
    }
    if (!held) return null;
    return {
      el: held,
      top: held.getBoundingClientRect().top,
      // Where the reader can see the start of a box.
      clear: (header ? header.offsetHeight : 0) + 8
    };
  }

  function keepPlace(place, open) {
    var wanted = place.top;
    // Folding a box the reader is inside would leave its header above the
    // view, so bring the header down to where it can be seen.
    if (!open && folds(place.el)) {
      wanted = Math.max(wanted, place.clear);
    }
    window.scrollBy({
      top: place.el.getBoundingClientRect().top - wanted,
      behavior: "instant"
    });
  }

  // Fold or open one callout at once. Bootstrap's own show() and hide() finish
  // later, even with no transition, so a quick second click would be lost and
  // the page could not yet be measured. This sets the state they end in.
  function setCallout(el, open) {
    el.classList.toggle("show", open);
    document.querySelectorAll('[data-bs-toggle="collapse"]').forEach(function (trigger) {
      var target = trigger.getAttribute("data-bs-target");
      if (!target || !el.matches(target)) return;
      trigger.classList.toggle("collapsed", !open);
      trigger.setAttribute("aria-expanded", String(open));
    });
    // Widgets that size themselves when a box opens listen for this.
    var done = open ? "shown.bs.collapse" : "hidden.bs.collapse";
    el.dispatchEvent(new CustomEvent(done, { bubbles: true }));
  }

  // A box the reader has just clicked is still moving, and Bootstrap sets its
  // final state when it stops, so set ours after that.
  function setWhenStill(el, open) {
    function settle(event) {
      if (event.target !== el) return;
      el.removeEventListener("shown.bs.collapse", settle);
      el.removeEventListener("hidden.bs.collapse", settle);
      if (el.classList.contains("show") !== open) setCallout(el, open);
    }
    el.addEventListener("shown.bs.collapse", settle);
    el.addEventListener("hidden.bs.collapse", settle);
  }

  function setAll(open) {
    var place = window.scrollY > 0 ? placeInView() : null;
    callouts().forEach(function (el) {
      if (el.classList.contains("collapsing")) {
        setWhenStill(el, open);
      } else if (el.classList.contains("show") !== open) {
        setCallout(el, open);
      }
    });
    details().forEach(function (el) { el.open = open; });
    if (place) keepPlace(place, open);
    // Plots drawn while folded have no size until told to measure again.
    if (open) window.dispatchEvent(new Event("resize"));
  }

  function build() {
    if (document.querySelector(".qwx-collapse-all")) return;
    if (!(callouts().length || details().length)) return;

    var button = document.createElement("button");
    button.type = "button";
    button.className = "qwx-collapse-all btn btn-sm btn-outline-secondary";
    var icon = document.createElement("i");
    icon.setAttribute("aria-hidden", "true");
    var text = document.createElement("span");
    text.className = "qwx-collapse-all-text";
    button.appendChild(icon);
    button.appendChild(text);

    function refresh() {
      var open = anyOpen();
      var label = open ? "Collapse all" : "Expand all";
      icon.className = open ? "bi bi-arrows-collapse" : "bi bi-arrows-expand";
      text.textContent = label;
      // A narrow screen hides the text, so the name and tooltip carry it.
      button.setAttribute("aria-label", label);
      button.title = label;
    }

    button.addEventListener("click", function () {
      setAll(!anyOpen());
      refresh();
    });
    // A reader can also open or fold one box at a time.
    root().addEventListener("shown.bs.collapse", refresh);
    root().addEventListener("hidden.bs.collapse", refresh);
    // `toggle` does not bubble, so listen on the way down.
    root().addEventListener("toggle", refresh, true);

    refresh();
    // Before the page's text, so a keyboard reaches it without tabbing through
    // the whole page. It floats, so where it sits in the page does not show.
    var main = document.querySelector("main");
    if (main) main.parentNode.insertBefore(button, main);
    else document.body.appendChild(button);
  }

  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", build);
  } else {
    build();
  }
})();
