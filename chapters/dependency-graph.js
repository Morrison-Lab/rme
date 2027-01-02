/* Prerequisite and postrequisite graph of each definition and result.
   Reads dependency-graph.json (tools/build_dependency_graph.py): an edge [A, B]
   means A uses B, so B is a prerequisite of A.  No library: plain SVG.
   Three graphs, all reading top to bottom (prerequisites above, what uses them below),
   with arrows pointing from what is used to what uses it:
   - under every #def-/#thm-/#lem-/#prp-/#cor- div, a foldable block (folded by default)
     holds one labeled graph focused on that div, DEPTH levels each way;
   - an element with id "dependency-graph-page" gets a folded labeled graph of every div on its page;
   - an element with id "dependency-graph-prereqs" gets a folded compact graph of every div on other
     pages that its page builds on, through any chain (pagePrereqs());
   - an element with id "dependency-graph-site" gets one tree of every div on the site, and an
     element with id "dependency-graph-all" and a data-json attribute (comma-separated URLs of
     several sites' dependency-graph.json) gets one tree of all those sites together.  With a
     data-focus attribute naming one of those sites, that tree has a Show menu, and by default it
     holds only that site's divs and what they use, directly or through a chain.
     These have hundreds of nodes, so their boxes carry no text: the kind and title show as hovertext.
     The two large trees have a Layout menu (radial, the default, or layered) and a Group-by menu:
     module and page (when the site's graph lists its modules, its sidebar sections), page or none
     for one site's tree, and site or none for the tree of all sites.
     They also have a Curvature slider, from straight arrows (0) to the old bend (1), at 0.3 by default.
   In every graph, hovering over a box or dot, clicking or tapping it, or tabbing to it outlines its
   ancestors (what it uses, directly or through a chain) in solid blue and its descendants (what uses
   it) in dashed orange, and fades the rest.  A click keeps the outline on; a double-click opens the
   node's definition (highlight()). */
