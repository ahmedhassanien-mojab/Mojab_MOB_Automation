import { access, readFile, readdir, writeFile } from 'node:fs/promises';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { validatePilotContracts } from './flow-contract.mjs';

const root = fileURLToPath(new URL('../../', import.meta.url));
const manualRoot = resolve(process.argv[2] ?? resolve(root, '../MOJAB Manual testing/mojab-qa'));
const coverage = resolve(root, 'maestro/reports/coverage-matrix.md');
const readText = async (path) => (await readFile(path, 'utf8')).replace(/^\uFEFF/, '');
const readJson = async (path) => JSON.parse(await readText(path));
const [manualCases, currentState, history, pilot] = await Promise.all([
  readJson(resolve(manualRoot, 'qa/test-cases/cases.json')),
  readJson(resolve(manualRoot, 'qa/execution/current-state.json')),
  readText(resolve(manualRoot, 'qa/execution/attempts.jsonl')),
  readJson(resolve(root, 'automation/coverage/pilot.json')),
]);

const manualStatuses = ['Passed', 'Failed', 'Blocked', 'Not Run', 'Not Applicable'];
const statusCounts = Object.fromEntries(manualStatuses.map((status) => [
  status, manualCases.filter((test) => test.Status === status).length,
]));
const ids = new Set(manualCases.map((test) => test['Test Case ID']));
const historicalAttempts = history.trim().split(/\r?\n/).map((line) => JSON.parse(line));
if (
  ids.size !== manualCases.length ||
  [...ids].some((id) => !/^MOJ-TC-\d{3}$/.test(id)) ||
  historicalAttempts.some((attempt) => !ids.has(attempt.id)) ||
  manualStatuses.some((status) => statusCounts[status] !== currentState.counts[status]) ||
  Object.values(statusCounts).reduce((sum, count) => sum + count, 0) !== manualCases.length
) {
  throw new Error('The canonical case, state and attempt files disagree. Review the manual source before reporting.');
}

const pilotById = new Map(pilot.map((entry, index) => [entry.id, { ...entry, priority: index + 1 }]));
if (pilotById.size !== pilot.length || pilot.some((entry) =>
  manualCases.find((test) => test['Test Case ID'] === entry.id)?.Status !== 'Passed')) {
  throw new Error('Each pilot entry must identify a unique historically Passed case.');
}
const flowContractErrors = await validatePilotContracts(root, pilot);
if (flowContractErrors.length) {
  throw new Error(`Pilot assertion-label contract failed:\n${flowContractErrors.join('\n')}`);
}
await Promise.all(pilot.filter((entry) => entry.flow).map((entry) => access(resolve(root, entry.flow))));

const localReports = resolve(dirname(coverage), 'local');
let files = [];
try {
  files = await readdir(localReports);
} catch (error) {
  if (error.code !== 'ENOENT') throw error;
}
const reports = await Promise.all(files.filter((file) => /^[0-9a-f]{32}\.json$/.test(file))
  .map((file) => readJson(resolve(localReports, file))));
reports.sort((left, right) => left.at.localeCompare(right.at) || left.runId.localeCompare(right.runId));
const executionDir = resolve(root, 'automation/execution');
let executionFiles = [];
try {
  executionFiles = await readdir(executionDir);
} catch (error) {
  if (error.code !== 'ENOENT') throw error;
}
// Batch-level preflight events live in execution JSONL histories. Two shapes exist:
// Phase 2 triage ({ phase, attemptType: 'batch-preflight', recordedAt, caseIds })
// and Phase 5 regression ({ recordType: 'batch-preflight', at, probeCaseId }).
const batchEvents = (await Promise.all(executionFiles
  .filter((file) => /\.jsonl$/.test(file))
  .map(async (file) => (await readText(resolve(executionDir, file)))
    .split(/\r?\n/).filter(Boolean).map((line) => ({ sourceFile: file, ...JSON.parse(line) })))))
  .flat()
  // Draft-registry events (registry: 'drafts') belong to isolated draft runs and never appear in this matrix.
  .filter((event) => event.registry !== 'drafts')
  .filter((event) => event.attemptType === 'batch-preflight' || event.recordType === 'batch-preflight')
  .map((event) => ({
    ...event,
    recordedAt: event.recordedAt ?? event.at,
    scope: event.caseIds?.length
      ? event.caseIds.join(', ')
      : `${event.batch ?? 'batch'} (probe ${event.probeCaseId ?? '—'}; ${event.testCasesInvoked ?? 0} cases invoked)`,
    details: event.failureDetails ?? event.failureReason ?? event.details,
  }))
  .sort((left, right) => (left.recordedAt ?? '').localeCompare(right.recordedAt ?? ''));
