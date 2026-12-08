'use strict';
const fs=require('node:fs'),assert=require('node:assert/strict'),{createHash}=require('node:crypto');
function strict(raw) {
  const value=JSON.parse(raw), scopes=[];
  for(const [token,key] of raw.matchAll(/"(?:[^"\\]|\\.)*"(\s*:)?|[{}]/gs)){
    if(token==='{'){scopes.push(new Set());continue;}
    if(token==='}'){scopes.pop();continue;}
    const s=JSON.parse(key?token.slice(0,-1).trimEnd():token);
    assert(s.isWellFormed(),'Unicode inválido');
    if(key){assert(!scopes.at(-1).has(s),'clave duplicada');scopes.at(-1).add(s);}
  }
  return value;
}
const canon=x=>x&&typeof x==='object'?Array.isArray(x)?'['+x.map(canon).join(',')+']':'{'+Object.keys(x).sort().map(k=>JSON.stringify(k)+':'+canon(x[k])).join(',')+'}':JSON.stringify(x);
const sha=x=>createHash('sha256').update(canon(x)).digest('hex');
const byte=x=>Buffer.byteLength(canon(x));
const uid=/^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/, hex=/^[0-9a-f]{64}$/;
const keys=(o, list)=>assert.deepEqual(Object.keys(o).sort(),list.split(' ').sort());
const transcriptKeys='domain version pairingId initiatorId responderId initiatorFingerprint responderFingerprint initiatorNonce responderNonce';
const requestKeys='pairingId initiatorId responderId initiatorFingerprint responderFingerprint initiatorNonce contact';
function check(t,legacy=false){
  keys(t,transcriptKeys+(legacy?'':' contact'));
  assert.equal(t.domain,'LocalDrop/pairing/v1'); assert.equal(t.version,1);
  for(const k of ['pairingId','initiatorId','responderId']) assert.match(t[k],uid);
  for(const k of ['initiatorFingerprint','responderFingerprint','initiatorNonce','responderNonce']) assert.match(t[k],hex);
  assert.notEqual(t.initiatorId,t.responderId);
  if(legacy)return;
  const c=t.contact;
  if(c.mode==='manual')keys(c,'mode');
  else {
    assert.equal(c.mode,'qr');
    keys(c,'mode qrId ipv4 port generatorId readerId generatorFingerprint');
    assert.match(c.qrId,uid);
    assert.equal(require('node:net').isIP(c.ipv4),4);
    assert(Number.isInteger(c.port)&&c.port>=1&&c.port<=65535);
    assert.equal(c.generatorId,t.responderId);
    assert.equal(c.readerId,t.initiatorId);
    assert.equal(c.generatorFingerprint,t.responderFingerprint);
  }
}
const fixture=strict(new TextDecoder('utf-8',{fatal:true}).decode(fs.readFileSync('evidencias/seguridad/transcript-fixtures.json')));
const {legacy,manual,qr,changed,messages:m}=fixture;
assert.equal(legacy.digest,'b435aaf8740d7c0d0b1a47da21b0765d729ed785e7ad6749f95c68444552057e');
assert.equal(legacy.bytes,550);
for(const [k,f] of Object.entries({legacy,manual,qr})){check(f.object,k==='legacy');assert.equal(byte(f.object),f.bytes);assert.equal(sha(f.object),f.digest);}
const alternative=JSON.stringify(Object.fromEntries(Object.entries(qr.object).reverse()),null,2).replace('LocalDrop/','LocalDrop\\u002f');
assert.equal(sha(strict(alternative)),qr.digest);
const all=[legacy.digest,manual.digest,qr.digest];
for(const item of Object.values(changed)){ const n=sha({...qr.object,...item.patch});assert.equal(n,item.digest);all.push(n);}
assert.equal(all.length,11);assert.equal(new Set(all).size,11);
keys(m.request,requestKeys);keys(m.accepted,'pairingId responderNonce transcriptDigest state');keys(m.consultation,'pairingId transcriptDigest state reasonCode');keys(m.proof,'transcriptDigest decision');keys(m.problem,'type title status code action');
assert.deepEqual({domain:legacy.object.domain,version:1,...m.request,responderNonce:m.accepted.responderNonce},qr.object);
assert.equal(m.accepted.state,'pending');assert.equal(m.consultation.state,'confirmed');assert.equal(m.consultation.reasonCode,null);assert.equal(m.proof.decision,'confirm');
for(const f of [m.accepted,m.consultation,m.proof])assert.equal(f.transcriptDigest,qr.digest);
assert.equal(m.location,'/v1/pairings/'+qr.object.pairingId);assert.equal(m.problem.status,409);
assert.throws(()=>strict('{"a":1,"\\u0061":2}'),/duplicada/);
assert.throws(()=>strict('{"a":"\\ud800"}'),/Unicode/);
assert.throws(()=>check({...qr.object,initiatorNonce:'01'}));
assert.throws(()=>check({...qr.object,pairingId:'55555555-5555-1555-8555-555555555555'}));
assert.throws(()=>check({...qr.object,responderFingerprint:'A'.repeat(64)}));
assert.throws(()=>check({...qr.object,contact:{...qr.object.contact,readerId:qr.object.responderId}}));
const maxRequest={...m.request,contact:{...m.request.contact,ipv4:'192.168.100.254',port:65535}};
const bytes={legacy:legacy.bytes,manual:manual.bytes,qr:qr.bytes,maxCompactRequest:byte(maxRequest),maxCompactTranscript:qr.bytes+4,accepted:byte(m.accepted),consultation:byte(m.consultation),proof:byte(m.proof),problem:byte(m.problem),locationBytes:Buffer.byteLength(m.location)};
assert(Object.values(bytes).every(n=>n<16*1024));
console.log(JSON.stringify({node:process.version,legacyDigest:legacy.digest,manualDigest:manual.digest,qrDigest:qr.digest,bytes,variantDigests:Object.keys(changed),negativeCases:6,equivalentRepresentation:true},null,2));
