// Local D1 test entry point. Keep the same advancing clock for position age and receipts,
// but start at Friday lunch so the real catalog is repeatable even on nights and holidays.
export { default } from '../src/index.js';
import { Shard as CampusShard } from '../src/shard.js';

export class Shard extends CampusShard {
  constructor(ctx, env) {
    super(ctx, env);
    const offset = Date.parse('2026-12-04T12:15:00-05:00') - Date.now();
    this.foodClock = () => Date.now() + offset;
  }
}
