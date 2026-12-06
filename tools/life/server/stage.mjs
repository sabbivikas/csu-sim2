// Assemble an isolated test worker from the current relay (which includes life.ticket / life.concession). Never edits relay/.
import {cpSync, readFileSync, writeFileSync, mkdirSync, mkdtempSync} from 'node:fs';
import {execFileSync} from 'node:child_process';
import {resolve, join} from 'node:path';
import {fileURLToPath} from 'node:url';

export function stage() {
  const here = fileURLToPath(new URL('.',import.meta.url));
  const root = resolve(here,'../../..');
  mkdirSync(join(root,'.godot'),{recursive:true});
  const base = mkdtempSync(join(root,'.godot/life-relay-'));
  const dir = join(base,'relay');
  mkdirSync(join(base,'data/wardrobe'),{recursive:true});
  cpSync(join(root,'data/wardrobe/relay.mjs'),join(base,'data/wardrobe/relay.mjs'));
  mkdirSync(join(base,'data/life'),{recursive:true});
  cpSync(join(root,'data/life/venues.json'),join(base,'data/life/venues.json'));
  cpSync(join(root,'data/story'),join(base,'data/story'),{recursive:true});
  // main's food.js reads the dining rooms from the world manifest
  mkdirSync(join(base,'world/manifest_parts'),{recursive:true});
  cpSync(join(root,'world/manifest_parts/polish_restaurants.json'),join(base,'world/manifest_parts/polish_restaurants.json'));
  cpSync(join(root,'relay/src'), join(dir,'src'), {recursive:true});
  cpSync(join(root,'relay/migrations'), join(dir,'migrations'), {recursive:true});
  // The game exports the same catalog it checks out with; the relay's committed copy must be identical, or the
  // client would see a different life_catalog and keep online checkout off.
  const fresh = join(dir,'catalog-export.json');
  execFileSync('godot',['--headless','--path',root,'--log-file',join(dir,'catalog-export.log'),'--script','res://tools/life/server/export.gd','--',fresh],{stdio:'inherit'});
  const want = JSON.parse(readFileSync(fresh,'utf8')).version, have = JSON.parse(readFileSync(join(dir,'src/gen/life.json'),'utf8')).version;
  if (want !== have) throw Error(`relay/src/gen/life.json is stale (${have}); regenerate it: godot --headless --script res://tools/life/server/export.gd -- relay/src/gen/life.json`);
  writeFileSync(join(dir,'wrangler.json'),JSON.stringify({name:'life-proposal-local',main:'src/index.js',
    compatibility_date:'2026-10-01', durable_objects:{bindings:[{name:'SHARD',class_name:'Shard'}]},
    migrations:[{tag:'v1',new_sqlite_classes:['Shard']}],
    d1_databases:[{binding:'DB',database_name:'life-test',database_id:'00000000-0000-4000-8000-000000000000'}]}));
  return dir;
}
