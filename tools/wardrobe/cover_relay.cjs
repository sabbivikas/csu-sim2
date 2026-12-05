const assert = require("node:assert/strict");
const { setTimeout: delay } = require("node:timers/promises");

module.exports = async function testCoverage(open, base) {
  const wearer = await open("covered wearer");
  const full = await open("full veil peer", true);
  const mask = await open("placeholder peer", true);
  const legacy = await open("unmodified peer", true);
  for (const [client, v] of [
    [wearer, 2],
    [full, 2],
    [mask, 1],
  ]) {
    client.send({ t: "cover", v });
    assert.equal((await client.wait("cover")).v, v);
  }
  wearer.send({ t: "acct" });
  const account = await wearer.wait("acct", 8000);
  let id;
  for (const c of [wearer, full, mask, legacy]) {
    c.send({ t: "hello", look: base });
    const welcome = await c.wait("welcome");
    if (c === wearer) id = welcome.id;
    c.send({ t: "s", x: c === wearer ? 140 : 160, y: 0, z: 3, h: 0, r: 0, v: 0 });
  }
  for (const c of [full, mask, legacy]) await c.wait((m) => m.t === "join" && m.id === id, 5000, true);

  const look = { ...base, hat: "facecover", wardrobe: { v: 1, hat: "niqab" } };
  const beforeChange = legacy.msgs.length;
  const change = Date.now();
  wearer.send({ t: "profile", look, name: "Covered" });
  const peerEvent = (t) => (m) => m.t === t && m.id === id && m._at >= change;
  const removal = await legacy.wait(peerEvent("leave"), 5000, true);
  assert.equal((await full.wait(peerEvent("look"), 5000, true)).look.wardrobe.hat, "niqab");
  assert.deepEqual((await mask.wait(peerEvent("look"), 5000, true)).look, {
    hat: "facecover",
    name: "Covered",
  });
  const late = await open("late unmodified client", true);
  late.send({ t: "hello", look: base });
  await late.wait("welcome");
  late.send({ t: "s", x: 160, y: 0, z: 3, h: 0, r: 0, v: 0 });
  await late.wait((m) => m.t === "join" && m.id !== id, 5000, true);
  await delay(800);
  for (const c of [legacy, late]) {
    assert.equal(
      c.msgs
        .slice(c === legacy ? beforeChange : 0)
        .filter((m) => (m.t === "join" || m.t === "look") && m.id === id).length,
      0,
    );
    assert.equal(
      c.msgs
        .slice(c === legacy ? c.msgs.indexOf(removal) + 1 : 0)
        .filter((m) => m.t === "snap" && m.p.some((p) => p[0] === id)).length,
      0,
    );
  }
  const recovery = await open("unmodified recovery");
  recovery.send({ t: "recover", code: account.code });
  for (let i = 0; i < 40 && !recovery.closed; i++) await delay(50);
  assert.equal(recovery.closed, true);
  assert.equal(
    recovery.msgs.some((m) => m.t === "acct"),
    false,
  );
  const restore = Date.now();
  wearer.send({ t: "look", look: base });
  await legacy.wait((m) => m.t === "join" && m.id === id && m._at >= restore, 5000, true);
  console.log(
    "PASS covered transition, separate full/mask projections, legacy leave, hidden joins and recovery",
  );
};