(function () {
  "use strict";
  var DEPTH = 2, NS = "http://www.w3.org/2000/svg";
  /* How far arrows bend, from 0 (straight) to 1 (the bend of earlier versions).  The two large trees
     have a Curvature slider that sets it while they redraw; every other graph uses the default. */
  var BEND_DEFAULT = 0.3, bend = BEND_DEFAULT;
  /* A per-div graph is small, so each box carries its clipped title.  A site-wide or cross-site
     tree has hundreds of nodes, so its boxes carry no text, which keeps the structure compact. */
  var LABELED = { W: 200, H: 34, GX: 16, GY: 36, PER_ROW: 4 };
  var COMPACT = { W: 16, H: 16, GX: 4, GY: 22, PER_ROW: 80 };
  /* The div colors of the notes (custom-callout in _quarto-website.yml); a theorem shares a lemma's blue. */
  var COLOR = { def: "#1B5E20", thm: "#1565C0", lem: "#1565C0", cor: "#00838F", prp: "#827717" };
  var NAME = { def: "Definition", thm: "Theorem", lem: "Lemma", cor: "Corollary", prp: "Proposition" };
  var UNAVAILABLE = "The dependency graph could not be shown. Reload the page to try again.";
  var EMPTY = "This dependency graph has no definitions or results yet.";
  var script = document.currentScript;
  var base = script ? script.src.replace(/[^/]*$/, "") : "";
  var page = location.pathname.split("/").pop().replace(/\.html$/, "") || "index";

  function el(tag, attrs, parent) {
    var e = document.createElementNS(NS, tag);
    for (var k in attrs) e.setAttribute(k, attrs[k]);
    if (parent) parent.appendChild(e);
    return e;
  }
  function href(n, g) {
    if (n.site !== g.site && g.bases && g.bases[n.site]) return g.bases[n.site] + n.page + ".html#" + n.div;
    if (n.url) return n.url;
    if (n.site !== g.site) return null;  // a site whose graph has no base yet: no link beats a broken one
    return pageHref(n.page, g) + "#" + n.div;
  }
  /* A page of this site: "" when it is the page being read, else its URL.  The graph's "pages" is
     the pages' folder relative to the JSON, which sits beside this script, so the link is right
     wherever the page showing the graph sits (mcs#390).  A graph from before "pages" existed
     keeps the old link, relative to the page being read. */
  function pageHref(p, g) {
    if (typeof g.pages !== "string") return p === page ? "" : p + ".html";
    var u = new URL(g.pages + p + ".html", base || location.href);
    var here = location.pathname.replace(/\.html$/, "").replace(/\/$/, "/index");
    return u.pathname.replace(/\.html$/, "") === here ? "" : u.href;
  }
  function clip(s) { return s.length > 30 ? s.slice(0, 29) + "…" : s; }
  function tip(n, g) {
    return (NAME[n.kind] || n.kind) + ": " + n.title +
      (n.site !== g.site ? " (" + n.site + ")" : n.external ? " (another site)" : "");
  }

  /* Draw `levels` (top to bottom; arrays of nodes) with `edges` ([prereq, dependent] key pairs).
     A level wider than PER_ROW wraps onto further rows.  `compact` draws unlabeled boxes. */
  function draw(levels, edges, focus, g, compact) {
    var D = compact ? COMPACT : LABELED, W = D.W, H = D.H, GX = D.GX, GY = D.GY, PER_ROW = D.PER_ROW;
    var rows = [];
    levels.forEach(function (l) {
      for (var i = 0; i < l.length; i += PER_ROW) rows.push(l.slice(i, i + PER_ROW));
    });
    var cols = Math.max.apply(null, rows.map(function (r) { return r.length; }));
    var w = cols * (W + GX) - GX, h = rows.length * (H + GY) - GY;
    var uid = "dg-arrow-" + (draw.n = (draw.n || 0) + 1);
    /* A group, not an image, in every layout: ARIA lets a browser hide what is inside role="img",
       and the boxes are links (gha#3212). */
    var svg = el("svg", { viewBox: "0 0 " + w + " " + h, width: w, role: "group",
      "aria-label": "Prerequisites above, postrequisites below" }), pos = {};
    marker(svg, uid, compact);
    rows.forEach(function (r, i) {
      var off = (w - (r.length * (W + GX) - GX)) / 2;
      r.forEach(function (n, j) { pos[n.id] = { x: off + j * (W + GX), y: i * (H + GY) }; });
    });
    edges.forEach(function (e) { arc(svg, pos[e[0]], pos[e[1]], D, uid, compact ? 0.5 : 1, compact, e); });
    rows.forEach(function (r) {
      r.forEach(function (n) { box(svg, n, pos[n.id], D, g, compact, focus); });
    });
    return highlight(svg, edges);
  }

  function marker(svg, uid, compact) {
    var mk = el("marker", { id: uid, viewBox: "0 0 10 10", refX: 9, refY: 5, markerWidth: compact ? 4 : 6,
      markerHeight: compact ? 4 : 6, orient: "auto-start-reverse" }, el("defs", {}, svg));
    el("path", { d: "M0 0L10 5L0 10z", fill: "#888" }, mk);
  }

  /* An arrow from the bottom of box `a` (what is used) to the top of box `b` (what uses it). */
  function arc(svg, a, b, D, uid, opacity, compact, e) {
    if (!a || !b) return;
    var x1 = a.x + D.W / 2, y1 = a.y + D.H, x2 = b.x + D.W / 2, y2 = b.y, my = (y1 + y2) / 2;
    /* At bend 1 the control points sit at mid-height straight below and above the ends (an S-curve);
       at bend 0 they sit a third and two thirds of the way along the line, which draws it straight.
       In between, each coordinate moves linearly from the one to the other. */
    var s = 1 - bend, dx = x2 - x1, dy = y2 - y1;
    var cx1 = x1 + s * dx / 3, cy1 = my + s * (y1 + dy / 3 - my);
    var cx2 = x2 - s * dx / 3, cy2 = my + s * (y2 - dy / 3 - my);
    edgeKeys(el("path", { d: "M" + x1 + " " + y1 + "C" + cx1 + " " + cy1 + " " + cx2 + " " + cy2 + " " + x2 + " " + y2,
      fill: "none", stroke: "#888", "stroke-width": compact ? 0.6 : 1.2, "stroke-opacity": opacity,
      "marker-end": "url(#" + uid + ")" }, svg), e);
  }

  function box(svg, n, p, D, g, compact, focus) {
    var h = href(n, g);
    var a = node(el("a", h === null ? {} : { href: h }, svg), n);
    var attrs = { x: p.x, y: p.y, width: D.W, height: D.H, rx: compact ? 3 : 6, fill: COLOR[n.kind] || "#555",
      stroke: n.id === focus ? "#000" : "#fff", "stroke-width": n.id === focus ? 3 : 1 };
    if (n.external) attrs["stroke-dasharray"] = "4 2";
    el("rect", attrs, a);
    var label = tip(n, g);
    el("title", {}, a).textContent = label;
    a.setAttribute("aria-label", label);
    if (!compact) {
      var t = el("text", { x: p.x + 8, y: p.y + D.H / 2 + 4, "font-size": 12, fill: "#fff" }, a);
      t.textContent = clip(n.title);
    }
  }

  /* The groups a large tree can be split into, as bands (the outer groups) of leaves (the
     inner groups), each leaf holding the keys of its divs, all in reading order:
     - "module": one band per module of the graph's "modules" list (sidebar sections), one leaf
       per page; a page in no module goes in a last "Other pages" band;
     - "page": one band holding one leaf per page, in the same order;
     - "repo": one band per site, in the order the page lists the sites, one leaf each;
     - "none": one band with one leaf. */
  function hierarchy(mode, keys, nodes, g) {
    var byPage = {}, bySite = {}, listed = {}, order = [];
    keys.forEach(function (k) {
      var n = nodes[k], pk = n.site + "/" + n.page;
      if (!byPage[pk]) order.push(pk);
      (byPage[pk] = byPage[pk] || []).push(k);
      if (!bySite[n.site]) bySite[n.site] = [];
      bySite[n.site].push(k);
    });
    function leaf(pk, title) {
      var parts = pk.split("/"), p = parts[1];
      return { id: pk, title: title || p, keys: byPage[pk],
        href: parts[0] === g.site ? (pageHref(p, g) || "#") : null };
    }
    if (mode === "none") return [{ title: "", leaves: [{ id: "all", title: "", keys: keys.slice() }] }];
    if (mode === "repo") {
      return (g.siteOrder || Object.keys(bySite)).filter(function (s) { return bySite[s]; }).map(function (s) {
        return { title: s, leaves: [{ id: s, title: s, keys: bySite[s], href: g.bases && g.bases[s] ? g.bases[s] : null }] };
      });
    }
    var bands = (g.modules || []).map(function (m) {
      return { title: m.title, leaves: m.pages.map(function (p) {
        var pk = g.site + "/" + p.page;
        listed[pk] = 1;
        return byPage[pk] ? leaf(pk, p.title) : null;
      }).filter(Boolean) };
    });
    var other = order.filter(function (pk) { return !listed[pk]; }).sort();
    if (other.length) bands.push({ title: "Other pages", leaves: other.map(function (pk) { return leaf(pk); }) });
    bands = bands.filter(function (b) { return b.leaves.length; });
    if (mode === "page") return [{ title: "All pages", leaves: [].concat.apply([], bands.map(function (b) { return b.leaves; })) }];
    return bands;
  }

  /* Layered and grouped: one framed band per outer group, holding one framed, labeled cluster per
     inner group.  Inside a cluster, a div sits one row below the lowest div of that cluster it uses.
     Arrows between clusters are drawn fainter than arrows within one. */
  var GROUP = { PAGE_ROW: 12, GY: 12, PAD: 6, LABEL: 15, GAP: 10, HEAD: 22, MAXW: 1000, MINW: 150 };
  function drawClusters(bands, nodes, uses, edges, g) {
    var D = COMPACT, P = GROUP;
    /* Size each cluster from its own rows. */
    bands.forEach(function (b) {
      b.leaves.forEach(function (c) {
        /* A big cluster (a whole site) gets wider rows, up to the full width. */
        var per = Math.min(Math.floor((P.MAXW - 4 * P.PAD) / (D.W + D.GX)),
          Math.max(P.PAGE_ROW, Math.ceil(2 * Math.sqrt(c.keys.length))));
        c.rows = [];
        layers(c.keys, nodes, uses).forEach(function (l) {
          for (var i = 0; i < l.length; i += per) c.rows.push(l.slice(i, i + per));
        });
        var cols = Math.max.apply(null, c.rows.map(function (r) { return r.length; }));
        c.inner = cols * (D.W + D.GX) - D.GX;
        c.w = Math.max(c.inner + 2 * P.PAD, P.MINW);
        c.h = P.LABEL + c.rows.length * (D.H + P.GY) - P.GY + 2 * P.PAD;
      });
    });
    /* Flow the clusters of each band left to right, wrapping at MAXW. */
    var width = 0, y = 0;
    bands.forEach(function (b) {
      var top = y, x = P.PAD, lineH = 0, rowTop = top + P.HEAD;
      b.leaves.forEach(function (c) {
        if (x > P.PAD && x + c.w > P.MAXW - P.PAD) { x = P.PAD; rowTop += lineH + P.GAP; lineH = 0; }
        c.x = x; c.y = rowTop;
        x += c.w + P.GAP;
        lineH = Math.max(lineH, c.h);
        width = Math.max(width, c.x + c.w + P.PAD);
      });
      b.y = top; b.h = rowTop + lineH + P.PAD - top;
      y = b.y + b.h + P.GAP;
    });
    var h = y - P.GAP;
    var uid = "dg-arrow-" + (draw.n = (draw.n || 0) + 1);
    var svg = el("svg", { viewBox: "0 0 " + width + " " + h, width: width, role: "group",
      "aria-label": "Definitions and results in groups; prerequisites above, postrequisites below" });
    marker(svg, uid, true);
    var pos = {}, leafOf = {};
    bands.forEach(function (b) {
      el("rect", { x: 0.5, y: b.y + 0.5, width: width - 1, height: b.h - 1, rx: 6, fill: "none",
        stroke: "#888", "stroke-opacity": 0.6 }, svg);
      var head = el("text", { x: P.PAD, y: b.y + 15, "font-size": 13, "font-weight": "bold", fill: "currentColor" }, svg);
      head.textContent = b.title;
      b.leaves.forEach(function (c) {
        el("rect", { x: c.x, y: c.y, width: c.w, height: c.h, rx: 4, fill: "#888", "fill-opacity": 0.08,
          stroke: "#888", "stroke-opacity": 0.4 }, svg);
        var link = el("a", c.href ? { href: c.href } : {}, svg);
        var max = Math.floor((c.w - 2 * P.PAD) / 5.6);
        var t = el("text", { x: c.x + P.PAD, y: c.y + P.PAD + 9, "font-size": 10, fill: "currentColor" }, link);
        t.textContent = clipTo(c.title, max);
        el("title", {}, link).textContent = c.title;
        var off = c.x + (c.w - c.inner) / 2;
        c.rows.forEach(function (r, i) {
          r.forEach(function (n, j) {
            pos[n.id] = { x: off + j * (D.W + D.GX), y: c.y + P.PAD + P.LABEL + i * (D.H + P.GY) };
            leafOf[n.id] = c.id;
          });
        });
      });
    });
    edges.forEach(function (e) {
      arc(svg, pos[e[0]], pos[e[1]], D, uid, leafOf[e[0]] === leafOf[e[1]] ? 0.6 : 0.2, true, e);
    });
    Object.keys(pos).forEach(function (k) { box(svg, nodes[k], pos[k], D, g, true, null); });
    return highlight(svg, edges);
  }

  function clipTo(s, max) { return s.length > max ? s.slice(0, Math.max(1, max - 1)) + "…" : s; }

  /* Rings: sort groups into rings, inside out.  Group v uses group u when a div of v uses a div of
     u.  Groups that use each other in a cycle (a strongly connected component) share a ring, since
     no order puts one inside the other.  A component that uses no other goes on the first ring, and
     every other on the ring past the farthest one it uses, so a group sits outside every group it
     uses, and the groups of one ring never use each other.  Each ring keeps its groups in reading
     order. */
  function ringTiers(groups, edges) {
    var gi = {}, n = groups.length, adj = [];
    groups.forEach(function (b, i) {
      adj.push({});
      b.leaves.forEach(function (c) { c.keys.forEach(function (k) { gi[k] = i; }); });
    });
    edges.forEach(function (e) {  // e[1] uses e[0]
      var u = gi[e[0]], v = gi[e[1]];
      if (u !== undefined && v !== undefined && u !== v) adj[v][u] = 1;
    });
    var count = 0, idx = [], low = [], on = [], stack = [], comp = [], nc = 0;
    function visit(v) {  // Tarjan's algorithm
      idx[v] = low[v] = count++;
      stack.push(v);
      on[v] = true;
      Object.keys(adj[v]).forEach(function (key) {
        var w = +key;
        if (idx[w] === undefined) { visit(w); low[v] = Math.min(low[v], low[w]); }
        else if (on[w]) low[v] = Math.min(low[v], idx[w]);
      });
      if (low[v] === idx[v]) {
        var w;
        do { w = stack.pop(); on[w] = false; comp[w] = nc; } while (w !== v);
        nc++;
      }
    }
    for (var v = 0; v < n; v++) if (idx[v] === undefined) visit(v);
    var depth = [];
    function ring(c) {
      if (depth[c] !== undefined) return depth[c];
      var d = 0;
      for (var i = 0; i < n; i++) {
        if (comp[i] !== c) continue;
        Object.keys(adj[i]).forEach(function (key) {
          var cw = comp[+key];
          if (cw !== c) d = Math.max(d, ring(cw) + 1);
        });
      }
      return (depth[c] = d);
    }
    var tiers = [];
    groups.forEach(function (b, i) {
      var d = ring(comp[i]);
      (tiers[d] = tiers[d] || []).push(b);
    });
    return tiers.filter(Boolean);
  }

  /* Radial: the divs with the most descendants (divs that use them, directly or through others)
     at the center, drawn biggest, and those with fewer toward the rim, drawn smaller, in bands on a
     doubling scale of descendants.  Each outer group is a wedge, each inner group a sub-wedge of it,
     with angles in proportion to their numbers of divs, in reading order clockwise from the top.
     A band that does not fit on one ring spills onto further rings.
     Wedges are labeled at the rim (inner groups when there is only one outer group); hover a
     shaded sub-wedge for its name.  Arrows run from what is used to what uses it, bent toward the
     center, fainter between sub-wedges than within one.
     With `ringMode`, the rings layout: each group sits on a ring outside every group it uses
     (ringTiers), and the groups that share a ring split it into arcs, sized and ordered as the
     wedges are.  Inside a ring a div sits one step past every div of that ring it uses, so every
     div still sits inside each div that uses it; dots are sized as above. */
  var RADIAL = { R: 3, RBIG: 11, R0: 30, LEVEL: 10, TIER: 26, GAP: 0.03, MARGIN: 190 };
  function drawRadial(bands, nodes, edges, g, ringMode) {
    var P = RADIAL, TAU = 2 * Math.PI, leaves = [], leafOf = {}, groups = bands;
    if (ringMode && bands.length === 1 && bands[0].leaves.length > 1) {  // one outer group: its inner groups get the rings
      groups = bands[0].leaves.map(function (c) { return { title: c.title, href: c.href, leaves: [c] }; });
    }
    var tiers = ringMode ? ringTiers(groups, edges) : [groups];
    tiers.forEach(function (tier, ti) {
      var total = 0, a = 0;
      tier.forEach(function (b) { b.leaves.forEach(function (c) { total += c.keys.length; }); });
      var gaps = tier.length > 1 ? tier.length * P.GAP : 0;
      tier.forEach(function (b) {
        b.a0 = a;
        b.leaves.forEach(function (c) {
          c.a0 = a;
          a += (TAU - gaps) * c.keys.length / total;
          c.a1 = a;
          c.tier = ti;
          c.keys.forEach(function (k) { leafOf[k] = c; });
          leaves.push(c);
        });
        b.a1 = a;
        if (tier.length > 1) a += P.GAP;
      });
    });
    /* Descendants: the divs that use a div, directly or through others, within this tree.
       A div has more descendants than any div that uses it, so ordering by them still puts
       every div inside each div that uses it. */
    var users = {}, desc = {}, keys = Object.keys(leafOf);
    edges.forEach(function (e) { (users[e[0]] = users[e[0]] || []).push(e[1]); });
    keys.forEach(function (k) {
      var seen = {}, stack = [k], n = 0;
      seen[k] = 1;
      while (stack.length) {
        (users[stack.pop()] || []).forEach(function (u) {
          if (!seen[u]) { seen[u] = 1; n++; stack.push(u); }
        });
      }
      desc[k] = n;
    });
    /* Dot radius grows with the logarithm of the number of descendants, from P.R to P.RBIG. */
    var dMax = Math.max.apply(null, keys.map(function (k) { return desc[k]; }).concat([1]));
    function size(k) { return P.R + (P.RBIG - P.R) * Math.log(1 + desc[k]) / Math.log(1 + dMax); }
    /* Bands of descendants on a doubling scale (0, 1, 2-3, 4-7, ...), the most at the center. */
    function bin(k) { return desc[k] ? Math.floor(Math.log(desc[k]) / Math.LN2 + 1e-9) + 1 : 0; }
    var topBin = bin(keys.reduce(function (a, k) { return desc[k] > desc[a] ? k : a; }, keys[0]));
    /* Two divs of one band can sit in different wedges, so split each band into steps, a div one
       step past every div of its band that it uses, and start each step past the last one's rings.
       Then every div sits inside each div that uses it, across wedges too. */
    var usesOf = {}, steps = [];
    edges.forEach(function (e) { (usesOf[e[1]] = usesOf[e[1]] || []).push(e[0]); });
    /* Rings layout with groups: each ring holds one band, split into steps by use within the ring,
       which keeps each ring as thin as its longest chain of use allows. */
    var oneBand = ringMode && tiers.length > 1;
    tiers.forEach(function (tier, ti) {  // ring by ring, inside out; the radial layout has one
      var levels = [];
      for (var b0 = topBin; b0 >= 0; b0--) levels.push([]);
      keys.forEach(function (k) { if (leafOf[k].tier === ti) levels[oneBand ? 0 : topBin - bin(k)].push(k); });
      levels.filter(function (l) { return l.length; }).forEach(function (l, li) {
        layers(l, nodes, usesOf).forEach(function (st, j) {
          steps.push({ keys: st.map(function (n) { return n.id; }), first: !j, tier: ti, tierFirst: !li && !j });
        });
      });
    });
    /* Place each band's divs, wedge by wedge, on as many rings as they need: each wedge fills its
       own rings from the band's first ring outward, at least one div a ring, the divs with more
       descendants first, so a narrow wedge stacks its divs instead of holding the whole band back.
       The spacing follows the band's biggest dot. */
    var pos = {}, rings = [], top = P.R0, base = P.R0, prev = 0, placed = [], span = [];
    function hits(t, r, s) {
      return placed.some(function (q) {
        var dx = r * Math.sin(t) - q.r * Math.sin(q.t), dy = r * Math.cos(t) - q.r * Math.cos(q.t);
        return dx * dx + dy * dy < (s + q.s + 2) * (s + q.s + 2);
      });
    }
    steps.forEach(function (st, i) {
      var l = st.keys, big = Math.max.apply(null, l.map(size)), sp = 2 * big + 3;
      placed = [];  // steps are far enough apart that only dots of the same step can meet
      if (i) base = top + prev + big + (st.tierFirst ? P.TIER : st.first ? P.LEVEL : 3);
      if (st.first) rings.push(base);
      if (st.tierFirst) span[st.tier] = { r0: base - big };
      leaves.forEach(function (c) {
        var todo = l.filter(function (k) { return leafOf[k] === c; }).sort(function (x, y) {
          return desc[y] - desc[x] || (x < y ? -1 : x > y ? 1 : 0);
        });
        var r = base;
        while (todo.length) {
          var n = Math.max(1, Math.floor(r * (c.a1 - c.a0) / sp)), take = todo.slice(0, n);
          var at = take.map(function (k, j) { return { k: k, t: c.a0 + (j + 0.5) * (c.a1 - c.a0) / take.length }; });
          /* Near the center a narrow wedge can put its dot against a neighbor's: move out a ring. */
          if (r < base + 20 * sp && at.some(function (q) { return hits(q.t, r, size(q.k)); })) { r += sp; continue; }
          todo.splice(0, n);
          at.forEach(function (q) { pos[q.k] = { t: q.t, r: r }; placed.push({ t: q.t, r: r, s: size(q.k) }); });
          top = Math.max(top, r);
          r += sp;
        }
      });
      prev = big;
      span[st.tier].r1 = top + big;
    });
    var rMax = top + prev + 4, half = rMax + P.MARGIN;
    /* Each ring's radial extent, its edges halfway across the gaps between rings. */
    function lo(ti) { return ti ? (span[ti - 1].r1 + span[ti].r0) / 2 : P.R0 / 2; }
    function hi(ti) { return ti < tiers.length - 1 ? lo(ti + 1) : rMax; }
    function xy(t, rr) { return { x: half + rr * Math.sin(t), y: half - rr * Math.cos(t) }; }
    function sector(t0, t1, r0, r1) {
      var p0 = xy(t0, r1), p1 = xy(t1, r1), p2 = xy(t1, r0), p3 = xy(t0, r0), big = t1 - t0 > Math.PI ? 1 : 0;
      if (t1 - t0 >= TAU - 1e-9) {  // a whole ring: two half arcs
        var m = xy(t0 + Math.PI, r1), n = xy(t0 + Math.PI, r0);
        return "M" + p0.x + " " + p0.y + "A" + r1 + " " + r1 + " 0 1 1 " + m.x + " " + m.y +
          "A" + r1 + " " + r1 + " 0 1 1 " + p0.x + " " + p0.y + "Z" +
          // the inner circle, drawn the other way round, so the nonzero fill leaves a hole
          "M" + p3.x + " " + p3.y + "A" + r0 + " " + r0 + " 0 1 0 " + n.x + " " + n.y +
          "A" + r0 + " " + r0 + " 0 1 0 " + p3.x + " " + p3.y + "Z";
      }
      return "M" + p0.x + " " + p0.y + "A" + r1 + " " + r1 + " 0 " + big + " 1 " + p1.x + " " + p1.y +
        "L" + p2.x + " " + p2.y + "A" + r0 + " " + r0 + " 0 " + big + " 0 " + p3.x + " " + p3.y + "Z";
    }
    var uid = "dg-arrow-" + (draw.n = (draw.n || 0) + 1);
    var svg = el("svg", { viewBox: "0 0 " + 2 * half + " " + 2 * half, width: 2 * half, role: "group",
      "aria-label": ringMode && groups.length > 1 ?
        "Definitions and results in rings by group, each group outside the groups it uses, the ones most others build on nearest the center of their ring and biggest" :
        "Definitions and results on rings, the ones most others build on at the center and biggest, in wedges by group" });
    marker(svg, uid, true);
    /* Level rings, faint, under everything. */
    rings.forEach(function (rr) {
      el("circle", { cx: half, cy: half, r: rr, fill: "none", stroke: "#888", "stroke-opacity": 0.15,
        "stroke-dasharray": "2 3" }, svg);
    });
    /* Ring boundaries (rings layout). */
    tiers.forEach(function (tier, ti) {
      if (!ti) return;
      el("circle", { cx: half, cy: half, r: lo(ti), fill: "none", stroke: "#888", "stroke-opacity": 0.6 }, svg);
    });
    /* Sub-wedges, shaded alternately, each linked to its page and named on hover. */
    leaves.forEach(function (c, i) {
      if (leaves.length === 1) return;
      var link = el("a", c.href ? { href: c.href } : {}, svg);
      el("path", { d: sector(c.a0, c.a1, lo(c.tier), hi(c.tier)), fill: "#888", "fill-opacity": i % 2 ? 0.1 : 0.04,
        stroke: "none" }, link);
      el("title", {}, link).textContent = c.title;
    });
    /* Wedge boundaries, and labels at the rim. */
    var labelled = ringMode ? [] : bands.length > 1 ? bands : bands[0].leaves.length > 1 ? bands[0].leaves : [];
    tiers.forEach(function (tier, ti) {
      if (tier.length < 2) return;
      tier.forEach(function (b) {
        [b.a0, b.a1].forEach(function (t) {
          var p0 = xy(t, lo(ti)), p1 = xy(t, ringMode ? hi(ti) : rMax + 6);
          el("line", { x1: p0.x, y1: p0.y, x2: p1.x, y2: p1.y, stroke: "#888", "stroke-opacity": 0.6 }, svg);
        });
      });
    });
    /* Rings layout: each group named in the gap just outside its ring's dots, at the middle of its arc
       (at the top for a whole ring), along the ring and upright.  The 11px text sits on r1 + 6, so it
       starts just past the ring's dots; it is cut so that both ends stay inside its arc and its outer
       corners (straight text bows outward) stay 2px short of the next ring's dots, at r1 + TIER. */
    if (ringMode && groups.length > 1) {
      tiers.forEach(function (tier, ti) {
        tier.forEach(function (b) {
          var t = tier.length > 1 ? (b.a0 + b.a1) / 2 : 0, r1 = span[ti].r1, r = r1 + 6, p = xy(t, r);
          var d = tier.length > 1 ? (b.a1 - b.a0) / 2 : Math.PI;
          var w = Math.sqrt(Math.pow(r1 + P.TIER - 2, 2) - Math.pow(r + 5.5, 2));  // half width
          if (d < Math.PI / 2) w = Math.min(w, r * Math.tan(d) - 4);
          var fit = Math.min(28, Math.floor(2 * w / (11 * 0.65)));
          if (fit < 4) return;  // too short an arc to name; its shading still names it on hover
          var deg = t * 180 / Math.PI, flip = Math.cos(t) < 0;  // keep text upright on the lower half
          var link = el("a", b.href ? { href: b.href } : {}, svg);
          var text = el("text", { x: p.x, y: p.y, "font-size": 11, "font-weight": "bold", fill: "currentColor",
            "dominant-baseline": "middle", "text-anchor": "middle",
            transform: "rotate(" + (flip ? deg + 180 : deg) + " " + p.x + " " + p.y + ")" }, link);
          text.textContent = clipTo(b.title, fit);
          el("title", {}, link).textContent = b.title;
        });
      });
    }
    labelled.forEach(function (b) {
      var t = (b.a0 + b.a1) / 2, deg = t * 180 / Math.PI - 90, p = xy(t, rMax + 10);
      var flip = Math.sin(t) < 0;  // keep text upright on the left half
      var link = el("a", b.href ? { href: b.href } : {}, svg);
      var text = el("text", { x: p.x, y: p.y, "font-size": bands.length > 1 ? 12 : 10,
        "font-weight": bands.length > 1 ? "bold" : "normal", fill: "currentColor", "dominant-baseline": "middle",
        "text-anchor": flip ? "end" : "start",
        transform: "rotate(" + (flip ? deg + 180 : deg) + " " + p.x + " " + p.y + ")" }, link);
      text.textContent = clipTo(b.title, 28);
      el("title", {}, link).textContent = b.title;
    });
    /* Arrows, bent toward the center, stopping at the edge of the target dot. */
    edges.forEach(function (e) {
      var s = pos[e[0]], d = pos[e[1]];
      if (!s || !d) return;
      var p0 = xy(s.t, s.r), p1 = xy(d.t, d.r), mid = { x: (p0.x + p1.x) / 2, y: (p0.y + p1.y) / 2 };
      /* The control point is the chord's midpoint pulled toward the center: by 45% at bend 1, not at all at 0. */
      var k = 1 - 0.45 * bend, c = { x: half + (mid.x - half) * k, y: half + (mid.y - half) * k };
      var dx = p1.x - c.x, dy = p1.y - c.y, len = Math.sqrt(dx * dx + dy * dy) || 1;
      var gap = size(e[1]) + 1, end = { x: p1.x - dx / len * gap, y: p1.y - dy / len * gap };
      edgeKeys(el("path", { d: "M" + p0.x + " " + p0.y + "Q" + c.x + " " + c.y + " " + end.x + " " + end.y,
        fill: "none", stroke: "#888", "stroke-width": 0.6,
        "stroke-opacity": leafOf[e[0]] === leafOf[e[1]] ? 0.5 : 0.15, "marker-end": "url(#" + uid + ")" }, svg), e);
    });
    /* Dots, colored by kind, named on hover, linked to their div. */
    Object.keys(pos).forEach(function (k) {
      var n = nodes[k], p = xy(pos[k].t, pos[k].r), h = href(n, g);
      var link = node(el("a", h === null ? {} : { href: h }, svg), n);
      var attrs = { cx: p.x, cy: p.y, r: size(k), fill: COLOR[n.kind] || "#555", stroke: "#fff", "stroke-width": 1 };
      if (n.external) attrs["stroke-dasharray"] = "2 1";
      el("circle", attrs, link);
      var label = tip(n, g), where = leafOf[k].title;
      if (where && leaves.length > 1 && label.indexOf("(" + where + ")") < 0) label += " [" + where + "]";
      label += "; used by " + desc[k] + ", directly or through a chain";
      el("title", {}, link).textContent = label;
      link.setAttribute("aria-label", label);
    });
    return highlight(svg, edges);
  }

  /* Highlighting.  node() and edgeKeys() tag what draw(), drawClusters() and drawRadial() make,
     and highlight() makes a finished graph respond.  Hovering over a node, or focusing it with
     the keyboard, outlines its ancestors (what it uses, directly or through a chain) in solid
     blue and its descendants (what uses it) in dashed orange, colors the arrows of those chains
     to match, and fades everything else.  The colors are the Okabe-Ito sky blue and orange, which
     colorblind readers tell apart and which stand out against the dark fills, and the line
     styles differ too.  `edges` are the drawn [used, user] pairs.
     With a mouse or pen, a click pins a node's highlight, a click on the pinned node or off the
     nodes clears it, and a double-click follows the node's link.  A click with a modifier key and
     a middle-click are left to the browser, so they still open the link in a new tab.
     While a node is pinned, hovering changes nothing, so a chain can be traced across the tree;
     tabbing to a node still highlights that node, and the pin shows again when focus leaves.
     On a touch screen the first tap on a node pins it, a second tap follows its link, and a tap off
     the nodes clears the pin.
     directBox() makes a checkbox that stops the outline one arrow away from the node, at what it
     uses directly and what uses it directly.  Every graph on the page follows that one setting. */
  var HL_CSS =
    ".dg-node{cursor:pointer}" +
    ".dg-hl .dg-node,.dg-hl .dg-edge{opacity:0.15}" +
    ".dg-hl .dg-node.dg-on,.dg-hl .dg-node.dg-anc,.dg-hl .dg-node.dg-desc{opacity:1}" +
    ".dg-hl .dg-edge.dg-anc,.dg-hl .dg-edge.dg-desc{opacity:1;stroke-opacity:0.9;stroke-width:1.5px}" +
    ".dg-hl .dg-edge.dg-anc{stroke:#56B4E9}.dg-hl .dg-edge.dg-desc{stroke:#E69F00}" +
    ".dg-hl .dg-on>rect,.dg-hl .dg-on>circle{stroke:currentColor;stroke-width:3px;stroke-dasharray:none}" +
    ".dg-hl .dg-anc>rect,.dg-hl .dg-anc>circle{stroke:#56B4E9;stroke-width:3px;stroke-dasharray:none}" +
    ".dg-hl .dg-desc>rect,.dg-hl .dg-desc>circle{stroke:#E69F00;stroke-width:3px;stroke-dasharray:4 2}";
  function node(a, n) {
    a.setAttribute("class", "dg-node");
    a.setAttribute("data-k", n.id);
    if (!a.hasAttribute("href")) a.setAttribute("tabindex", "0");  // a node with no link is still reachable by keyboard
    return a;
  }
  function edgeKeys(p, e) {
    p.setAttribute("class", "dg-edge");
    p.setAttribute("data-from", e[0]);
    p.setAttribute("data-to", e[1]);
  }
  /* Every key reachable from `k` through `adj`, not counting `k` itself. */
  function reach(adj, k) {
    var seen = {}, stack = [k];
    while (stack.length) {
      (adj[stack.pop()] || []).forEach(function (w) { if (!seen[w] && w !== k) { seen[w] = 1; stack.push(w); } });
    }
    return seen;
  }
  /* The keys one step from `k` through `adj`, not counting `k` itself. */
  function near(adj, k) {
    var seen = {};
    (adj[k] || []).forEach(function (w) { if (w !== k) seen[w] = 1; });
    return seen;
  }
  var direct = false;  // whether outlines stop one arrow away
  var DIRECT_LABEL = "Only direct parents and children";
  function directBox() {
    var lab = document.createElement("label"), input = document.createElement("input");
    lab.style.cssText = "margin-right:1.2em;font-size:0.9em";
    input.type = "checkbox";
    input.className = "dg-direct";
    input.checked = direct;
    input.style.cssText = "margin-right:0.4em;vertical-align:middle";
    input.addEventListener("change", function () {
      direct = input.checked;
      Array.prototype.forEach.call(document.querySelectorAll("input.dg-direct"), function (x) { x.checked = direct; });
      Array.prototype.forEach.call(document.querySelectorAll("svg"), function (x) { if (x.dgRefresh) x.dgRefresh(); });
    });
    lab.appendChild(input);
    lab.appendChild(document.createTextNode(DIRECT_LABEL));
    return lab;
  }
  function highlight(svg, edges) {
    if (!document.getElementById("dg-hl-css")) {
      var css = document.createElement("style");
      css.id = "dg-hl-css";
      css.textContent = HL_CSS;
      document.head.appendChild(css);
    }
    var up = {}, down = {};
    edges.forEach(function (e) {
      (up[e[1]] = up[e[1]] || []).push(e[0]);
      (down[e[0]] = down[e[0]] || []).push(e[1]);
    });
    var dots = svg.querySelectorAll(".dg-node"), lines = svg.querySelectorAll(".dg-edge");
    var shown = null, hovered = null, focused = null, pinned = null, touch = false;
    function mark(x, cls) {
      x.classList.remove("dg-on", "dg-anc", "dg-desc");
      if (cls) x.classList.add(cls);
    }
    function show(k) {
      if (k === shown) return;
      shown = k;
      svg.classList.toggle("dg-hl", k !== null);
      var step = direct ? near : reach;
      var above = k === null ? {} : step(up, k), below = k === null ? {} : step(down, k);
      Array.prototype.forEach.call(dots, function (a) {
        var x = a.getAttribute("data-k");
        mark(a, k === null ? null : x === k ? "dg-on" : above[x] ? "dg-anc" : below[x] ? "dg-desc" : null);
      });
      /* An arrow is on a chain into `k` when both its ends are `k` or ancestors, and on a chain
         out of `k` when both are `k` or descendants.  With `direct`, one end must be `k`. */
      Array.prototype.forEach.call(lines, function (p) {
        var f = p.getAttribute("data-from"), t = p.getAttribute("data-to");
        mark(p, k === null || (direct && f !== k && t !== k) ? null : above[f] && (t === k || above[t]) ? "dg-anc" : below[t] && (f === k || below[f]) ? "dg-desc" : null);
      });
    }
    function update() {
      if (pinned !== null) show(focused !== null ? focused : pinned);
      else show(hovered !== null ? hovered : focused);
    }
    svg.dgRefresh = function () { shown = null; update(); };  // the setting changed: outline again
    function nodeOf(ev) { return ev.target && ev.target.closest ? ev.target.closest(".dg-node") : null; }
    function key(ev) {
      var a = nodeOf(ev);
      return a ? a.getAttribute("data-k") : null;
    }
    function modified(ev) { return ev.ctrlKey || ev.metaKey || ev.shiftKey || ev.altKey; }
    svg.addEventListener("pointerover", function (ev) {
      if (ev.pointerType !== "touch") { hovered = key(ev); update(); }
    });
    svg.addEventListener("pointerleave", function () { hovered = null; update(); });
    svg.addEventListener("pointerdown", function (ev) { touch = ev.pointerType === "touch"; });
    /* Only focus that the browser would show, so from the keyboard: a click focuses a link too, and
       that must not keep a highlight on after the click that unpins it. */
    svg.addEventListener("focusin", function (ev) {
      focused = ev.target.matches(":focus-visible") ? key(ev) : null;
      update();
    });
    svg.addEventListener("focusout", function () { focused = null; update(); });
    svg.addEventListener("click", function (ev) {
      if (ev.detail === 0 || modified(ev)) return;  // Enter on a focused link, or a click to open a new tab
      var k = key(ev);
      focused = null;
      if (touch) {
        if (k !== null && k !== pinned) ev.preventDefault();  // the first tap outlines; the second follows the link
        pinned = k;
      } else if (k !== null) {
        ev.preventDefault();
        if (ev.detail > 1) return;  // the second click of a double-click, which dblclick handles
        pinned = k === pinned ? null : k;
        if (pinned === null) hovered = null;  // turn the outline off at once, with the pointer still on the node
      } else if (pinned !== null) {
        /* A shaded wedge of the radial layout links to its page, but here it is the background. */
        if (ev.target.tagName !== "text") ev.preventDefault();
        pinned = null;
      }
      update();
    });
    svg.addEventListener("dblclick", function (ev) {
      var a = nodeOf(ev);
      if (!touch && a && a.hasAttribute("href") && !modified(ev)) location.href = a.getAttribute("href");
    });
    return svg;
  }

  /* The key of the colors and the note on how to use a graph.  `box` adds the directBox() checkbox;
     a tree has its own beside its menus. */
  function legend(kinds, compact, box) {
    var p = document.createElement("p");
    p.style.cssText = "font-size:0.85em;margin:0.4em 0";
    Object.keys(NAME).filter(function (c) { return kinds[c]; }).forEach(function (c) {
      var sw = document.createElement("span");
      sw.style.cssText = "display:inline-block;width:0.9em;height:0.9em;border-radius:3px;margin:0 0.3em 0 0.9em;" +
        "vertical-align:-0.1em;background:" + COLOR[c];
      p.appendChild(sw);
      p.appendChild(document.createTextNode(NAME[c]));
    });
    var note = document.createElement("span");
    note.style.cssText = "display:block;margin-top:0.2em";
    var what = compact ? "box or dot" : "box";
    note.textContent = (compact ? "Hover over a box or dot for its name. " : "") +
      "Arrows point from what is used to what uses it. A dashed " + what + " is on another site. " +
      "Hover over a " + what + ", or tab to it, to outline what it uses, directly or through a chain, in solid blue, " +
      "and what uses it in dashed orange. Click it to keep the outline on, and click it again to turn the outline off. " +
      "Double-click it, or click it with Ctrl or Cmd held down, to open it. " +
      "On a touch screen, tap it once to outline and again to open it. " +
      "With \u201c" + DIRECT_LABEL + "\u201d checked, the outline stops one arrow away.";
    p.appendChild(note);
    if (box) p.appendChild(directBox());
    return p;
  }

  function neighbors(adj, start, depth) {
    var dist = {}, queue = [start];
    dist[start] = 0;
    while (queue.length) {
      var v = queue.shift();
      if (dist[v] >= depth) continue;
      (adj[v] || []).forEach(function (w) { if (!(w in dist)) { dist[w] = dist[v] + 1; queue.push(w); } });
    }
    return dist;
  }

  function perDiv(g, nodes, uses, usedBy) {
    Object.keys(nodes).forEach(function (k) {
      var n = nodes[k];
      if (n.site !== g.site || n.page !== page) return;
      var host = document.getElementById(n.div);
      if (!host || (!(uses[k] || []).length && !(usedBy[k] || []).length)) return;
      var pre = neighbors(uses, k, DEPTH), post = neighbors(usedBy, k, DEPTH);
      var levels = [], d;
      for (d = DEPTH; d >= 1; d--) levels.push(Object.keys(pre).filter(function (x) { return pre[x] === d; }));
      levels.push([k]);
      for (d = 1; d <= DEPTH; d++) levels.push(Object.keys(post).filter(function (x) { return post[x] === d; }));
      levels = levels.filter(function (l) { return l.length; }).map(function (l) { return l.map(function (x) { return nodes[x]; }); });
      var ids = {};
      levels.forEach(function (l) { l.forEach(function (x) { ids[x.id] = 1; }); });
      var edges = g.edges.filter(function (e) { return ids[e[0]] && ids[e[1]]; }).map(function (e) { return [e[1], e[0]]; });
      var det = document.createElement("details");
      det.className = "dependency-graph";
      var sum = document.createElement("summary");
      sum.textContent = "Dependencies (" + (Object.keys(pre).length - 1) + " prerequisites, " +
        (Object.keys(post).length - 1) + " postrequisites, up to " + DEPTH + " levels)";
      det.appendChild(sum);
      var kinds = {};
      levels.forEach(function (l) { l.forEach(function (x) { kinds[x.kind] = 1; }); });
      det.appendChild(legend(kinds, false, true));
      var drawn = false;
      det.addEventListener("toggle", function () {
        if (det.open && !drawn) { drawn = true; addDrawing(det, draw(levels, edges, k, g, false)); }
      });
      host.appendChild(det);
    });
  }

  /* Put a drawing in `det`, in a box that scrolls when the drawing is wider than the text.
     The box scrolls only if its width is limited, and a flex item is by default at least as wide
     as its content: the body of a Quarto callout with no title is one, so the drawing would widen
     the callout instead.  Let each flex item around the box shrink (gha#3057). */
  function addDrawing(det, svg) {
    var box = document.createElement("div");
    box.style.overflowX = "auto";
    box.appendChild(svg);
    det.appendChild(box);
    for (var e = det; e.parentElement; e = e.parentElement) {
      if (/flex/.test(getComputedStyle(e.parentElement).display)) e.style.minWidth = "0";
    }
  }

  /* Rows of a graph over `keys`: a div sits one row below the lowest div it uses.
     `uses` maps a key to the keys it uses; a cycle is cut where it is first entered. */
  function layers(keys, nodes, uses) {
    var inSet = {}, level = {};
    keys.forEach(function (k) { inSet[k] = 1; });
    function lv(k, seen) {
      if (k in level) return level[k];
      if (seen[k]) return 0;
      seen[k] = 1;
      var m = 0;
      (uses[k] || []).forEach(function (p) { if (inSet[p]) m = Math.max(m, lv(p, seen) + 1); });
      return (level[k] = m);
    }
    keys.forEach(function (k) { lv(k, {}); });
    var levels = [];
    keys.slice().sort().forEach(function (k) { (levels[level[k]] = levels[level[k]] || []).push(nodes[k]); });
    return levels.filter(Boolean);
  }

  function foldedGraph(host, summary, levels, edges, g, compact) {
    var kinds = {};
    levels.forEach(function (l) { l.forEach(function (x) { kinds[x.kind] = 1; }); });
    var det = document.createElement("details");
    det.className = "dependency-graph";
    var sum = document.createElement("summary");
    sum.textContent = summary;
    det.appendChild(sum);
    if (compact) det.appendChild(legend(kinds, true, true));
    var drawn = false;
    det.addEventListener("toggle", function () {
      if (det.open && !drawn) { drawn = true; addDrawing(det, draw(levels, edges, null, g, compact)); }
    });
    host.appendChild(det);
    return det;
  }

  /* Optional: an element with id "dependency-graph-page" gets a folded graph of every
     div on the page, prerequisites at the top. */
  function wholePage(g, nodes, uses) {
    var host = document.getElementById("dependency-graph-page");
    if (!host) return;
    var mine = Object.keys(nodes).filter(function (k) { return nodes[k].site === g.site && nodes[k].page === page; });
    if (!mine.length) return;
    var ids = {};
    mine.forEach(function (k) { ids[k] = 1; });
    var edges = g.edges.filter(function (e) { return ids[e[0]] && ids[e[1]]; }).map(function (e) { return [e[1], e[0]]; });
    foldedGraph(host, "Dependencies of every definition and result on this page (" + mine.length + ")",
      layers(mine, nodes, uses), edges, g, false);
  }

  /* Optional: an element with id "dependency-graph-prereqs" gets a folded graph of everything on
     other pages that this page builds on, directly or through a chain, prerequisites at the top.
     A site places the element itself; lds's own filters/page-prerequisites.lua puts one in each
     page's "Before you start" callout.  On a page with no such element this function does nothing. */
  function pagePrereqs(g, nodes, uses) {
    var host = document.getElementById("dependency-graph-prereqs");
    if (!host) return;
    var mine = Object.keys(nodes).filter(function (k) { return nodes[k].site === g.site && nodes[k].page === page; });
    var ids = {}, stack = mine.slice(), seen = {};
    mine.forEach(function (k) { seen[k] = 1; });
    while (stack.length) {
      (uses[stack.pop()] || []).forEach(function (w) {
        if (seen[w]) return;
        seen[w] = 1;
        stack.push(w);
        if (!(nodes[w].site === g.site && nodes[w].page === page)) ids[w] = 1;
      });
    }
    var keys = Object.keys(ids);
    if (!keys.length) return;
    var edges = g.edges.filter(function (e) { return ids[e[0]] && ids[e[1]]; }).map(function (e) { return [e[1], e[0]]; });
    foldedGraph(host, "The whole chain: every definition and result on other pages that this page builds on (" +
      keys.length + ")", layers(keys, nodes, uses), edges, g, true);
  }

  /* The divs of `site` in `keys`, and everything they use, directly or through a chain.
     Null when `keys` has none of the site's own divs (its graph did not load): then there is
     nothing to start from, and the tree shows all notes with no Show menu. */
  function focusKeys(site, keys, nodes, uses) {
    var used = {};
    var stack = keys.filter(function (k) { return nodes[k].site === site && !nodes[k].external; });  // another graph's links to it don't count
    stack.forEach(function (k) { used[k] = 1; });
    while (stack.length) {
      (uses[stack.pop()] || []).forEach(function (w) { if (nodes[w] && !used[w]) { used[w] = 1; stack.push(w); } });
    }
    var focus = keys.filter(function (k) { return used[k]; });
    return focus.length ? focus : null;
  }

  var SHOW_NAME = { focus: "These notes and what they use", all: "All notes" };
  var GROUP_NAME = { module: "Module and page", page: "Page", repo: "Site", none: "None" };
  var LAYOUT_NAME = { radial: "Radial", rings: "Rings", layered: "Layered" };
  var HOW = {
    radial: "The more definitions and results use a dot, directly or through a chain, the nearer the center it sits and the bigger it is, so a dot sits inside every dot that uses it. ",
    rings: "Each group is a ring, or an arc of one, outside every group it uses, and groups that use none of each other share a ring. " +
      "Inside a ring, a dot sits outside every dot of its ring that it uses, and the more definitions and results use a dot, directly or through a chain, the bigger it is. ",
    layered: "A box sits below every box it uses. "
  };
  var RINGS = {
    module: "Each group is a module, and each shaded part of one a page, in reading order. ",
    page: "Each group is a page, in reading order. ",
    repo: "Each group is a site. ",
    none: "With no groups there is one ring, as in the radial layout. "
  };
  var GROUPED = {
    module: "Each wedge (radial) or band (layered) is a module, and each shaded sub-wedge or frame inside it a page, in reading order. ",
    page: "Each sub-wedge (radial) or frame (layered) is a page, in reading order. ",
    repo: "Each wedge (radial) or band (layered) is a site. ",
    none: ""
  };

  /* The texts above say "module" for a sidebar section; a site that calls it something else
     sets the graph's groupNoun (build_dependency_graph.py --group-noun, gha#3311). */
  function namedGroups(text, g) {
    var noun = g.groupNoun || "module";
    return text.replace(/\bmodule\b/g, noun)
      .replace(/\bModule\b/g, noun.charAt(0).toUpperCase() + noun.slice(1));
  }

  function menu(label, options, names, value, onChange) {
    var lab = document.createElement("label");
    lab.style.cssText = "margin-right:1.2em;font-size:0.9em";
    lab.appendChild(document.createTextNode(label + " "));
    var sel = document.createElement("select");
    options.forEach(function (o) {
      var opt = document.createElement("option");
      opt.value = o;
      opt.textContent = names[o];
      if (o === value) opt.selected = true;
      sel.appendChild(opt);
    });
    sel.addEventListener("change", function () { onChange(sel.value); });
    lab.appendChild(sel);
    return lab;
  }

  /* A range input from 0 to 1 that calls `onChange` with its value as it moves. */
  function slider(label, value, onChange) {
    var lab = document.createElement("label");
    lab.style.cssText = "margin-right:1.2em;font-size:0.9em";
    lab.appendChild(document.createTextNode(label + " "));
    var input = document.createElement("input");
    input.type = "range";
    input.min = 0;
    input.max = 1;
    input.step = 0.05;
    input.value = value;
    input.style.verticalAlign = "middle";
    input.addEventListener("input", function () { onChange(Number(input.value)); });
    lab.appendChild(input);
    return lab;
  }

  /* Draw the whole of `g` (a merged graph) into `host`, unlabeled and unfolded, under a Layout menu
     (radial, the default, or layered) and a Group-by menu offering `groups`, the first the default.
     With `focus`, a subset of `keys`, a Show menu chooses between that subset, the default, and
     all of `keys`. */
  function tree(host, g, nodes, uses, keys, groups, focus) {
    var kinds = {}, state = { layout: "radial", group: groups[0], bend: BEND_DEFAULT };
    keys.forEach(function (k) { kinds[nodes[k].kind] = 1; });
    var p = document.createElement("p");
    host.appendChild(p);
    var shown, edges, levels;  // the keys drawn, the arrows among them, and their rows
    function select(set) {
      shown = set;
      var ids = {};
      shown.forEach(function (k) { ids[k] = 1; });
      edges = g.edges.filter(function (e) { return ids[e[0]] && ids[e[1]]; }).map(function (e) { return [e[1], e[0]]; });
      levels = layers(shown, nodes, uses);
      /* A tree joining several sites (g.site is "") says how many boxes each site defines. */
      var perSite = {}, parts = [];
      shown.forEach(function (k) { perSite[nodes[k].site] = (perSite[nodes[k].site] || 0) + 1; });
      if (!g.site) Object.keys(perSite).sort().forEach(function (s) { parts.push(perSite[s] + " from " + s); });
      p.textContent = shown.length + " definitions and results" + (parts.length ? " (" + parts.join(", ") + ")" : "") +
        ", " + edges.length + " dependencies, " + levels.length + " levels.";
    }
    select(focus || keys);
    var frame = document.createElement("div");  // what goes full screen: the menus, the key and the diagram
    frame.className = "dg-frame dg-fit";  // fitted by default, so a radial tree opens whole and centered in the column
    host.appendChild(frame);
    var controls = document.createElement("p");
    frame.appendChild(controls);
    var key = legend(kinds, true, false);
    frame.appendChild(key);
    var how = document.createElement("span");
    how.style.cssText = "display:block;margin-top:0.2em";
    key.appendChild(how);
    var s = document.createElement("div");
    s.className = "dg-scroll";  // FULL_CSS gives it overflow-x:auto, so fit mode can turn that off
    frame.appendChild(s);
    function redraw() {
      var bands = hierarchy(state.group, shown, nodes, g), svg;
      bend = state.bend;
      try {
        if (state.layout !== "layered") svg = drawRadial(bands, nodes, edges, g, state.layout === "rings");
        else if (state.group === "none") svg = draw(levels, edges, null, g, true);
        else svg = drawClusters(bands, nodes, uses, edges, g);
      } finally {
        bend = BEND_DEFAULT;  // graphs drawn later (an opened foldout) keep the default
      }
      var how0 = state.layout === "layered" && state.group !== "none" ?
        "Inside a frame, a box sits below every box of that frame it uses. " :
        HOW[state.layout === "rings" && state.group === "none" ? "radial" : state.layout];  // one ring: drawn as radial
      var ringGroup = state.layout === "rings" && state.group === "module" && bands.length === 1 &&
        bands[0].leaves.length > 1 ? "page" : state.group;  // one module: its pages are the rings' groups
      how.textContent = how0 + namedGroups(state.layout === "rings" ? RINGS[ringGroup] : GROUPED[state.group], g) +
        (state.group === "none" ? "" : "Arrows between groups are fainter than arrows within one.");
      frame.classList.toggle("dg-square", state.layout !== "layered");  // radial and rings: square, so fit them on the page too
      s.textContent = "";
      s.appendChild(svg);
    }
    if (focus) controls.appendChild(menu("Show", ["focus", "all"], SHOW_NAME, "focus",
      function (v) { select(v === "all" ? keys : focus); redraw(); }));
    controls.appendChild(menu("Layout", ["radial", "rings", "layered"], LAYOUT_NAME, state.layout,
      function (v) { state.layout = v; redraw(); }));
    var groupNames = {};
    Object.keys(GROUP_NAME).forEach(function (k) { groupNames[k] = namedGroups(GROUP_NAME[k], g); });
    controls.appendChild(menu("Group by", groups, groupNames, state.group,
      function (v) { state.group = v; redraw(); }));
    controls.appendChild(slider("Curvature", state.bend, function (v) { state.bend = v; redraw(); }));
    controls.appendChild(directBox());
    fullScreen(frame, controls);
    redraw();
  }

  /* Full screen.  A "Full screen" button puts `frame` into full screen through the Fullscreen API,
     or, where a browser has none for anything but video (iPhone Safari), into a fixed overlay that
     covers the page; the overlay marks the rest of the page inert, so keyboard focus and screen
     readers stay inside it, and stops the page behind it scrolling.  In full screen the diagram fits the screen, and a second button switches it
     to actual size, to scroll.  The button again, or Esc, exits.  The class dg-full marks either
     kind of full screen, and dg-fit the fitted size; redraw() keeps both, since they sit on `frame`.
     On the page, a square tree (radial or rings, marked dg-square) is fitted too: drawn at its own size it
     is wider than the text column, so it opened scrolled to its left edge, its center off to the right.
     Fitted, it shrinks to the column width, or to 90% of the window height if that is less, and is
     centered; the same button shows it at actual size.  A layered tree keeps its actual size and scrolls. */
  var FULL_CSS =
    ".dg-scroll{overflow-x:auto}" +
    ".dg-scroll>svg{display:block;margin:0 auto}" +  // centered when narrower than the column; a wider one starts at its left edge
    ".dg-frame.dg-full{position:fixed;top:0;right:0;bottom:0;left:0;z-index:2000;margin:0;padding:0.8em 1em;" +
    "display:flex;flex-direction:column;overflow:auto;background:var(--bs-body-bg,#fff);color:var(--bs-body-color,#212529)}" +
    // never shorter than 12em, so on a short or zoomed screen the frame scrolls rather than squeezing the diagram away
    ".dg-frame.dg-full>.dg-scroll{flex:1 0 12em;min-height:12em;overflow-x:auto;overflow-y:auto}" +
    ".dg-frame.dg-full.dg-fit>.dg-scroll{overflow-x:hidden;overflow-y:hidden}" +
    ".dg-frame.dg-full.dg-fit>.dg-scroll>svg{width:100%;height:100%}" +
    ".dg-frame.dg-square.dg-fit:not(.dg-full)>.dg-scroll>svg{max-width:min(100%,90vh);height:auto}" +
    ".dg-frame:not(.dg-full):not(.dg-square) .dg-fit-button{display:none}";
  function button(text, onClick) {
    var b = document.createElement("button");
    b.type = "button";
    b.className = "btn btn-sm btn-outline-secondary";
    b.style.cssText = "margin-right:0.6em;font-size:0.85em";
    b.textContent = text;
    b.addEventListener("click", onClick);
    return b;
  }
  function fullScreen(frame, controls) {
    if (!document.getElementById("dg-full-css")) {
      var css = document.createElement("style");
      css.id = "dg-full-css";
      css.textContent = FULL_CSS;
      document.head.appendChild(css);
    }
    var native = frame.requestFullscreen ? "requestFullscreen" :
      frame.webkitRequestFullscreen ? "webkitRequestFullscreen" : null;
    function current() { return document.fullscreenElement || document.webkitFullscreenElement || null; }
    var hidden = [], scroll = null;  // what the overlay made inert, and the page's own overflow
    function overlay(on) {
      if (on && scroll === null) {
        frame.setAttribute("role", "dialog");
        frame.setAttribute("aria-modal", "true");
        frame.setAttribute("aria-label", "Dependency tree, full screen");
        for (var n = frame; n && n !== document.body; n = n.parentNode) {
          var sibs = n.parentNode ? n.parentNode.children : [];
          for (var i = 0; i < sibs.length; i++) {
            var x = sibs[i];
            if (x !== n && !x.inert && x.tagName !== "SCRIPT" && x.tagName !== "STYLE") { x.inert = true; hidden.push(x); }
          }
        }
        scroll = document.documentElement.style.overflow;
        document.documentElement.style.overflow = "hidden";
        go.focus();
      } else if (!on && scroll !== null) {
        ["role", "aria-modal", "aria-label"].forEach(function (a) { frame.removeAttribute(a); });
        hidden.forEach(function (x) { x.inert = false; });
        hidden = [];
        document.documentElement.style.overflow = scroll;
        scroll = null;
        go.focus();
      }
    }
    function show(on) {
      frame.classList.toggle("dg-full", on);
      if (on) frame.classList.add("dg-fit");
      overlay(on && current() !== frame);
      go.textContent = on ? "Exit full screen" : "Full screen";
      label();
    }
    function label() {
      fit.textContent = frame.classList.contains("dg-fit") ? "Actual size" :
        frame.classList.contains("dg-full") ? "Fit to screen" : "Fit to page";
    }
    var go = button("Full screen", function () {
      if (frame.classList.contains("dg-full")) {
        if (current() === frame) (document.exitFullscreen || document.webkitExitFullscreen).call(document);
        else show(false);
      } else if (native) {
        var p = frame[native]();
        if (p && p.catch) p.catch(refused);  // refused: use the overlay
      } else show(true);
    });
    var fit = button("Actual size", function () {
      frame.classList.toggle("dg-fit");
      label();
    });
    fit.className += " dg-fit-button";
    function refused() { if (current() !== frame && !frame.classList.contains("dg-full")) show(true); }
    // webkitRequestFullscreen returns no promise and reports a refusal only through this event
    ["fullscreenerror", "webkitfullscreenerror"].forEach(function (ev) {
      document.addEventListener(ev, function (e) { if (!e.target || e.target === frame || e.target === document) refused(); });
    });
    ["fullscreenchange", "webkitfullscreenchange"].forEach(function (ev) {
      document.addEventListener(ev, function () {
        if (current() === frame) show(true);
        else if (frame.classList.contains("dg-full")) show(false);
      });
    });
    document.addEventListener("keydown", function (e) {  // Esc closes the overlay; the browser handles real full screen
      if (e.key === "Escape" && frame.classList.contains("dg-full") && current() !== frame) show(false);
    });
    controls.appendChild(go);
    controls.appendChild(fit);
  }

  function getJson(url) {
    return fetch(url).then(function (r) {
      if (!r.ok) throw new Error(url + ": HTTP " + r.status);
      return r.json();
    });
  }

  /* Say in a tree's own element what could not be loaded: without a word, a page whose whole
     content is the tree looks empty.  The console has the cause. */
  function note(host, text) {
    if (!host) return;
    var p = document.createElement("p");
    p.className = "dg-note";
    p.setAttribute("role", "status");
    p.textContent = text;
    host.appendChild(p);
  }

  /* An element with id "dependency-graph-site" gets a tree of every div on this site. */
  function wholeSite(g, nodes, uses) {
    var host = document.getElementById("dependency-graph-site");
    if (!host) return;
    var mine = Object.keys(nodes).filter(function (k) { return nodes[k].site === g.site && !nodes[k].external; });
    if (!mine.length) return note(host, EMPTY);
    tree(host, g, nodes, uses, mine, g.modules && g.modules.length ? ["module", "page", "none"] : ["page", "none"]);
  }

  /* An element with id "dependency-graph-all" and a data-json list of several sites' graphs
     gets one tree of all of them: a node a site only links to (external) is replaced by the
     real node from the site that defines it. */
  function allSites(host) {
    var urls = (host.getAttribute("data-json") || "").split(",").map(function (u) { return u.trim(); }).filter(Boolean);
    Promise.all(urls.map(function (u) {
      return getJson(u).catch(function (err) { console.warn(err); return null; });
    })).then(function (all) {
      var lost = urls.filter(function (u, i) { return !all[i]; });
      var nodes = {}, seen = {}, edges = [], bases = {}, uses = {};
      all.filter(Boolean).forEach(function (j) {
        bases[j.site] = j.base;
        j.nodes.forEach(function (n) { if (!nodes[n.id] || (nodes[n.id].external && !n.external)) nodes[n.id] = n; });
        j.edges.forEach(function (e) { var key = e[0] + " " + e[1]; if (!seen[key]) { seen[key] = 1; edges.push(e); } });
      });
      var keys = Object.keys(nodes);
      if (!keys.length) return note(host, lost.length ? UNAVAILABLE : EMPTY);
      if (lost.length) note(host, "This graph leaves out the sites whose data could not be loaded: " + lost.map(siteName).join(", ") + ".");
      edges.forEach(function (e) { (uses[e[0]] = uses[e[0]] || []).push(e[1]); });
      var siteOrder = all.filter(Boolean).map(function (j) { return j.site; });
      Object.keys(nodes).forEach(function (k) {  // a site linked to but not loaded goes last
        if (siteOrder.indexOf(nodes[k].site) < 0) siteOrder.push(nodes[k].site);
      });
      tree(host, { site: "", edges: edges, bases: bases, siteOrder: prerequisitesFirst(siteOrder, nodes, edges) }, nodes, uses, keys, ["repo", "none"],
        focusKeys(host.getAttribute("data-focus"), keys, nodes, uses));
    });
  }

  // The first folder of a graph's address, as in https://example.org/<site>/chapters/dependency-graph.json
  function siteName(url) {
    return new URL(url, location.href).pathname.split("/").filter(Boolean)[0] || url;
  }

  /* Sort sites so each comes after every site it uses (an edge [a, b] means a uses b), keeping the
     given order among sites that do not depend on one another.  A cycle between sites cannot be
     ordered, so the site with the fewest unplaced prerequisites goes next. */
  function prerequisitesFirst(sites, nodes, edges) {
    var need = {};
    sites.forEach(function (s) { need[s] = {}; });
    edges.forEach(function (e) {
      var a = nodes[e[0]], b = nodes[e[1]];
      if (a && b && a.site !== b.site && need[a.site]) need[a.site][b.site] = 1;
    });
    var placed = {}, out = [], rest = sites.slice();
    function open(s) { return Object.keys(need[s]).filter(function (p) { return !placed[p]; }).length; }
    while (rest.length) {
      var next = rest.filter(function (s) { return open(s) === 0; })[0];
      if (!next) next = rest.slice().sort(function (x, y) { return open(x) - open(y); })[0];
      placed[next] = 1;
      out.push(next);
      rest.splice(rest.indexOf(next), 1);
    }
    return out;
  }

  var all = document.getElementById("dependency-graph-all");
  if (all) allSites(all);
  getJson(base + "dependency-graph.json").then(function (g) {
    var nodes = {}, uses = {}, usedBy = {};
    g.nodes.forEach(function (n) { nodes[n.id] = n; });
    g.edges.forEach(function (e) {
      (uses[e[0]] = uses[e[0]] || []).push(e[1]);
      (usedBy[e[1]] = usedBy[e[1]] || []).push(e[0]);
    });
    g.bases = {};
    perDiv(g, nodes, uses, usedBy);
    wholePage(g, nodes, uses);
    pagePrereqs(g, nodes, uses);
    wholeSite(g, nodes, uses);
  }).catch(function (err) {  // the folded graphs are extras, so only the page of the site's tree says so
    console.warn(err);
    note(document.getElementById("dependency-graph-site"), UNAVAILABLE);
  });
})();
