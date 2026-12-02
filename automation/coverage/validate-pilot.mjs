import { readFile } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';
import { relative, resolve, sep, isAbsolute } from 'node:path';
import { parseMaestroCommands, validatePilotContracts } from './flow-contract.mjs';

const root = fileURLToPath(new URL('../../', import.meta.url));
const pilotRegistry = 'automation/coverage/pilot.json';
// Optional: --registry <path> validates another registry with the same shape (e.g. drafts.json).
const registryFlag = process.argv.indexOf('--registry');
const registryPath = registryFlag >= 0 ? process.argv[registryFlag + 1] : pilotRegistry;
const readJson = async (path) => JSON.parse((await readFile(resolve(root, path), 'utf8')).replace(/^﻿/, ''));
const pilot = await readJson(registryPath);
const caseFlag = process.argv.indexOf('--case');
const selectedId = caseFlag >= 0 ? process.argv[caseFlag + 1] : null;
const errors = await validatePilotContracts(root, pilot, selectedId);

// Extra checks for any non-pilot registry (drafts). The default pilot validation is unchanged.
const isInside = (parent, child) => {
  const rel = relative(parent, child);
  return rel !== '' && !rel.startsWith('..') && !isAbsolute(rel);
};
if (resolve(root, registryPath) !== resolve(root, pilotRegistry)) {
  const draftsRoot = resolve(root, 'maestro/drafts');
  const pilotIds = new Set((await readJson(pilotRegistry)).map((entry) => entry.id));
  if (!isInside(root, resolve(root, registryPath))) errors.push(`Registry path is outside the workspace: ${registryPath}`);
  if (!Array.isArray(pilot)) errors.push('Draft registry must be a JSON array.');
  const seen = new Set();
  // Composer/dialer actions a draft must never perform (it may only open and cancel).
  const sessionTypes = new Set(['Guest', 'DedicatedAccount', 'Registration']);
  const forbiddenTap =/(إرسال|ارسال|أرسل|ارسل|\bsend\b|\bcall\b|اتصال|اتصل)/i;
  for (const entry of Array.isArray(pilot) ? pilot : []) {
    const id = entry?.id;
    if (!/^MOJ-TC-\d{3}$/.test(id ?? '')) { errors.push(`Invalid draft ID: ${id}`); continue; }
    if (seen.has(id)) errors.push(`${id}: duplicate draft ID.`);
    seen.add(id);
    if (pilotIds.has(id)) errors.push(`${id}: already in pilot.json; a case cannot be both a draft and a pilot case.`);
    if (entry.status !== 'draft') errors.push(`${id}: status must be "draft".`);
    if (typeof entry.approvalBeforeFirstRun !== 'boolean') errors.push(`${id}: approvalBeforeFirstRun must be true or false.`);
    const flowPath = typeof entry.flow === 'string' ? resolve(root, entry.flow) : null;
    if (!flowPath || !isInside(draftsRoot, flowPath) || !flowPath.endsWith(`${sep}${id}.yaml`)) {
      errors.push(`${id}: flow must be maestro/drafts/<area>/${id}.yaml inside the workspace (got ${entry.flow}).`);
      continue;
    }
    let source = '';
    try { source = await readFile(flowPath, 'utf8'); } catch { continue; } // missing file already reported
    const nameLine = source.match(/^name:\s*(\S+)\s*$/m);
    if (!nameLine || nameLine[1] !== id) errors.push(`${id}: flow "name" must equal the case ID (the runner matches the JUnit test name).`);
    for (const command of parseMaestroCommands(source)) {
      if (command.name !== 'tapOn') continue;
      const target = `${command.inlineValue}\n${command.text ?? ''}\n${command.label ?? ''}`;
      if (forbiddenTap.test(target)) errors.push(`${id}: line ${command.line} taps a send/call control, which drafts must never do.`);
    }
    // R12 session-type contract: every draft declares the session the runner must see attested.
    if (!sessionTypes.has(entry.sessionType)) {
      errors.push(`${id}: sessionType must be one of ${[...sessionTypes].join(', ')} (got ${entry.sessionType}).`);
    } else {
      const accountFlow = /label:\s*'Prerequisite: dedicated QA account is signed in'/.test(source);
      if (accountFlow && entry.sessionType !== 'DedicatedAccount') errors.push(`${id}: flow asserts a signed-in dedicated account, so sessionType must be DedicatedAccount.`);
      if (!accountFlow && entry.sessionType === 'DedicatedAccount') errors.push(`${id}: sessionType DedicatedAccount but the flow has no "Prerequisite: dedicated QA account is signed in" assertion.`);
    }
  }
}
// Pilot cases may declare Guest (default when omitted), DedicatedAccount, or Registration.
if (resolve(root, registryPath) === resolve(root, pilotRegistry)) {
  const pilotSessionTypes = new Set(['Guest', 'DedicatedAccount', 'Registration']);
  for (const entry of Array.isArray(pilot) ? pilot : []) {
    const st = entry?.sessionType ?? 'Guest';
    if (!pilotSessionTypes.has(st)) {
      errors.push(`${entry.id}: unknown pilot sessionType ${entry.sessionType}.`);
      continue;
    }
    if (st === 'DedicatedAccount' && typeof entry?.flow === 'string') {
      try {
        const src = await readFile(resolve(root, entry.flow), 'utf8');
        if (!/label:\s*'Prerequisite: dedicated QA account is signed in'/.test(src)) {
          errors.push(`${entry.id}: sessionType DedicatedAccount requires "Prerequisite: dedicated QA account is signed in" assertion.`);
        }
      } catch { /* missing file already reported */ }
    }
  }
}

if (errors.length) {
  console.error(errors.join('\n'));
  process.exitCode = 1;
} else {
  console.log(`Assertion-label contracts valid for ${selectedId ?? `${pilot.length} flows in ${registryPath}`}.`);
}
