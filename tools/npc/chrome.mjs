// A local Web export in isolated Chrome profiles. CDP throttles the actual game renderer.
import { createRequire } from "node:module";
import { readFileSync, mkdirSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { spawn } from "node:child_process";
import { createServer } from "node:net";
import { once } from "node:events";
import assert from "node:assert/strict";

const { chromium } = createRequire(import.meta.url)("playwright");
const [base, fixture, output, mode = "all"] = process.argv.slice(2);
assert.equal(new URL(base).hostname, "127.0.0.1");
const scenes = JSON.parse(readFileSync(fixture));
mkdirSync(output, { recursive: true });
const browser = await chromium.launch({
  channel: "chrome",
  headless: true,
  args: [
    "--enable-gpu",
    "--disable-backgrounding-occluded-windows",
    "--disable-renderer-backgrounding",
  ],
});
const errors = [];
const cameras = {
  peak: [10, 5.5, 10],
  lawn: [7, 5, 10],
  friends: [-4, 2.5, -7],
  library: [4, 2.1, 2],
  lunch: [-4, 2.7, 5],
  rain: [-8, 1.7, 1],
};

async function open(key, probe = true, relay = "off", aimOffset = 0) {
  const s = scenes[key];
  const context = await browser.newContext({
    viewport: { width: 1280, height: 720 },
    deviceScaleFactor: 1,
  });
  await context.route("**/*", (r) =>
    new URL(r.request().url()).hostname === "127.0.0.1"
      ? r.continue()
      : r.abort(),
  );
  const page = await context.newPage();
  page.on("console", (m) => {
    if (/SCRIPT ERROR|Parse Error|Failed to load script/.test(m.text())) {
      errors.push(m.text());
      console.error(m.text());
    }
  });
  page.on("pageerror", (e) => errors.push(String(e)));
  // Only the civil clock is controlled. RAF and performance.now() use the real machine clock.
  await page.addInitScript((t) => {
    const Original = Date;
    window.npcEpoch = t;
    window.npcStarted = null;
    const now = () =>
      Math.floor(
        window.npcEpoch * 1000 +
          (window.npcStarted === null
            ? 0
            : performance.now() - window.npcStarted),
      );
    window.Date = class extends Original {
      constructor(...args) {
        super(...(args.length ? args : [now()]));
      }
      static now() {
        return now();
      }
    };
  }, s.unix);
  const pos = s.p,
    offset = cameras[key];
  const cam = pos.map((v, i) => v + offset[i] + (i === 0 ? aimOffset : 0));
  const target = pos.map((v, i) => v + (i === 1 ? 0.95 : 0));
  const q = new URLSearchParams({
    notitle: "",
    nohud: "",
    server: relay,
    "econ-offline": "",
    weather: s.weather === "wet" ? "rain" : "off",
    cam: [...cam, ...target].join(","),
    fov: "63",
    at: [cam[0], cam[2]].join(","),
  });
  if (probe) q.set("npc-debug", "");
  if (aimOffset) q.set("crowds-walkers", "0");
  if (["rain", "library", "lunch"].includes(key)) {
    q.set("inside", "");
    q.set("inside-at", [cam[0], pos[1] + 0.12, cam[2], 0].join(","));
  }
  await page.goto(base + "?" + q);
  await page.waitForFunction(
    () =>
      window.csuPlayableAt &&
      window.csuStats &&
      (!location.search.includes("npc-debug") || window.csuNpc),
    {},
    { timeout: 90000 },
  );
  await page.waitForTimeout(1800);
  return { page, context };
}
try {
  if (mode === "all" || mode === "capture") {
    for (const key of Object.keys(scenes).filter((k) => k !== "peak")) {
      const { page, context } = await open(key);
      for (const [idx, sec] of [0, 1.6, 3.2].entries()) {
        await page.evaluate(
          (t) => (window.npcEpoch = t),
          scenes[key].unix + sec,
        );
        await page.waitForFunction(
          (t) => window.csuNpc?.tick === Math.floor(t * 5),
          scenes[key].unix + sec,
          { timeout: 8000 },
        );
        await page.waitForTimeout(250);
        await page.screenshot({
          path: join(output, key + idx + ".jpg"),
          type: "jpeg",
          quality: 89,
        });
      }
      console.log("captured", key);
      await context.close();
    }
  }
  if (mode === "all" || mode === "sync") {
    const socket = createServer();
    socket.listen(0, "127.0.0.1");
    await once(socket, "listening");
    const port = socket.address().port;
    await new Promise((r) => socket.close(r));
    const mock = spawn(
      process.execPath,
      ["tools/net/mock_relay.mjs", String(port)],
      { stdio: ["ignore", "pipe", "pipe"] },
    );
    try {
      await new Promise((resolve, reject) => {
        mock.stdout.on("data", (line) => {
          if (line.toString().includes("listening on")) resolve();
        });
        mock.once("exit", (code) => reject(Error("mock relay exited " + code)));
      });
      const relay = "ws://127.0.0.1:" + port;
      const a = await open("lawn", true, relay),
        b = await open("lawn", true, relay, 3);
      for (const { page } of [a, b])
        await page.waitForFunction(
          () => window.csuStats?.net?.online && window.csuStats.net.peers === 1,
        );
      for (const sec of [0, 9.2, 91.6]) {
        const t = scenes.lawn.unix + sec;
        for (const { page } of [a, b]) {
          await page.evaluate((t) => (window.npcEpoch = t), t);
          await page.waitForFunction(
            (t) => window.csuNpc?.tick === Math.floor(t * 5),
            t,
          );
        }
        assert.deepEqual(
          await a.page.evaluate(() => window.csuNpc.named),
          await b.page.evaluate(() => window.csuNpc.named),
        );
      }
      await a.context.close();
      await b.context.close();
    } finally {
      mock.kill();
    }
    console.log(
      "two local mock-relay web clients: 64 named positions and activities match at three clock samples with different cameras and background crowd limits",
    );
  }
  if (mode === "all" || mode === "bench") {
    const readings = [];
    for (const rate of [1, 4]) {
      const { page, context } = await open("peak", false);
      const cdp = await context.newCDPSession(page);
      await cdp.send("Emulation.setCPUThrottlingRate", { rate });
      await page.evaluate(() => {
        window.npcStarted = performance.now();
      });
      await page.waitForTimeout(2500);
      const measurement = await page.evaluate(
        () =>
          new Promise((resolve) => {
            const start = performance.now(),
              frames = [];
            let last = start;
            function sample(t) {
              if (t > last) frames.push(t - last);
              last = t;
              if (t - start < 12000) {
                requestAnimationFrame(sample);
                return;
              }
              frames.sort((a, b) => a - b);
              resolve({
                raf_fps: (frames.length * 1000) / (t - start),
                p95_ms: frames[Math.floor(frames.length * 0.95)],
                worst_ms: frames.at(-1),
                game_fps: window.csuStats.fps,
                game_p95_ms: window.csuStats.p95_ms,
                chunks: window.csuStats.chunks,
                draw_calls: window.csuStats.draw_calls,
              });
            }
            requestAnimationFrame(sample);
          }),
      );
      readings.push({ rate, ...measurement });
      console.log("bench", JSON.stringify(readings.at(-1)));
      await context.close();
    }
    writeFileSync(
      join(output, "benchmark.json"),
      JSON.stringify(readings, null, 2),
    );
  }
  assert.deepEqual(errors, []);
} finally {
  await browser.close();
}
