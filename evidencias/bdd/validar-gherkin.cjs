'use strict';

const fs = require('node:fs');
const path = require('node:path');
const { createHash } = require('node:crypto');
const { createRequire } = require('node:module');

const [dependencies, featureFile, specFile, output] = process.argv.slice(2);
if (!dependencies || !featureFile || !specFile || !output) {
  console.error('Uso: node validar-gherkin.cjs <directorio-npm> <archivo.feature> <spec.md> <directorio-salida>');
  process.exit(2);
}

const requireOfficial = createRequire(path.join(path.resolve(dependencies), 'package.json'));
const { AstBuilder, GherkinClassicTokenMatcher, Parser, compile, dialects } = requireOfficial('@cucumber/gherkin');
const { IdGenerator } = requireOfficial('@cucumber/messages');
const featureBytes = fs.readFileSync(featureFile);
const specBytes = fs.readFileSync(specFile);
const sha256 = (bytes) => createHash('sha256').update(bytes).digest('hex');
const versions = {
  node: process.version,
  gherkin: requireOfficial('./node_modules/@cucumber/gherkin/package.json').version,
  messages: requireOfficial('./node_modules/@cucumber/messages/package.json').version,
};
const save = (filename, data) => fs.writeFileSync(path.join(output, filename), JSON.stringify(data, null, 2) + '\n');

fs.mkdirSync(output, { recursive: true });
const nextId = IdGenerator.incrementing();
const parser = new Parser(new AstBuilder(nextId), new GherkinClassicTokenMatcher());
const input = {
  feature: 'spec/escenarios.feature',
  featureSha256: sha256(featureBytes),
  specification: 'spec/spec.md',
  specSha256: sha256(specBytes),
};
let ast;
try {
  ast = parser.parse(featureBytes.toString('utf8'));
  if (!ast.feature) throw new Error('No se encontró una funcionalidad en el AST.');
} catch (error) {
  save('resultado-parser.json', { versions, input, parser: 'error', errors: [error.message] });
  console.error(error.message);
  process.exit(1);
}

ast.uri = input.feature;
let pickles;
try {
  pickles = compile(ast, ast.uri, nextId);
} catch (error) {
  save('resultado-parser.json', { versions, input, parser: 'válido', compiler: 'error', errors: [error.message] });
  console.error(error.message);
  process.exit(1);
}

