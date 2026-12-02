import { readFile, readdir, writeFile } from 'node:fs/promises';
import { dirname, relative, resolve, sep } from 'node:path';
import { fileURLToPath } from 'node:url';
import { assertionCommands, parseMaestroCommands } from './flow-contract.mjs';

const root = fileURLToPath(new URL('../../', import.meta.url));
// Optional: --flows <dir> and --out <file> lint another flow folder (e.g. maestro/drafts)
// without overwriting the Phase 1 report. Defaults are unchanged.
const argValue = (flag, fallback) => {
  const index = process.argv.indexOf(flag);
  return index >= 0 ? process.argv[index + 1] : fallback;
};
const flowRoot = resolve(root, argValue('--flows', 'maestro/flows'));
const reusableRoot = resolve(root, 'maestro/reusable');
const outputPath = resolve(root, argValue('--out', 'automation/execution/phase1-static-lint.md'));
const toRepoPath = (path) => relative(root, path).split(sep).join('/');

async function yamlFiles(directory) {
  const result = [];
  for (const entry of await readdir(directory, { withFileTypes: true })) {
    const path = resolve(directory, entry.name);
    if (entry.isDirectory()) result.push(...await yamlFiles(path));
    else if (entry.isFile() && entry.name.endsWith('.yaml')) result.push(path);
  }
  return result.sort();
}

const flowFiles = await yamlFiles(flowRoot);
const reusableFiles = await yamlFiles(reusableRoot);
const coordinateTaps = [];
const fixedWaits = [];
const clearStateTrue = [];
const missingStartHelper = [];
const noAssertions = [];

for (const path of [...flowFiles, ...reusableFiles]) {
  const source = await readFile(path, 'utf8');
  const commands = parseMaestroCommands(source);
  for (const command of commands) {
    if (command.name === 'tapOn' && command.point) {
      coordinateTaps.push({
        file: toRepoPath(path), line: command.pointLine ?? command.line,
        control: command.label ?? (command.text ? `text: ${command.text}` : 'tapOn (coordinate-only)'),
        point: command.point,
      });
    }
    if (command.name === 'wait' || command.name === 'sleep') {
      fixedWaits.push({ file: toRepoPath(path), line: command.line, wait: command.inlineValue || command.block.trim() });
    }
  }
  const trueClear = [...source.matchAll(/^\s*clearState\s*:\s*true\s*$/gim)];
  for (const match of trueClear) {
    const line = source.slice(0, match.index).split(/\r?\n/).length;
    clearStateTrue.push({ file: toRepoPath(path), line });
  }
  if (flowFiles.includes(path)) {
    const hasReusableRunFlow = commands.some((command) => command.name === 'runFlow' &&
      /(?:\.\.\/)?(?:\.\.\/)?reusable\//i.test(`${command.inlineValue}\n${command.block}`));
    if (!hasReusableRunFlow) missingStartHelper.push(toRepoPath(path));
    if (!assertionCommands(source).length) noAssertions.push(toRepoPath(path));
  }
}

const table = (headers, rows) => [
  `| ${headers.join(' | ')} |`,
  `| ${headers.map(() => '---').join(' | ')} |`,
  ...rows.map((row) => `| ${row.map((item) => String(item).replace(/\|/g, '\\|').replace(/\r?\n/g, ' ')).join(' | ')} |`),
].join('\n');
const findings = (items, columns, project) => items.length
  ? table(columns, items.map(project))
  : '_None found._';

const report = [
  '# Maestro static lint — Phase 1',
  '',
  `Generated ${new Date().toISOString()}. Scanned ${flowFiles.length} test flows and ${reusableFiles.length} reusable flows. This report is static and does not execute Maestro or contact a device.`,
  '',
  '## Summary',
  '',
  `- Relative-coordinate taps: **${coordinateTaps.length}**`,
  `- Fixed waits: **${fixedWaits.length}**`,
  `- ` + '`clearState: true`' + ` occurrences: **${clearStateTrue.length}**`,
  `- Test flows missing a reusable start-state helper: **${missingStartHelper.length}**`,
  `- Test flows with no assertion command: **${noAssertions.length}**`,
  '',
  '## Relative-coordinate taps',
  '',
  findings(coordinateTaps, ['File', 'Line', 'Control', 'Coordinate'], (item) => [item.file, item.line, item.control, item.point]),
  '',
  '## Fixed waits',
  '',
  findings(fixedWaits, ['File', 'Line', 'Command'], (item) => [item.file, item.line, item.wait]),
  '',
  '## `clearState: true`',
  '',
  findings(clearStateTrue, ['File', 'Line'], (item) => [item.file, item.line]),
  '',
  '## Test flows missing a reusable start-state helper',
  '',
  missingStartHelper.length ? missingStartHelper.map((file) => `- ${file}`).join('\n') : '_None found._',
  '',
  '## Test flows with no assertion command',
  '',
  noAssertions.length ? noAssertions.map((file) => `- ${file}`).join('\n') : '_None found._',
  '',
  'Coordinate taps and missing helpers are findings for review, not failures of the lint script. A reusable helper is recognized when a test flow references a file under `maestro/reusable/`. Fixed waits are literal `wait` or `sleep` commands; event-based waits are not classified as fixed delays.',
  '',
].join('\n');

await writeFile(outputPath, report, 'utf8');
console.log(`Wrote ${toRepoPath(outputPath)}: ${flowFiles.length} test flows, ${coordinateTaps.length} coordinate taps, ${fixedWaits.length} fixed waits, ${clearStateTrue.length} clearState:true, ${missingStartHelper.length} missing helpers, ${noAssertions.length} without assertions.`);
