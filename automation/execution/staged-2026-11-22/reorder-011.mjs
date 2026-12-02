// Moves MOJ-TC-011 to run right after MOJ-TC-009 so it executes while the signed-out entry state exists
// (004/006/009/011 all need it; MOJ-TC-005 enters the guest storefront). Apply only between regressions.
import fs from 'node:fs';
const p = `${process.argv[2]}/automation/coverage/pilot.json`;
const reg = JSON.parse(fs.readFileSync(p, 'utf8'));
const i = reg.findIndex((e) => e.id === 'MOJ-TC-011');
const j = reg.findIndex((e) => e.id === 'MOJ-TC-009');
if (i < 0 || j < 0) throw new Error('ids');
const before = reg.map((e) => e.id).join(',');
const [e] = reg.splice(i, 1);
reg.splice(j + 1, 0, e);
const sameSet = [...before.split(',')].sort().join() === reg.map((x) => x.id).sort().join();
if (!sameSet) throw new Error('set changed');
fs.writeFileSync(p, JSON.stringify(reg, null, 2) + '\n');
console.log(reg.slice(0, 6).map((x) => x.id).join(' '), '... total', reg.length);
