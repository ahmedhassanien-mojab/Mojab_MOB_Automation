// Restores a specific riyal assertion in production MOJ-TC-280 (apply only after the regression cycles).
// Evidence: manual dumps E143, E144, E2319, E2330, E2331 show Saudi prices as "<number> " + U+E900 (icon-font
// riyal glyph); Egyptian prices end with "ج.م".
import fs from 'node:fs';
const root = process.argv[2];
const R = String.raw;
const f = `${root}/maestro/flows/account/MOJ-TC-280.yaml`;
let s = fs.readFileSync(f, 'utf8');
const OLD_RE = R`'^(?s)[^\n]+\n[^\n]+\n[0-9,.]+\s*[^\s0-9ج][^\n]{0,3}(?:\n.*)?$'`;
const NEW_RE = R`'^(?s)[^\n]+\n[^\n]+\n[0-9,.]+ (?:\n.*)?$'`;
const OLD_L = 'label: After switching the catalog prices carry a non-EGP currency token';
const NEW_L = 'label: After switching the catalog shows riyal-denominated prices';
const nRe = s.split(OLD_RE).length - 1;
if (nRe !== 2 || s.split(OLD_L).length !== 2) throw new Error(`anchors: re=${nRe}`);
s = s.split(OLD_RE).join(NEW_RE).split(OLD_L).join(NEW_L);
s = s.replace(R`# 2026-11-22: probe MOJ-TC-996 showed UI36 Saudi card prices end with a short non-EGP currency token
# (not the UI29 bare number, "ر.س", U+FDFC, U+20C1 or "SAR"); the check matches that token.`,
  R`# 2026-11-22: the riyal is the app's icon-font glyph U+E900 after "<number> " in every manual dump
# (E143, E144, E2319, E2330, E2331; UI29-UI34); probe MOJ-TC-996 was consistent with it. The check asserts
# that specific glyph, so the riyal requirement is verified, not just "not EGP".`);
fs.writeFileSync(f, s);
const pp = `${root}/automation/coverage/pilot.json`;
const p = JSON.parse(fs.readFileSync(pp, 'utf8'));
const e = p.find((x) => x.id === 'MOJ-TC-280');
e.checks = e.checks.map((c) => (c === 'After switching the catalog prices carry a non-EGP currency token' ? 'After switching the catalog shows riyal-denominated prices' : c));
fs.writeFileSync(pp, JSON.stringify(p, null, 2) + '\n');
const cp = `${root}/maestro/fixtures/data-contract.json`;
const c = JSON.parse(fs.readFileSync(cp, 'utf8'));
const k = c.cases.find((x) => x.caseId === 'MOJ-TC-280');
k.notes = k.notes.map((n) => n.replace('shows a non-EGP currency token (probe MOJ-TC-996)', 'shows the riyal icon glyph U+E900 after the price (manual E143/E2330; consistent with probe MOJ-TC-996)'));
c.revisionNotes.push('Updated 2026-11-22: MOJ-TC-280 note updated for the specific riyal assertion (U+E900); no expectation values changed.');
fs.writeFileSync(cp, JSON.stringify(c, null, 2) + '\n');
console.log('TC-280 riyal assertion restored');
