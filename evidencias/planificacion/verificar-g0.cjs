const fs = require('node:fs');
const path = require('node:path');
const assert = require('node:assert/strict');

const [gherkinDirectory, previousTasks] = process.argv.slice(2);
assert(gherkinDirectory && previousTasks, 'Uso: node evidencias/planificacion/verificar-g0.cjs <salida parser Gherkin> <tasks.md de entrada>');

const read = file => fs.readFileSync(file, 'utf8').replaceAll('\r\n', '\n');
const match = (text, expression) => Array.from(text.matchAll(expression), item => item[1]);
const idSuffix = { TASK: '\\d{2}-\\d{2}', BDD: '\\d{3}', CT: '\\d{2}', ST: '\\d{2}' };
const ids = (line, family) => [...new Set(line.match(new RegExp(`\\b${family}-${idSuffix[family]}\\b`, 'g')) || [])].sort();
const tasksDocument = read('spec/tasks.md');
const planDocument = read('spec/plan.md');
const api = read('docs/api.md');
const security = read('docs/seguridad.md');
const parserResult = JSON.parse(read(path.join(gherkinDirectory, 'resultado-parser.json')));
const scenarioIndex = JSON.parse(read(path.join(gherkinDirectory, 'indice-escenarios.json')));
const requirementIndex = JSON.parse(read(path.join(gherkinDirectory, 'matriz-trazabilidad.json')));
assert.equal(parserResult.checks, 'sin incidencias');
assert.equal(parserResult.compiler, 'válido');

