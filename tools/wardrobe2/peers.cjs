// Two independent Chrome profiles against an exported game and an in-memory local relay.
const { chromium } = require("playwright");
const { Miniflare, convertV4MiniflareOptions } = require("miniflare");
const { build } = require("esbuild");
const fs = require("node:fs/promises");
const path = require("node:path");
const assert = require("node:assert/strict");

async function main() {
  const base = new URL(process.argv[2] || "http://127.0.0.1:18654");
  assert(["127.0.0.1", "localhost"].includes(base.hostname));
  const dir = path.resolve("shots/wardrobe2/peers");
  await fs.mkdir(dir, { recursive: true });
  const bundle = await build({ entryPoints: ["relay/src/index.js"], bundle: true, write: false,
    format: "esm", external: ["cloudflare:workers"] });
  const config = { cf: false, modules: true, script: bundle.outputFiles[0].text, compatibilityDate: "2026-10-01",
    host: "127.0.0.1", port: 0, bindings: { SHARDS: "one" },
    durableObjects: { SHARD: { className: "Shard", useSQLite: true } }, d1Databases: ["DB"],
    outboundService: () => new Response(null, { status: 403 }) };
  const relay = new Miniflare(convertV4MiniflareOptions ? convertV4MiniflareOptions(config) : config);
  const browsers = [];
  try {
    const endpoint = (await relay.ready).href.replace(/^http/, "ws");
    const db = await relay.getD1Database("DB");
    for (const file of (await fs.readdir("relay/migrations")).filter(n => n.endsWith(".sql")).sort()) {
      const sql = (await fs.readFile(path.join("relay/migrations", file),"utf8")).replace(/--[^\n]*/g, "").replace(/\s+/g," ").trim();
      for (const stmt of sql.split(/;(?=\s*(?:CREATE|$))/i).filter(Boolean)) await db.prepare(stmt.trim()).run();
    }
    const looks = [
      { name:"Juniper", hat:"niqab", top:"quarterzip", bottom:"cargo", shoes:"runner", bag:"sling",
        dyes2:{topColor:0x9d495d}, hatColor:0x27406b },
      { name:"Cedar", top:"graphic", bottom:"baggy", hair:"curtain", shoes:"platform", bag:"crossbody",
        dyes2:{topColor:0xc99a51} }
    ];
    const pages = [], received = [[],[]], errors = [];
    for (let i=0;i<2;i++) {
      const browser = await chromium.launch({channel:"chrome",headless:false,
        args:["--disable-backgrounding-occluded-windows","--disable-renderer-backgrounding","--disable-background-timer-throttling"]});
      browsers.push(browser);
      const page = await browser.newPage({viewport:{width:1000,height:700},serviceWorkers:"block"});
      pages.push(page);
      await page.addInitScript(l => {
        if (l.hat === "niqab") {
          localStorage.setItem("csu.look.covered",JSON.stringify(l));
          localStorage.setItem("csu.look","{}");
        } else localStorage.setItem("csu.look",JSON.stringify(l));
      },looks[i]);
      await page.route("**/*",r => {
        const u=new URL(r.request().url());
        return ["127.0.0.1","localhost"].includes(u.hostname) || u.protocol==="blob:" ? r.continue() : r.abort();
      });
      page.on("pageerror",e=>errors.push(e.message));
      page.on("console",msg=>{if(/SCRIPT ERROR|Parse Error|SHADER ERROR/.test(msg.text())) errors.push(msg.text());});
      page.on("websocket",ws=>ws.on("framereceived",({payload})=>{
        const msg=JSON.parse(payload);
        if (["join","look"].includes(msg.t) && msg.look?.name===looks[1-i].name) received[i].push(msg.look);
        if (msg.t==="welcome") for (const p of (msg.peers || msg.players || [])) {
          if (p.look?.name===looks[1-i].name) received[i].push(p.look);
        }
      }));
      const x=i===0?-231.65:-229.85, target=i===0?-229.85:-231.65;
      const params=new URLSearchParams({notitle:"",inside:"","inside-at":[x,.1,147.3+i*.3,0].join(","),
        cam:[target-.8,1.7,144.6,target,1.05,147.5].join(","),weather:"off",server:endpoint});
      await page.goto(base.origin+"/?"+params);
      await page.waitForFunction(()=>window.csuPlayableAt && window.csuStats?.net?.online,null,{timeout:90000});
    }
    for (let i=0;i<2;i++) {
      await pages[i].waitForFunction(()=>window.wardrobe2Loaded>0,null,{timeout:60000});
      for(let n=0;n<80 && !received[i].length;n++) await pages[i].waitForTimeout(150);
      const sent=received[i].at(-1), expected=looks[1-i];
      assert(sent,"remote join or profile received");
      assert.equal(sent.wardrobe.top,expected.top); assert.equal(sent.wardrobe.bottom,expected.bottom);
      assert.deepEqual(sent.wardrobe.dyes2,expected.dyes2);
      if(expected.hat==="niqab") assert.equal(sent.hat,"facecover");
      await pages[i].bringToFront();
      await pages[i].waitForTimeout(800);
      await pages[i].screenshot({path:path.join(dir,"view-"+i+".png")});
    }
    assert.deepEqual(errors,[]);
    console.log("PASS both game clients received the other outfit, custom dye and safe face projection");
  } finally {
    for(const b of browsers) await b.close();
    await relay.dispose();
  }
}
main().catch(err=>{console.error(err);process.exitCode=1;});
