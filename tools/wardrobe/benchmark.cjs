// Run against a local export with Playwright and installed Chrome.
const { chromium } = require("playwright");
const fs = require("node:fs");
const path = require("node:path");
const out = path.resolve("shots/styles");
const base = process.argv[2] || "http://127.0.0.1:18643";
if (!["localhost", "127.0.0.1"].includes(new URL(base).hostname)) throw Error("Use a local export");
fs.mkdirSync(out, { recursive: true });

(async () => {
  const browser = await chromium.launch({
    channel: "chrome",
    headless: false,
    args: [
      "--disable-backgrounding-occluded-windows",
      "--disable-background-timer-throttling",
      "--disable-renderer-backgrounding",
    ],
  });
  const results = [];
  try {
    for (const [place, rate] of [
      ["lawn", 1],
      ["lawn", 4],
      ["rec", 1],
    ]) {
      const page = await browser.newPage({ viewport: { width: 1280, height: 720 } });
      await page.route("**/*", (route) => {
        const url = new URL(route.request().url());
        return url.protocol === "blob:" || url.origin === base ? route.continue() : route.abort();
      });
      page.on("console", (msg) => {
        if (/error|ready|playable/i.test(msg.text())) console.log(msg.text().slice(0, 250));
      });
      const cdp = await page.context().newCDPSession(page);
      await cdp.send("Emulation.setCPUThrottlingRate", { rate });
      const loc = place === "rec" ? "inside-at=287,4.8,-110.4,0" : "at=-11,-24";
      await page.goto(
        base +
          "/?" +
          loc +
          "&time=2026-12-04T14:00&notitle&nohud&server=off&weather=off&styles-study=" +
          place,
      );
      try {
        await page.waitForFunction(
          (n) => window.csuPlayableAt && window.stylesVisible === n,
          place === "rec" ? 16 : 200,
          { timeout: 90000 },
        );
      } catch (err) {
        console.log(await page.evaluate(() => ({ stats: window.csuStats, visible: window.stylesVisible })));
        await page.screenshot({ path: path.join(out, place + "-diagnostic.png") });
        throw err;
      }
      await page.waitForTimeout(12000);
      const fps = await page.evaluate(async () => {
        const times = [],
          engine = [];
        const start = performance.now();
        let next = start + 1000,
          last = start;
        await new Promise((resolve) => {
          function frame(t) {
            times.push(t - last);
            last = t;
            if (t >= next) {
              engine.push(window.csuStats?.fps);
              next += 1000;
            }
            if (t - start >= 10000) resolve();
            else requestAnimationFrame(frame);
          }
          requestAnimationFrame(frame);
        });
        times.sort((a, b) => a - b);
        return {
          rafFPS: (times.length * 1000) / (last - start),
          p95ms: times[Math.floor(times.length * 0.95)],
          engineFPS: engine,
        };
      });
      await page.screenshot({ path: path.join(out, place + "-" + rate + "x.png") });
      await page.evaluate(() => window.stylesProof());
      await page.waitForFunction(() => Array.isArray(window.stylesPixels), null, { timeout: 60000 });
      const pixels = await page.evaluate(() => window.stylesPixels);
      const visibleIds = pixels.filter((n) => n >= 3).length;
      if (visibleIds !== pixels.length)
        console.log(
          "occluded IDs",
          pixels.flatMap((n, i) => (n < 3 ? [i] : [])),
        );
      results.push({
        place,
        rate,
        pixelVisible: visibleIds,
        minBodyPixels: Math.min(...pixels),
        chrome: browser.version(),
        visible: await page.evaluate(() => window.stylesVisible),
        ...fps,
      });
      console.log(JSON.stringify(results.at(-1)));
      fs.writeFileSync(path.join(out, "performance.json"), JSON.stringify(results, null, 2));
      if (visibleIds !== pixels.length) throw Error("Rendered visibility count fell below the fixture size");
      if (place === "lawn" && rate === 1 && (fps.rafFPS < 60 || Math.min(...fps.engineFPS) < 60))
        throw Error("200-person Chrome run missed 60 fps");
      await page.close();
    }
  } finally {
    await browser.close();
  }
})().catch((err) => {
  console.error(err);
  process.exitCode = 1;
});
