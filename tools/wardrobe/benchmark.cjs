// Run against a local export with Playwright and installed Chrome.
const { chromium } = require("playwright");
const fs = require("node:fs");
const path = require("node:path");
const os = require("node:os");
const { createHash } = require("node:crypto");
const out = path.resolve(process.env.STYLES_QA_OUTPUT || "shots/styles");
const sha256 = (bytes) => createHash("sha256").update(bytes).digest("hex");
const base = new URL(process.argv[2] || "http://127.0.0.1:18643").origin;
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
  const failures = [];
  try {
    for (const [place, rate] of [
      ["lawn", 1],
      ["lawn", 4],
      ["rec", 1],
      ["lawn-mixed", 4],
    ]) {
      const page = await browser.newPage({
        viewport: { width: 1280, height: 720 },
        deviceScaleFactor: 1,
        serviceWorkers: "block",
      });
      const errors = [];
      page.on("pageerror", (e) => errors.push(e.message));
      await page.routeWebSocket("**/*", (socket) => socket.close());
      await page.route("**/*", (route) => {
        const url = new URL(route.request().url());
        return url.protocol === "blob:" || url.origin === base ? route.continue() : route.abort();
      });
      page.on("console", (msg) => {
        if (/SCRIPT ERROR|Parse Error|SHADER ERROR|Failed loading resource/i.test(msg.text())) errors.push(msg.text());
        if (/error|ready|playable/i.test(msg.text())) console.log(msg.text().slice(0, 250));
      });
      const cdp = await page.context().newCDPSession(page);
      await cdp.send("Emulation.setCPUThrottlingRate", { rate });
      const loc = place === "rec" ? "inside-at=287,4.8,-110.4,0" : "at=-11,-24";
      const streamedAssets = ["index.pck", "wardrobe/pieces.json"].map(async (asset) => {
        const response = await page.waitForResponse((r) => r.url() === base + "/" + asset && r.status() === 200);
        const bytes = await response.body();
        return [asset, { bytes: bytes.length, sha256: sha256(bytes) }];
      });
      const [assets] = await Promise.all([Promise.all(streamedAssets), page.goto(
        base +
          "/?" +
          loc +
          "&time=2026-12-04T14:00&notitle&nohud&server=off&weather=off&styles-study=" +
          place,
      )]);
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
      await page.bringToFront();
      await page.waitForFunction(() => document.hasFocus() && document.visibilityState === "visible");
      await page.waitForTimeout(12000);
      const fps = await page.evaluate(async () => {
        const times = [],
          engine = [];
        let start, next, last;
        let foreground = document.hasFocus() && !document.hidden;
        const lostFocus = () => { foreground = false; };
        window.addEventListener("blur", lostFocus);
        document.addEventListener("visibilitychange", lostFocus);
        await new Promise((resolve) => {
          function frame(t) {
            if (last === undefined) {
              start = t;
              next = start + 1000;
            } else times.push(t - last);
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
        window.removeEventListener("blur", lostFocus);
        document.removeEventListener("visibilitychange", lostFocus);
        times.sort((a, b) => a - b);
        return {
          rafFPS: (times.length * 1000) / (last - start),
          foreground,
          frames: times.length,
          elapsedMs: last - start,
          engineMin: Math.min(...engine),
          p95ms: times[Math.ceil(times.length * 0.95) - 1],
          p99ms: times[Math.ceil(times.length * 0.99) - 1],
          worstMs: times.at(-1),
          over60Budget: times.filter((dt) => dt > 1000 / 60).length,
          over30Budget: times.filter((dt) => dt > 1000 / 30).length,
          engineFPS: engine,
        };
      });
      const screenshot = await page.screenshot({ path: path.join(out, place + "-" + rate + "x.png") });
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
        cpu: os.cpus()[0].model,
        cpuCores: os.cpus().length,
        ramGiB: os.totalmem() / 2 ** 30,
        viewport: page.viewportSize(),
        screenshotSha256: sha256(screenshot),
        assets: Object.fromEntries(assets),
        errors,
        nearModels: await page.evaluate(() => window.stylesNear),
        wardrobe2Models: await page.evaluate(() => window.wardrobe2Loaded || 0),
        bodyPixels: pixels,
        pixelVisible: visibleIds,
        minBodyPixels: Math.min(...pixels),
        chrome: browser.version(),
        visible: await page.evaluate(() => window.stylesVisible),
        ...fps,
      });
      console.log(JSON.stringify(results.at(-1)));
      fs.writeFileSync(path.join(out, "performance.json"), JSON.stringify(results, null, 2));
      const expected = place === "rec" ? 16 : 200;
      if (results.at(-1).wardrobe2Models < 5) failures.push("The Blender models did not finish streaming");
      if (visibleIds !== expected || pixels.length !== expected)
        failures.push(place + " " + rate + "×: expected " + expected + " visible IDs; got " + visibleIds);
      if (errors.length || !fps.foreground || fps.engineFPS.length !== 10 || !fps.engineFPS.every(Number.isFinite))
        failures.push(place + " " + rate + "×: invalid timing window or runtime error");
      if (place === "lawn" && rate === 1 && (fps.rafFPS < 60 || Math.min(...fps.engineFPS) < 60))
        failures.push("200-person Chrome run missed 60 fps");
      if (place === "lawn-mixed" && !(results.at(-1).nearModels > 0 && results.at(-1).nearModels < 200))
        failures.push("Mixed-detail lawn did not draw both tiers");
      if (place !== "rec" && rate === 4 && (fps.rafFPS < 30 || Math.min(...fps.engineFPS) < 30))
        failures.push("200-person Chrome run missed 30 fps under 4× throttling");
      await page.close();
    }
    if (failures.length) throw Error(failures.join("\n"));
  } finally {
    await browser.close();
  }
})().catch((err) => {
  console.error(err);
  process.exitCode = 1;
});
