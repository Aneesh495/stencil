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
  runInNewContext(readFileSync(join(__dirname, "../web/app.js"), "utf8"), {
    document, window: { addEventListener() {} }, performance, Blob,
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

});