const categories = ['HU', 'RF', 'RNF', 'RN', 'FL', 'AC'];
const trace = new Map();
specBytes.toString('utf8').split(/\r?\n/).forEach((line, index) => {
  const id = /^(?:\|\s*|###\s+)((?:HU|RF|RNF|RN|FL|AC)-\d{2})(?=\s|\|)/.exec(line)?.[1];
  if (id) {
    if (trace.has(id)) throw new Error('Identificador de especificación duplicado: ' + id);
    trace.set(id, { sdd: index + 1, escenarios: [] });
  }
});

const entries = [];
const backgrounds = [];
const rules = [];
const tagNodes = [...ast.feature.tags];
for (const child of ast.feature.children) {
  if (child.scenario) entries.push({ scenario: child.scenario, inherited: ast.feature.tags });
  if (child.background) backgrounds.push(child.background);
  if (child.rule) {
    const { rule } = child;
    tagNodes.push(...rule.tags);
    const inherited = [...ast.feature.tags, ...rule.tags];
    const scenarios = rule.children.filter((node) => node.scenario).map((node) => node.scenario);
    rules.push({ line: rule.location.line, name: rule.name, scenarios: scenarios.length });
    for (const scenario of scenarios) entries.push({ scenario, inherited, rule: rule.location.line });
    for (const node of rule.children) if (node.background) backgrounds.push(node.background);
  }
}

const issues = [];
const tableChecks = [];
const sourceNames = new Map();
const caseNames = new Map();
const scenarioIndex = [];
const stepsByKeyword = {};
let numberOfSteps = 0;
let examplesCount = 0;
let exampleRows = 0;
let outlines = 0;

function countSteps(steps) {
  numberOfSteps += steps.length;
  for (const step of steps) {
    const key = step.keyword.trim();
    stepsByKeyword[key] = (stepsByKeyword[key] ?? 0) + 1;
  }
}
function parameters(strings) {
  return [...new Set(strings.flatMap((string) => [...string.matchAll(/<([^<>\r\n]+)>/g)].map((match) => match[1])))];
}
function stepText(step) {
  return [
    step.text,
    ...(step.dataTable?.rows.flatMap((row) => row.cells.map((cell) => cell.value)) ?? []),
    ...(step.docString ? [step.docString.content, step.docString.mediaType ?? ''] : []),
  ];
}

for (const background of backgrounds) countSteps(background.steps);
for (const { scenario, inherited, rule } of entries) {
  const line = scenario.location.line;
  const outline = dialects[ast.feature.language].scenarioOutline.includes(scenario.keyword);
  if (outline) outlines++;
  if (sourceNames.has(scenario.name)) issues.push({ line, previous: sourceNames.get(scenario.name), issue: 'título BDD repetido' });
  sourceNames.set(scenario.name, line);
  countSteps(scenario.steps);
  tagNodes.push(...scenario.tags, ...scenario.examples.flatMap((example) => example.tags));
  const effectiveTags = [...new Set([...inherited, ...scenario.tags, ...scenario.examples.flatMap((example) => example.tags)].map((tag) => tag.name))];
  const ids = effectiveTags.map((tag) => tag.slice(1)).filter((id) => trace.has(id));
  if (!ids.some((id) => /^(RF|RNF|RN)-/.test(id))) issues.push({ line, issue: 'escenario sin RF, RNF o RN asociado' });
  for (const id of ids) trace.get(id).escenarios.push(line);

  const used = parameters([scenario.name, ...scenario.steps.flatMap(stepText)]);
  if (outline && !scenario.examples.length) issues.push({ line, issue: 'esquema sin Examples' });
  if (!outline && (used.length || scenario.examples.length)) issues.push({ line, issue: 'parámetros o Examples en un escenario individual' });
  const cases = pickles.filter((testCase) => testCase.astNodeIds.includes(scenario.id));
  let expected = outline ? 0 : 1;

  for (const example of scenario.examples) {
    examplesCount++;
    const tableLine = example.location.line;
    const columns = example.tableHeader?.cells.map((cell) => cell.value) ?? [];
    const missing = used.filter((value) => !columns.includes(value));
    const unused = columns.filter((value) => !used.includes(value));
    if (!columns.length || new Set(columns).size !== columns.length || columns.some((value) => !value.trim()) || !example.tableBody.length) {
      issues.push({ line: tableLine, issue: 'encabezado o filas de Examples inválidos' });
    }
    if (missing.length || unused.length) issues.push({ line: tableLine, issue: 'desajuste de parámetros', missing, unused });
    const seen = new Set();
    for (const row of example.tableBody) {
      const rowLine = row.location.line;
      const values = row.cells.map((cell) => cell.value);
      const key = JSON.stringify(values);
      if (values.length !== columns.length) issues.push({ line: rowLine, issue: 'ancho incorrecto de fila' });
      if (seen.has(key)) issues.push({ line: rowLine, issue: 'fila duplicada' });
      seen.add(key);
      if (cases.filter((testCase) => testCase.astNodeIds.includes(row.id)).length !== 1) {
        issues.push({ line: rowLine, issue: 'fila sin correspondencia única en la compilación' });
      }
    }
    expected += example.tableBody.length;
    exampleRows += example.tableBody.length;
    tableChecks.push({ line: tableLine, scenario: line, columns, parameters: used, rows: example.tableBody.length });
  }

  if (cases.length !== expected) issues.push({ line, issue: 'cantidad de casos compilados inesperada', expected, actual: cases.length });
  for (const testCase of cases) {
    const unresolved = parameters([testCase.name, ...testCase.steps.flatMap(stepText)]);
    if (unresolved.length) issues.push({ line, issue: 'parámetros sin sustituir', unresolved });
    caseNames.set(testCase.name, (caseNames.get(testCase.name) ?? 0) + 1);
  }
  scenarioIndex.push({ line, rule, name: scenario.name, tags: ids, visits: cases.length, steps: scenario.steps.length, kind: scenario.keyword });
}

const tagPattern = /^@[A-Za-z0-9_-]+$/;
const idPrefix = /^@(?:HU|RF|RNF|RN|FL|AC)[-_]/i;
const idTag = /^@(?:HU|RF|RNF|RN|FL|AC)-\d{2}$/;
for (const tag of tagNodes) {
  const line = tag.location.line;
  if (!tagPattern.test(tag.name)) issues.push({ line, issue: 'formato de etiqueta inválido', tag: tag.name });
  if (idPrefix.test(tag.name) && !idTag.test(tag.name)) issues.push({ line, issue: 'etiqueta de requisito mal formada', tag: tag.name });
  if (idTag.test(tag.name) && !trace.has(tag.name.slice(1))) issues.push({ line, issue: 'identificador inexistente', tag: tag.name });
}
const coverage = Object.fromEntries(categories.map((category) => {
  const ids = [...trace.keys()].filter((id) => id.startsWith(category + '-'));
  const missing = ids.filter((id) => !trace.get(id).escenarios.length);
  return [category, { defined: ids.length, tagged: ids.length - missing.length, missing }];
}));
const result = {
  versions, input, parser: 'válido', compiler: 'válido', syntaxErrors: [],
  language: ast.feature.language, features: 1, rules: rules.length, backgrounds: backgrounds.length,
  scenarios: entries.length - outlines, outlines, scenarioDefinitions: entries.length,
  examples: examplesCount, exampleRows, compiledCases: pickles.length,
  steps: numberOfSteps, stepsByKeyword, tags: tagNodes.length,
  distinctTags: new Set(tagNodes.map((tag) => tag.name)).size,
  scenariosWithEightOrMoreSteps: scenarioIndex.filter((scenario) => scenario.steps >= 8).length,
  repeatedCompiledNameGroups: [...caseNames.values()].filter((count) => count > 1).length,
  checks: issues.length ? 'con incidencias' : 'sin incidencias',
  issues, coverage,
};

save('resultado-parser.json', result);
save('matriz-trazabilidad.json', Object.fromEntries(trace));
save('indice-escenarios.json', scenarioIndex);
save('tablas-ejemplos.json', tableChecks);
console.log(JSON.stringify(result, null, 2));
if (issues.length) process.exitCode = 1;
