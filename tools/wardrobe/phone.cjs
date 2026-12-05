// Touch the production game canvas at a fixed phone viewport, then rotate it.
const { chromium } = require("playwright");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const base = process.argv[2] || "http://127.0.0.1:18643";
if (!["localhost", "127.0.0.1"].includes(new URL(base).hostname)) throw Error("Use a local export");
const out = path.resolve(process.env.STYLES_QA_OUTPUT || "shots/styles");
fs.mkdirSync(out, { recursive: true });

(async () => {
  const browser = await chromium.launch({ channel: "chrome", headless: false });
  try {
    const page = await browser.newPage({ viewport: { width: 393, height: 852 }, hasTouch: true });
    let requests = 0;
    const assets = new Set();
    page.on("request", (r) => {
      if (new URL(r.url()).pathname.startsWith("/wardrobe/")) assets.add(new URL(r.url()).pathname);
      if (r.url().endsWith("/wardrobe/pieces.json")) requests++;
    });
    await page.route("**/*", (r) =>
      new URL(r.request().url()).origin === base ? r.continue() : r.abort(),
    );
    await page.goto(base + "/?title&phone&server=off&weather=off");
    await page.waitForFunction(() => window.csuPlayableAt);
    await page.waitForTimeout(1200);
    assert.equal(assets.size, 0, "no wardrobe assets on the title screen");
    assert.equal(requests, 0, "the wardrobe should wait on the title screen");
    const downloaded = page.waitForResponse((r) => r.url().endsWith("/wardrobe/pieces.json") && r.ok());
    await page.touchscreen.tap(211, 759); // Customize character
    await downloaded;
    await page.waitForTimeout(600);
    await page.touchscreen.tap(260, 393); // category selector
    await page.waitForTimeout(200);
    await page.touchscreen.tap(53, 787); // Outfits
    await page.waitForTimeout(200);
    await page.touchscreen.tap(54, 621); // Library layers
    await page.waitForFunction(() => JSON.parse(localStorage.getItem("csu.look") || "{}").top === "graphic");
    await page.touchscreen.tap(30, 449); // Save outfit 1
    await page.touchscreen.tap(150, 621); // Studio critique
    await page.waitForFunction(() => JSON.parse(localStorage.getItem("csu.look") || "{}").top === "flannel");
    await page.touchscreen.tap(68, 449); // Restore outfit 1
    await page.waitForFunction(() => JSON.parse(localStorage.getItem("csu.look") || "{}").top === "graphic");
    await page.touchscreen.tap(124, 749); // Graduation
    await page.waitForFunction(() => JSON.parse(localStorage.getItem("csu.look") || "{}").top === "gown");
    await page.waitForFunction(() => window.wardrobe2Loaded > 0);
    assert(assets.has("/wardrobe/thumbnails.png") && assets.has("/wardrobe/top-graphic.wmesh"));
    assert.equal(requests, 1, "one shared wardrobe kit");
    await page.screenshot({ path: path.join(out, "phone-portrait.png") });
    await page.setViewportSize({ width: 852, height: 393 });
    await page.waitForTimeout(400);
    await page.screenshot({ path: path.join(out, "phone-landscape.png") });
    console.log("PASS title 0 kit requests, editor 1, saved and restored a custom outfit, selected graduation, rotated");
  } finally {
    await browser.close();
  }
})().catch((e) => {
  console.error(e);
  process.exitCode = 1;
});