function taskRecords(document) {
  const records = new Map();
  for (const block of document.matchAll(/^#### (TASK-\d{2}-\d{2}) — [^\n]+\n([\s\S]*?)(?=^#{2,4} |$(?![\s\S]))/gm)) {
    const [, id, text] = block;
    assert(!records.has(id), `Ficha duplicada: ${id}`);
    const property = label => {
      const fields = match(text, new RegExp(`^- \\*\\*${label}:\\*\\* (.+)$`, 'gm'));
      assert.equal(fields.length, 1, `${id}: ${label}`);
      return fields[0];
    };
    records.set(id, {
      dependencies: ids(property('Dependencias'), 'TASK'),
      bdd: ids(property('BDD'), 'BDD'),
      normative: [...property('Trazabilidad').matchAll(/\b(?:HU|RF|RNF|RN|FL|AC)-\d{2}\b/g)].map(item => item[0]),
      text,
    });
  }
  return records;
}

const priorGraph = new Map([...read(previousTasks).matchAll(/^#### (TASK-\d{2}-\d{2}) — [^\n]+\n([\s\S]*?)(?=^#{2,4} |$(?![\s\S]))/gm)].map(([, id, body]) => [id, ids(body.match(/^- \*\*Dependencias:\*\* (.+)$/m)[1], 'TASK')]));
const tasks = taskRecords(tasksDocument);
const graph = new Map([...tasks].map(([id, record]) => [id, record.dependencies]));
assert.equal(tasks.size, 89);
assert.deepEqual(graph, priorGraph);
const approvedOrder = new Map();
const open = new Set();
function order(id) {
  assert(graph.has(id), `Dependencia inexistente: ${id}`);
  assert(!open.has(id), `Ciclo en ${id}`);
  if (approvedOrder.has(id)) return approvedOrder.get(id);
  open.add(id);
  const depth = 1 + graph.get(id).reduce((maxDepth, dependency) => Math.max(maxDepth, order(dependency)), 0);
  open.delete(id);
  approvedOrder.set(id, depth);
  return depth;
}

for (const id of graph.keys()) order(id);
const initialTasks = [...graph].filter(([, dependencies]) => dependencies.length === 0).map(([id]) => id);
assert.deepEqual(initialTasks, ['TASK-00-01']);
assert.deepEqual(graph.get('TASK-01-01'), ['TASK-00-06']);
assert.deepEqual(graph.get('TASK-15-05'), ['TASK-15-04']);
const dependsOn = (from, to) => graph.get(from).some(id => id === to || dependsOn(id, to));
for (const template of ['TASK-05-01', 'TASK-06-06', 'TASK-14-04', 'TASK-15-05']) assert(dependsOn(template, 'TASK-02-06'), template);
for (const later of ['TASK-14-04', 'TASK-15-04', 'TASK-15-05']) assert(!dependsOn('TASK-02-06', later), later);

const increments = match(planDocument, /^\| (INC-\d{2}) \|/gm);
assert.equal(increments.length, 16);
assert.deepEqual(new Set([...tasks.keys()].map(id => `INC-${id.split('-')[1]}`)), new Set(increments));
const gates = match(planDocument, /^\| (G[0-5]) —/gm);
assert.deepEqual(gates, ['G0', 'G1', 'G2', 'G3', 'G4', 'G5']);

const byTitle = new Map(scenarioIndex.map(scenario => [scenario.name, scenario]));
const bddRows = [...tasksDocument.matchAll(/^\| (BDD-\d{3}) \| (\d+) \| (.*?) \| (.*?) \|$/gm)];
assert.equal(bddRows.length, scenarioIndex.length);
assert.equal(byTitle.size, scenarioIndex.length);
const decoder = { '&lt;': '<', '&gt;': '>', '&amp;': '&' };
const bddById = new Map();
const uniqueTitles = new Set();
for (const [, id, line, escapedTitle, taskList] of bddRows) {
  assert(!bddById.has(id), id);
  const title = escapedTitle.replace(/&(?:lt|gt|amp);/g, entity => decoder[entity]);
  assert(!uniqueTitles.has(title), title);
  uniqueTitles.add(title);
  const scenario = byTitle.get(title);
  assert(scenario, `Título literal ausente en Gherkin: ${id} ${title}`);
  assert.equal(scenario.line, Number(line), id);
  const assignedTasks = ids(taskList, 'TASK');
  assert(assignedTasks.length, id);
  for (const task of assignedTasks) assert(tasks.get(task)?.bdd.includes(id), `Índice sin ficha recíproca: ${id} ${task}`);
  bddById.set(id, assignedTasks);
}
for (const [id, task] of tasks) for (const bdd of task.bdd) assert(bddById.get(bdd)?.includes(id), `Ficha sin índice recíproco: ${id} ${bdd}`);
const normative = new Set([...tasks.values()].flatMap(task => task.normative));
assert.deepEqual(normative, new Set(Object.keys(requirementIndex)));

const contracts = new Set();
for (const [, oracleList, taskList] of tasksDocument.matchAll(/^\| ((?:CT|ST)-[^|]+) \| (TASK-[^|]+) \| [^|]+ \|$/gm)) {
  const testTasks = ids(taskList, 'TASK');
  assert(testTasks.length);
  for (const task of testTasks) assert(tasks.has(task), task);
  for (const oracle of [...ids(oracleList, 'CT'), ...ids(oracleList, 'ST')]) {
    assert(!contracts.has(oracle), oracle);
    contracts.add(oracle);
  }
}
const contractIds = match(api, /^\| (CT-\d{2}) \|/gm);
const securityIds = match(security, /^\| (ST-\d{2}) \|/gm);
assert.deepEqual(contracts, new Set([...contractIds, ...securityIds]));

const spikes = match(read('evidencias/seguridad/spikes-adr06-v1.0.md'), /^\| (SPK-SEC-\d{2}) ·/gm);
assert.equal(spikes.length, 7);
for (const spike of spikes) {
  assert(planDocument.includes(`| ${spike} |`), spike);
  assert([...tasks.values()].some(task => task.text.includes(spike)), spike);
}
const toolPattern = /^\| `((?:list_test_cases|validate_manifest|verify_file_integrity|inspect_recovery|summarize_metrics))` \|/gm;
const mcp = read('docs/mcp.md').split('## 5. Catálogo de herramientas')[1].split('## 6.')[0];
const tools = match(mcp, toolPattern);
const skillTools = match(read('.agents/skills/localdrop-protocol-verification/SKILL.md'), toolPattern);
assert.equal(tools.length, 5);
assert.deepEqual(new Set(tools), new Set(skillTools));

console.log(JSON.stringify({
  normativeIds: normative.size, bddTitles: bddById.size, exactTitlesAndSourceLines: true, reciprocal: true,
  tasks: graph.size, increments: increments.length, dependencyEdges: [...graph.values()].reduce((sum, dependencies) => sum + dependencies.length, 0),
  depthInTasks: Math.max(...approvedOrder.values()), initialTasks, cycles: 0, missingDependencies: 0, originalGraphUnchanged: true,
  gates, releaseNotRequiredForG2: true, apiCasesMapped: contractIds.length, securityCasesMapped: securityIds.length,
  contractExecution: 'pendiente', spikes, tools,
}, null, 2));