const confirmedRuns = new Set();
for (const report of reports.filter((run) => ['Passed', 'Failed'].includes(run.status))) {
  const entry = pilotById.get(report.caseId);
  if (
    !entry?.flow || report.flowPath !== entry.flow || !report.maestroInvoked ||
    !report.build?.approvedId || !report.environment || !report.device ||
    !/^[0-9a-f]{32}$/.test(report.runId) || report.evidencePath !== "maestro/evidence/" + report.runId + ".json"
  ) continue;
  const requiredChecks = entry.checks ?? [];
  if (requiredChecks.some((check) => !Object.prototype.hasOwnProperty.call(report.assertionResults ?? {}, check))) continue;
  const evidence = await readJson(resolve(root, report.evidencePath));
  const assertions = Object.entries(report.assertionResults);
  if (evidence.caseId !== report.caseId || !assertions.length ||
    !assertions.every(([assertion, status]) => evidence.assertionResults[assertion] === status)) continue;
  const passed = report.status === 'Passed' && evidence.maestroStatus === 'SUCCESS' &&
    evidence.maestroExitCode === 0 && assertions.every(([, status]) => status === 'Passed');
  const failed = report.status === 'Failed' && evidence.maestroStatus === 'ERROR' &&
    assertions.some(([, status]) => status === 'Failed');
  if (passed || failed) confirmedRuns.add(report.runId);
}

const ready = new Map([
  [4, 'Signed-out guest entry. No phone input or backend fixture.'],
  [5, 'Guest relaunch with preserved app data.'],
  [6, 'Empty input on phone entry. No identity is submitted.'],
  [9, 'Synthetic invalid input on phone entry. Limit input to documented safe partitions.'],
  [48, 'Guest bottom navigation. Assert all five destinations and selected indicators.'],
  [50, 'Guest Home resume. Check visible content and continued navigation.'],
  [254, 'Guest account and settings gate. No sign-in required.'],
  [259, 'Guest help navigation with the published FAQ.'],
  [261, 'Guest legal document navigation with the published documents.'],
]);
const blocked = new Map([
  [20, 'Naturally expired authorized session.'],
  [74, 'Approved brand-filter combination rule and known matching products.'],
  [75, 'Approved gender/category intersection rule and matching products.'],
  [79, 'Authoritative ranking data and tie policy.'],
  [91, 'Verified zero-stock variant and dedicated cart.'],
  [121, 'Published look with known mixed availability.'],
  [123, 'Controlled unpublished spotlight link.'],
  [185, 'Dedicated account and exact coupon-boundary baskets.'],
  [213, 'Dedicated order with delivered, cancelled and in-transit lines.'],
  [215, 'Dedicated cancellable and non-cancellable order states.'],
  [219, 'Two QA accounts and QA-owned orders.'],
  [223, 'Fresh delivered and unrated QA order for comment boundaries.'],
  [226, 'QA order with both eligible and ineligible return lines.'],
  [227, 'Boundary-aged delivered order and approved cutoff timezone.'],
  [233, 'Approved format and size limits plus controlled files.'],
  [240, 'QA return and safe one-off reserved-slot invalidation.'],
  [247, 'Partial-return fixtures and authoritative refund allocation.'],
  [253, 'Two QA accounts and a dedicated return request.'],
  [265, 'Approved age and identity-expiry rules.'],
  [275, 'Known debit and expiry wallet ledger fixture.'],
  [278, 'Two verified QA sessions and cross-account cart/wishlist fixtures.'],
]);
const apiFixtures = [
  {
    cases: [58, 73, 78, 81, 82, 83, 86, 88, 90, 99, 112, 118, 119],
    reason: 'Select or prepare QA catalog data with known publication, attributes and availability for the documented steps.',
  },
  {
    cases: [125, 126, 127, 128, 129, 130, 131, 132, 133, 134, 138, 140, 142, 144],
    reason: 'Prepare a dedicated QA account with known favorites/groups and track ownership and restoration.',
  },
  {
    cases: [148, 149, 151, 152, 154, 157, 162, 163, 168, 169, 171, 177, 180, 190, 301, 302, 304],
    reason: 'Prepare a controlled QA cart and storefront fixtures, with QA addresses or a dedicated staging COD order where the case calls for one.',
  },
  {
    cases: [204, 206, 207, 208, 209, 210, 218, 220, 221, 222, 229, 230, 231, 241, 244, 245, 246, 251, 252, 305],
    reason: 'Provision QA-owned orders or returns in the documented state, or an empty QA history where required.',
  },
  {
    cases: [263, 268, 271, 272, 273],
    reason: 'Prepare the dedicated QA profile, address or notification state specified by the case and plan restoration.',
  },
];
const clarifiedFixtures = new Map([
  [135, 'Use an isolated QA wishlist to verify the canonical empty-name validation.'],
  [137, 'Seed a dedicated QA group and verify the owner-approved duplicate-name rejection.'],
  [159, 'Use matching guest and QA-account cart lines to verify the approved merge and quantity sum.'],
  [286, 'Use a dedicated QA cart to verify the approved warning and cart clearing when country changes.'],
  [290, 'Prepare an owned address that differs from the selected storefront and verify the approved country restriction.'],
]);
const modulePreconditions = {
  authentication: 'Establish the documented signed-out, onboarding or QA identity state and verify UI entry selectors.',
  personalization: 'Establish the documented onboarding step or dedicated QA preferences and verify restoration.',
  home: 'Verify the required guest Home content, navigation state or approved local diagnostic condition.',
  catalog: 'Verify the required catalog item, search/listing state and observable UI expectations for the current storefront.',
  discovery: 'Verify published content and destination identity in the current guest storefront.',
  wishlist: 'Verify the original guest or QA wishlist state and the required item or group.',
  cart: 'Verify the dedicated guest or QA cart baseline and any required product and availability.',
  checkout: 'Verify the dedicated QA checkout state and applicable environment/fixture prerequisites.',
  orders: 'Verify a dedicated QA order/return state and any approved lifecycle operation.',
  account: 'Establish the documented guest or QA account state and verify any required settings baseline.',
  'multi-country': 'Verify the approved storefront and owned fixtures for each required country.',
};

