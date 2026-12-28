(function () {
  "use strict";
  var data = JSON.parse(document.getElementById("dq-data").textContent);
  var NS = "http://www.w3.org/2000/svg";
  var RAMP = ["#cce3fd", "#b6d5f8", "#9dc8f7", "#84b9f3", "#6aabf1", "#519ced", "#338ced",
    "#257de0", "#2370cd", "#1b64be", "#1757ac", "#0f4a96", "#0e3d7e"];
  var INK = "#191919", INK2 = "#666666", GRID = "#e7e7e7", AXIS = "#c2c2c2";
  var quarters = data.quarters;
  var tip = document.createElement("div");
  tip.className = "dq-tip";
  tip.hidden = true;
  document.body.appendChild(tip);

  function el(name, attrs, parent, text) {
    var e = document.createElementNS(NS, name);
    for (var k in attrs) e.setAttribute(k, attrs[k]);
    if (text !== undefined) e.textContent = text;
    if (parent) parent.appendChild(e);
    return e;
  }
  function html(name, cls, parent, text) {
    var e = document.createElement(name);
    if (cls) e.className = cls;
    if (text !== undefined) e.textContent = text;
    if (parent) parent.appendChild(e);
    return e;
  }
  function pct(x) { return x === null ? "no data" : x.toFixed(1) + "%"; }
  function count(x) { return x === null ? "no data" : x.toLocaleString("en-US"); }
  function year(q) { return (+q.slice(0, 2) + 2000); }

  function showTip(evt, title, rows) {
    tip.textContent = "";
    html("div", "dq-tip-title", tip, title);
    rows.forEach(function (r) {
      var row = html("div", "dq-tip-row", tip);
      if (r.color) html("span", "dq-key", row).style.background = r.color;
      html("strong", "", row, r.value);
      html("span", "", row, r.name);
    });
    tip.hidden = false;
    var w = tip.offsetWidth, h = tip.offsetHeight;
    var x = evt.clientX + 14, y = evt.clientY + 14;
    if (x + w > window.innerWidth - 8) x = evt.clientX - w - 14;
    if (y + h > window.innerHeight - 8) y = evt.clientY - h - 14;
    tip.style.left = Math.max(8, x) + "px";
    tip.style.top = Math.max(8, y) + "px";
  }
  function hideTip() { tip.hidden = true; }

  function yearLabels(svg, x, y, step) {
    quarters.forEach(function (q, i) {
      if (q.slice(2) === "Q1" && (year(q) - 2004) % step === 0) {
        var label = el("text", { x: x(i), y: y, "font-size": 12, fill: INK2, "text-anchor": "middle" }, svg, year(q));
        if (x(i) + 16 > svg.getAttribute("width")) {
          label.setAttribute("x", svg.getAttribute("width"));
          label.setAttribute("text-anchor", "end");
        }
      }
    });
  }

  function table(box, series, format) {
    var d = html("details", "dq-table", box);
    html("summary", "", d, "Show as a table");
    d.addEventListener("toggle", function () {
      if (!d.open || d.querySelector("table")) return;
      var wrap = html("div", "dq-scroll", d), t = html("table", "table table-sm", wrap);
      var head = html("tr", "", html("thead", "", t));
      html("th", "", head, "Quarter");
      series.forEach(function (s) { html("th", "", head, s.name); });
      var body = html("tbody", "", t);
      for (var i = quarters.length - 1; i >= 0; i--) {
        var tr = html("tr", "", body);
        html("td", "", tr, quarters[i]);
        series.forEach(function (s) { html("td", "", tr, format(s.values[i])); });
      }
    });
  }

  // opts: series [{name, color, values}], percent, max, marks [{quarter, label}], label
  function lineChart(box, opts) {
    var open = box.querySelector("details[open]") !== null;
    box.textContent = "";
    var format = opts.percent ? pct : count;
    if (opts.series.length > 1) {
      var legend = html("div", "dq-legend", box);
      opts.series.forEach(function (s) {
        var item = html("span", "", legend);
        html("span", "dq-key", item).style.background = s.color;
        item.appendChild(document.createTextNode(s.name));
      });
    }
    var W = Math.max(320, box.clientWidth), H = 260;
    var m = { l: 48, r: 14, t: 22, b: 26 };
    var svg = el("svg", { width: W, height: H, viewBox: "0 0 " + W + " " + H, role: "img", tabindex: 0,
      "aria-label": opts.label + ". The values are in the table below the chart; use the arrow keys to read them." }, box);
    var n = quarters.length;
    var x = function (i) { return m.l + i * (W - m.l - m.r) / (n - 1); };
    var y = function (v) { return H - m.b - v * (H - m.t - m.b) / opts.max; };
    for (var k = 0; k <= 4; k++) {
      var v = opts.max * k / 4;
      el("line", { x1: m.l, x2: W - m.r, y1: y(v), y2: y(v), stroke: k ? GRID : AXIS }, svg);
      el("text", { x: m.l - 6, y: y(v) + 4, "font-size": 12, fill: INK2, "text-anchor": "end" }, svg,
        opts.percent ? v + "%" : (v ? v / 1000 + "K" : "0"));
    }
    yearLabels(svg, x, H - 6, W < 560 ? 4 : 2);
    (opts.marks || []).forEach(function (mark) {
      var i = quarters.indexOf(mark.quarter);
      if (i < 0) return;
      el("line", { x1: x(i), x2: x(i), y1: m.t, y2: H - m.b, stroke: INK2, "stroke-width": 1.5, "stroke-dasharray": "6 4" }, svg);
      el("text", { x: x(i) + 4, y: 13, "font-size": 12, fill: INK2, "text-anchor": i > n / 2 ? "end" : "start" }, svg, mark.label);
    });
    opts.series.forEach(function (s) {
      var path = "", pen = false;
      s.values.forEach(function (v, i) {
        if (v === null) { pen = false; return; }
        path += (pen ? "L" : "M") + x(i).toFixed(1) + " " + y(v).toFixed(1);
        pen = true;
      });
      el("path", { d: path, fill: "none", stroke: s.color, "stroke-width": 2, "stroke-linejoin": "round", "stroke-linecap": "round" }, svg);
    });
    var cross = el("line", { y1: m.t, y2: H - m.b, stroke: AXIS, visibility: "hidden" }, svg);
    var dots = opts.series.map(function (s) {
      return el("circle", { r: 4, fill: s.color, stroke: "#ffffff", "stroke-width": 2, visibility: "hidden" }, svg);
    });
    var current = n - 1;
    function point(i, evt) {
      current = i;
      cross.setAttribute("x1", x(i));
      cross.setAttribute("x2", x(i));
      cross.setAttribute("visibility", "visible");
      dots.forEach(function (d, j) {
        var v = opts.series[j].values[i];
        d.setAttribute("visibility", v === null ? "hidden" : "visible");
        if (v !== null) { d.setAttribute("cx", x(i)); d.setAttribute("cy", y(v)); }
      });
      showTip(evt, quarters[i], opts.series.map(function (s) {
        return { name: s.name, color: s.color, value: format(s.values[i]) };
      }));
    }
    function off() {
      hideTip();
      cross.setAttribute("visibility", "hidden");
      dots.forEach(function (d) { d.setAttribute("visibility", "hidden"); });
    }
    function byKey(i) {
      var r = svg.getBoundingClientRect();
      point(i, { clientX: r.left + x(i), clientY: r.top + m.t });
    }
    svg.addEventListener("pointermove", function (evt) {
      var px = evt.clientX - svg.getBoundingClientRect().left;
      point(Math.max(0, Math.min(n - 1, Math.round((px - m.l) / (W - m.l - m.r) * (n - 1)))), evt);
    });
    svg.addEventListener("pointerleave", off);
    svg.addEventListener("blur", off);
    svg.addEventListener("keydown", function (evt) {
      var step = { ArrowLeft: -1, ArrowRight: 1 }[evt.key];
      if (!step) return;
      evt.preventDefault();
      byKey(Math.max(0, Math.min(n - 1, current + step)));
    });
    table(box, opts.series, format);
    if (open) box.querySelector("details").open = true;
  }

  // Rows of cells, one row per item and one cell per quarter.
  // opts: rows [{id, label, values, tip(i)}], max, selected, onSelect, label
  function heatRows(box, opts) {
    box.textContent = "";
    var W = Math.max(320, box.clientWidth), left = opts.left, row = 20;
    var H = opts.rows.length * row + 24;
    var svg = el("svg", { width: W, height: H, viewBox: "0 0 " + W + " " + H, role: "img", "aria-label": opts.label }, box);
    var cw = (W - left) / quarters.length;
    opts.rows.forEach(function (v, r) {
      var chosen = v.id === opts.selected;
      var g = el("g", { style: "cursor:pointer" }, svg);
      el("rect", { x: 0, y: r * row, width: left, height: row, fill: "transparent" }, g);
      if (chosen) el("rect", { x: 0, y: r * row + 3, width: 3, height: row - 6, fill: INK }, g);
      var name = el("text", { x: 8, y: r * row + 14, "font-size": 13, fill: chosen ? INK : INK2, "font-weight": chosen ? 600 : 400 }, g, v.label);
      // A name that does not fit is shortened; the tooltip and the menu have it whole
      for (var k = v.label.length - 1; k > 3 && name.getComputedTextLength() > left - 14; k--) {
        name.textContent = v.label.slice(0, k).trim() + "\u2026";
      }
      v.values.forEach(function (value, i) {
        el("rect", { x: left + i * cw, y: r * row + 1, width: cw + 0.3, height: row - 2,
          fill: value === null || value === 0 ? "#f1f1f1" : RAMP[Math.min(12, Math.floor(value / opts.max * 13))] }, g);
      });
      g.addEventListener("pointermove", function (evt) {
        var i = Math.floor((evt.clientX - svg.getBoundingClientRect().left - left) / cw);
        if (i < 0 || i >= quarters.length) { hideTip(); return; }
        showTip(evt, v.label + ", " + quarters[i], v.tip(i));
      });
      g.addEventListener("click", function () { opts.onSelect(v.id); });
    });
    yearLabels(svg, function (i) { return left + (i + 0.5) * cw; }, H - 6, W < 560 ? 6 : 2);
    svg.addEventListener("pointerleave", hideTip);
  }

  function byId(id) { return document.getElementById(id); }
  function options(select, items) {
    items.forEach(function (d) { html("option", "", select, d.label).value = d.id; });
  }
  function find(items, id) { return items.filter(function (d) { return d.id === id; })[0]; }

  function qualityPage() {
    var select = byId("dq-variable");
    options(select, data.variables);
    select.value = "reporter_country";
    function completeness() {
      heatRows(byId("dq-overview"), {
        rows: data.variables.map(function (v) {
          return { id: v.id, label: v.label, values: v.released, tip: function (i) {
            return [{ name: "DiAna release", value: pct(v.released[i]) }, { name: "FDA files", value: pct(v.raw[i]) }];
          } };
        }),
        left: 142, max: 100, selected: select.value,
        onSelect: function (id) { select.value = id; completeness(); },
        label: "Completeness of each variable by quarter, in the DiAna release. The values are in the table of each variable below."
      });
      var v = find(data.variables, select.value);
      byId("dq-unit").textContent =
        "Share of the " + (v.unit === "reports" ? "reports" : "drug records") + " of each quarter with a value.";
      lineChart(byId("dq-detail"), {
        series: [
          { name: "FDA files", color: "#f47230", values: v.raw },
          { name: "DiAna release", color: "#257de0", values: v.released }
        ].filter(function (s) { return s.values.some(function (d) { return d !== null; }); }),
        percent: true, max: 100, label: "Completeness of " + v.label,
        marks: data.issues.filter(function (d) { return d.variables.split(";").indexOf(v.id) >= 0; })
          .map(function (d) { return { quarter: d.from, label: "Known issue from " + d.from }; })
      });
    }
    select.addEventListener("change", completeness);
    return function () {
      completeness();
      lineChart(byId("dq-volume"), {
        series: [
          { name: "Received by the FDA", color: "#f47230", values: data.volume.received },
          { name: "In the DiAna release", color: "#257de0", values: data.volume.released }
        ], max: 600000, label: "Reports per quarter"
      });
      lineChart(byId("dq-drugs"), {
        series: [{ name: "Drug records not translated", color: "#257de0", values: data.volume.untranslated }],
        percent: true, max: data.untranslated_max, label: "Share of drug records without a translated drug name"
      });
    };
  }

  var draw = qualityPage();
  var main = byId("dq-overview");
  draw();
  var width = main.clientWidth;
  window.addEventListener("resize", function () {
    if (main.clientWidth === width) return;
    width = main.clientWidth;
    draw();
  });
})();
