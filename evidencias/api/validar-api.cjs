
const fs = require('node:fs'), assert = require('node:assert/strict'), {createHash} = require('node:crypto'), {isIPv4} = require('node:net');
const doc = new TextDecoder('utf-8',{fatal:true}).decode(fs.readFileSync('docs/api.md'));
const line = m => doc.slice(0,m.index).split(/\n/).length+1;
const fences=[...doc.matchAll(/^\x60{3}json\r?\n([\s\S]*?)^\x60{3}\s*$/gm)];
assert.equal(fences.length,17);
function strict(raw) {
 const seen = [];
 const keyTokens=/"(?:[^"\\]|\\.)*"(\s*:)?|[{}]|-?(?:0|[1-9][0-9]*)(?:\.[0-9]+)?(?:[eE][+-]?[0-9]+)?/gs;
 for (const [token,key] of raw.matchAll(keyTokens)) {
  if (token==='{') { seen.push(new Set()); continue; }
  if (token==='}') { seen.pop(); continue; }
  if (token.startsWith('"')) {
   const value=JSON.parse(key?token.slice(0,-1).trimEnd():token);
   assert(value.isWellFormed());
   if (key) { assert(!seen.at(-1).has(value)); seen.at(-1).add(value); }
  } else assert(/^-?\d+$/.test(token)&&Number.isSafeInteger(Number(token)));
 }
 return JSON.parse(raw);
}
assert.throws(()=>strict('{"a":1,"\\u0061":2}'));
assert.throws(()=>strict('{"a":"\\ud800"}'));
assert.throws(()=>strict('{"x":1e0}'));
assert.throws(()=>new TextDecoder('utf-8',{fatal:true}).decode(Uint8Array.of(0xc0,0x80)));
const x = fences.map(m=>strict(m[1]));
const [presence,m,offer,accept,ack,receipt,busy,ready,start,cancel,done,resume,accept2,uncertain,reconcile,verifying,completed]=x;
const bytes=s=>Buffer.byteLength(s,'utf8');
const sha=v=>createHash('sha256').update(v).digest('hex');
const hex=v=>assert.match(v,/^[0-9a-f]{64}$/);
const uuid=v=>assert.match(v,/^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/);
const keys=(v,k)=>assert.deepEqual(Object.keys(v).sort(),k.split(' ').sort());
function canonical(v) {
 if (v===null || typeof v!=='object') return JSON.stringify(v);
 if (Array.isArray(v)) return '['+v.map(canonical).join(',')+']';
 return '{'+Object.keys(v).sort().map(k=>JSON.stringify(k)+':'+canonical(v[k])).join(',')+'}';
}
const order=['\r','1','\u0080','ö','€','😀','דּ'];
const testProps=Object.fromEntries(order.toReversed().map((k,i)=>[k,i]));
assert.equal(canonical(testProps),'{'+order.map(k=>JSON.stringify(k)+':'+testProps[k]).join(',')+'}');
assert.notEqual(sha(canonical({n:'é'})),sha(canonical({n:'e\u0301'})));
assert.equal(canonical({n:'"\\/\r'}),'{"n":"\\"\\\\/\\r"}');
keys(presence,'type version installationId name platform httpsPort');
assert(presence.type==='presence'&&presence.version===1&&['android','windows'].includes(presence.platform)&&Number.isInteger(presence.httpsPort)&&presence.httpsPort>=1&&presence.httpsPort<=65535&&bytes(presence.name)>=1&&bytes(presence.name)<=64&&!/[\u0000-\u001f\u007f]/.test(presence.name));
uuid(presence.installationId);
const qrLine=doc.split(/\r?\n/).find(l=>l.startsWith('LD1:{'));
const qr=strict(qrLine.slice(4));
keys(qr,'version ipv4 port installationId fingerprint qrId'); uuid(qr.installationId); uuid(qr.qrId); hex(qr.fingerprint);
assert(qr.version===1 && isIPv4(qr.ipv4) && qr.port===presence.httpsPort && qr.installationId===presence.installationId && bytes(qrLine)<=1024);
keys(m,'version batchId senderId recipientId blockSize totalBytes files');
[m.batchId,m.senderId,m.recipientId].forEach(uuid);
const B=2097152, cap=1073741824, fileCap=524288000;
assert(m.version===1&&m.blockSize===B&&m.totalBytes===3&&m.senderId===presence.installationId&&m.senderId!==m.recipientId);
function validateFiles(files) {
 assert(files.length>=1&&files.length<=10&&new Set(files.map(f=>f.fileId)).size===files.length);
 files.forEach((f,i)=>{
  keys(f,'fileId ordinal name sizeBytes sha256 blockHashes'); uuid(f.fileId); hex(f.sha256);
  assert.equal(f.ordinal,i); assert(bytes(f.name)>=1&&bytes(f.name)<=1024&&!/[/\\\u0000-\u001f\u007f-\u009f]/.test(f.name));
  assert(Number.isSafeInteger(f.sizeBytes)&&f.sizeBytes>=0&&f.sizeBytes<=fileCap);
  assert.equal(f.blockHashes.length,Math.ceil(f.sizeBytes/B)); f.blockHashes.forEach(hex);
 });
}
validateFiles(m.files);
assert.equal(m.files.reduce((n,f)=>n+f.sizeBytes,0),m.totalBytes);
const [f0,f1]=m.files, digest=sha(canonical(m)), abc=sha('abc'), empty=sha('');
assert(f0.sha256===abc&&f0.blockHashes.length===1&&f0.blockHashes[0]===abc&&f0.sizeBytes===3);
assert(f1.sha256===empty&&f1.blockHashes.length===0&&f1.sizeBytes===0);
assert.equal(digest,'a92d2f8009a949c9b08dc40440d59a65edb9788f600c3eb7fb2797901f7835c9');
keys(offer,'attemptId state decisionRemainingSec'); assert(offer.state==='pending'&&offer.decisionRemainingSec===60);
function checkAccept(o,ctx,file) {
 keys(o,'attemptId state sessionId manifestDigest confirmedFiles currentFileId durableOffset');
 [o.attemptId,o.sessionId,o.currentFileId].forEach(uuid);
 assert(o.state==='accepted'&&o.manifestDigest===digest&&o.attemptId===ctx.attemptId&&o.currentFileId===file.fileId&&o.durableOffset===0);
}
checkAccept(accept,offer,f0); assert.equal(accept.confirmedFiles.length,0);
keys(ack,'fileId blockIndex durableOffset blockSha256 manifestDigest result');
assert(ack.fileId===f0.fileId&&ack.blockIndex===0&&ack.durableOffset===f0.sizeBytes&&ack.blockSha256===abc&&ack.manifestDigest===digest&&ack.result==='committed');
keys(receipt,'fileId state sizeBytes sha256 manifestDigest batchComplete');
assert(receipt.fileId===f0.fileId&&receipt.state==='confirmed'&&receipt.sha256===abc&&receipt.sizeBytes===3&&receipt.manifestDigest===digest&&receipt.batchComplete===false);
function problem(o,code,action) {keys(o,'type title status code action'); assert(o.status===409&&o.code===code&&o.action===action&&typeof o.title==='string'&&o.type==='urn:localdrop:error:'+code.toLowerCase());}
problem(busy,'PEER_BUSY','manual_retry'); problem(uncertain,'TIME_UNCERTAIN','cancel_or_wait');
keys(ready,'sessionId manifestDigest'); assert(ready.sessionId===accept.sessionId&&ready.manifestDigest===digest);
keys(start,'fileId state durableOffset'); assert(start.fileId===f0.fileId&&start.state==='ready'&&start.durableOffset===0);
keys(cancel,'commandId manifestDigest action sessionId'); uuid(cancel.commandId); assert(cancel.manifestDigest===digest&&cancel.sessionId===null&&cancel.action==='cancel');
keys(done,'commandId state cleanup'); assert(done.commandId===cancel.commandId&&done.state==='cancelled'&&done.cleanup==='local_done');
keys(resume,'attemptId manifestDigest'); uuid(resume.attemptId); assert(resume.attemptId!==accept.attemptId&&resume.manifestDigest===digest);
checkAccept(accept2,resume,f1); assert(accept2.sessionId!==accept.sessionId); assert.deepEqual(accept2.confirmedFiles,[receipt]);
const sizes=[524287991,522190849,27262977,1,1,1,1,1,1,1];
const blockCounts=sizes.map(s=>Math.ceil(s/B));
assert(sizes.every(s=>s<=fileCap)&&sizes.reduce((a,b)=>a+b,0)===cap&&blockCounts.reduce((a,b)=>a+b,0)===521);
const synthetic={...m,totalBytes:cap,files:sizes.map((sizeBytes,ordinal)=>({fileId:'00000000-0000-4000-8000-'+String(ordinal).padStart(12,'0'),ordinal,name:'"'.repeat(1020)+'.txt',sizeBytes,sha256:abc,blockHashes:Array(blockCounts[ordinal]).fill(abc)}))};
validateFiles(synthetic.files);
const wrapper={attemptId:offer.attemptId,manifestDigest:sha(canonical(synthetic)),manifest:synthetic};
const syntheticCanonical=canonical(synthetic), wire=canonical(wrapper);
const escaped=wire.replace(/"(?:[^"\\]|\\.)*"/g,t=>'"'+[...JSON.parse(t)].map(c=>'\\u'+c.charCodeAt(0).toString(16).padStart(4,'0')).join('')+'"');
assert.deepEqual(strict(escaped),strict(wire));
const upper = 521*67+10*2*1024+10*512+1024;
const offerUpper = upper + 148;
assert(upper===61531 && bytes(syntheticCanonical)<=upper);
assert(bytes(wire)<=offerUpper && offerUpper<262144 && bytes(escaped)>262144);
keys(reconcile, 'state priorAcceptance reasonCode');
assert.deepEqual(reconcile,{state:'cancelled',priorAcceptance:true,reasonCode:'BATCH_CANCELLED'});
keys(verifying,'fileId state');
assert.deepEqual(verifying,{fileId:f0.fileId,state:'verifying'});
keys(completed,'state manifestDigest receipts');
assert(completed.state==='completed'&&completed.manifestDigest===digest&&completed.receipts.length===2);
assert.deepEqual(completed.receipts[0],receipt);
assert.deepEqual(completed.receipts[1],{fileId:f1.fileId,state:'confirmed',sizeBytes:0,sha256:empty,manifestDigest:digest,batchComplete:true});
const nameFixtures = [
 ['ascii','a'.repeat(1020)+'.txt',1024],
 ['tildes','á'.repeat(130)+'.txt',264],
 ['chino','中'.repeat(340)+'.txt',1024],
 ['emoji','😀'.repeat(255)+'.txt',1024],
 ['compuesto','é.txt',6],
 ['descompuesto','e\u0301.txt',7],
 ['fuera','a'.repeat(1021)+'.txt',1025]
].map(([name, value, expected])=> {
 assert.equal(bytes(value),expected);
 const fixture={...f0,name:value};
 if(expected>1024) assert.throws(()=>validateFiles([fixture]));
 else validateFiles([fixture]);
 return {name, bytes:expected, accepted:expected<=1024, canonicalSHA256:sha(canonical(fixture))};
});
assert.notEqual(nameFixtures[4].canonicalSHA256,nameFixtures[5].canonicalSHA256);
assert.throws(()=>validateFiles([{...f0,name:'a/b.txt'}]));
assert.throws(()=>validateFiles([{...f0,name:'a\u0085.txt'}]));
const rfcSample=JSON.parse('{"numbers":[333333333.33333329,1E30,4.50,2e-3,0.000000000000000000000000001],"literals":[null,true,false]}');
assert.equal(canonical(rfcSample),'{"literals":[null,true,false],"numbers":[333333333.3333333,1e+30,4.5,0.002,1e-27]}');
const unicodeName=String.fromCodePoint(225).repeat(130)+'.txt';
console.log(JSON.stringify({jsonFenceLines:fences.map(line),presenceBytes:bytes(fences[0][1].trim()),qrBytes:bytes(qrLine),fixtureCanonicalBytes:bytes(canonical(m)),digest,abc,empty,typesAndCrossChecks:true,negativeCases:['duplicate','lone surrogate','exponent lexeme','invalid UTF-8'],jcsLocalChecks:['UTF-16 key order','preserve Unicode forms','ECMAScript escapes'], sizes, blockCounts, verifiedBound:upper, offerUpper, nameFixtures, syntheticCanonicalBytes:bytes(syntheticCanonical), wrapperCanonicalBytes:bytes(wire), heavilyEscapedWrapperBytes:bytes(escaped), paddingUnbounded:true, segmentFixtures:[0,1,B-1,B,B+1,fileCap].map(n=>{const k=Math.ceil(n/B);return [n,k,k?n-(k-1)*B:0];}), unicodeName:{utf16:unicodeName.length,utf8:bytes(unicodeName)}, rates:[4*128,256*3/10],startSecondsMinMiBPerSec:500/30 },null,2));
