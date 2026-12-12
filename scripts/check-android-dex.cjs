const fs=require('fs'),assert=require('assert/strict');const b=fs.readFileSync(process.argv[2]);
assert.equal(b.toString('ascii',0,4),'dex\n');
const strings=b.readUInt32LE(60),types=b.readUInt32LE(68),count=b.readUInt32LE(96),defs=b.readUInt32LE(100),names=[];
for(let i=0;i<count;i++){
 const type=b.readUInt32LE(defs+i*32),index=b.readUInt32LE(types+type*4);let p=b.readUInt32LE(strings+index*4);
 while(b[p++]&128){}names.push(b.toString('utf8',p,b.indexOf(0,p)));
}
assert.ok(names.includes('Lorg/edremix/dkong/MobileActivity;'));
assert.ok(names.every(n=>n.startsWith('Lorg/edremix/dkong/MobileActivity')),'Compile-time stubs or unrelated classes were bundled');
console.log('ANDROID DEX AUDIT OK: '+names.length+' activity classes; no compile-time stubs');
