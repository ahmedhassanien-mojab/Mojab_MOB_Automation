import { readFile } from 'node:fs/promises';
import { resolve } from 'node:path';

const commandPattern = /^(\s*)-\s*([A-Za-z][A-Za-z0-9]*)\s*:(.*)$/;
const assertionCommand = /^assert[A-Za-z0-9]*$/;

function yamlScalar(value) {
  const text = value.trim().replace(/\s+#.*$/, '');
  if (text.length >= 2 && text[0] === "'" && text.at(-1) === "'") {
    return text.slice(1, -1).replaceAll("''", "'");
  }
  if (text.length >= 2 && text[0] === '"' && text.at(-1) === '"') {
    try { return JSON.parse(text); } catch { return text.slice(1, -1); }
  }
  return text;
}

export function parseMaestroCommands(source) {
  const lines = source.split(/\r?\n/);
  const headers = [];
  for (let index = 0; index < lines.length; index += 1) {
    const match = lines[index].match(commandPattern);
    if (!match) continue;
    headers.push({ index, indent: match[1].length, name: match[2], inlineValue: match[3].trim() });
  }
  return headers.map((header, commandIndex) => {
    const next = headers.slice(commandIndex + 1).find((candidate) => candidate.indent <= header.indent);
    const end = next?.index ?? lines.length;
    const block = lines.slice(header.index, end);
    const labelLine = block.find((line) => /^\s+label\s*:/i.test(line));
    const labelMatch = labelLine?.match(/^\s+label\s*:\s*(.*?)\s*$/i);
    const pointIndex = block.findIndex((line) => /^\s+point\s*:/i.test(line));
    const pointMatch = pointIndex >= 0 ? block[pointIndex].match(/^\s+point\s*:\s*(.*?)\s*$/i) : null;
    const textMatch = block.find((line) => /^\s+text\s*:/i.test(line))?.match(/^\s+text\s*:\s*(.*?)\s*$/i);
    return {
      name: header.name,
      line: header.index + 1,
      endLine: end,
      indent: header.indent,
      block: block.join('\n'),
      label: labelMatch ? yamlScalar(labelMatch[1]) : null,
      point: pointMatch ? yamlScalar(pointMatch[1]) : null,
      pointLine: pointMatch ? header.index + pointIndex + 1 : null,
      text: textMatch ? yamlScalar(textMatch[1]) : null,
      inlineValue: header.inlineValue,
    };
  });
}

export function assertionCommands(source) {
  return parseMaestroCommands(source).filter((command) => assertionCommand.test(command.name));
}

export async function validatePilotContracts(root, pilot, selectedId = null) {
  const errors = [];
  const selected = selectedId ? pilot.filter((entry) => entry.id === selectedId) : pilot;
  if (selectedId && selected.length !== 1) errors.push(`Pilot entry ${selectedId} is missing or duplicated.`);
  for (const entry of selected) {
    if (!entry.flow || !Array.isArray(entry.checks) || entry.checks.length === 0) {
      errors.push(`${entry.id}: flow and non-empty assertion labels are required.`);
      continue;
    }
    const expectedDuplicates = entry.checks.filter((label, index) => entry.checks.indexOf(label) !== index);
    if (expectedDuplicates.length) errors.push(`${entry.id}: duplicate pilot assertion label(s): ${[...new Set(expectedDuplicates)].join('; ')}.`);
    const flowPath = resolve(root, entry.flow);
    let source;
    try {
      source = await readFile(flowPath, 'utf8');
    } catch {
      errors.push(`${entry.id}: flow file is missing (${entry.flow}).`);
      continue;
    }
    const actual = assertionCommands(source).map((command) => command.label).filter(Boolean);
    for (const label of entry.checks) {
      if (!actual.includes(label)) errors.push(`${entry.id}: pilot assertion label has no matching assertion command in ${entry.flow}: ${label}`);
    }
    const duplicatedActual = actual.filter((label, index) => actual.indexOf(label) !== index);
    for (const label of [...new Set(duplicatedActual)]) {
      if (entry.checks.includes(label)) errors.push(`${entry.id}: assertion label is ambiguous because it appears more than once in the flow: ${label}`);
    }
  }
  return errors;
}
