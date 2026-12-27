// Hover previews for links to numbered elements on other pages (xref-previews.lua).
//
// 1. Marks the links. Quarto's hover code previews only links with the class
//    `quarto-xref` (quarto-cli's quarto-html-after-body.ejs). This gives that
//    class to each link in the page body whose fragment names a numbered
//    element (`#def-`, `#thm-`, ...) on this origin or on a listed site.
//    It runs on DOMContentLoaded from the head, so before Quarto's own
//    DOMContentLoaded handler, registered later in the body, looks for the class.
// 2. Typesets the math in a fetched preview. Quarto shows an element fetched
//    from another page as that page's HTML, where math is still TeX between
//    \( \) or \[ \] delimiters, and it calls MathJax on the element while it is
//    detached, which MathJax does not typeset. This sets a tippy `onMount`
//    default (checked against Quarto 1.11.9, whose hover options set no
//    `onMount`) that typesets the preview once tippy has put it in the page.
//    Quarto loads MathJax only on a page that has math, so on a page with none
//    this loads it on first need, from the URL Quarto 1.11.9 writes into a
//    page that has math. That copy has none of the page's own macros.
(function () {
  "use strict";

  var TEX = /\\\(|\\\[|\$\$/;
  var MATHJAX_URL = "https://cdn.jsdelivr.net/npm/mathjax@4/tex-chtml.js";
  var BODY = "#quarto-document-content";
  var loading = null;

  function readConfig() {
    var el = document.getElementById("xref-previews-config");
    if (!el) return null;
    try {
      return JSON.parse(el.textContent);
    } catch (e) {
      console.warn("xref-previews: unreadable config", e);
      return null;
    }
  }

  function previewable(link, config) {
    var url;
    try {
      url = new URL(link.getAttribute("href"), location.href);
    } catch (e) {
      return false;
    }
    var kind = /^#([a-z]+)-./i.exec(url.hash);
    if (!kind || config.kinds.indexOf(kind[1]) < 0) return false;
    if (url.origin === location.origin) return true;
    return Array.isArray(config.sites) && config.sites.some(function (site) { return url.href.indexOf(site) === 0; });
  }

  function markLinks(config) {
    var body = document.querySelector(BODY) || document.body;
    body.querySelectorAll("a[href*='#']").forEach(function (link) {
      if (!link.classList.contains("quarto-xref") && previewable(link, config)) {
        link.classList.add("quarto-xref");
        // Quarto's stylesheet sets `white-space: nowrap` on the class, for short
        // references such as "Definition 1". A hand-written link can be a long
        // phrase, which would then run past the edge of a phone screen.
        link.style.whiteSpace = "normal";
        // In a table, Quarto lets a link break inside a word, so a narrow column
        // would then split "Union" in two. Break only between words.
        link.style.wordBreak = "normal";
      }
    });
  }

  // Resolves once MathJax is ready to typeset; loads it if the page has none.
  function mathjax() {
    var mj = window.MathJax;
    if (mj && mj.startup && mj.startup.promise) {
      return mj.startup.promise.then(function () { return window.MathJax; });
    }
    if (!loading) {
      loading = new Promise(function (resolve, reject) {
        // The page's own deferred MathJax script, still loading, is waited for rather than loaded twice.
        var script = document.querySelector('script[src*="mathjax"]');
        if (!script) {
          script = document.createElement("script");
          script.src = MATHJAX_URL;
          script.async = true;
          document.head.appendChild(script);
        }
        script.addEventListener("load", function () {
          window.MathJax.startup.promise.then(function () { resolve(window.MathJax); }, reject);
        });
        script.addEventListener("error", reject);
      });
    }
    return loading;
  }

  function typeset(instance) {
    var box = instance.popper;
    if (!box || !TEX.test(box.textContent)) return;
    mathjax().then(function (mj) {
      return mj.typesetPromise([box]);
    }).catch(function (error) {
      console.warn("xref-previews: could not typeset the math in a preview", error);
    });
  }

  document.addEventListener("DOMContentLoaded", function () {
    var config = readConfig();
    if (!config) return;
    markLinks(config);
    if (window.tippy && typeof window.tippy.setDefaultProps === "function") {
      window.tippy.setDefaultProps({ onMount: typeset });
    }
    // Escape closes an open preview. Quarto's hover code does this itself only
    // from some release after 1.10.0 (its hideOnEscAndFocusOut plugin); 1.9.2
    // and 1.10.0 leave the preview open, so this covers the older releases.
    document.addEventListener("keydown", function (event) {
      if (event.key === "Escape" && window.tippy && typeof window.tippy.hideAll === "function") {
        window.tippy.hideAll({ duration: 0 });
      }
    });
  });
})();
