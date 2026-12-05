// Run against a local export. The mock old relay ignores the coverage offer.
const { chromium } = require("playwright");
const assert = require("node:assert/strict");
const base = process.argv[2] || "http://127.0.0.1:18646";
if (!["127.0.0.1", "localhost"].includes(new URL(base).hostname)) throw Error("Use a loopback export");
(async () => {
  const browser = await chromium.launch({ channel: "chrome", headless: true });
  try {
    const page = await browser.newPage({ viewport: { width: 720, height: 820 } });
    await page.addInitScript(() => {
      localStorage.setItem(
        "csu.look",
        JSON.stringify({ name: "CoverTest", hat: "niqab", facialHair: "fullbeard" }),
      );
    });
    let socket,
      kitRequests = 0;
    const messages = [];
    await page.routeWebSocket("**/wardrobe-test", (ws) => {
      socket = ws;
      ws.onMessage((data) => messages.push(JSON.parse(data)));
    });
    await page.route("**/*", (route) => {
      const url = new URL(route.request().url());
      if (url.pathname.endsWith("/wardrobe/pieces.json") && ++kitRequests === 1)
        return route.fulfill({ status: 200, contentType: "application/json", body: '{"hat/niqab":[]}' });
      return url.origin === base || url.protocol === "blob:" ? route.continue() : route.abort();
    });
    const relay = base.replace(/^http/, "ws") + "/wardrobe-test";
    await page.goto(base + "/?notitle&avatar-editor&weather=off&server=" + encodeURIComponent(relay));
    await page.waitForFunction(() => window.csuPlayableAt);
    await page.waitForTimeout(4200);
    assert(messages.some((m) => m.t === "cover" && m.v === 2));
    assert(
      !messages.some((m) => ["hello", "look", "profile"].includes(m.t)),
      "old relay received protected appearance",
    );
    const saved = await page.evaluate(() => [
      localStorage.getItem("csu.look"),
      JSON.parse(localStorage.getItem("csu.look.covered")).hat,
    ]);
    assert.deepEqual(saved, ["{}", "niqab"]);
    socket.send(JSON.stringify({ t: "cover", v: 2 }));
    for (let i = 0; i < 50 && !messages.some((m) => m.t === "hello"); i++) await page.waitForTimeout(100);
    const hello = messages.find((m) => m.t === "hello");
    assert.equal(hello?.look?.hat, "facecover");
    assert.equal(hello?.look?.wardrobe?.hat, "niqab");
    assert(kitRequests >= 2, "incomplete kit must be retried");
    console.log(
      "PASS old relay timeout withheld look, protected save isolated, compatible ACK unlocked join and kit retried",
    );
  } finally {
    await browser.close();
  }
})().catch((e) => {
  console.error(e);
  process.exitCode = 1;
});
