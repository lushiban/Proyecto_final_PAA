import { readFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import { dirname, join, relative, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import assert from 'node:assert/strict';

const [entry, dom, ...targets] = process.argv.slice(2);
if (!entry || !dom || !targets.length) throw new Error('Uso: node validar-mermaid.mjs <bundle ESM> <jsdom> <archivos>');
const require = createRequire(import.meta.url);
const { JSDOM, requestInterceptor, VirtualConsole } = require(resolve(dom));
const version = require(join(resolve(dom), 'package.json')).version;
const assets = dirname(resolve(entry));
const localStyles = requestInterceptor(request => {
  const resource = new URL(request.url);
  if (resource.protocol !== 'file:' || !resource.pathname.endsWith('.css')) return new Response(null, {status:403});
  const file = fileURLToPath(resource);
  const relativePath = relative(assets, file);
  if (relativePath.startsWith('..') || resolve(assets, relativePath) !== file) return new Response(null, {status:403});
  return new Response(readFileSync(file), {headers:{'Content-Type':'text/css'}});
});
const {window} = new JSDOM('<!doctype html><html><body></body></html>', {
  url: pathToFileURL(join(assets,'index.html')).href,
  resources: {interceptors:[localStyles]},
  virtualConsole: new VirtualConsole(),
});
for (const key of ['window','document','Element','HTMLElement','CustomEvent','Event']) globalThis[key] = key === 'window' ? window : window[key];
try {
  const {default:mermaid} = await import(pathToFileURL(resolve(entry)).href);
  mermaid.initialize({startOnLoad:false});
  const info = await mermaid.mermaidAPI.getDiagramFromText('info');
  const files = {};
  for (const target of targets) {
    const source = readFileSync(target,'utf8');
    files[target] = [];
    for (const match of source.matchAll(/^\x60{3}mermaid\r?\n([\s\S]*?)^\x60{3}[ \t]*$/gm)) {
      const result = await mermaid.parse(match[1]);
      const line = source.slice(0,match.index).split('\n').length;
      files[target].push({line, type:result.diagramType, valid:Boolean(result)});
    }
    assert(files[target].length && files[target].every(diagram => diagram.valid), target);
  }
  await assert.rejects(mermaid.parse('flowchart TD\nA -->'), /parse error/i);
  console.log(JSON.stringify({mermaid:info.db.getVersion(), jsdom:version, files, negativeControl:'rejected'},null,2));
} finally { window.close(); }
