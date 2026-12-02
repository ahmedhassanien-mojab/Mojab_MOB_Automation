// Maestro text selectors are full-match regexes; all patterns here are already anchored ^...$.
const cases = [
  ['TC-042 Categories', String.raw`^التصنيفات$`, String.raw`^التصنيفات\s+عرض الكل$`,
    ['التصنيفات\nعرض الكل'], ['التصنيفات', 'التصنيفات\n1']],
  ['TC-042 Featured brands', String.raw`^العلامات التجارية المميزة$`, String.raw`^العلامات التجارية المميزة\s+عرض الكل$`,
    ['العلامات التجارية المميزة\nعرض الكل'], []],
  ['TC-042 Perfume', String.raw`^تسوق عالم العطور$`, String.raw`^تسوق\s+عالم العطور$`,
    ['تسوق\nعالم العطور'], ['تسوق الان']],
  ['TC-042 Looks (final)', String.raw`^اكتشف الاطلالات الساحرة$`, String.raw`^اكتشف الاطلالات الساحرة\s+عرض الكل$`,
    ['اكتشف الاطلالات الساحرة\nعرض الكل'], ['اكتشف الاطلالات الساحرة\nتسوق منتجات سيلينا غوميز']],
  ['TC-111 Nike collections', String.raw`^مجموعات نايكي$`, String.raw`^مجموعات\s+نايكي$`,
    ['مجموعات  نايكي'], ['مجموعات  زارا']],
  ['TC-111 profile count', String.raw`^14 منتجات$`, String.raw`^14 منتج$`,
    ['14 منتج'], ['نايكي\n14 منتجات\n  |  ', '4 منتج', '140 منتج']],
  ['TC-111 opened collection', String.raw`^مختارات نايكي$`, String.raw`^مختارات نايكي(?:\s+مختارات نايكي)?$`,
    ['مختارات نايكي\nمختارات نايكي', 'مختارات نايكي'], ['مختارات كاسيو']],
  ['TC-117 Casio collections', String.raw`^مجموعات كاسيو$`, String.raw`^مجموعات\s+كاسيو$`,
    ['مجموعات  كاسيو'], ['مجموعات  نايكي']],
];
let problems = 0;
for (const [name, oldPattern, newPattern, positives, negatives] of cases) {
  const oldRe = new RegExp(oldPattern);
  const newRe = new RegExp(newPattern);
  for (const sample of positives) {
    const ok = newRe.test(sample);
    if (!ok) problems += 1;
    console.log(`${name.padEnd(26)} rendered ${JSON.stringify(sample).padEnd(40)} old:${oldRe.test(sample) ? 'match' : 'NO   '} new:${ok ? 'match' : 'NO (!)'}`);
  }
  for (const sample of negatives) {
    const bad = newRe.test(sample);
    if (bad) problems += 1;
    console.log(`${name.padEnd(26)} must-not ${JSON.stringify(sample).padEnd(40)} new:${bad ? 'MATCHES (!)' : 'no-match'}`);
  }
}
console.log(problems ? `${problems} problem(s)` : 'All new selectors match the rendered labels; no negative sample matches.');
process.exitCode = problems ? 1 : 0;
