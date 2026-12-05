// Assemble an isolated proposal worker from the current relay. Never edits relay/.
// Anchor checks intentionally stop staging if an upstream protocol hook changes.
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
  // main's food.js reads the dining rooms from the world manifest
  mkdirSync(join(base,'world/manifest_parts'),{recursive:true});
  cpSync(join(root,'world/manifest_parts/polish_restaurants.json'),join(base,'world/manifest_parts/polish_restaurants.json'));
  cpSync(join(root,'relay/src'), join(dir,'src'), {recursive:true});
  cpSync(join(root,'relay/migrations'), join(dir,'migrations'), {recursive:true});
  cpSync(join(here,'receipts.sql'), join(dir,'migrations/0003_life_receipts.sql'));
  cpSync(join(here,'box_office.mjs'), join(dir,'src/box_office.mjs'));
  cpSync(join(here,'purchase.mjs'), join(dir,'src/life.mjs'));
  execFileSync('godot',['--headless','--path',root,'--log-file',join(dir,'catalog-export.log'),'--script','res://tools/life/server/export.gd','--',join(dir,'src/life.json')],{stdio:'inherit'});
  const install = (file, changes) => {
    const path = join(dir,'src',file);
    let source = readFileSync(path,'utf8');
    for (const [before, after] of changes) {
      if (source.split(before).length !== 2) throw Error('Update the proposed integration hook in '+file+': '+before);
      source = source.replace(before,after);
    }
    writeFileSync(path,source);
  };
  install('econ.js',[
    ["import { FOOD_CATALOG_VERSION }", "import LIFE from './life.json';\nimport { FOOD_CATALOG_VERSION }"],
    ['food_catalog: FOOD_CATALOG_VERSION','food_catalog: FOOD_CATALOG_VERSION, life_catalog: LIFE.version'],
  ]);
  install('shard.js',[
    ["import { runFood }", "import { runLife } from './life.mjs';\nimport LIFE from './life.json';\nimport { runFood }"],
    ["const food = a ===", "const life = a === 'life.ticket' || a === 'life.concession';\n    const food = a ==="],
    ['if (!food &&','if (!food && !life &&'],
    ['r = food', 'r = life ? await runLife(this.env.DB, pid, a, p, () => c.pid === pid && !c.hopping && this.conns.has(c.ws) ? c.foodPosition : null, this.foodClock, LIFE) : food'],
    ['if (food && r.ok && !st)', 'if ((food || life) && r.ok && !st)'],
  ]);
  writeFileSync(join(dir,'wrangler.json'),JSON.stringify({name:'life-proposal-local',main:'src/index.js',
    compatibility_date:'2026-10-01', durable_objects:{bindings:[{name:'SHARD',class_name:'Shard'}]},
    migrations:[{tag:'v1',new_sqlite_classes:['Shard']}],
    d1_databases:[{binding:'DB',database_name:'life-test',database_id:'00000000-0000-4000-8000-000000000000'}]}));
  return dir;
}