function readiness(test, selection, verified) {
  const number = Number(test['Test Case ID'].slice(-3));
  if (test.Status === 'Not Applicable') return ['Not Applicable', 'Outside the documented manual execution scope.'];
  if (verified) return ['Automated and Verified', 'Maestro passed the required assertions on an approved QA run.'];
  if (test.Status === 'Blocked') return ['Blocked', blocked.get(number) ?? 'Revalidate the blocker in the manual source.'];
  if (clarifiedFixtures.has(number)) return ['Requires API Fixture', clarifiedFixtures.get(number)];
  if (test['Requirement Gap']) {
    return ['Requires Product Clarification', 'Review the linked gap and dated owner clarifications before defining the full assertion.'];
  }
  if (ready.has(number)) return ['Ready for Automation', ready.get(number)];
  const fixture = apiFixtures.find((group) => group.cases.includes(number));
  if (fixture) return ['Requires API Fixture', fixture.reason];
  return ['Requires Additional Preconditions', selection?.reason ?? modulePreconditions[test.Module]];
}

const rows = manualCases.map((test) => {
  const id = test['Test Case ID'];
  const selection = pilotById.get(id);
  const attempts = reports.filter((run) => run.caseId === id);
  // The latest valid case outcome comes only from a Maestro-invoked attempt. Preflight-only
  // records (maestroInvoked: false) are environment gates, reported separately, and never
  // replace an earlier invoked result.
  const invokedAttempts = attempts.filter((run) => run.maestroInvoked);
  const latestRecord = attempts.at(-1);
  const latest = invokedAttempts.at(-1) ?? latestRecord;
  const laterGates = latest?.maestroInvoked
    ? attempts.filter((run) => !run.maestroInvoked && run.at > latest.at)
    : attempts.filter((run) => !run.maestroInvoked);
  const gate = laterGates.at(-1);
  const confirmed = attempts.filter((run) => confirmedRuns.has(run.runId));
  const lastConfirmed = confirmed.at(-1);
  const flaky = lastConfirmed && confirmed.some((run) =>
    run.status !== lastConfirmed.status && run.device === lastConfirmed.device &&
    run.environment === lastConfirmed.environment && run.build.approvedId === lastConfirmed.build.approvedId &&
    run.build.installedAt === lastConfirmed.build.installedAt && run.flowRevision === lastConfirmed.flowRevision);
  const historicallyVerified = confirmed.some((run) => run.status === 'Passed');
  const latestResult = !latest || !latest.maestroInvoked
    ? (test.Status === 'Not Applicable' ? 'Not Applicable'
      : latest?.status === 'Not Run' && latest.resultCategory === 'environment' ? 'Not Run (environment)' : 'Not Run')
    : latest.status === 'Incomplete' ? 'Incomplete'
      : ['Passed', 'Failed'].includes(latest.status) && !confirmedRuns.has(latest.runId)
        ? 'Blocked'
        : latest.status ?? (test.Status === 'Not Applicable' ? 'Not Applicable' : 'Not Run');
  const [classification, reason] = readiness(test, selection, historicallyVerified);
  return {
    id, manual: test.Status, title: test.Title, module: test.Module, classification, selection,
    reason: test.Status === 'Failed' ? `${reason} Recheck the historical failure on the current build.` : reason,
    gap: test['Requirement Gap'], bug: test['Related Bug'],
    implemented: Boolean(selection?.flow),
    invokedLatest: Boolean(latest?.maestroInvoked),
    invokedEver: attempts.some((run) => run.maestroInvoked),
    historicallyVerified,
    result: flaky && latestResult !== 'Blocked' ? 'Flaky' : latestResult,
    latest,
    gate,
    gateCount: laterGates.length,
  };
});

