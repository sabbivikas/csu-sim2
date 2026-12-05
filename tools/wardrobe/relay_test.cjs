// Local-only relay + SQLite integration. Uses Miniflare and esbuild from the
// repo's existing Wrangler dev dependency. No account, routes or remote DB.
const { Miniflare, convertV4MiniflareOptions } = require("miniflare");
const { build } = require("esbuild");
const { readFileSync, mkdtempSync, writeFileSync, rmSync } = require("node:fs");
const { tmpdir } = require("node:os");
const { join: joinPath } = require("node:path");
const assert = require("node:assert/strict");
const { spawn } = require("node:child_process");
const run = (file, args) =>
  new Promise((resolve, reject) => {
    const child = spawn(process.execPath, [file, ...args], { stdio: "inherit" });
    child.once("error", reject);
    child.once("exit", (code) => (code === 0 ? resolve() : reject(Error(file + " exited " + code))));
  });

(async () => {
  const { Client, LOOK } = await import("../../relay/test/client.mjs");
  const bundle = await build({
    entryPoints: ["relay/src/index.js"],
    write: false,
    bundle: true,
    format: "esm",
    external: ["cloudflare:workers"],
  });
  for (const mode of ["one", "zones"]) {
    const options = {
      cf: false,
      modules: true,
      script: bundle.outputFiles[0].text,
      compatibilityDate: "2026-10-01",
      host: "127.0.0.1",
      port: 0,
      bindings: { SHARDS: mode },
      durableObjects: { SHARD: { className: "Shard", useSQLite: true } },
      d1Databases: ["DB"],
      outboundService: () => new Response(null, { status: 403 }),
    };
    const mf = new Miniflare(convertV4MiniflareOptions ? convertV4MiniflareOptions(options) : options);
    const clients = [];
    try {
      const url = (await mf.ready).toString().replace(/^http/, "ws");
      const db = await mf.getD1Database("DB");
      const schema = readFileSync("relay/migrations/0001_init.sql", "utf8");
      // D1 exec splits multi-line statements at newlines. Supply complete SQL
      // statements as lines, including the body of the optimistic-version trigger.
      const sql = schema
        .replace(/--[^\n]*/g, "")
        .replace(/\s+/g, " ")
        .trim();
      const stmts = sql.split(/;(?=\s*(?:CREATE|$))/i).filter(Boolean);
      for (const statement of stmts) await db.prepare(statement.trim()).run();
      const open = async (tag, east = false) => {
        const endpoint = new URL(url);
        if (east && mode === "zones") endpoint.searchParams.set("shard", "z-east");
        const c = await new Client(endpoint.toString(), tag).open();
        clients.push(c);
        return c;
      };
      const a = await open("wardrobe A"),
        b = await open("wardrobe B");
      a.send({ t: "acct" });
      const account = await a.wait("acct", 8000);
      const wardrobe = {
        v: 1,
        hat: "sporthijab",
        top: "aodai",
        hair: "boxbraids",
        outerwear: "puffer",
        textile: "plaid",
        audio: "earbuds",
        forehead: "bindi",
        eyes: 4,
        scarf: "yes",
        bagColor: 0x006747,
        bag: "sling", bottom: "baggy", shoes: "runner", hatclip: "claw",
        dyes2: { topColor: 0xab7485, pants: 0x473126 }, // wardrobe2
      };
      const look = { ...LOOK, hat: "hijab", top: "shirt", hair: "braids", wardrobe };
      a.send({ t: "hello", look });
      const wa = await a.wait("welcome");
      b.send({ t: "hello", look: LOOK });
      await b.wait("welcome");
      for (const [i, c] of clients.entries()) c.send({ t: "s", x: -6 + i, y: 0, z: 3, h: 0, r: 0, v: 0 });
      const join = await b.wait((m) => m.t === "join" && m.id === wa.id);
      assert.deepEqual(join.look.wardrobe, wardrobe);
      assert.equal(join.look.hat, "hijab");
      assert.equal(join.look.wardrobe.hat, "sporthijab");
      const updated = { ...wardrobe, audio: "headphones" };
      a.send({
        t: "profile",
        name: "Wardrobe",
        look: { ...look, wardrobe: { ...updated, unexpected: "drop" } },
      });
      const peer = await b.wait((m) => m.t === "look" && m.id === wa.id);
      assert.deepEqual(peer.look.wardrobe, updated);
      const temp = mkdtempSync(joinPath(tmpdir(), "styles-peer-"));
      try {
        const fixture = joinPath(temp, "messages.json");
        writeFileSync(fixture, JSON.stringify({ join, changed: peer }));
        await new Promise((resolve, reject) => {
          const child = spawn(
            "godot",
            ["--headless", "--path", ".", "--script", "res://tools/wardrobe/test_peer.gd", "--", fixture],
            { stdio: "inherit" },
          );
          child.once("error", reject);
          child.once("exit", (code) =>
            code === 0 ? resolve() : reject(Error("peer render exited " + code)),
          );
        });
      } finally {
        rmSync(temp, { recursive: true, force: true });
      }
      const recovered = await open("wardrobe recovered");
      recovered.send({ t: "recover", code: account.code });
      assert.deepEqual((await recovered.wait("acct", 8000)).look, peer.look);
      console.log("PASS", mode, "join, profile, peer appearance, validated SQLite recovery");
      for (const c of clients.splice(0)) c.close();
      await require("./cover_relay.cjs")(open, LOOK);
      for (const c of clients.splice(0)) c.close();
      await run("relay/test/protocol.test.mjs", [url, mode]);
    } finally {
      for (const c of clients) c.close();
      await mf.dispose();
    }
  }
})().catch((e) => {
  console.error(e);
  process.exitCode = 1;
});
