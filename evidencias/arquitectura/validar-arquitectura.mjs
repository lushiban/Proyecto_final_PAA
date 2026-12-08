import { createHash } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import { dirname, join, relative, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const root = fileURLToPath(new URL('../../', import.meta.url));
const read = (name) => readFileSync(join(root, name), 'utf8');
const sha256 = (name) => createHash('sha256').update(readFileSync(join(root, name))).digest('hex');
const [mermaidPath, jsdomPath] = process.argv.slice(2);
if (!mermaidPath || !jsdomPath) {
  console.error('Uso: node validar-arquitectura.mjs <entrada Mermaid ESM> <directorio jsdom>');
  process.exit(2);
}

const readableError = (error) => error.message.split(/\r?\n/)[0];
const architecturePath = 'docs/arquitectura.md';
const architecture = read(architecturePath);
const architectureLines = architecture.split(/\r?\n/);
const sddVersion = /^\*\*Versión:\*\* ([\d.]+)/m.exec(read('spec/spec.md'))?.[1];
const ratifiedSdd = sddVersion === '1.1';
const files = { architecture: architecturePath, sdd: 'spec/spec.md', bdd: 'spec/escenarios.feature' };
const names = ['HU', 'RF', 'RNF', 'RN', 'FL', 'AC'];

async function checkMermaid() {
  const require = createRequire(import.meta.url);
  const { JSDOM, ResourceLoader, VirtualConsole } = require(resolve(jsdomPath));
  const { version: jsdomVersion } = require(join(resolve(jsdomPath), 'package.json'));
  const mermaidEntry = resolve(mermaidPath);
  const assetDirectory = dirname(mermaidEntry);

  class LocalStyles extends ResourceLoader {
    fetch(url) {
      const resource = new URL(url);
      if (resource.protocol !== 'file:' || !resource.pathname.endsWith('.css')) return null;
      const location = fileURLToPath(resource);
      const assetRelative = relative(assetDirectory, location);
      if (assetRelative.startsWith('..') || resolve(assetDirectory, assetRelative) !== location) return null;
      return Promise.resolve(readFileSync(location));
    }
  }

  const { window } = new JSDOM('<!doctype html><html><head></head><body></body></html>', {
    url: pathToFileURL(join(assetDirectory, 'index.html')).href,
    resources: new LocalStyles(),
    virtualConsole: new VirtualConsole(),
  });
  for (const name of ['window', 'document', 'Element', 'HTMLElement', 'CustomEvent', 'Event']) {
    globalThis[name] = name === 'window' ? window : window[name];
  }

  const withTimeout = async (promise) => {
    let timeout;
    try {
      return await Promise.race([
        promise,
        new Promise((_, reject) => { timeout = setTimeout(() => reject(new Error('Tiempo de análisis agotado')), 5000); }),
      ]);
    } finally {
      clearTimeout(timeout);
    }
  };

  try {
    const { default: mermaid } = await import(pathToFileURL(mermaidEntry).href);
    mermaid.initialize({ startOnLoad: false });
    const info = await withTimeout(mermaid.mermaidAPI.getDiagramFromText('info'));
    const mermaidVersion = info.db.getVersion();
    const diagrams = [];
    let block = null;

    for (const [index, line] of architectureLines.entries()) {
      if (/^\x60{3}mermaid\s*$/.test(line)) {
        if (block) throw new Error('Bloque Mermaid anidado');
        block = { start: index + 1, lines: [] };
        continue;
      }
      if (!block) continue;
      if (!/^\x60{3}\s*$/.test(line)) {
        block.lines.push(line);
        continue;
      }

      const diagram = { start: block.start, end: index + 1 };
      try {
        const result = await withTimeout(mermaid.parse(block.lines.join('\n')));
        diagram.type = result.diagramType;
        diagram.valid = Boolean(result);
      } catch (error) {
        diagram.valid = false;
        diagram.error = readableError(error);
      }
      diagrams.push(diagram);
      block = null;
    }
    if (block) throw new Error('Bloque Mermaid sin cerrar');

    let negativeControl;
    try {
      await withTimeout(mermaid.parse('flowchart TD\nA -->'));
      negativeControl = { rejected: false };
    } catch (error) {
      const message = readableError(error);
      negativeControl = { rejected: /parse error/i.test(message), message };
    }

    return { mermaidVersion, jsdomVersion, diagrams, negativeControl };
  } finally {
    window.close();
  }
}

function checkTraceability() {
  const norm = new Map();
  for (const [lineIndex, line] of read(files.sdd).split(/\r?\n/).entries()) {
    const match = /^\|\s*((?:HU|RF|RNF|RN|AC)-\d{2})\s*\||^###\s+(FL-\d{2})\b/.exec(line);
    if (!match) continue;
    const id = match[1] ?? match[2];
    if (norm.has(id)) throw new Error('Identificador duplicado en SDD: ' + id);
    norm.set(id, { sdd: lineIndex + 1, escenarios: [] });
  }

  // Chequeo estructural del dialecto y formato versionados. El parser de
  // Cucumber que compiló los casos figura en la evidencia BDD archivada.
  const definitions = [];
  let pending = [];
  let featureTags = [];
  let ruleTags = [];
  let rules = 0;
  let example = null;

  for (const [index, raw] of read(files.bdd).split(/\r?\n/).entries()) {
    const line = raw.trim();
    if (line.startsWith('@')) {
      pending.push(...line.matchAll(/@([A-Za-z0-9_-]+)/g));
    } else if (line.startsWith('Feature:')) {
      featureTags = pending;
      pending = [];
    } else if (line.startsWith('Rule:')) {
      rules++;
      ruleTags = pending;
      pending = [];
      example = null;
    } else if (/^Scenario(?: Outline)?:/.test(line)) {
      const [, outline, title] = /^Scenario( Outline)?:\s*(.+)$/.exec(line);
      definitions.push({ line: index + 1, outline: Boolean(outline), title, tags: [...featureTags, ...ruleTags, ...pending], tables: [] });
      pending = [];
      example = null;
    } else if (line.startsWith('Examples:')) {
      example = { tags: pending, rows: [] };
      definitions.at(-1).tables.push(example);
      pending = [];
    } else if (example && line.startsWith('|')) {
      example.rows.push(line.slice(1, -1).split('|').map((cell) => cell.trim()));
    }
  }

  const titles = [];
  let exampleRows = 0;
  let exampleTables = 0;
  for (const definition of definitions) {
    const effectiveTags = new Set([...definition.tags, ...definition.tables.flatMap((table) => table.tags)].map((tag) => tag[1]));
    for (const id of effectiveTags) {
      if (/^(?:HU|RF|RNF|RN|FL|AC)-\d{2}$/.test(id) && !norm.has(id)) throw new Error('Etiqueta normativa desconocida: ' + id);
      norm.get(id)?.escenarios.push(definition.line);
    }
    if (!definition.outline) {
      titles.push(definition.title);
      continue;
    }
    for (const table of definition.tables) {
      exampleTables++;
      const [header, ...rows] = table.rows;
      exampleRows += rows.length;
      for (const row of rows) {
        if (row.length !== header.length) throw new Error('Fila BDD de longitud inválida en ' + definition.line);
        titles.push(definition.title.replace(/<([^>]+)>/g, (_, field) => {
          if (!header.includes(field)) throw new Error('Parámetro BDD desconocido: ' + field);
          return row[header.indexOf(field)];
        }));
      }
    }
  }

  const bddMatrix = JSON.parse(read(ratifiedSdd ? 'evidencias/bdd/matriz-trazabilidad-v1.1.json' : 'evidencias/bdd/matriz-trazabilidad.json'));
  const bddParser = JSON.parse(read(ratifiedSdd ? 'evidencias/bdd/parser-v1.1.json' : 'evidencias/bdd/parser-posterior.json'));
  const ids = [...new Set([...norm.keys(), ...Object.keys(bddMatrix)])];
  const differences = ids.filter((id) => {
    const actual = norm.get(id);
    const expected = bddMatrix[id];
    return actual?.sdd !== expected?.sdd || JSON.stringify(actual?.escenarios) !== JSON.stringify(expected?.escenarios);
  });
  const currentMatrix = read(ratifiedSdd ? 'evidencias/arquitectura/matriz-trazabilidad-v1.0.md' : 'evidencias/arquitectura/matriz-trazabilidad.md');
  const currentRows = [...currentMatrix.matchAll(/^\| ((?:HU|RF|RNF|RN|FL|AC)-\d{2}) \| (\d+) \| ([^|]+) \|/gm)];
  const architectureDifferences = ids.filter((id) => {
    const rows = currentRows.filter((entry) => entry[1] === id);
    const current = norm.get(id);
    return rows.length !== 1 || Number(rows[0][2]) !== current?.sdd
      || rows[0][3].trim() !== (current.escenarios.length ? current.escenarios.join(', ') : '—');
  });
  const groups = Object.fromEntries(names.map((group) => {
    const entries = [...norm].filter(([id]) => id.startsWith(group + '-'));
    const withoutBdd = entries.flatMap(([id, item]) => item.escenarios.length ? [] : [id]);
    return [group, { total: entries.length, tagged: entries.length - withoutBdd.length, withoutBdd }];
  }));
  const outlines = definitions.filter((definition) => definition.outline).length;
  const concordance = {
    sdd: sha256(files.sdd) === bddParser.input.specSha256,
    bdd: sha256(files.bdd) === bddParser.input.featureSha256,
    rules: rules === bddParser.rules,
    definitions: definitions.length === bddParser.scenarioDefinitions,
    concreteCases: titles.length === bddParser.compiledCases,
  };

  return {
    normativeIds: norm.size, groups, rules, definitions: definitions.length,
    scenarios: definitions.length - outlines, outlines, exampleTables, exampleRows,
    concreteCases: titles.length, uniqueTitles: new Set(titles).size,
    differencesWithArchivedMatrix: differences, differencesWithArchitectureMatrix: architectureDifferences,
    concordanceWithArchivedCucumber: concordance,
    archivedCucumber: bddParser.versions,
  };
}

function checkProposedArq07() {
  const proposal = read('evidencias/arquitectura/arq-07-escenarios-propuestos.feature');
  const entries = [...proposal.matchAll(/^\s*@ARQ07-(\d{2})([^\r\n]*)\r?\n\s*Scenario:\s*([^\r\n]+)\r?\n([\s\S]*?)(?=\r?\n[ \t]*@ARQ07-|(?![\s\S]))/gm)];
  const names = entries.map((entry) => entry[3].trim());
  const ids = entries.map((entry) => Number(entry[1]));
  const sddIds = new Set([...read(files.sdd).matchAll(/\b(?:HU|RF|RNF|RN|FL|AC)-\d{2}\b/g)].map((match) => match[0]));
  const invalidTags = entries.flatMap((entry) => [...entry[2].matchAll(/@((?:HU|RF|RNF|RN|FL|AC)-\d{2})\b/g)].map((match) => match[1]).filter((id) => !sddIds.has(id)));
  const invalidStepOrder = entries.filter((entry) => !/^\s*Given\b[\s\S]*^\s*When\b[\s\S]*^\s*Then\b/m.test(entry[4])).map((entry) => entry[1]);
  const duplicateNames = names.length - new Set(names).size;
  const expectedIds = Array.from({ length: 14 }, (_, index) => index + 1);
  return {
    method: 'comprobación estructural de la propuesta',
    definitions: entries.length, ids, duplicateNames, invalidTags, invalidStepOrder,
    ok: ids.join(',') === expectedIds.join(',') && duplicateNames === 0
      && invalidTags.length === 0 && invalidStepOrder.length === 0,
  };
}

function checkCalculations() {
  const MiB = 1024 * 1024;
  const fileLimit = 500 * MiB;
  const batchLimit = 1024 * MiB;
  const ceiling = (size, block) => Math.floor((size + block - 1) / block);

  const alternatives = [1, 2, 4].map((mib) => {
    const blockBytes = mib * MiB;
    const fileBlocks = ceiling(fileLimit, blockBytes);
    const batchBlocks = ceiling(batchLimit, blockBytes) + 9;
    // Se eligen tres cantidades de bloques que caben en archivos válidos
    // y siete archivos de un byte. Se rellena el remanente sin cambiar de bloque.
    const fileBlockCounts = [fileBlocks, fileBlocks, batchBlocks - 2 * fileBlocks - 7, ...Array(7).fill(1)];
    const exampleSizes = fileBlockCounts.map((count) => (count - 1) * blockBytes + 1);
    const extra = batchLimit - exampleSizes.reduce((sum, size) => sum + size, 0);
    exampleSizes[0] += extra;
    const attainable = exampleSizes.every((size, i) => size > 0 && size <= fileLimit && ceiling(size, blockBytes) === fileBlockCounts[i])
      && exampleSizes.reduce((sum, size) => sum + size, 0) === batchLimit;
    return {
      mib, blockBytes, fileBlocks, batchBlocks, attainable, exampleSizes, fileBlockCounts,
      fileBlockHashBytes: fileBlocks * 32, batchBlockHashBytes: batchBlocks * 32,
      batchWithFileHashesBytes: (batchBlocks + 10) * 32, batchWithFileHashesHexBytes: (batchBlocks + 10) * 64,
    };
  });

  const block = alternatives[1].blockBytes;
  const sizeFixtures = [0, 1, block - 1, block, block + 1, fileLimit].map((size) => {
    const blocks = ceiling(size, block);
    const finalOffset = blocks ? (blocks - 1) * block : 0;
    return { size, blocks, finalOffset, finalLength: size - finalOffset };
  });
  return {
    fileLimit, batchLimit, maxFilesPerBatch: 10, alternatives, sizeFixtures,
    recovery: { offset: 350 * MiB, blocks: 350 * MiB / block, blocksRemaining: 150 * MiB / block },
    progressPercent: 2 * 100 / 8, measuredFixtureBytesPerSecond: MiB / 4,
  };
}

try {
  const mermaid = await checkMermaid();
  const traceability = checkTraceability();
  const calculations = checkCalculations();
  const architectureVersion = /\*\*Estado:\*\* (?:candidata a )?v(0\.[45]|1\.0)/.exec(architecture)?.[1];
  const proposal = architectureVersion === '0.5' ? checkProposedArq07() : null;
  const adr = [...architecture.matchAll(/^\| (ADR-\d{2}) \|/gm)].map((match) => match[1]);
  const checks = [
    ratifiedSdd ? architectureVersion === '1.0' : ['0.4', '0.5'].includes(architectureVersion),
    proposal?.ok ?? true,
    mermaid.diagrams.length === 8 && mermaid.diagrams.every((diagram) => diagram.valid) && mermaid.negativeControl.rejected,
    traceability.normativeIds === 102 && traceability.uniqueTitles === traceability.concreteCases,
    ratifiedSdd || (traceability.definitions === 121 && traceability.concreteCases === 216),
    traceability.differencesWithArchivedMatrix.length === 0 && traceability.differencesWithArchitectureMatrix.length === 0,
    Object.values(traceability.concordanceWithArchivedCucumber).every(Boolean),
    calculations.alternatives.every((item) => item.attainable),
    calculations.alternatives.map((item) => item.batchBlocks).join(',') === '1033,521,265',
    adr.join(',') === Array.from({ length: 13 }, (_, index) => 'ADR-' + String(index + 1).padStart(2, '0')).join(','),
  ];
  const ok = checks.every(Boolean);
  const hashes = Object.fromEntries(Object.entries(files).map(([name, file]) => [name, { file, sha256: sha256(file) }]));
  console.log(JSON.stringify({ ok, architectureVersion, sddVersion, nodeVersion: process.version, hashes, mermaid, traceability, calculations, adr, proposal }, null, 2));
  if (!ok) process.exitCode = 1;
} catch (error) {
  console.error('Falló la comprobación documental: ' + readableError(error));
  process.exitCode = 1;
}
