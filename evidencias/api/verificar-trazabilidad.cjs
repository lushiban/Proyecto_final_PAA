'use strict';

const fs = require('node:fs');
const path = require('node:path');
const assert = require('node:assert/strict');
const {createRequire} = require('node:module');
const [packages, baseline, bddOutput, mode] = process.argv.slice(2);
if (!packages || !baseline || !bddOutput) throw new Error('Uso: node verificar-trazabilidad.cjs <paquetes> <línea-base> <salida-parser> [--emitir]');
const requireOfficial = createRequire(path.join(path.resolve(packages), 'package.json'));
const {AstBuilder,GherkinClassicTokenMatcher,Parser,compile} = requireOfficial('@cucumber/gherkin');
const {IdGenerator} = requireOfficial('@cucumber/messages');
const settings = {
  "tentative": {
    "RF-02": "API-04",
    "RF-08": "API-01",
    "RF-14": "API-04/05",
    "RF-16": "API-01/03",
    "RF-26": "API-02/03",
    "RN-05": "API-01",
    "RN-17": "API-02",
    "RN-18": "API-03",
    "FL-04": "API-05",
    "FL-05": "API-03",
    "FL-08": "API-02/03",
    "AC-06": "API-04/05",
    "AC-07": "API-01",
    "AC-12": "API-03",
    "AC-19": "API-02"
  },
  "sources": {
    "10": "RF-03 RF-04 RF-05 RF-21 RNF-05",
    "11": "RF-05 RF-06 RF-23 RN-14 AC-15",
    "12": "RF-11 RF-14 RF-16 RF-17 RN-10 RN-18",
    "13": "RF-13 RF-18 RF-22 AC-09",
    "14": "RF-10 RF-11 RF-16 RF-26",
    "01": "RF-08 RF-16 RN-05 RN-06 AC-07",
    "02": "RF-26 RN-17 FL-08 AC-19 AC-20",
    "03": "RF-16 RF-17 RF-26 RN-16 RN-18 FL-05 AC-12",
    "04": "RF-02 RF-14 RN-13 AC-06",
    "05": "RF-11 RF-14 RF-17 RN-03 FL-04 AC-06",
    "06": "RF-12 RF-15 RF-16 RF-25 RF-27 RN-15",
    "07": "RF-11 RF-17 RF-26 RNF-06",
    "08": "RF-11 RF-14 RF-19 RF-24 RN-03 RN-18",
    "09": "RF-15 RF-27 RNF-08"
  },
  "ct": {
    "10": [
      "RF-26 RN-18 AC-12",
      "Reconciliar la última confirmación|Resolver un último recibo perdido",
      "02 03 12"
    ],
    "11": [
      "RF-25 AC-17",
      "Pausar durante un bloque|Reconciliar el estado cuando se pierde",
      "06 07"
    ],
    "12": [
      "RF-02 RF-14 AC-06",
      "Comunicar una cancelación conocida|Cancelar definitivamente con el otro extremo|Limpiar el parcial remoto",
      "04 05"
    ],
    "13": [
      "RN-16 AC-21 AC-22",
      "Evaluar el mismo vencimiento|Cancelar definitivamente una recuperación|Contar parciales",
      "03"
    ],
    "14": [
      "RF-23 RN-14 AC-15",
      "Rechazar un QR a los|Bloquear un QR con huella",
      "11"
    ],
    "15": [
      "RNF-08 RF-27",
      "Confirmar un bloque únicamente|Impedir confirmar contenido alterado",
      "09"
    ],
    "16": [
      "RN-04 RF-25",
      "Procesar lotes según|Responder ocupado|Pausar durante un bloque",
      "06 09"
    ],
    "17": [
      "RF-07 RF-26 AC-20",
      "Revocar la confianza|Impedir revocar|Recuperar manualmente",
      "03 08"
    ],
    "18": [
      "RF-19 RN-18",
      "Eliminar un registro terminal|No reactivar|Arbitrar la oferta",
      "05 08"
    ],
    "19": [
      "RF-11 RN-03",
      "Responder ocupado|Impedir la reutilización",
      "08"
    ],
    "20": [
      "RF-26 RNF-06",
      "Revalidar fuentes cuando|Validar solo fuentes necesarias",
      "02 07"
    ],
    "21": [
      "RF-08 RF-16 RN-05 AC-07",
      "Recibir nombres Unicode largos|Guardar un archivo sin sobrescribir",
      "01"
    ],
    "22": [
      "RF-14 AC-06",
      "Arbitrar la oferta",
      "05"
    ],
    "23": [
      "RF-14 RF-19 RNF-10",
      "Arbitrar la oferta|Eliminar un registro terminal",
      "05 08"
    ],
    "24": [
      "RF-02 RF-14 AC-06",
      "Comunicar una cancelación conocida",
      "04"
    ],
    "25": [
      "RF-07 RF-16 RN-18",
      "Resolver un último recibo perdido|Revocar la confianza",
      "03"
    ],
    "26": [
      "RF-26 RN-16 RN-18 AC-12",
      "Resolver un último recibo perdido|No declarar éxito",
      "02 03"
    ],
    "27": [
      "RF-15 RF-25 RF-27",
      "Pausar durante un bloque|Invalidar un checkpoint",
      "06 08"
    ],
    "28": [
      "RF-14 RF-16 AC-06 AC-14",
      "Conservar un archivo confirmado frente|Invalidar el archivo pendiente cuando",
      "05 06"
    ],
    "29": [
      "RF-11 RF-17 RNF-06",
      "Expirar una solicitud|No iniciar contenido|Mantener un contexto válido",
      "07"
    ],
    "30": [
      "RF-11 RF-16 RF-17 RN-10 RN-18",
      "Rechazar una solicitud inicial|No declarar éxito|Resolver un último recibo perdido",
      "12 14"
    ],
    "31": [
      "RF-13 RF-18 RF-22",
      "Reajustar el progreso|Mostrar métricas de una transferencia",
      "13"
    ],
    "01": [
      "RF-24 AC-13",
      "No adelantar la cabeza|Responder ocupado",
      "08"
    ],
    "02": [
      "RF-11 RN-03",
      "Impedir la reutilización|Autorizar el manifiesto",
      "08"
    ],
    "03": [
      "RF-06 RF-11 AC-03 AC-05",
      "Impedir intercambio sensible|No iniciar contenido|Exigir un consentimiento nuevo",
      "06 09"
    ],
    "04": [
      "RF-26 RF-27 AC-19",
      "Perder la conexión antes|Continuar desde offset cero",
      "02 03 07"
    ],
    "05": [
      "AC-11 AC-14",
      "Transferir archivos válidos|Autorizar y completar un lote de dos archivos vacíos",
      "06"
    ],
    "06": [
      "RF-15 RF-27 AC-20",
      "Impedir confirmar contenido alterado|Invalidar un checkpoint",
      "06 09"
    ],
    "07": [
      "RF-27 AC-19",
      "Confirmar un bloque únicamente|Recuperar un checkpoint tras",
      "06"
    ],
    "08": [
      "AC-17 AC-19",
      "Recuperar un bloque persistido|Reanudar un archivo pausado",
      "06"
    ],
    "09": [
      "AC-12 AC-14 AC-18",
      "Detener el avance si se pierde|Reconciliar la primera confirmación",
      "06 08 12"
    ]
  }
};
const {createHash} = require('node:crypto');
const sha = input => createHash('sha256').update(input).digest('hex');

