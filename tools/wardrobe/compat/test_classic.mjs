// Run against a patched copy of the classic repository with three@0.170.0 installed.
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import { createRequire } from "node:module";
import { resolve } from "node:path";
import { pathToFileURL } from "node:url";

const checkout = resolve(process.argv[2]);
const fromClassic = createRequire(resolve(checkout, "src/people.js"));
const load = (file) => import(pathToFileURL(resolve(checkout, file)));
const { createCharacter } = await load("src/character.js");
const { loadPeople } = await load("src/people.js");
const { GLTFLoader } = await import(
  pathToFileURL(fromClassic.resolve("three/addons/loaders/GLTFLoader.js"))
);
const bytes = await readFile(resolve(checkout, "models/campus-people.glb"));
GLTFLoader.prototype.loadAsync = function () {
  return this.parseAsync(bytes.buffer.slice(bytes.byteOffset, bytes.byteOffset + bytes.byteLength), "");
};
const person = createCharacter();
function verify() {
  for (const look of [{ hat: "facecover" }, { hat: "hijab", wardrobe: { v: 1, hat: "niqab" } }]) {
    person.setLook(look);
    const mask = person.root.getObjectByName("opaque-face-cover");
    assert(mask?.isMesh);
    assert.equal(mask.parent.children.length, 1);
    assert(!person.root.getObjectByName("campus-person"));
    person.setLook({ hat: "none" });
    assert(!person.root.getObjectByName("opaque-face-cover"));
  }
}
verify();
await loadPeople();
person.setLook({ hat: "none" });
assert(person.root.getObjectByName("campus-person"), "real skinned library must be ready");
verify();
console.log("PASS classic opaque head before and after the skinned library loads");
