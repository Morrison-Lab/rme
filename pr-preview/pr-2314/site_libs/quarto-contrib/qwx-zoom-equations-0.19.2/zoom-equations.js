// Open a display equation in a larger view (Morrison-Lab/rme#745).
//
// A click or tap on the equation opens it. So does a "Zoom equation" button
// beside it, which stays hidden until it takes keyboard focus: MathJax already
// uses the keys pressed on the equation itself.
//
// The view holds a copy of the typeset equation, scaled to the window, with
// buttons to make it larger or smaller. Escape, the close button, or a click
// outside the equation closes it.
(function () {
  "use strict";

  var EQUATION = 'main mjx-container[display="true"]';
  var STEP = 1.25;
  var LARGEST = 6;

  var dialog, stage, scroller;
  var scale = 1;
  var smallest = 1;

  // The width the equation's own symbols take, without its number: the
  // container is as wide as the column whatever it holds.
  function inkWidth(container) {
    var left = Infinity;
    var right = -Infinity;
    // CHTML draws with elements under mjx-math, and SVG with shapes.
    container.querySelectorAll("mjx-math *, svg path, svg use, svg rect").forEach(function (el) {
      if (el.children.length || el.closest("mjx-labels, [data-labels], mjx-speech, defs")) return;
      var box = el.getBoundingClientRect();
      if (!box.width) return;
      left = Math.min(left, box.left);
      right = Math.max(right, box.right);
    });
    return right > left ? right - left : container.getBoundingClientRect().width;
  }

  // An equation number sits at the edge of the container, so a numbered
  // equation needs room for it on both sides of the centered symbols.
  function numberWidth(container) {
    var widest = 0;
    container.querySelectorAll('mjx-labels mjx-mtd, [data-labels] [data-mml-node="mtd"]').forEach(function (el) {
      widest = Math.max(widest, el.getBoundingClientRect().width);
    });
    return widest;
  }

  function setScale(next) {
    scale = Math.min(LARGEST, Math.max(smallest, next));
    stage.style.zoom = scale;
  }

  function button(label, text, action) {
    var el = document.createElement("button");
    el.type = "button";
    el.className = "btn btn-sm btn-outline-secondary";
    el.setAttribute("aria-label", label);
    el.title = label;
    el.textContent = text;
    el.addEventListener("click", action);
    return el;
  }

  function buildDialog() {
    dialog = document.createElement("dialog");
    dialog.className = "qwx-zoom";
    dialog.setAttribute("aria-label", "Zoomed equation");
    var bar = document.createElement("div");
    bar.className = "qwx-zoom-bar";
    bar.appendChild(button("Smaller", "\u2212", function () { setScale(scale / STEP); }));
    bar.appendChild(button("Larger", "+", function () { setScale(scale * STEP); }));
    // Here and below, a click with a detail over 1 is the rest of a double-click
    // that may have opened the view, so it closes nothing.
    var close = button("Close", "\u00d7", function (event) {
      if (event.detail < 2) dialog.close();
    });
    close.autofocus = true;
    bar.appendChild(close);
    scroller = document.createElement("div");
    scroller.className = "qwx-zoom-scroll";
    stage = document.createElement("div");
    stage.className = "qwx-zoom-stage";
    scroller.appendChild(stage);
    dialog.appendChild(bar);
    dialog.appendChild(scroller);
    // A click on the dimmed page, on the empty space around the equation, or
    // on a link, which the reader could not see followed behind the view.
    dialog.addEventListener("click", function (event) {
      var target = event.target;
      if (target !== dialog && target !== scroller && !target.closest("a")) return;
      if (event.detail > 1) event.preventDefault();
      else dialog.close();
    });
    dialog.addEventListener("close", function () { stage.textContent = ""; });
    document.body.appendChild(dialog);
  }

  function open(container) {
    if (!dialog) buildDialog();
    var ink = inkWidth(container);
    var number = numberWidth(container);
    var width = Math.ceil(ink + (number ? 2 * number + 32 : 16));

    var copy = container.cloneNode(true);
    // The page keeps the only copy of each id, and the copy takes no focus.
    [copy].concat(Array.from(copy.querySelectorAll("*"))).forEach(function (el) {
      el.removeAttribute("id");
      el.removeAttribute("tabindex");
    });
    // MathJax 4 marks the symbol a reader clicked and adds an info button; the
    // copy, made mid-click, would keep both.
    Array.from(copy.children).forEach(function (child) {
      // With the SVG renderer the equation itself is an svg child.
      if (child.tagName.indexOf("MJX-") !== 0 || child.tagName === "MJX-MATH") return;
      if (child.querySelector("svg") || child.getAttribute("role") === "tree") child.remove();
    });
    // With the SVG renderer the mark is a shape, which paints black in a copy.
    copy.querySelectorAll("[data-sre-highlighter-added]").forEach(function (el) {
      el.remove();
    });
    copy.querySelectorAll("[data-sre-highlight-1], .mjx-selected").forEach(function (el) {
      el.removeAttribute("data-sre-highlight-1");
      el.classList.remove("mjx-selected");
    });
    // MathJax 4 follows its links with its own handlers, which a copy lacks, so
    // give each link in the copy an address. Only a web or file address: an
    // equation's author could otherwise name a script. An address that does not
    // parse, such as "http://[", gets none, so that the view still opens.
    copy.querySelectorAll("a[data-mjx-href]").forEach(function (link) {
      var url;
      try {
        url = new URL(link.getAttribute("data-mjx-href"), location.href);
      } catch (error) {
        return;
      }
      if (url.protocol === "https:" || url.protocol === "http:" || url.protocol === "file:") {
        link.setAttribute("href", url.href);
      }
    });
    stage.textContent = "";
    stage.style.zoom = 1;
    stage.style.width = width + "px";
    stage.style.fontSize = getComputedStyle(container.parentElement).fontSize;
    stage.appendChild(copy);
    dialog.showModal();

    var fit = scroller.clientWidth / (width + 32);
    // Never open smaller than on the page. "Smaller" can go down to the size
    // at which the whole equation fits, as on a phone.
    smallest = Math.min(1, fit);
    setScale(Math.min(3, Math.max(1, fit)));
    scroller.scrollLeft = 0;
    scroller.scrollTop = 0;
  }

  // The number the page shows beside an equation, from the \tag Quarto writes
  // in its TeX, or "" for an equation without one. The typeset number can be
  // drawn from a font or a path, so its text cannot be relied on.
  function shownNumber(container) {
    var item = window.MathJax.startup.document.getMathItemsWithin(container)[0];
    // One level of braces inside the tag, as in \tag{\text{A1}}.
    var tag = item && item.math.match(/\\tag\*?\{((?:[^{}]|\{[^{}]*\})*)\}/);
    return tag ? tag[1].replace(/\\[a-zA-Z]+|[{}$]/g, "").trim() : "";
  }

  // Name each button for its own equation: a screen reader lists the buttons
  // apart from the equations, where one shared name would not tell them apart.
  function addButtons() {
    var unnumbered = 0;
    document.querySelectorAll(EQUATION).forEach(function (container) {
      var number = shownNumber(container);
      if (!number) unnumbered += 1;
      var name = number ? "Zoom equation " + number : "Zoom unnumbered equation " + unnumbered;
      var host = container.parentElement;
      if (host.querySelector(":scope > .qwx-zoom-open")) return;
      // The document's listener works the button, so that a copy of it, as in
      // a hover preview of the equation, works too.
      var el = button(name, "\u2922", function () {});
      el.classList.add("qwx-zoom-open");
      host.classList.add("qwx-zoom-host");
      host.appendChild(el);
    });
  }

  function listen() {
    document.addEventListener("click", function (event) {
      if (event.defaultPrevented || event.button !== 0) return;
      if (event.ctrlKey || event.metaKey || event.shiftKey || event.altKey) return;
      var zoomButton = event.target.closest && event.target.closest(".qwx-zoom-open");
      if (zoomButton) {
        // MathJax replaces the container when a reader changes its settings, so
        // look for it when the button is used.
        var now = zoomButton.parentElement.querySelector(":scope > mjx-container");
        if (now) open(now);
        return;
      }
      var container = event.target.closest && event.target.closest(EQUATION);
      if (!container) return;
      // A link inside the equation, such as a cited theorem, keeps its click.
      if (event.target.closest("a")) return;
      // A reader who drags to select text is not asking to zoom.
      if (String(window.getSelection())) return;
      open(container);
    });

    // MathJax typesets after the page loads, so wait for it.
    var startup = window.MathJax && window.MathJax.startup;
    if (startup && startup.promise) {
      startup.promise.then(addButtons);
    }
  }

  // MathJax's script may come after this one, so wait for the whole page.
  if (document.readyState === "complete") {
    listen();
  } else {
    window.addEventListener("load", listen);
  }
})();
