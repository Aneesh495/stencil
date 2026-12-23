const { test } = require("node:test");
const assert = require("node:assert/strict");
const { readFileSync } = require("node:fs");
const { join } = require("node:path");
const { runInNewContext } = require("node:vm");

test("the preview never downloads a background-only SVG from unsupported modes", async () => {
  const nodes = new Map(), downloads = [];
  const canvasContext = new Proxy({}, { get: () => () => {} });
  function element() {
    const callbacks = new Map();
    return {
      disabled: false,
      classList: { add() {}, remove() {}, toggle() {} },
      style: {},
      getContext: () => canvasContext,
      parentElement: {
        clientWidth: 1000, clientHeight: 800,
        getBoundingClientRect: () => ({ width: 1000, height: 800 }),
      },
      addEventListener: (name, callback) => callbacks.set(name, callback),
      dispatch(name, event) { callbacks.get(name)?.(event); },
      getBoundingClientRect: () => ({ left: 0, top: 0 }),
      input(value) { callbacks.get("input")?.({ target: { value } }); },
      click() { callbacks.get("click")?.(); },
    };
  }
  function getElementById(id) {
    if (!nodes.has(id)) nodes.set(id, element());
    return nodes.get(id);
  }
  const modes = ["bezier", "cassowary", "clipper", "delaunay", "crdt"].map((mode) =>
    Object.assign(element(), { dataset: { mode } }));
  const document = {
    getElementById,
    querySelectorAll: (selector) => selector === ".tab-btn" ? modes : [],
    createElement: () => ({ click() {} }),
  };
  const windowCallbacks = new Map();
  runInNewContext(readFileSync(join(__dirname, "../web/app.js"), "utf8"), {
    document, window: { addEventListener(name, callback) { windowCallbacks.set(name, callback); } }, performance, Blob,
    URL: {
      createObjectURL(blob) { downloads.push(blob); return "blob:preview"; },
      revokeObjectURL() {},
    },
  });
  const button = getElementById("btn-export-svg");
  assert.equal(button.disabled, false);
  button.click();
  assert.match(await downloads[0].text(), /<path d="M /);

  for (const mode of modes.slice(2)) {
    mode.click();
    assert.equal(button.disabled, true, mode.dataset.mode);
    button.click(); // Also check the handler against synthetic dispatch.
    assert.equal(downloads.length, 1);
  }

  modes[1].click();
  assert.equal(button.disabled, false);
  button.click();
  assert.match(await downloads[1].text(), /<rect x="140" y="180"/);
  assert.match(await downloads[1].text(), /viewBox="0 0 1000 800"/);

  getElementById("input-cass-width").input("900");
  button.click();
  const wide = await downloads[2].text();
  assert.match(wide, /<rect x="140" y="180" width="900"/);
  const [, width] = wide.match(/viewBox="0 0 (\d+) 800"/);
  assert.ok(Number(width) >= 1041, "viewBox must enclose the outer stroke");
  assert.match(wide, new RegExp(`<rect width="${width}" height="800" fill="#0f1117"`));

  // Move the curve endpoints outside the default document in opposite directions.
  modes[0].click();
  const canvas = getElementById("stage-canvas");
  function drag(x, y, toX, toY) {
    canvas.dispatch("mousedown", { button: 0, clientX: x, clientY: y });
    windowCallbacks.get("mousemove")({ clientX: toX, clientY: toY });
    windowCallbacks.get("mouseup")();
  }
  drag(180, 480, -150, -80);
  drag(740, 520, 1250, 950);
  button.click();
  const moved = await downloads[3].text();
  assert.match(moved, /M -150 -80 C/);
  assert.match(moved, /1250 950/);
  const bounds = moved.match(/viewBox="(-?\d+) (-?\d+) (\d+) (\d+)"/).slice(1).map(Number);
  const [left, top, w, h] = bounds;
  assert.ok(left <= -152 && top <= -82 && left + w >= 1252 && top + h >= 952,
            "export must enclose endpoints and their stroke");
  assert.match(moved, new RegExp(`<rect width="${w}" height="${h}" x="${left}" y="${top}" fill="#0f1117"`));

  // Losing window focus can suppress the mouseup and Space keyup events.
  canvas.dispatch("mousedown", { button: 0, clientX: -150, clientY: -80 });
  windowCallbacks.get("blur")?.();
  windowCallbacks.get("mousemove")({ clientX: 150, clientY: 80 });
  button.click();
  assert.match(await downloads[4].text(), /M -150 -80 C/,
               "hover after focus loss must not move the handle");

  windowCallbacks.get("keydown")({ code: "Space" });
  canvas.dispatch("mousedown", { button: 0, clientX: 300, clientY: 200 });
  windowCallbacks.get("mousemove")({ clientX: 320, clientY: 220 });
  assert.equal(getElementById("status-pan").textContent, "20, 20");
  windowCallbacks.get("blur")?.();
  windowCallbacks.get("mousemove")({ clientX: 340, clientY: 240 });
  assert.equal(getElementById("status-pan").textContent, "20, 20",
               "hover after focus loss must not pan");
  // A new ordinary left press must not be treated as Space-pan.
  canvas.dispatch("mousedown", { button: 0, clientX: 320, clientY: 220 });
  windowCallbacks.get("mousemove")({ clientX: 350, clientY: 250 });
  windowCallbacks.get("mouseup")();
  assert.equal(getElementById("status-pan").textContent, "20, 20");

});