const read = file => fs.readFileSync(file,'utf8');
const api = read('docs/api.md');
const spec = read('spec/spec.md');
const bdd = read('spec/escenarios.feature');
const official = JSON.parse(read(path.join(bddOutput,'resultado-parser.json')));
const trace = JSON.parse(read(path.join(bddOutput,'matriz-trazabilidad.json')));
const index = JSON.parse(read(path.join(bddOutput,'indice-escenarios.json')));
const archived = fs.statSync(baseline).isFile() ? JSON.parse(read(baseline)) : null;
const oldSpec = archived ? null : read(path.join(baseline,'spec.md'));
const oldBdd = archived ? null : read(path.join(baseline,'escenarios.feature'));
const oldArch = archived ? null : read(path.join(baseline,'arquitectura.md'));
const newArch = read('docs/arquitectura.md');
const lineAt = (s,i) => s.slice(0,i).split('\n').length;
const safe = s => String(s).replaceAll('|','\\|');
const parse = source => {
  const next = IdGenerator.incrementing();
  const ast = new Parser(new AstBuilder(next),new GherkinClassicTokenMatcher()).parse(source);
  const cases = compile(ast,'spec/escenarios.feature',next);
  const definitions = ast.feature.children.flatMap(node => node.rule ? node.rule.children.flatMap(child => child.scenario ? [child.scenario] : []) : node.scenario?[node.scenario]:[]);
  const simplify = c => ({name:c.name,tags:c.tags.map(x=>x.name).sort(),steps:c.steps.map(step=>({type:step.type,text:step.text,argument:step.argument}))});
  const signature = node => JSON.stringify(node,(k,v)=>['id','location','astNodeIds'].includes(k)?undefined:v);
  return {definitions:new Map(definitions.map(d=>[d.name,signature(d)])), cases:new Map(cases.map(c=>[c.name,signature(simplify(c))]))};
};
const fingerprints = groups => Object.fromEntries(Object.entries(groups).map(([kind, entries])=>[kind,new Map([...entries].map(([name,signature])=>[name,sha(signature)]))]));
const oldCases = archived
  ? {definitions:new Map(archived.definitions), cases:new Map(archived.cases)}
  : fingerprints(parse(oldBdd));
