const assert = require('node:assert/strict');
const fs = require('node:fs');

const files = {
  api: 'docs/api.md',
  security: 'docs/seguridad.md',
  architecture: 'docs/arquitectura.md',
  spec: 'spec/spec.md',
  authorization: 'evidencias/seguridad/matriz-autorizacion-v1.0.md',
  endpoints: 'evidencias/api/matriz-endpoints-v1.1.md',
  closure: 'evidencias/seguridad/matriz-cierre-v1.0.md',
  spikes: 'evidencias/seguridad/spikes-adr06-v1.0.md',
  trace: 'evidencias/seguridad/trazabilidad-gate-t.md',
};
const documents = Object.fromEntries(Object.entries(files).map(([key, file]) => [key, fs.readFileSync(file, 'utf8').replaceAll('\r\n', '\n')]));

function capture(source, pattern) {
  return Array.from(source.matchAll(pattern), match => match[1]);
}

function numbered(source, prefix, count) {
  const ids = capture(source, new RegExp(`^\\| (${prefix}-\\d{2}) (?:\\||·)`, 'gm'));
  const expected = Array.from({ length: count }, (_, index) => `${prefix}-${String(index + 1).padStart(2, '0')}`);
  assert.deepEqual(ids, expected, prefix);
  return count;
}

const normativeIds = [
  ...capture(documents.spec, /^\| ((?:HU|RF|RNF|RN|AC)-\d{2}) \|/gm),
  ...capture(documents.spec, /^### (FL-\d{2}) —/gm),
];
assert.equal(normativeIds.length, 102);
assert.equal(new Set(normativeIds).size, 102);

const catalog = Array.from(documents.api.matchAll(/^\| (GET|POST|PUT) `([^`]+)` \|/gm), ([, method, route]) => `${method} ${route.startsWith('/v1/') ? route : `/v1${route}`}`);
const uniqueCatalog = new Set(catalog);
assert.equal(catalog.length, 19);
assert.equal(uniqueCatalog.size, catalog.length);
for (const matrix of [documents.authorization, documents.endpoints]) {
  const routes = capture(matrix, /^\| `((?:GET|POST|PUT) \/v1\/[^`]+)` \|/gm);
  assert.equal(routes.length, 19);
  assert.deepEqual(new Set(routes), uniqueCatalog);
  const pending = matrix.split('\n').filter(line => /^\| `.+` \| ALPN T pendiente/.test(line));
  assert.equal(pending.length, 1);
  assert.match(pending[0], /GET \/v1\/trust\/confirm/);
}

const gate = documents.api.split('### 5.3 Confirmación mínima T\n')[1].split('\n## 6.')[0];
const messages = capture(gate, /```http\n([\s\S]*?)```/g).map(example => example.replaceAll('\n', '\r\n'));
assert.equal(messages.length, 2);
const request = /^GET \/v1\/trust\/confirm HTTP\/1\.1\r\nHost: [0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}\.localdrop\.invalid:45455\r\nLocalDrop-Version: 1\r\n\r\n$/;
const response = /^HTTP\/1\.1 204 No Content\r\nLocalDrop-Version: 1\r\nCache-Control: no-store\r\n\r\n$/;
assert.match(messages[0], request);
assert.match(messages[1], response);
assert.doesNotMatch(messages[0].replace('/confirm ', '/confirm?x=1 '), request);
assert.doesNotMatch(messages[1].slice(0, -2), response);
assert.doesNotMatch(messages[1] + 'extra', response);

const result = {
  normativeIds: normativeIds.length,
  adrs: numbered(documents.architecture, 'ADR', 13),
  routes: catalog.length,
  threats: numbered(documents.security, 'TH', 15),
  findings: numbered(documents.closure, 'SEC', 16),
  apiCases: numbered(documents.api, 'CT', 38),
  securityCases: numbered(documents.security, 'ST', 40),
  spikes: numbered(documents.spikes, 'SPK-SEC', 7),
  gateExamples: { count: messages.length, bytesWithCRLF: messages.map(message => Buffer.byteLength(message)), negativeControls: 3 },
};
for (const [key, source, prefix] of [['apiDecisions', documents.api, 'API-D'], ['securityDecisions', documents.security, 'SEC-D']]) {
  const ids = capture(source, new RegExp(`^\\| (${prefix}\\d{2}) \\|`, 'gm'));
  assert.deepEqual(ids, Array.from({ length: 9 }, (_, index) => `${prefix}0${index + 1}`));
  result[key] = ids.length;
}
const oracleList = capture(documents.trace, /^\| (\d+) \|/gm).map(Number);
assert.deepEqual(oracleList, Array.from({ length: 25 }, (_, index) => index + 1));
result.tracedOracles = oracleList.length;
console.log(JSON.stringify(result, null, 2));