const classifications = [
  'Ready for Automation', 'Requires API Fixture', 'Requires Additional Preconditions',
  'Requires Product Clarification', 'Blocked', 'Not Applicable', 'Automated and Verified',
];
const counts = Object.fromEntries(classifications.map((status) => [
  status, rows.filter((row) => row.classification === status).length,
]));
const displayClassification = (status) => status === 'Automated and Verified'
  ? 'Automated and Verified (historical)'
  : status;
const total = rows.length;
const excluded = counts.Blocked + counts['Not Applicable'] + counts['Requires Product Clarification'];
const eligible = total - excluded;
const implemented = rows.filter((row) => row.selection?.flow).length;
const verified = counts['Automated and Verified'];
const rowsById = new Map(rows.map((row) => [row.id, row]));
const pilotRows = pilot.map((entry) => rowsById.get(entry.id));
if (pilotRows.length !== pilotById.size || pilotRows.some((row) => !row)) {
  throw new Error('The pilot matrix must contain exactly one row for every unique implemented case.');
}
const pilotMetrics = {
  implemented: pilotRows.filter((row) => row.selection?.flow).length,
  invokedLatest: pilotRows.filter((row) => row.invokedLatest).length,
  invokedEver: pilotRows.filter((row) => row.invokedEver).length,
  historicallyVerified: pilotRows.filter((row) => row.historicallyVerified).length,
  Passed: pilotRows.filter((row) => row.result === 'Passed').length,
  Failed: pilotRows.filter((row) => row.result === 'Failed').length,
  Blocked: pilotRows.filter((row) => row.result === 'Blocked').length,
  Flaky: pilotRows.filter((row) => row.result === 'Flaky').length,
  Incomplete: pilotRows.filter((row) => row.result === 'Incomplete').length,
  'Not Run': pilotRows.filter((row) => row.result === 'Not Run').length,
  'Not Run (environment)': pilotRows.filter((row) => row.result === 'Not Run (environment)').length,
  gated: pilotRows.filter((row) => row.gate).length,
};
const latestBatchEvent = batchEvents.at(-1);
const gateCell = (row) => row.gate
  ? `${row.gate.status}${row.gate.resultCategory ? ` (${row.gate.resultCategory})` : ''} · ${row.gateCount} since latest run · [latest](local/${row.gate.runId}.json)`
  : '—';
const percent = (part, whole) => whole ? `${(100 * part / whole).toFixed(1)}%` : '—';
const cell = (value) => String(value ?? '—').trim().replace(/\|/g, '\\|').replace(/\r?\n/g, ' / ') || '—';
const table = (values) => `| ${values.map(cell).join(' | ')} |`;

const order = new Map([['Passed', 0], ['Failed', 1], ['Blocked', 2], ['Not Run', 3], ['Not Applicable', 4]]);
rows.sort((a, b) => (a.selection?.priority ?? Infinity) - (b.selection?.priority ?? Infinity) ||
  order.get(a.manual) - order.get(b.manual) || a.id.localeCompare(b.id));
const pilotSummary = ['Passed', 'Failed', 'Blocked', 'Incomplete', 'Not Run', 'Not Run (environment)', 'Flaky'].map((status) =>
  status + ' ' + pilotRows.filter((row) => row.result === status).length
).join(' · ');
const pilotMetricSummary = [
  `Implemented ${pilotMetrics.implemented}`,
  `Latest outcome from an invoked run ${pilotMetrics.invokedLatest}`,
  `Ever invoked ${pilotMetrics.invokedEver}`,
  `Historically verified ${pilotMetrics.historicallyVerified}`,
  ...['Passed', 'Failed', 'Blocked', 'Incomplete', 'Flaky', 'Not Run', 'Not Run (environment)']
    .map((status) => `${status} ${pilotMetrics[status]}`),
  `Cases with a preflight-only record after their latest run ${pilotMetrics.gated}`,
].join(' · ');

