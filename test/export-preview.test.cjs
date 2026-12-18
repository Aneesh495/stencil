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
});
