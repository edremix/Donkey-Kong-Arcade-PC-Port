const fs=require('fs'),p=require('path'),cp=require('child_process'),assert=require('assert/strict');
if(!process.argv[2]||!process.argv[3]||!process.argv[4])throw Error('Usage: node tests/launcher-integration.cjs EXTRACTED_PORTABLE_DIRECTORY PRIVATE_ROM_ZIP EMPTY_TEST_DIRECTORY');
const install=p.resolve(process.argv[2]),rom=p.resolve(process.argv[3]),data=p.resolve(process.argv[4]);
if(fs.existsSync(p.join(install,'assets')))throw Error('Use a throwaway portable copy without user assets');
if(fs.existsSync(data)&&fs.readdirSync(data).length)throw Error('Use an empty test directory');fs.mkdirSync(data,{recursive:true});
const env={...process.env,RECOMPLAUNCHER:'1',RECOMPLAUNCHER_DATA:data,APPDATA:p.join(data,'guard-roaming'),LOCALAPPDATA:p.join(data,'guard-local')};
function run(args,code=0,e=env){let r=cp.spawnSync(p.join(install,'DonkeyKong.exe'),args,{env:e,encoding:'utf8',timeout:120000});console.log(JSON.stringify({args,code:r.status,out:r.stdout,err:r.stderr}));assert.equal(r.status,code,r.error?.message||r.stderr);return r;}
run(['--prepare','--game='+rom]);let done=p.join(data,'game/prepare.done');assert.ok(fs.existsSync(done));assert.match(run(['--prepare']).stdout,/Already built/);
run(['--prepare','--game='+p.join(data,'no-such.zip')],12);
fs.writeFileSync(p.join(data,'invalid.zip'),'not a zip');run(['--prepare','--game='+p.join(data,'invalid.zip')],13);
// Recover a cancelled conversion with retained input and abandoned temporary files.
fs.unlinkSync(done);fs.mkdirSync(p.join(data,'cache/prepare-work/chips'),{recursive:true});fs.writeFileSync(p.join(data,'cache/prepare-work/chips/stale'),'partial');run(['--prepare']);assert.ok(!fs.existsSync(p.join(data,'cache/prepare-work')));
let converter=p.join(install,'tools/import-rom.cjs'),original=fs.readFileSync(converter);try{fs.appendFileSync(converter,'\n// simulated converter update\n');run(['--prepare']);assert.match(run(['--prepare']).stdout,/Already built/);}finally{fs.writeFileSync(converter,original);}
run(['--prepare']);run(['--headless','--','--self-test']);assert.ok(fs.existsSync(p.join(data,'logs/game.log')));assert.ok(!fs.existsSync(env.APPDATA));assert.ok(!fs.existsSync(env.LOCALAPPDATA));
assert.ok(!fs.existsSync(p.join(install,'assets')),'Use a fresh throwaway extracted package without user assets');
// Existing standalone layout: old adjacent assets, original system user directory, no launcher flags.
fs.cpSync(p.join(data,'game/assets'),p.join(install,'assets'),{recursive:true});try{const e={...process.env,APPDATA:p.join(data,'standalone-user'),LOCALAPPDATA:p.join(data,'standalone-cache')};delete e.RECOMPLAUNCHER;delete e.RECOMPLAUNCHER_DATA;run(['--headless','--','--self-test'],0,e);}finally{fs.rmSync(p.join(install,'assets'),{recursive:true});}
console.log('LAUNCHER INTEGRATION TESTS PASSED');