const newCases = fingerprints(parse(bdd));
assert([...oldCases.definitions].every(([name,sig])=>newCases.definitions.get(name)===sig),'definiciones previas');
assert([...oldCases.cases].every(([name,sig])=>newCases.cases.get(name)===sig),'casos previos');
assert.equal(newCases.definitions.size,official.scenarioDefinitions);
assert.equal(newCases.cases.size,official.compiledCases);
assert.equal(official.issues.length,0);
assert.equal(official.repeatedCompiledNameGroups,0);
assert.equal(Object.keys(trace).length,102);
assert.deepEqual(official.coverage.RNF.missing,['RNF-11','RNF-12']);
const normative = text => {
  const result=new Map();
  for (const line of text.split(/\r?\n/)) {
    const row=/^\|\s*((?:HU|RF|RNF|RN|AC)-\d\d)\s*\|/.exec(line);
    if(row) result.set(row[1],line);
  }
  const flows=[...text.matchAll(/^### (FL-\d\d)[^\r\n]*\r?\n([\s\S]*?)(?=^##[ #]|$(?![\s\S]))/gm)];
  for(const flow of flows) result.set(flow[1],flow[2].trim().replaceAll('\r\n','\n'));
  return result;
};
const prev = archived ? new Map(archived.normative) : normative(oldSpec);
const now = normative(spec);
assert.deepEqual([...prev.keys()],[...now.keys()]);
const changed = [...now].filter(([id,value])=>prev.get(id)!==value).map(([id])=>id);
assert.deepEqual(changed.toSorted(),Object.keys(settings.tentative).toSorted());
const diagrams = text => [...text.matchAll(/^\x60{3}mermaid\r?\n([\s\S]*?)^\x60{3}[ \t]*$/gm)].map(m=>m[1].replaceAll('\r\n','\n'));
const oldDiagrams = archived ? archived.architectureDiagrams : diagrams(oldArch).map(sha);
const nextDiagrams = diagrams(newArch).map(sha);
assert.equal(oldDiagrams.length,8);
assert.equal(nextDiagrams.length,8);
const diagramsChanged=nextDiagrams.flatMap((d,i)=>d===oldDiagrams[i]?[]:[i+1]);
assert.deepEqual(diagramsChanged,[7]);
const adrs=text=>[...text.matchAll(/^\| ADR-(\d\d) \|/gm)].map(m=>m[0]);
const oldAdrs = archived ? archived.adrs : adrs(oldArch);
assert.deepEqual(adrs(newArch),oldAdrs);
assert.equal(adrs(newArch).length,13);
const catalog = [...api.matchAll(/^\| (GET|POST|PUT) \x60([^\x60]+)\x60 \|/gm)]
  .map(([,method,route])=>method+' '+(route.startsWith('/v1/')?route:'/v1'+route));
const endpoints = [...read('evidencias/api/matriz-endpoints.md').matchAll(/^\| \x60((?:GET|POST|PUT) \/v1\/[^\x60]+)\x60 \|/gm)].map(([,key])=>key);
assert.equal(catalog.length,18);
assert.equal(new Set(endpoints).size,18);
assert.deepEqual(endpoints.toSorted(),catalog.toSorted());

const apiDecisions = [...api.matchAll(/^\| API-D(\d\d) \|/gm)].map(m=>m[1]);
assert.equal(new Set(apiDecisions).size,9);
const oldArchMatrix = read('evidencias/arquitectura/matriz-trazabilidad-v1.0.md');
const archDescriptions = new Map([...oldArchMatrix.matchAll(/^\| ((?:HU|RF|RNF|RN|FL|AC)-\d\d) \| \d+ \| [^|]+ \| (.+)$/gm)].map(m=>[m[1],m[2]]));
assert.equal(archDescriptions.size,102);
const supplemental = {
 'RF-02':'§6.6: excepción de cancelación autenticada de operación conocida.',
 'RF-08':'§9.4 y API §6: nombre original de hasta 1024 B y separación del destino.',
 'RF-14':'§6.6, §8.1 y §9.2: visibilidad, barrera anticipada y resultado durable.',
 'RF-16':'§9.2/9.4: nombre local seguro, commit y ventana terminal.',
 'RF-26':'§8.4 y §9.5: recibos autorizados, fuentes pendientes y vigencia terminal.',
 'RN-05':'§9.4: nombre original, nombre local y referencia privada separados.',
 'RN-17':'§8.4: verificación de evidencia y fuentes pendientes.',
 'RN-18':'§8.4/9.2: confirmación durable, S* y conciliación sin carga.',
 'FL-04':'§8.1: arbitraje de oferta, consentimiento y cancelación.',
 'FL-05':'§8.4/9.2: pérdida de recibos y resultado conocido.',
 'FL-08':'§8.4: continuación, fuente pendiente y reconciliación autorizada.',
 'AC-06':'§6.6/8.1: probar ocultación y barrera hasta el reinicio.',
 'AC-07':'§9.4 y API §6: probar Unicode y destino seguro.',
 'AC-12':'§8.4/9.2: probar ventanas terminales y divergencia entre roles.',
 'AC-19':'§8.4/9.5: probar fuentes pendientes y exención de las confirmadas.'
};
const cases = Object.entries(settings.ct).map(([id,[refs,pattern,findings]])=>{
  const row = new RegExp('^\\| CT-'+id+' \\| (.+)$','m').exec(api);
  assert(row,id);
  const tags=refs.split(' ');
  tags.forEach(tag=>assert(trace[tag],tag));
  const targets=pattern.split('|').flatMap(needle=>{
    const hits=index.filter(item=>item.name.includes(needle));
    assert(hits.length,needle);
    return hits.map(hit=>hit.line);
  });
  return {id:'CT-'+id, line:lineAt(api,row.index), tags, targets:[...new Set(targets)].sort((a,b)=>a-b), findings:findings.split(' '), oracle:row[1].split(' | ')[1]};
});
assert.equal(cases.length,31);
assert.equal([...api.matchAll(/^\| CT-\d\d \|/gm)].length,31);
const lastEvidence = new Map();
for(const [i,line] of api.split(/\r?\n/).entries()) if(/^## /.test(line)) lastEvidence.set(line,i+1);
const scope = {
 '01':'§6 y A','02':'§§8.2 y 11','03':'§§7 y 11.3','04':'§10.1','05':'§§10.2 y 12',
 '06':'§9','07':'§13','08':'§12','09':'§§3 y 14','10':'§4',
 '11':'§5','12':'§§14 y B.2–B.3','13':'§15','14':'diagramas §§8, 9 y 11'
};
const matchRef = (id,list) => list.split(' ').includes(id);
if(mode==='--emitir'){
  const out = (file,value) => fs.writeFileSync(file,value.trimEnd()+'\n',{flag:'wx'});
  if (!archived) out('evidencias/api/linea-base-comparacion.json',JSON.stringify({
    sources:{sdd:sha(oldSpec),bdd:sha(oldBdd),architecture:sha(oldArch)},
    definitions:[...oldCases.definitions],
    cases:[...oldCases.cases],
    normative:[...prev],
    architectureDiagrams:oldDiagrams,
    adrs:oldAdrs
  },null,2));

  out('evidencias/bdd/parser-v1.2.json',JSON.stringify(official,null,2));
  out('evidencias/bdd/matriz-trazabilidad-v1.2.json',JSON.stringify(trace,null,2));
  out('evidencias/bdd/revision-v1.2.md', [
    '# Validación BDD con SDD v1.2','',
    '| Medida | v1.1 | v1.2 |','| --- | ---: | ---: |',
    '| Escenarios individuales | 93 | '+official.scenarios+' |',
    '| Esquemas | 38 | '+official.outlines+' |',
    '| Filas de ejemplo | 137 | '+official.exampleRows+' |',
    '| Definiciones | 131 | '+official.scenarioDefinitions+' |',
    '| Casos concretos | 230 | '+official.compiledCases+' |','',
    'Se conservaron las 131 definiciones y los 230 casos previos por comparación de AST y casos compilados, sin considerar ubicaciones e IDs de parser.',
    'Las nuevas definiciones cubren nombres, ocultación, fuentes, alcance inmediato y ventana terminal, y cancelación anticipada.',
    'Sin incidencias de sintaxis, ejemplos, parámetros, etiquetas o nombres duplicados. Compilación documental, sin ejecución funcional.',
    '[Resultado](parser-v1.2.json) · [Matriz](matriz-trazabilidad-v1.2.json) · [Reproducción](../api/reproduccion.md).'
  ].join('\n'));
  out('evidencias/arquitectura/matriz-trazabilidad-v1.1.md',[
    '# Trazabilidad SDD v1.2, BDD y arquitectura v1.1','',
    'Asociaciones previas preservadas y complemento focalizado de API-01 a API-05. RNF-11 y RNF-12 siguen verificándose por arquitectura, inspección y pruebas.',
    '[SDD](../../spec/spec.md) · [BDD](../../spec/escenarios.feature) · [Arquitectura](../../docs/arquitectura.md) · [Matriz BDD](../bdd/matriz-trazabilidad-v1.2.json)','',
    '| ID | Línea SDD | Líneas BDD | ADR | Responsabilidad | Mecanismo o evidencia posterior |',
    '| --- | ---: | --- | --- | --- | --- |',
    ...Object.entries(trace).map(([id,ref])=>'| '+[id,ref.sdd,ref.escenarios.join(', ')||'—'].join(' | ')+' | '+archDescriptions.get(id).replace(/ \|$/,'')+(supplemental[id]?' '+supplemental[id]:'')+' |')
  ].join('\n'));
  out('evidencias/api/matriz-trazabilidad.md',[
    '# Trazabilidad SDD → BDD → arquitectura → API → CT','',
    'La [matriz arquitectónica de 102 IDs](../arquitectura/matriz-trazabilidad-v1.1.md) aporta ADR y responsabilidades. Esta tabla enlaza las fronteras de la API. Un vacío en CT indica cobertura por SDD/BDD local, arquitectura o proceso de pruebas.',
    '', '| ID | Línea SDD | BDD, líneas | API de auditoría y frontera | CT explícito |',
    '| --- | ---: | --- | --- | --- |',
    ...Object.entries(trace).map(([id,ref])=>'| '+[id,ref.sdd,ref.escenarios.join(', ')||'—',Object.entries(settings.sources).filter(([,ids])=>matchRef(id,ids)).map(([finding])=>'API-'+finding+' '+scope[finding]).join(', ')||'—',cases.filter(c=>c.tags.includes(id)).map(c=>c.id).join(', ')||'—'].join(' | ')+' |')
  ].join('\n'));
  out('evidencias/api/trazabilidad-ct.md',[
    '# Trazabilidad de oráculos CT','',
    'Son oráculos de contrato para automatización posterior. Los fixtures, cálculos y parsers ejecutados figuran en resultado-validacion-v0.4.json.',
    '', '| CT y línea API | SDD | BDD, líneas | Hallazgos | Oráculo |',
    '| --- | --- | --- | --- | --- |',
    ...cases.map(c=>'| '+[c.id+' · '+c.line,c.tags.join(', '),c.targets.join(', '),c.findings.map(id=>'API-'+id).join(', '),safe(c.oracle)].join(' | ')+' |')
  ].join('\n'));
  out('evidencias/api/cambios-sdd-v1.2.md',[
    '# Registro de cambios normativos de SDD v1.1 a v1.2','',
    'Las únicas variaciones de texto normativo se muestran a continuación. Los 102 identificadores se conservan.',
    ...changed.flatMap(id=>[
      '', '## '+id, '',
      'Decisión autorizante '+settings.tentative[id]+'. Justificación y contrato en la [matriz de cierre](matriz-cierre.md). BDD actual en las líneas '+trace[id].escenarios.join(', ')+'.',
      '', '### Anterior','', ...prev.get(id).split('\n').map(line=>'> '+line), '',
      '### Nuevo','', ...now.get(id).split('\n').map(line=>'> '+line)
    ])
  ].join('\n'));
}
console.log(JSON.stringify({previous:{definitions:oldCases.definitions.size,cases:oldCases.cases.size},preserved:{definitions:oldCases.definitions.size,cases:oldCases.cases.size},current:{definitions:newCases.definitions.size,cases:newCases.cases.size},normativeIds:Object.keys(trace).length,changed,adrs:adrs(newArch).length,apiDecisions,modifiedArchitectureDiagrams:diagramsChanged,endpointCount:endpoints.length,ctCount:cases.length},null,2));