const report = [
  '# Mojab automation coverage matrix',
  '',
  `Manual baseline from the QA repository at ${currentState.environmentId}. ${total} cases and ${historicalAttempts.length} historical attempts.`,
  '',
  manualStatuses.map((status) => `${status} ${statusCounts[status]}`).join(' · '),
  '',
  '| Metric | Count |', '| --- | ---: |',
  table(['Total manual cases', total]),
  table(['Eligible after satisfying fixture or setup requirements', eligible]),
  table(['Implemented flows', implemented]),
  table(['Historically automated and verified', verified]),
  table(['Eligible cases still to implement', eligible - implemented]),
  table(['Manual cases still to verify or resolve, excluding Not Applicable', total - verified - counts['Not Applicable']]),
  table(['Verified coverage across eligible cases', percent(verified, eligible)]),
  table(['Verified coverage across all manual cases', percent(verified, total)]),
  '',
  'Eligibility counts Ready, API Fixture, Additional Preconditions and historically Automated and Verified cases.',
  '',
  '| Readiness | Cases |', '| --- | ---: |',
  ...classifications.map((status) => table([displayClassification(status), counts[status]])),
  '',
  '## Pilot order',
  '',
  `Unique-case reconciliation: ${pilotMetricSummary}. “Historically verified” requires a successful approved Maestro run with every required assertion confirmed. The outcome column shows the latest valid case outcome, which comes only from a Maestro-invoked run; preflight-only records never replace it and are shown in the environment-gate column.`,
  '',
  pilotSummary,
  '',
  latestBatchEvent
    ? `Most recent batch preflight: ${latestBatchEvent.recordedAt} · ${latestBatchEvent.status}${latestBatchEvent.resultCategory ? ` (${latestBatchEvent.resultCategory})` : ''} · ${latestBatchEvent.details ?? '—'} See the batch-level preflight table below.`
    : 'No batch preflight records.',
  '',
  '| Priority | Case | Why selected | Implemented | Invoked (latest outcome) | Historically verified | Latest outcome | Latest run detail | Environment gate after latest run |',
  '| ---: | --- | --- | --- | --- | --- | --- | --- | --- |',
  ...pilotRows.map((row) => table([
    row.selection.priority, `${row.id} · ${row.title}`, row.selection.reason,
    row.selection.flow ? `[Yes](../../${row.selection.flow})` : 'No',
    row.invokedLatest ? 'Yes' : 'No', row.historicallyVerified ? 'Yes' : 'No', row.result,
    row.latest ? `[Run record](local/${row.latest.runId}.json)${row.latest.failureReason ? ' · ' + row.latest.failureReason : ''}` : '—',
    gateCell(row),
  ])),
  '',
  '## Batch-level preflights',
  '',
  'These preflight events are separate from per-case outcomes and never overwrite a case’s latest valid test result.',
  '',
  '| Recorded at (UTC) | Scope | Status | Category | Maestro invoked | Duration | Detail | Record |',
  '| --- | --- | --- | --- | --- | ---: | --- | --- |',
  ...(batchEvents.length ? batchEvents.map((event) => table([
    event.recordedAt, event.scope, event.status, event.resultCategory,
    event.maestroInvoked ? 'Yes' : 'No', Number.isFinite(event.durationMs) ? `${(event.durationMs / 1000).toFixed(3)} s` : '—',
    event.details ?? '—',
    event.preflightRunId
      ? `[JSONL](../../automation/execution/${event.sourceFile}) · [Run record](local/${event.preflightRunId}.json)`
      : `[JSONL](../../automation/execution/${event.sourceFile})`,
  ])) : [table(['—', '—', '—', '—', '—', '—', 'No batch preflight records', '—'])]),
  '',
  '## Case readiness',
  '',
  'Case IDs resolve to the original steps, expectations, Figma references and evidence in the manual repository’s `qa/test-cases/cases.json`. Gap details and subsequent decisions are in `qa/figma/requirement-gaps.md` and `qa/execution/owner-clarifications-2026-11-15.md`. Bug references below come from the manual baseline.',
  '',
  '| Case | Module | Title | Manual status | Readiness | Automation result | Prerequisite or rationale | Gap | Historical bug |',
  '| --- | --- | --- | --- | --- | --- | --- | --- | --- |',
  ...rows.map((row) => table([
    row.id, row.module, row.title, row.manual, displayClassification(row.classification), row.result, row.reason, row.gap, row.bug,
  ])),
  '',
].join('\n');

await writeFile(coverage, report, 'utf8');
console.log(`Wrote ${total} readiness rows. Eligible ${eligible}, implemented ${implemented}, verified ${verified}.`);
